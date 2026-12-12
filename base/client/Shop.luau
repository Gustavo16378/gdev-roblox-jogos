--[[
	Shop: loja com abas.
	- UPGRADES: melhorias do Config (ferramenta, mochila, velocidade...), nível atual -> próximo.
	- EGGS: ovos com as chances (%) de cada pet; abre a janela do ovo (EggUi).
	- BOOSTS: produtos em Robux de resultado certo (poção, 2x, pular rebirth, pet fixo).
	- VIP: game passes.
	Item pago com id 0 não aparece; sorteio pago (random = true) some pra quem tem a trava do
	PolicyService (State.data.RandomRestricted). Preço em Robux vem sempre do Roblox (Prices).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Rules = require(ReplicatedStorage.Shared.Base.Rules)
local Format = require(ReplicatedStorage.Shared.Base.Format)
local Lang = require(ReplicatedStorage.Shared.Base.Lang)
local Ui = require(script.Parent.Ui)
local State = require(script.Parent.State)
local Hud = require(script.Parent.Hud)
local Net = require(script.Parent.Net)
local Prices = require(script.Parent.Prices)
local Panels = require(script.Parent.Panels)

local Config = GameApi.config()

Lang.add({
	["UPGRADES"] = "MELHORIAS",
	["EGGS"] = "OVOS",
	["BOOSTS"] = "BOOSTS",
	["OPEN"] = "ABRIR",
	["Chances"] = "Chances",
	["One time only"] = "Só uma vez",
}, {
	{ "^Lv (%d+)/(%d+)$", "Nv {1}/{2}" },
	{ "^Unlock (.+) first$", "Libere {t1} antes" },
})

local Shop = {}

local function robuxProducts(data): { { name: string, def: any } }
	local list = {}
	for name, p in Config.Products do
		local visible = p.id ~= 0
			and p.kind ~= "mutationReroll"
			and not (p.random and (not data or data.RandomRestricted))
			and not (p.kind == "starter" and data and data.StarterBought)
		if visible then
			table.insert(list, { name = name, def = p })
		end
	end
	table.sort(list, function(a, b)
		return (a.def.order or 99) < (b.def.order or 99) or ((a.def.order or 99) == (b.def.order or 99) and a.name < b.name)
	end)
	return list
end

local function passes(data): { { name: string, def: any } }
	local list = {}
	for name, p in Config.Passes do
		if p.id ~= 0 and not (p.random and (not data or data.RandomRestricted)) then
			table.insert(list, { name = name, def = p })
		end
	end
	table.sort(list, function(a, b)
		return (a.def.order or 99) < (b.def.order or 99)
	end)
	return list
end

function Shop.create(gui: ScreenGui, openButton: TextButton)
	local window, body = Ui.panel(gui, "🛒 SHOP", Ui.colors.green, 720, 560)
	Ui.registerPanel(window)
	local current = "Upgrades"
	local pages: { [string]: ScrollingFrame } = {}
	local content = Ui.frame({
		Name = "Content",
		Position = UDim2.fromOffset(0, 58),
		Size = UDim2.new(1, 0, 1, -58),
		BackgroundTransparency = 1,
		ZIndex = 21,
		Parent = body,
	})
	local refresh: () -> ()
	local tabRow, select = Ui.tabs(body, {
		{ name = "Upgrades", text = "UPGRADES", color = Ui.colors.green, width = 160 },
		{ name = "Eggs", text = "EGGS", color = Ui.colors.pink },
		{ name = "Boosts", text = "BOOSTS", color = Ui.colors.purple },
		{ name = "VIP", text = "VIP", color = Ui.colors.yellow },
	}, function(name)
		current = name
		for n, page in pages do
			page.Visible = n == name
		end
		refresh()
	end)
	for _, name in { "Upgrades", "Eggs", "Boosts", "VIP" } do
		local page = Ui.scroll(content, 22)
		page.Name = name
		page.Visible = false
		pages[name] = page
	end

	local function clear(page: Instance)
		for _, c in page:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
	end

	-- cartão padrão: ícone, título, linha de baixo e botão
	local function itemCard(page: Instance, order: number, icon: string, title: string, sub: string, buttonText: string, color: Color3, onBuy: (() -> ())?): Frame
		local card = Ui.card(page, UDim2.new(1, -8, 0, 96), order)
		Ui.icon(icon, {
			Position = UDim2.fromOffset(12, 14),
			Size = UDim2.fromOffset(68, 68),
			ZIndex = 24,
			Parent = card,
		})
		Ui.label({
			Text = title,
			Font = Ui.TITLE_FONT,
			Position = UDim2.fromOffset(92, 12),
			Size = UDim2.new(1, -280, 0, 38),
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 24,
			Parent = card,
		})
		Ui.label({
			Text = sub,
			Position = UDim2.fromOffset(92, 52),
			Size = UDim2.new(1, -280, 0, 30),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(215, 225, 255),
			ZIndex = 24,
			Parent = card,
			Stroke = 2,
		})
		local button = Ui.button({
			Text = buttonText,
			Color = color,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, -2),
			Size = UDim2.fromOffset(170, 62),
			ZIndex = 25,
			Parent = card,
		})
		if onBuy then
			button.Activated:Connect(onBuy)
		else
			button.Active = false
		end
		return card
	end

	local function report(result: any)
		if result and result.msg then
			Hud.notify(result.msg, if result.ok then "good" else "bad")
		end
	end

	local function fillUpgrades(data)
		local page = pages.Upgrades
		clear(page)
		for i, up in Config.Upgrades do
			local level = Rules.upgradeLevel(data, up.id)
			local cur = up.levels[math.min(level, #up.levels)]
			local nextDef = up.levels[level + 1]
			local title = (cur.name or up.name) .. "  Lv " .. level .. "/" .. #up.levels
			local sub
			if nextDef then
				sub = (up.desc or "") .. "  " .. Format.short(cur.value) .. " → " .. Format.short(nextDef.value)
			else
				sub = (up.desc or "") .. "  " .. Format.short(cur.value)
			end
			local text = if nextDef then Format.amount(nextDef.price, Config.Currency.icon, true) else "MAX"
			local afford = nextDef ~= nil and data.Currency >= nextDef.price
			itemCard(page, i, up.icon or "⬆️", title, sub, text, if afford then Ui.colors.green else Ui.colors.gray, if nextDef
				then function()
					report(Net.buy("upgrade", up.id))
				end
				else nil)
		end
	end

	local function fillEggs(data)
		local page = pages.Eggs
		clear(page)
		for i, egg in Config.Eggs do
			local unlocked = Rules.worldUnlocked(data, egg.world or 1)
			local odds = Rules.eggOdds(Config, egg, data.Mods and data.Mods.luck or 0)
			local parts = {}
			for _, o in odds do
				table.insert(parts, o.pet.name .. " " .. Format.percent(o.chance))
			end
			local sub = if unlocked
				then table.concat(parts, " · ")
				else "Unlock " .. Rules.worldDef(Config, egg.world).name .. " first"
			itemCard(page, i, egg.icon or "🥚", egg.name .. "  " .. Format.amount(egg.price, Config.Currency.icon), sub, if unlocked then "OPEN" else "LOCKED", if unlocked then Ui.colors.pink else Ui.colors.gray, if unlocked
				then function()
					Panels.open("Egg", egg.id)
				end
				else nil)
		end
	end

	local function fillBoosts(data)
		local page = pages.Boosts
		clear(page)
		for i, item in robuxProducts(data) do
			local p = item.def
			local sub = p.desc or ""
			if p.kind == "boost" then
				local b = Config.Boosts[p.boost]
				sub = (if b then b.name else "") .. " · " .. math.floor((p.seconds or 0) / 60) .. " min"
			elseif p.kind == "starter" then
				sub = "One time only"
			end
			itemCard(page, i, p.icon or "⚡", p.name or item.name, sub, Prices.text(Prices.product(item.name)), Ui.colors.purple, function()
				report(Net.buy("product", item.name))
			end)
		end
	end

	local function fillPasses(data)
		local page = pages.VIP
		clear(page)
		for i, item in passes(data) do
			local p = item.def
			local owned = data.Passes and data.Passes[item.name]
			itemCard(page, i, p.icon or "⭐", p.name or item.name, p.desc or "", if owned then "OWNED" else Prices.text(Prices.pass(item.name)), if owned then Ui.colors.gray else Ui.colors.yellow, if owned
				then nil
				else function()
					report(Net.buy("pass", item.name))
				end)
		end
	end

	refresh = function()
		local data = State.data
		if not data or not window.Visible then
			return
		end
		-- abas pagas só aparecem quando tem algo pra vender
		local hasBoosts = #robuxProducts(data) > 0
		local hasPasses = #passes(data) > 0
		local boostsTab = tabRow:FindFirstChild("Boosts") :: GuiObject?
		local vipTab = tabRow:FindFirstChild("VIP") :: GuiObject?
		if boostsTab then
			boostsTab.Visible = hasBoosts
		end
		if vipTab then
			vipTab.Visible = hasPasses
		end
		if (current == "Boosts" and not hasBoosts) or (current == "VIP" and not hasPasses) then
			current = "Upgrades"
			select("Upgrades")
			return
		end
		if current == "Upgrades" then
			fillUpgrades(data)
		elseif current == "Eggs" then
			fillEggs(data)
		elseif current == "Boosts" then
			fillBoosts(data)
		elseif current == "VIP" then
			fillPasses(data)
		end
	end

	local function open(tab: string?)
		if not window.Visible then
			Ui.togglePanel(window)
		end
		select(if tab and pages[tab] then tab else current)
	end
	Panels.register("Shop", open)
	openButton.Activated:Connect(function()
		if window.Visible then
			Ui.togglePanel(window)
		else
			open(nil)
		end
	end)
	-- várias mudanças seguidas (cada ação manda o estado) viram uma atualização só
	local scheduled = false
	local function schedule()
		if scheduled then
			return
		end
		scheduled = true
		task.delay(0.25, function()
			scheduled = false
			refresh()
		end)
	end
	State.changed:Connect(schedule)
	Prices.changed:Connect(schedule)
	window:GetPropertyChangedSignal("Visible"):Connect(refresh)
end

return Shop
