--[[
	FreeGiftsUi: botão de presente (primeiro da grade, pulsa com bolinha quando tem algo pra pegar)
	e o painel com duas abas:
	- DAILY: 7 cartões do login diário (✓ pegos, o de hoje com PEGAR, sequência e relógio do próximo)
	- PLAYTIME: presentes por tempo de jogo hoje (2, 5, 10... min), PEGAR quando o tempo chega.
	Estado e resgate no servidor (Server/FreeGifts).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Format = require(ReplicatedStorage.Shared.Base.Format)
local Lang = require(ReplicatedStorage.Shared.Base.Lang)
local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local Net = require(script.Parent.Net)
local Panels = require(script.Parent.Panels)
local Effects = require(script.Parent.Effects)

local Config = GameApi.config()
local G = Config.FreeGifts

Lang.add({
	["FREE GIFTS"] = "PRESENTES GRÁTIS",
	["DAILY"] = "DIÁRIO",
	["PLAYTIME"] = "TEMPO DE JOGO",
	["CLAIM"] = "PEGAR",
	["CLAIMED"] = "PEGO",
	["GIFTS"] = "PRESENTES",
	["Come back tomorrow for the next gift!"] = "Volte amanhã pro próximo presente!",
	["Already claimed today!"] = "Já pegou hoje!",
	["Keep playing to unlock this gift!"] = "Continue jogando pra liberar esse presente!",
}, {
	{ "^DAY (%d+)$", "DIA {1}" },
	{ "^Streak: (%d+) days?$", "Sequência: {1} dia(s)" },
	{ "^Next in (.+)$", "Próximo em {1}" },
	{ "^(%d+) MIN$", "{1} MIN" },
	{ "^Free (.+)$", "{t1} grátis" },
})

local FreeGiftsUi = {}

local function itemsText(items: { any }): string
	local parts = {}
	for _, item in items do
		if item.kind == "currency" then
			table.insert(parts, Config.Currency.icon .. " " .. (item.amount and Format.short(item.amount) or (item.seconds // 60 .. " min")))
		elseif item.kind == "boost" then
			local b = Config.Boosts[item.boost]
			table.insert(parts, (if b then b.icon .. " " .. b.name else "") .. " " .. (item.seconds // 60) .. "m")
		elseif item.kind == "egg" then
			table.insert(parts, "🥚")
		elseif item.kind == "pet" then
			table.insert(parts, "🐾")
		end
	end
	return table.concat(parts, "\n")
end

function FreeGiftsUi.create(gui: ScreenGui)
	local button = Hud.bigButton("GIFTS", "🎁", -20, Ui.colors.pink, Config.Icons.Gift)
	Ui.shine(button)
	local badge = Ui.badge(button)
	local pulse, pulseScale = Hud.pulse(button, 1.08)
	local window, body = Ui.panel(gui, "🎁 FREE GIFTS", Ui.colors.pink, 720, 540)
	Ui.registerPanel(window)
	local state: any = nil
	local current = "Daily"
	local content = Ui.frame({ Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 1, -58), BackgroundTransparency = 1, ZIndex = 21, Parent = body })
	local info = Ui.label({ Position = UDim2.new(0, 0, 1, -34), Size = UDim2.new(1, 0, 0, 30), ZIndex = 23, Parent = content, Stroke = 2 })
	local grid = Ui.frame({ Size = UDim2.new(1, 0, 1, -40), BackgroundTransparency = 1, ZIndex = 21, Parent = content })
	local gl = Instance.new("UIGridLayout")
	gl.CellSize = UDim2.fromOffset(150, 160)
	gl.CellPadding = UDim2.fromOffset(12, 12)
	gl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	gl.SortOrder = Enum.SortOrder.LayoutOrder
	gl.Parent = grid
	local refresh: () -> ()

	local function claim(kind: string, index: number?)
		local result = Net.invoke("FreeGiftsClaim", kind, index)
		if result and result.ok then
			local texts = {}
			for _, g in result.items or {} do
				table.insert(texts, g.text)
			end
			Hud.notify("🎁 " .. table.concat(texts, "  "), "good")
			Effects.confetti(gui, 50)
		elseif result and result.msg then
			Hud.notify(result.msg, "bad")
		end
	end

	local function card(order: number, color: Color3, title: string, items: { any }, status: string, ready: boolean, onClaim: () -> ())
		local c = Ui.card(grid, UDim2.fromOffset(150, 160), order, color, 22)
		Ui.label({ Text = title, Font = Ui.TITLE_FONT, Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 28), ZIndex = 24, Parent = c })
		Ui.label({ Text = itemsText(items), Position = UDim2.fromOffset(6, 36), Size = UDim2.new(1, -12, 0, 66), ZIndex = 24, Parent = c, Stroke = 2 })
		local b = Ui.button({
			Text = status,
			Color = if ready then Ui.colors.green else Ui.colors.gray,
			Position = UDim2.new(0, 10, 1, -52),
			Size = UDim2.new(1, -20, 0, 44),
			ZIndex = 25,
			Parent = c,
		})
		if ready then
			b.Activated:Connect(onClaim)
		end
	end

	local function canClaimAny(now: number): boolean
		if not state then
			return false
		end
		if state.daily.ready then
			return true
		end
		local secs = state.play.secs + (now - state.play.at)
		for i, gift in G.Playtime do
			local claimed = bit32.band(state.play.claimed, bit32.lshift(1, i - 1)) ~= 0
			if not claimed and secs >= gift.minutes * 60 then
				return true
			end
		end
		return false
	end

	-- só remonta os cartões quando algum estado muda (o relógio só troca o texto de baixo):
	-- remontar a cada segundo engolia o clique de quem estava apertando
	local lastSignature = ""
	refresh = function()
		if not state or not window.Visible then
			return
		end
		local now = workspace:GetServerTimeNow()
		local specs = {}
		if current == "Daily" then
			local d = state.daily
			for i, day in G.Daily do
				local done = i <= d.done
				local ready = d.ready and i == d.nextDay
				local status = if done then "CLAIMED" elseif ready then "CLAIM" else "DAY " .. i
				table.insert(specs, { day.color, "DAY " .. i, day.items, status, ready, "daily", nil })
			end
			info.Text = "Streak: " .. d.streak .. " days"
				.. (if not d.ready and d.readyAt > 0 then "   ·   Next in " .. Format.clock(d.readyAt - now) else "")
		else
			local secs = state.play.secs + (now - state.play.at)
			local waiting = {}
			for i, gift in G.Playtime do
				local claimed = bit32.band(state.play.claimed, bit32.lshift(1, i - 1)) ~= 0
				local left = gift.minutes * 60 - secs
				local ready = not claimed and left <= 0
				local status = if claimed then "CLAIMED" elseif ready then "CLAIM" else gift.minutes .. " MIN"
				table.insert(specs, { gift.color, gift.minutes .. " MIN", gift.items, status, ready, "play", i })
				if not claimed and not ready then
					table.insert(waiting, left)
				end
			end
			info.Text = if #waiting > 0 then "Next in " .. Format.clock(math.min(table.unpack(waiting))) else ""
		end
		local sig = current
		for _, spec in specs do
			sig ..= "|" .. spec[4]
		end
		if sig == lastSignature and #grid:GetChildren() > 1 then
			return
		end
		lastSignature = sig
		for _, c in grid:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		for i, spec in specs do
			card(i, spec[1], spec[2], spec[3], spec[4], spec[5], function()
				claim(spec[6], spec[7])
			end)
		end
	end

	local _, select = Ui.tabs(body, {
		{ name = "Daily", text = "DAILY", color = Ui.colors.pink },
		{ name = "Playtime", text = "PLAYTIME", color = Ui.colors.cyan, width = 180 },
	}, function(name)
		current = name
		refresh()
	end)

	Net.on("FreeGiftsState", function(s)
		state = s
		lastSignature = ""
		refresh()
	end)
	Net.fire("FreeGiftsAsk")
	local function open(tab: string?)
		if not window.Visible then
			Ui.togglePanel(window)
		end
		select(if tab == "Playtime" then "Playtime" else current)
	end
	Panels.register("Gifts", open)
	button.Activated:Connect(function()
		if window.Visible then
			Ui.togglePanel(window)
		else
			open(nil)
		end
	end)
	-- relógio: contagem do tempo de jogo e bolinha do botão
	local wasReady = false
	task.spawn(function()
		while true do
			task.wait(1)
			local ready = canClaimAny(workspace:GetServerTimeNow())
			badge.Visible = ready
			if ready ~= wasReady then
				wasReady = ready
				if ready then
					pulse:Play()
				else
					pulse:Cancel()
					pulseScale.Scale = 1
				end
			end
			if window.Visible then
				refresh()
			end
		end
	end)
end

return FreeGiftsUi
