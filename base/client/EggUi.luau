--[[
	EggUi: janela do ovo (chances de cada pet SEMPRE visíveis, preço em moeda do jogo, abrir 1 ou
	quantos o passe deixar) e o cartão de revelação do pet ("1 in N", mutação, NOVO!).
	Ovo só com moeda ganha jogando (nunca Robux): o servidor confere de novo (Core.hatch).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Rules = require(ReplicatedStorage.Shared.Base.Rules)
local Format = require(ReplicatedStorage.Shared.Base.Format)
local Lang = require(ReplicatedStorage.Shared.Base.Lang)
local Mutations = require(ReplicatedStorage.Shared.Base.Mutations)
local Ui = require(script.Parent.Ui)
local State = require(script.Parent.State)
local Hud = require(script.Parent.Hud)
local Net = require(script.Parent.Net)
local Panels = require(script.Parent.Panels)
local Effects = require(script.Parent.Effects)
local Layout = require(script.Parent.Layout)

local Config = GameApi.config()

Lang.add({
	["Chances shown include your luck."] = "As chances já contam a sua sorte.",
	["TAP TO CLOSE"] = "TOQUE PRA FECHAR",
}, {
	{ "^OPEN x(%d+)$", "ABRIR x{1}" },
	{ "^1 in (.+)$", "1 em {1}" },
	{ "^%+(.+)%% (.+)$", "+{1}% {t2}" },
})

local EggUi = {}

local revealOpen = false
function EggUi.isRevealOpen(): boolean
	return revealOpen
end

local function rarityColor(id: string?): Color3
	local r = Rules.rarityDef(Config, id)
	return if r then r.color else Ui.colors.white
end

-- cartão de revelação no meio da tela (um por pet chocado, lado a lado)
local function reveal(gui: ScreenGui, pets: { any })
	local n = #pets
	local w = math.min(n, 3) * 230 + 40
	local holder = Layout.centerHolder(Ui.root(gui), "EggReveal", w, 330, Layout.PANEL_Z + 20)
	revealOpen = true
	local bg = Instance.new("TextButton")
	bg.Text = ""
	bg.AutoButtonColor = false
	bg.BackgroundTransparency = 1
	bg.Size = UDim2.fromScale(1, 1)
	bg.ZIndex = holder.ZIndex
	bg.Parent = holder
	local row = Ui.frame({ Size = UDim2.new(1, 0, 1, -40), BackgroundTransparency = 1, ZIndex = holder.ZIndex, Parent = holder })
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0, 14)
	list.Parent = row
	local best = 0
	for i, p in pets do
		local entry = p.entry
		local def = Config._petById[entry.id]
		local card = Ui.card(row, UDim2.fromOffset(216, 290), i, rarityColor(p.rarity), holder.ZIndex + 1)
		local z = holder.ZIndex + 2
		Ui.label({ Text = p.name, Font = Ui.TITLE_FONT, Position = UDim2.fromOffset(8, 10), Size = UDim2.new(1, -16, 0, 34), ZIndex = z, Parent = card })
		Ui.label({ Text = p.rarity, Position = UDim2.fromOffset(8, 44), Size = UDim2.new(1, -16, 0, 24), TextColor3 = rarityColor(p.rarity), ZIndex = z, Parent = card })
		Ui.icon(def and def.icon or "🐾", { Position = UDim2.fromOffset(48, 74), Size = UDim2.fromOffset(120, 110), ZIndex = z, Parent = card })
		local mut = Mutations.prefix(entry.m, entry.sz)
		Ui.label({
			Text = (if mut ~= "" then mut .. "\n" else "") .. "+" .. math.floor(Rules.petPower(Config, entry) * 100 + 0.5) .. "% " .. Config.Resource.name,
			Position = UDim2.fromOffset(8, 188),
			Size = UDim2.new(1, -16, 0, 46),
			ZIndex = z,
			Parent = card,
			Stroke = 2,
		})
		Ui.label({
			Text = (if p.isNew then "NEW!  " else "") .. "1 in " .. Format.oneIn(p.oneIn),
			Font = Ui.TITLE_FONT,
			TextColor3 = Ui.colors.yellow,
			Position = UDim2.fromOffset(8, 240),
			Size = UDim2.new(1, -16, 0, 36),
			ZIndex = z,
			Parent = card,
		})
		Ui.pop(card)
		best = math.max(best, p.oneIn)
	end
	Ui.label({ Text = "TAP TO CLOSE", Position = UDim2.new(0, 0, 1, -34), Size = UDim2.new(1, 0, 0, 30), ZIndex = holder.ZIndex + 1, Parent = holder })
	if best >= 50 then
		Effects.confetti(gui, if best >= Mutations.BIG_MOMENT then 120 else 60)
	end
	if best >= Mutations.BIG_MOMENT then
		Effects.shake(0.4, 0.6)
	end
	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		revealOpen = false
		holder:Destroy()
	end
	bg.Activated:Connect(close)
	task.delay(if best >= Mutations.BIG_MOMENT then 7 else 4, close)
end

function EggUi.create(gui: ScreenGui)
	local window, body = Ui.panel(gui, "🥚 EGG", Ui.colors.pink, 620, 520)
	Ui.registerPanel(window)
	local title = (window:FindFirstChild("Header") :: Frame):FindFirstChild("Title") :: TextLabel
	local list = Ui.scroll(Ui.frame({ Size = UDim2.new(1, 0, 1, -96), BackgroundTransparency = 1, ZIndex = 21, Parent = body }), 22, 6)
	Ui.label({
		Text = "Chances shown include your luck.",
		Position = UDim2.new(0, 0, 1, -96),
		Size = UDim2.new(1, 0, 0, 22),
		ZIndex = 22,
		Parent = body,
		Stroke = 2,
	})
	local buttons = Ui.frame({ Position = UDim2.new(0, 0, 1, -70), Size = UDim2.new(1, 0, 0, 68), BackgroundTransparency = 1, ZIndex = 22, Parent = body })
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 14)
	layout.Parent = buttons
	local one = Ui.button({ Text = "OPEN x1", Color = Ui.colors.green, Size = UDim2.fromOffset(230, 62), ZIndex = 23, Parent = buttons })
	local many = Ui.button({ Text = "OPEN x3", Color = Ui.colors.purple, Size = UDim2.fromOffset(230, 62), ZIndex = 23, Parent = buttons, Visible = false })
	local eggId: string? = nil
	local busy = false

	local function fill()
		local data = State.data
		local egg = eggId and Config._eggById[eggId]
		if not data or not egg then
			return
		end
		title.Text = "🥚 " .. string.upper(egg.name) .. "  " .. Format.amount(egg.price, Config.Currency.icon)
		for _, c in list:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		for i, o in Rules.eggOdds(Config, egg, data.Mods and data.Mods.luck or 0) do
			local row = Ui.card(list, UDim2.new(1, -8, 0, 56), i, rarityColor(o.pet.rarity))
			Ui.icon(o.pet.icon or "🐾", { Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(44, 44), ZIndex = 24, Parent = row })
			Ui.label({
				Text = o.pet.name .. "  ·  " .. o.pet.rarity .. "  ·  +" .. math.floor(o.pet.bonus * 100 + 0.5) .. "%",
				Position = UDim2.fromOffset(60, 10),
				Size = UDim2.new(1, -190, 0, 36),
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 24,
				Parent = row,
			})
			Ui.label({
				Text = Format.percent(o.chance),
				Font = Ui.TITLE_FONT,
				TextColor3 = Ui.colors.yellow,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -12, 0, 8),
				Size = UDim2.fromOffset(120, 40),
				ZIndex = 24,
				Parent = row,
			})
		end
		local count = if data.Mods then data.Mods.hatchCount else 1
		many.Visible = count > 1
		Ui.setText(many, "OPEN x" .. count)
		Ui.setText(one, "OPEN x1  " .. Format.amount(egg.price, Config.Currency.icon))
	end

	local function hatch(count: number)
		if busy or not eggId then
			return
		end
		busy = true
		local result = Net.buy("egg", eggId, count)
		busy = false
		if result and result.ok and result.pets then
			if window.Visible then
				Ui.togglePanel(window)
			end
			reveal(gui, result.pets)
		elseif result and result.msg then
			Hud.notify(result.msg, "bad")
		end
	end
	one.Activated:Connect(function()
		hatch(1)
	end)
	many.Activated:Connect(function()
		hatch(State.data and State.data.Mods and State.data.Mods.hatchCount or 1)
	end)

	Panels.register("Egg", function(id: string?)
		if not id or not Config._eggById[id] then
			return
		end
		eggId = id
		if not window.Visible then
			Ui.togglePanel(window)
		end
		fill()
	end)
	State.changed:Connect(function()
		if window.Visible then
			fill()
		end
	end)
	-- ovo grátis (presente) também revela
	EggUi.reveal = function(pets: { any })
		reveal(gui, pets)
	end
end

EggUi.reveal = nil :: ((pets: { any }) -> ())?

return EggUi
