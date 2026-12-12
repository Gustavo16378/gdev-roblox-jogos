--[[
	WorldsPanel: janela de Mundos (liberar com moeda, viajar entre os liberados) e janela de
	Rebirth (custo, multiplicador de agora -> depois, o que zera e o que fica, pular com Robux).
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
	["TRAVEL"] = "VIAJAR",
	["UNLOCK"] = "LIBERAR",
	["YOU ARE HERE"] = "VOCÊ ESTÁ AQUI",
	["YOU KEEP"] = "VOCÊ MANTÉM",
	["YOU LOSE"] = "VOCÊ PERDE",
	["SKIP REBIRTH"] = "PULAR RENASCER",
	["pets, level, worlds"] = "pets, nível, mundos",
	["pets, level"] = "pets, nível",
	["This world is locked"] = "Esse mundo está trancado",
	["Unlock the previous world first"] = "Libere o mundo anterior antes",
}, {
	{ "^Worth x(.+)$", "Vale x{1}" },
	{ "^Cost: (.+)$", "Custo: {1}" },
	{ "^(.+) now  →  (.+) after$", "{1} agora  →  {2} depois" },
})

local WorldsPanel = {}

local function report(result: any)
	if result and result.msg then
		Hud.notify(result.msg, if result.ok then "good" else "bad")
	end
end

function WorldsPanel.createWorlds(gui: ScreenGui, openButton: TextButton)
	local window, body = Ui.panel(gui, "🌍 WORLDS", Ui.colors.cyan, 660, 540)
	Ui.registerPanel(window)
	local list = Ui.scroll(body, 22)
	local focus: number? = nil

	local function refresh()
		local data = State.data
		if not data or not window.Visible then
			return
		end
		for _, c in list:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		for i, w in Config.Worlds do
			local unlocked = Rules.worldUnlocked(data, i)
			local here = data.World == i
			local card = Ui.card(list, UDim2.new(1, -8, 0, 100), i, w.color or Ui.colors.panelLight)
			if focus == i then
				Ui.stroke(card, 5, Ui.colors.yellow)
			end
			Ui.label({ Text = w.icon or "🌍", Position = UDim2.fromOffset(10, 14), Size = UDim2.fromOffset(70, 70), ZIndex = 24, Parent = card, Stroke = 0 })
			Ui.label({
				Text = w.name,
				Font = Ui.TITLE_FONT,
				Position = UDim2.fromOffset(90, 10),
				Size = UDim2.new(1, -290, 0, 40),
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 24,
				Parent = card,
			})
			local sub = "Worth x" .. Format.mult(w.valueMult):sub(2)
			if not unlocked and (w.rebirths or 0) > 0 then
				sub ..= "  ·  Needs " .. w.rebirths .. " rebirths"
			end
			Ui.label({
				Text = sub,
				Position = UDim2.fromOffset(90, 54),
				Size = UDim2.new(1, -290, 0, 30),
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 24,
				Parent = card,
				Stroke = 2,
			})
			local text, color, action
			if here then
				text, color = "YOU ARE HERE", Ui.colors.gray
			elseif unlocked then
				text, color = "TRAVEL", Ui.colors.cyan
				action = function()
					report(Net.invoke("Travel", i))
					if window.Visible then
						Ui.togglePanel(window)
					end
				end
			else
				local can = Rules.canUnlockWorld(Config, data, i)
				text = "UNLOCK " .. Format.amount(w.price or 0, Config.Currency.icon)
				color = if can then Ui.colors.green else Ui.colors.gray
				action = function()
					local result = Net.buy("world", i)
					report(result)
					if result and result.ok and window.Visible then
						Ui.togglePanel(window)
					end
				end
			end
			local b = Ui.button({
				Text = text,
				Color = color,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, -2),
				Size = UDim2.fromOffset(190, 62),
				ZIndex = 25,
				Parent = card,
			})
			if action then
				b.Activated:Connect(action)
			end
		end
	end

	local scheduled = false
	State.changed:Connect(function()
		if not scheduled then
			scheduled = true
			task.delay(0.25, function()
				scheduled = false
				refresh()
			end)
		end
	end)
	window:GetPropertyChangedSignal("Visible"):Connect(refresh)
	Panels.register("Worlds", function(tab: string?)
		focus = tonumber(tab)
		if not window.Visible then
			Ui.togglePanel(window)
		end
		refresh()
	end)
	openButton.Activated:Connect(function()
		focus = nil
		Ui.togglePanel(window)
	end)
end

function WorldsPanel.createRebirth(gui: ScreenGui, openButton: TextButton)
	local window, body = Ui.panel(gui, "♻️ REBIRTH", Ui.colors.orange, 560, 460)
	Ui.registerPanel(window)
	local multLabel = Ui.label({ Font = Ui.TITLE_FONT, Size = UDim2.new(1, 0, 0, 50), ZIndex = 23, Parent = body })
	local costLabel = Ui.label({ Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 36), TextColor3 = Ui.colors.yellow, ZIndex = 23, Parent = body })
	local barBack = Ui.frame({ Position = UDim2.new(0.1, 0, 0, 102), Size = UDim2.new(0.8, 0, 0, 26), BackgroundColor3 = Ui.colors.dark, ZIndex = 23, Parent = body })
	Ui.corner(barBack, 10)
	Ui.stroke(barBack, 2.5)
	local barFill = Ui.frame({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.colors.orange, ZIndex = 24, Parent = barBack })
	Ui.corner(barFill, 10)
	local keep = Ui.label({ Position = UDim2.fromOffset(0, 140), Size = UDim2.new(1, 0, 0, 90), ZIndex = 23, Parent = body, Stroke = 2 })
	local go = Ui.button({
		Text = "REBIRTH!",
		Color = Ui.colors.orange,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, -110, 1, -4),
		Size = UDim2.fromOffset(200, 70),
		ZIndex = 25,
		Parent = body,
	})
	local skip = Ui.button({
		Text = "SKIP REBIRTH",
		Color = Ui.colors.purple,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 110, 1, -4),
		Size = UDim2.fromOffset(200, 70),
		ZIndex = 25,
		Parent = body,
		Visible = false,
	})

	local function refresh()
		local data = State.data
		if not data then
			return
		end
		local r = data.Rebirths or 0
		local cost = Rules.rebirthCost(Config, r)
		multLabel.Text = Format.mult(Rules.rebirthCurrencyMult(Config, r)) .. " now  →  " .. Format.mult(Rules.rebirthCurrencyMult(Config, r + 1)) .. " after"
		costLabel.Text = "Cost: " .. Format.amount(cost, Config.Currency.icon)
		barFill.Size = UDim2.fromScale(math.clamp(data.Currency / cost, 0, 1), 1)
		local keeps = if Config.Rebirth.keepWorlds then "pets, level, worlds" else "pets, level"
		keep.Text = "YOU KEEP: " .. keeps .. "\nYOU LOSE: " .. Config.Currency.name .. ", " .. Config.Resource.name .. ", " .. "upgrades"
		Ui.setColor(go, if data.Currency >= cost then Ui.colors.orange else Ui.colors.gray)
		local p = Config.Products.SkipRebirth
		skip.Visible = p ~= nil and p.id ~= 0
		if skip.Visible then
			Ui.setText(skip, "SKIP " .. Prices.text(Prices.product("SkipRebirth")))
		end
	end
	go.Activated:Connect(function()
		local result = Net.invoke("Rebirth")
		report(result)
		if result and result.ok and window.Visible then
			Ui.togglePanel(window)
		end
	end)
	skip.Activated:Connect(function()
		report(Net.buy("product", "SkipRebirth"))
	end)
	State.changed:Connect(refresh)
	Prices.changed:Connect(refresh)
	-- bolinha no botão quando dá pra renascer
	local badge = Ui.badge(openButton)
	State.changed:Connect(function(data)
		badge.Visible = data.Currency >= Rules.rebirthCost(Config, data.Rebirths or 0)
	end)
	Panels.register("Rebirth", function()
		if not window.Visible then
			Ui.togglePanel(window)
		end
	end)
	openButton.Activated:Connect(function()
		Ui.togglePanel(window)
	end)
end

return WorldsPanel
