--[[
	Prices: preço em Robux de produtos e passes, lido do Roblox (GetProductInfoAsync).
	Nunca escrever preço fixo na tela: com preço regional cada país vê um valor.
	Guarda em cache; enquanto não chegou, get devolve nil e a tela mostra "...".
]]

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Base.GameApi).config()

local Prices = {}

local cache: { [string]: number } = {}
local pending: { [string]: boolean } = {}
local retryAt: { [string]: number } = {}
local changed = Instance.new("BindableEvent")
-- dispara quando chega um preço novo (as telas redesenham o botão)
Prices.changed = changed.Event

local function fetch(id: number, infoType: Enum.InfoType): number?
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfoAsync(id, infoType)
	end)
	if not ok then
		-- versão antiga da API, caso o nome novo não exista nesse servidor
		ok, info = pcall(function()
			return (MarketplaceService :: any):GetProductInfo(id, infoType)
		end)
	end
	if ok and type(info) == "table" then
		return tonumber(info.PriceInRobux)
	end
	return nil
end

-- preço em Robux (ou nil enquanto carrega / se o id for 0)
function Prices.get(id: number, infoType: Enum.InfoType?): number?
	if not id or id == 0 then
		return nil
	end
	local kind = infoType or Enum.InfoType.Product
	local key = kind.Name .. ":" .. id
	local price = cache[key]
	if price then
		return price
	end
	if not pending[key] and os.clock() >= (retryAt[key] or 0) then
		pending[key] = true
		task.spawn(function()
			local result = fetch(id, kind)
			pending[key] = nil
			if result then
				cache[key] = result
				changed:Fire()
			else
				retryAt[key] = os.clock() + 30
			end
		end)
	end
	return nil
end

function Prices.product(name: string): number?
	local product = Config.Products[name]
	return product and Prices.get(product.id, Enum.InfoType.Product)
end

function Prices.pass(name: string): number?
	local pass = Config.Passes[name]
	return pass and Prices.get(pass.id, Enum.InfoType.GamePass)
end

-- "R$ 79" ou "R$ ..." enquanto o preço não chegou
function Prices.text(price: number?): string
	return "R$ " .. (if price then tostring(price) else "...")
end

return Prices
