--[[
	QuestUi: missão atual na linha da missão (Layout.TOP.quest: texto, barra e prêmio) e barra de
	nível no bloco de baixo (Layout.BOTTOM.level). Some com painel aberto, cartão, tutorial ou "voo"
	(Layout.questBlocked). Missão completa e LEVEL UP viram aviso na fila + confete.
	Servidor: Server/Quests (remote Quests).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Format = require(ReplicatedStorage.Shared.Base.Format)
local Lang = require(ReplicatedStorage.Shared.Base.Lang)
local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local Net = require(script.Parent.Net)
local Layout = require(script.Parent.Layout)
local Effects = require(script.Parent.Effects)

local Config = GameApi.config()

Lang.add({
	["MISSION COMPLETE!"] = "MISSÃO COMPLETA!",
}, {
	{ "^LEVEL (%d+)$", "NÍVEL {1}" },
	{ "^LEVEL UP! (%d+)$", "SUBIU DE NÍVEL! {1}" },
	{ "^Collect (.+) times!$", "Colete {1} vezes!" },
	{ "^Sell (.+) times!$", "Venda {1} vezes!" },
	{ "^Earn (.+) coins!$", "Ganhe {1} moedas!" },
	{ "^Hatch (.+) eggs!$", "Choque {1} ovos!" },
	{ "^Buy the (.+) in the SHOP!$", "Compre {t1} na LOJA!" },
	{ "^Unlock the (.+)!$", "Libere {t1}!" },
	{ "^Reach level (.+)!$", "Chegue no nível {1}!" },
	{ "^MISSION (%d+)$", "MISSÃO {1}" },
})

local QuestUi = {}

local function fmt(kind: string, v: number): string
	if kind == "currency" then
		return Format.amount(v, Config.Currency.icon)
	elseif kind == "resource" then
		return Format.amount(v, Config.Resource.icon)
	end
	return Format.short(v)
end

function QuestUi.create(gui: ScreenGui)
	local canvas = Ui.root(gui)
	local W = Config.Quests.BAR_WIDTH or 470
	-- linha da missão
	local line = Ui.frame({
		Name = "Quest",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, Layout.TOP.quest),
		Size = UDim2.fromOffset(W, Layout.H.quest),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Visible = false,
		Parent = canvas,
	})
	Ui.corner(line, 16)
	Ui.stroke(line, 3)
	Ui.gradient(line, Ui.colors.panelLight, Ui.colors.dark)
	Layout.trackTop(line)
	local number = Ui.label({ Font = Ui.TITLE_FONT, Position = UDim2.fromOffset(10, 4), Size = UDim2.fromOffset(110, 20), TextColor3 = Ui.colors.yellow, TextXAlignment = Enum.TextXAlignment.Left, Parent = line, Stroke = 2 })
	local text = Ui.label({ Font = Ui.TITLE_FONT, Position = UDim2.fromOffset(10, 22), Size = UDim2.new(1, -150, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, Parent = line, Stroke = 2.5 })
	local reward = Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 6), Size = UDim2.fromOffset(130, 30), TextColor3 = Ui.colors.yellow, Font = Ui.TITLE_FONT, Parent = line })
	local barBack = Ui.frame({ Position = UDim2.new(0, 10, 1, -20), Size = UDim2.new(1, -20, 0, 14), BackgroundColor3 = Ui.colors.dark, Parent = line })
	Ui.corner(barBack, 7)
	local barFill = Ui.frame({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.colors.green, ZIndex = 2, Parent = barBack })
	Ui.corner(barFill, 7)
	local barText = Ui.label({ Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = barBack, Stroke = 2 })

	-- barra de nível no bloco de baixo
	local level = Ui.frame({
		Name = "LevelBar",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -Layout.BOTTOM.level),
		Size = UDim2.fromOffset(360, 36),
		BackgroundColor3 = Ui.colors.dark,
		Parent = Hud.bottom(),
	})
	Ui.corner(level, 12)
	Ui.stroke(level, 3)
	local levelFill = Ui.frame({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.colors.purple, ZIndex = 2, Parent = level })
	Ui.corner(levelFill, 12)
	local levelText = Ui.label({ Font = Ui.TITLE_FONT, Size = UDim2.new(1, -10, 1, -6), Position = UDim2.fromOffset(5, 3), ZIndex = 3, Parent = level })

	local hasQuest = false
	Net.on("Quests", function(kind: string, p: any)
		if kind == "state" then
			hasQuest = p.text ~= ""
			number.Text = if p.number > 0 then "MISSION " .. p.number else ""
			text.Text = p.text
			reward.Text = "+" .. Format.amount(p.reward, Config.Currency.icon)
			local frac = math.clamp(p.p / math.max(p.goal, 1), 0, 1)
			TweenService:Create(barFill, TweenInfo.new(0.25), { Size = UDim2.fromScale(frac, 1) }):Play()
			barText.Text = fmt(p.fmt, p.p) .. " / " .. fmt(p.fmt, p.goal)
			levelText.Text = "LEVEL " .. p.level .. "   " .. Format.short(p.xp) .. " / " .. Format.short(p.need)
			TweenService:Create(levelFill, TweenInfo.new(0.25), { Size = UDim2.fromScale(math.clamp(p.xp / math.max(p.need, 1), 0, 1), 1) }):Play()
		elseif kind == "done" then
			Hud.notify("✅ MISSION COMPLETE! +" .. Format.amount(p.cash or 0, Config.Currency.icon), "good")
			Effects.confetti(gui, 25)
		elseif kind == "level" then
			Hud.notify("⭐ LEVEL UP! " .. p.level, "good")
			Effects.confetti(gui, 40)
		end
	end)
	Net.fire("Quests", "ready")
	RunService.Heartbeat:Connect(function()
		local show = hasQuest and not Layout.questBlocked()
		if line.Visible ~= show then
			line.Visible = show
		end
		local showLevel = not Layout.focused()
		if level.Visible ~= showLevel then
			level.Visible = showLevel
		end
	end)
end

return QuestUi
