--[[
	LimitedStock: estoque GLOBAL dos pets limitados (Config.Limited) e a venda no pedestal.
	A contagem de vendidos fica num DataStore próprio (<Slug>_Limited_v1) e só muda com UpdateAsync
	(atômico entre servidores). Se o DataStore falhar, não vende (nem com moeda, nem com Robux).

	Config.Limited = { { id, pet, name?, stock, currency = "coins" | "robux", price, productId,
	needRebirths } }. Uma unidade por jogador (data.Limited[id]). O pet entra no inventário normal.
	Moeda do jogo: reserva 1 no estoque, confere a moeda de novo e entrega (se der errado depois
	de reservar, devolve a unidade).
	Robux (preço fixo, pet certo: não é sorteio): reserva 1 antes de abrir a compra; se a pessoa
	desistir, devolve. A entrega passa pelo ProcessReceipt central (Monetization.register).
	Pedestal: peça com tag GdevLimited e atributo Limited = id. Também: Buy("limited", id).
	Atributos no pedestal pro cliente: Sold, Stock.
]]

local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CollectionService = game:GetService("CollectionService")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local PlayerData = require(script.Parent.PlayerData)
local Monetization = require(script.Parent.Monetization)

local Config = GameApi.config()

local function nameOf(def): string
	if def.name then
		return def.name
	end
	local pet = Config._petById[def.pet]
	return if pet then pet.name else def.id
end
local function left(def, n: number): number
	return math.max(0, def.stock - n)
end

local LimitedStock = {}

local PENDING_TIMEOUT = 180 -- compra em Robux sem resposta: devolve a reserva depois disso

local core: any = nil
local store: DataStore? = nil
local sold: { [string]: number } = {} -- -1 = ainda não conseguiu ler
local stands: { [string]: { { anchor: BasePart, prompt: ProximityPrompt } } } = {}
local busy: { [Player]: boolean } = {}
local pending: { [Player]: { def: any, at: number } } = {}

local function notify(player: Player, text: string, kind: string?)
	core.notify(player, text, kind)
end

local function notifyAll(text: string, kind: string?)
	core.notifyAll(text, kind)
end

-- guarda a contagem e avisa os pedestais (o cliente lê o atributo Sold pra mostrar "x/5000")
local function setSold(def, n: number)
	sold[def.id] = n
	for _, stand in stands[def.id] or {} do
		stand.anchor:SetAttribute("Sold", n)
		stand.anchor:SetAttribute("Stock", def.stock)
		stand.prompt.Enabled = n < def.stock
	end
end

function LimitedStock.sold(id: string): number
	return sold[id] or -1
end

local function refresh(def)
	if not store then
		setSold(def, -1)
		return
	end
	local ds = store :: DataStore
	local ok, value = pcall(function()
		return ds:GetAsync(def.id)
	end)
	if ok then
		setSold(def, math.max(0, math.floor(tonumber(value) or 0)))
	else
		warn("[LimitedStock] Falha ao ler o estoque de " .. def.id .. ":", value)
		if sold[def.id] == nil then
			setSold(def, -1)
		end
	end
end

-- muda o estoque de forma atômica. delta 1 = reserva (falha se esgotou), -1 = devolve.
-- Devolve "ok", "soldout" ou "error" (serviço fora: não vende).
local function change(def, delta: number): string
	if not store then
		return "error"
	end
	local ds = store :: DataStore
	local result, after = "error", nil
	local ok, err = pcall(function()
		ds:UpdateAsync(def.id, function(old)
			local n = math.max(0, math.floor(tonumber(old) or 0))
			if delta > 0 and n + delta > def.stock then
				result, after = "soldout", n
				return nil -- cancela: não grava nada
			end
			result, after = "ok", math.max(0, n + delta)
			return after
		end)
	end)
	if not ok then
		warn("[LimitedStock] Falha ao mudar o estoque de " .. def.id .. ":", err)
		return "error"
	end
	if after then
		setSold(def, after)
	end
	return result
end

local function announce(player: Player, def)
	local n = sold[def.id] or -1
	if n >= 0 then
		notifyAll(player.DisplayName .. " got the " .. nameOf(def) .. "! " .. left(def, n) .. " left", "good")
	end
end

local function grant(player: Player, data, def)
	data.Limited[def.id] = true
	core.grantPet(player, def.pet, { roll = false })
	core.fx(player, "confetti")
	core.push(player)
	notify(player, "👑 " .. nameOf(def) .. " is yours! Check your PETS", "good")
	task.spawn(PlayerData.save, player)
end

local function release(def)
	task.spawn(change, def, -1)
end

function LimitedStock.tryBuy(player: Player, def)
	local data = PlayerData.get(player)
	if not data or busy[player] then
		return
	end
	if data.Limited[def.id] then
		notify(player, "You already have " .. nameOf(def), "bad")
		return
	end
	if (data.Rebirths or 0) < (def.needRebirths or 0) then
		notify(player, "Unlocks at " .. def.needRebirths .. " rebirths", "bad")
		return
	end
	local n = sold[def.id] or -1
	if n < 0 or not store then
		notify(player, "Limited stock is offline. Try again later!", "bad")
		return
	end
	if n >= def.stock then
		notify(player, "SOLD OUT!", "bad")
		return
	end

	if def.currency == "robux" then
		if not def.productId or def.productId == 0 then
			notify(player, "Coming soon", "info")
			return
		end
		local open = pending[player]
		if open then
			if os.clock() - open.at < PENDING_TIMEOUT then
				return -- a janela de compra ainda está aberta
			end
			pending[player] = nil
			release(open.def)
		end
		busy[player] = true
		local result = change(def, 1)
		busy[player] = nil
		if result == "ok" then
			if not player.Parent then
				release(def)
				return
			end
			pending[player] = { def = def, at = os.clock() }
			MarketplaceService:PromptProductPurchase(player, def.productId)
		elseif result == "soldout" then
			notify(player, "SOLD OUT!", "bad")
		else
			notify(player, "Limited stock is offline. Try again later!", "bad")
		end
		return
	end

	-- moeda do jogo
	if data.Currency < def.price then
		notify(player, "Not enough " .. string.lower(Config.Currency.name), "bad")
		return
	end
	busy[player] = true
	local result = change(def, 1)
	if result == "ok" then
		-- o UpdateAsync espera: confere tudo de novo antes de cobrar
		data = PlayerData.get(player)
		if data and not data.Limited[def.id] and data.Currency >= def.price then
			data.Currency -= def.price
			grant(player, data, def)
			announce(player, def)
		else
			release(def)
		end
	elseif result == "soldout" then
		notify(player, "SOLD OUT!", "bad")
	else
		notify(player, "Limited stock is offline. Try again later!", "bad")
	end
	busy[player] = nil
end

-- pedestal do mapa: a peça do aviso e o "E"
function LimitedStock.attach(def, anchor: BasePart, prompt: ProximityPrompt)
	stands[def.id] = stands[def.id] or {}
	table.insert(stands[def.id], { anchor = anchor, prompt = prompt })
	anchor:SetAttribute("Sold", sold[def.id] or -1)
	prompt.Triggered:Connect(function(player)
		LimitedStock.tryBuy(player, def)
	end)
end

local function attachTagged(part: Instance)
	local def = Config._limitedById[part:GetAttribute("Limited") or ""]
	if not def or not part:IsA("BasePart") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = if def.currency == "robux" then "Buy" else "Buy " .. def.price
	prompt.ObjectText = nameOf(def) .. " (LIMITED)"
	prompt.HoldDuration = 0.4
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	LimitedStock.attach(def, part, prompt)
end

function LimitedStock.start(coreModule)
	core = coreModule
	if #Config.Limited == 0 then
		return
	end
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.LIMITED_STORE or (Config.Slug .. "_Limited_v1"))
	end)
	if ok then
		store = result
	else
		warn("[LimitedStock] DataStore indisponível: o pet limitado não vende.", result)
	end

	-- compra em Robux entra pelo ProcessReceipt central
	local products = {}
	for _, def in Config.Limited do
		if def.currency == "robux" and def.productId and def.productId ~= 0 then
			products[def.id] = { productId = def.productId, kind = "limited", limited = def.id }
		end
	end
	Monetization.register(products, function(player, product)
		local data = PlayerData.get(player)
		local def = Config._limitedById[product.limited]
		if not data or not def then
			return false
		end
		if not data.Limited[def.id] then
			grant(player, data, def)
		end
		return true
	end)
	core.buyHandlers.limited = function(player, _data, id)
		local def = Config._limitedById[id or ""]
		if def then
			LimitedStock.tryBuy(player, def)
		end
		return { ok = true }
	end
	for _, part in CollectionService:GetTagged("GdevLimited") do
		task.spawn(attachTagged, part)
	end
	CollectionService:GetInstanceAddedSignal("GdevLimited"):Connect(attachTagged)

	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, purchased)
		local player = Players:GetPlayerByUserId(userId)
		local open = player and pending[player]
		if not player or not open or open.def.productId ~= productId then
			return
		end
		pending[player] = nil
		if purchased then
			announce(player, open.def)
		else
			release(open.def)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		local open = pending[player]
		pending[player] = nil
		busy[player] = nil
		if open then
			release(open.def)
		end
	end)

	task.spawn(function()
		while true do
			for _, def in Config.Limited do
				refresh(def)
			end
			task.wait(Config.LIMITED_POLL)
		end
	end)
end

return LimitedStock
