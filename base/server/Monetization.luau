--[[
	Monetization: game passes e developer products do Config do jogo (Config.Passes, Config.Products).
	Regras (BRIEF):
	- id 0 = ESCONDIDO: não aparece, não dá pra comprar, não faz efeito. Nunca inventar id.
	- random = true marca sorteio pago (mais ovos por vez, rerrolar mutação...). Pra quem tem
	  ArePaidRandomItemsRestricted (PolicyService; menores no Brasil, entre outros) o item some e o
	  servidor recusa a compra. Enquanto a resposta do PolicyService não chega, conta como travado.
	- Toda compra abre pelo servidor (Monetization.prompt), que confere as regras antes.
	- Toda entrega de produto passa pelo ProcessReceipt (nunca pelo PromptProductPurchaseFinished),
	  senão compra feita fora do jogo se perde.
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)

local Config = GameApi.config()

local Monetization = {}

-- quem entrega cada produto: devolve true quando entregou (false = o Roblox tenta de novo depois)
export type Deliver = (Player, any, string) -> boolean

local owned: { [Player]: { [string]: boolean } } = {}
local restricted: { [Player]: boolean } = {}
local onChanged: ((Player) -> ())? = nil
local deliverMain: Deliver? = nil
-- produtos de outros módulos (pet limitado...): cada um registra a tabela dele e quem entrega
local extras: { { products: { [string]: any }, deliver: Deliver } } = {}

function Monetization.has(player: Player, passName: string): boolean
	local list = owned[player]
	return list ~= nil and list[passName] == true
end

-- cópia dos passes do jogador (vai pro cliente no State)
function Monetization.list(player: Player): { [string]: boolean }
	return table.clone(owned[player] or {})
end

-- sorteio pago travado pra esse jogador? (sem resposta ainda = travado)
function Monetization.isRandomRestricted(player: Player): boolean
	return restricted[player] ~= false
end

-- o item pode aparecer/ser comprado por esse jogador?
function Monetization.allowed(player: Player, item: any): boolean
	if type(item) ~= "table" or type(item.id) ~= "number" or item.id == 0 then
		return false
	end
	if item.random and Monetization.isRandomRestricted(player) then
		return false
	end
	return true
end

function Monetization.loadPlayer(player: Player)
	owned[player] = {}
	for name, pass in Config.Passes do
		if pass.id ~= 0 then
			local ok, result =
				pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.id)
			if ok and result then
				owned[player][name] = true
			end
		end
	end
	-- regra de item aleatório pago do país do jogador (se falhar, fica travado por segurança)
	task.spawn(function()
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if not player.Parent then
			return
		end
		restricted[player] = not ok or type(info) ~= "table" or info.ArePaidRandomItemsRestricted == true
		if onChanged then
			onChanged(player)
		end
	end)
end

function Monetization.removePlayer(player: Player)
	owned[player] = nil
	restricted[player] = nil
end

function Monetization.register(products: { [string]: any }, deliver: Deliver)
	table.insert(extras, { products = products, deliver = deliver })
end

-- produto pelo id da compra: (produto, nome, quem entrega)
function Monetization.product(productId: number): (any, string?, Deliver?)
	for name, p in Config.Products do
		if p.id ~= 0 and p.id == productId then
			return p, name, nil
		end
	end
	for _, extra in extras do
		for name, p in extra.products do
			local id = p.productId or p.id
			if id and id ~= 0 and id == productId then
				return p, name, extra.deliver
			end
		end
	end
	return nil, nil, nil
end

-- abre a compra (cliente pede pelo remote Buy: ("pass", nome) ou ("product", nome))
function Monetization.prompt(player: Player, kind: string, name: string): (boolean, string?)
	if kind == "pass" then
		local pass = Config.Passes[name]
		if not Monetization.allowed(player, pass) then
			return false, if pass and pass.random then "Unavailable in your region" else "Coming soon"
		end
		if Monetization.has(player, name) then
			return false, "You already have " .. (pass.name or name)
		end
		MarketplaceService:PromptGamePassPurchase(player, pass.id)
		return true, nil
	elseif kind == "product" then
		local product = Config.Products[name]
		if not Monetization.allowed(player, product) then
			return false, if product and product.random then "Unavailable in your region" else "Coming soon"
		end
		MarketplaceService:PromptProductPurchase(player, product.id)
		return true, nil
	end
	return false, nil
end

-- changed: avisa o Core pra mandar o estado de novo; deliver: entrega os produtos do Config
function Monetization.init(changed: (Player) -> (), deliver: Deliver)
	onChanged = changed
	deliverMain = deliver

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		for name, pass in Config.Passes do
			if pass.id ~= 0 and pass.id == passId and owned[player] then
				owned[player][name] = true
				if onChanged then
					onChanged(player)
				end
			end
		end
	end)

	MarketplaceService.ProcessReceipt = function(receipt)
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		local product, name, custom = Monetization.product(receipt.ProductId)
		local fn = custom or deliverMain
		if not player or not product or not fn then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		-- sorteio pago com a trava: nunca entrega (o Roblox devolve o que não for processado)
		if product.random and Monetization.isRandomRestricted(player) then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local ok, delivered = pcall(fn, player, product, name or "")
		if not ok then
			warn("[Monetization] erro ao entregar", name, delivered)
		end
		if not ok or not delivered then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		if onChanged then
			onChanged(player)
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
end

return Monetization
