--[[
	Hud: moeda, mochila (barra), coluna de status (multiplicadores, rebirths) e boosts ativos,
	evento ativo, grade de botões quadrados grandes na direita (Presente, Loja, Pets, Mundos...),
	bloco de baixo (botão de ação do jogo, AUTO) e avisos em fila.

	Tamanho: tudo fica dentro do canvas da gui (Ui.canvas), que amplia a interface inteira
	com a tela (1x em 720p, 1.5x em 1080p, 2x em 1440p). Posições e tamanhos aqui são em
	"unidades" do canvas. Em cima disso cada bloco tem um UIScale de encaixe que só encolhe
	quando não cabe (celular deitado, tela estreita):
	- coluna da esquerda (cartão de status + cofrinho), presa embaixo
	- grade da direita (2 colunas; em tela baixa vira 3 ou 4 colunas e sobe pra caber)
	- bloco de baixo no meio (botão de ação, AUTO, barra de nível, tutorial): Hud.bottom()
	Hud.layout guarda as medidas (em unidades) pra quem precisa desviar (ofertas, tutorial).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Format = require(ReplicatedStorage.Shared.Base.Format)
local Lang = require(ReplicatedStorage.Shared.Base.Lang)
local Ui = require(script.Parent.Ui)
local State = require(script.Parent.State)
local Layout = require(script.Parent.Layout) -- <layout> lugar de cada coisa na tela

local Config = GameApi.config()

Lang.add({
	["FULL!"] = "CHEIA!",
	["BACKPACK FULL! GO SELL"] = "MOCHILA CHEIA! VAI VENDER",
	["AUTO ON"] = "AUTO LIGADO",
	["AUTO OFF"] = "AUTO DESLIGADO",
}, {
	{ "^REBIRTH (%d+)$", "RENASCER {1}" },
	{ "^REBIRTH (%d+)! (.+)$", "RENASCEU {1}! {2}" },
	{ "^Not enough (.+)$", "Não tem {t1} suficiente" },
	{ "^Nothing to sell! Collect first$", "Nada pra vender! Colete primeiro" },
})

local Hud = {}
Hud.currencyTarget = nil :: GuiObject? -- contador da moeda (as pílulas voam pra cá)
Hud.resourceTarget = nil :: GuiObject? -- barra da mochila

-- medidas em unidades do canvas
local CELL = 100 -- botão quadrado da grade (2x = 200 px em 1440p)
local GAP_X, GAP_Y = 12, 16 -- GAP_Y maior: o botão tem 6 de "sombra" embaixo
local DOCK_MARGIN = 14 -- da grade até a borda direita
local DOCK_RESERVE = 60 -- livre em cima e embaixo da grade (lista de jogadores do Roblox)
local DOCK_RESERVE_TOUCH = 100 -- embaixo, no celular: botão de pulo
local PILL_HALF = 12 + 150 + 8 -- metade da moeda do topo (+ deslocamento e folga)
local PILL_BOTTOM = 8 + 62 + 8 -- base da moeda do topo
local LEFT_MARGIN = 12
local LEFT_W = 240
local ROW_H = 44
local STAT_ROWS = 3
local CARD_H = STAT_ROWS * ROW_H + (STAT_ROWS - 1) * 6 + 20
local BOTTOM_W = Layout.BOTTOM.width -- bloco de baixo: AUTO e VENDER vão até ±286
local BOTTOM_H = 320
local KICK_LIFT = Layout.BOTTOM.action -- onde o botão de ação fica no bloco de baixo (distância da base)
local KICK_H = Layout.BOTTOM.actionH

export type Layout = {
	units: Vector2, -- tamanho da tela em unidades
	leftInset: number, -- largura da coluna da esquerda contando a margem
	leftX: number, -- borda esquerda da coluna de status (depois da torre de altura)
	leftTop: number, -- topo da coluna da esquerda (a partir de cima)
	rightInset: number, -- largura da grade da direita contando a margem
	dockTop: number, -- topo da grade (a partir de cima)
	dockBottom: number, -- base da grade (a partir de cima)
	bottomFit: number, -- encolhimento do bloco de baixo (1 = normal)
	bottomHeight: number, -- altura ocupada pelo botão de ação a partir da base da tela
	bottomHalf: number, -- metade da largura do bloco de baixo
	centerFree: number, -- largura livre no meio, entre a coluna e a grade
}

Hud.layout = {
	units = Vector2.new(1280, 680),
	leftInset = LEFT_MARGIN + LEFT_W,
	leftX = LEFT_MARGIN,
	leftTop = 680 - 16 - CARD_H,
	rightInset = DOCK_MARGIN + 2 * CELL + GAP_X,
	dockTop = 120,
	dockBottom = 560,
	bottomFit = 1,
	bottomHeight = KICK_LIFT + KICK_H + 4,
	bottomHalf = 290,
	centerFree = 760,
} :: Layout
local layoutEvent = Instance.new("BindableEvent")
Hud.layoutChanged = layoutEvent.Event -- (layout: Layout)

local gui: ScreenGui
local canvas: Frame
local toastHolder: Frame
local leftColumn: Frame
local leftScale: UIScale
local leftExtra = 0 -- altura somada por Hud.leftSlot (boosts etc.)
local leftGutter = 0 -- torre de altura: largura livre à esquerda da coluna (Hud.leftGutter)
local dock: Frame
local dockGrid: UIGridLayout
local dockScale: UIScale
local dockCells: { Frame } = {}
local bottom: Frame
local bottomScale: UIScale

function Hud.gui(): ScreenGui
	return gui
end

-- bloco de baixo no meio (botão de ação, AUTO, barra de nível, tutorial).
-- UDim2.new(0.5, x, 1, y) aqui dentro cai onde cairia na tela.
function Hud.bottom(): Frame
	return bottom
end

-- reposiciona e encaixa os blocos (muda a tela, a escala ou um botão aparece/some)
local function relayout()
	if not canvas then
		return
	end
	local units = Ui.unitSize(gui)
	local W, H = units.X, units.Y

	-- coluna da esquerda: deixa ~260 px livres em cima pro chat do Roblox
	local leftHeight = CARD_H + leftExtra
	local chat = 260 / Ui.scale
	local leftFit = math.clamp(math.min((H - chat - 16) / leftHeight, W * 0.3 / LEFT_W), 0.55, 1)
	leftScale.Scale = leftFit
	leftColumn.Size = UDim2.fromOffset(LEFT_W, leftHeight)
	leftColumn.Position = UDim2.new(0, LEFT_MARGIN + leftGutter, 1, -16) -- torre de recorde
	local leftInset = LEFT_MARGIN + leftGutter + LEFT_W * leftFit

	-- bloco de baixo: encolhe se não couber entre a coluna da esquerda e a borda da direita
	local side = leftInset + 12
	local bottomFit = math.clamp(math.min((W - 2 * side) / BOTTOM_W, H * 0.5 / (KICK_LIFT + KICK_H)), 0.6, 1)
	bottomScale.Scale = bottomFit
	-- espaço embaixo do botão de ação pra barra de itens do Roblox (~82 px de verdade em qualquer tela)
	local reserved = math.max(40, KICK_LIFT / Ui.scale)
	bottom.Position = UDim2.new(0.5, 0, 1, KICK_LIFT * bottomFit - reserved)
	local bottomHeight = reserved + KICK_H * bottomFit + 4
	local bottomHalf = (BOTTOM_W / 2 - 10) * bottomFit

	-- grade da direita: 2 colunas; se não couber na altura, testa 3 e 4 colunas
	local count = 0
	for _, cell in dockCells do
		if cell.Visible then
			count += 1
		end
	end
	count = math.max(count, 1)
	-- no celular o botão de pulo do Roblox fica no canto de baixo da direita
	local reserveBottom = if UserInputService.TouchEnabled and not UserInputService.MouseEnabled
		then DOCK_RESERVE_TOUCH
		else DOCK_RESERVE
	-- <layout> a grade fica longe do bloco de baixo inteiro,
	-- da coluna do meio do topo (Layout.CENTER_HALF) e do placar de jogadores do Roblox
	local kickRight = W / 2 + (BOTTOM_W / 2) * bottomFit + 8
	local stackTop = reserved + (Layout.BOTTOM.balloon + Layout.BOTTOM.balloonH - KICK_LIFT) * bottomFit
	-- +10: folga pro pulsar e a bolinha de aviso dos botões, que saem um pouco da célula
	local topReserve = math.max(DOCK_RESERVE, Layout.DOCK.playerListPx / Ui.scale + 10)
	local centerRoom = W / 2 - Layout.CENTER_HALF - 8 - DOCK_MARGIN
	-- encaixe na faixa [topo, limit]; se encostar na moeda do topo, desce pra baixo dele
	local function place(w: number, h: number, limit: number, maxFit: number): (number, number)
		local top = topReserve
		local fit = math.min(maxFit, (limit - top) / h)
		if W - DOCK_MARGIN - w * fit < W / 2 + PILL_HALF then
			top = math.max(top, PILL_BOTTOM)
			fit = math.min(maxFit, (limit - top) / h)
		end
		return fit, top + math.max(0, (limit - top) - h * fit) / 2
	end
	local bestCols, bestFit, bestTop, bestW, bestH = 2, -1, topReserve, 0, 0
	for cols = 2, 4 do
		local rows = math.ceil(count / cols)
		local w = cols * CELL + (cols - 1) * GAP_X
		local h = rows * CELL + (rows - 1) * GAP_Y + 6
		local maxFit = math.min(1, W * 0.32 / w, centerRoom / w)
		-- A: altura toda, estreita o bastante pra não encostar no bloco de baixo
		local fit, top = place(w, h, H - reserveBottom, math.min(maxFit, (W - DOCK_MARGIN - kickRight) / w))
		-- B: só a faixa acima da pilha de baixo (ação, barra de nível, balão)
		local fitB, topB = place(w, h, H - stackTop - 8, maxFit)
		if fitB > fit + 0.01 then
			fit, top = fitB, topB
		end
		fit = math.max(fit, 0.35)
		-- só troca de número de colunas se encaixar visivelmente maior
		if fit > bestFit + 0.01 then
			bestCols, bestFit, bestTop, bestW, bestH = cols, fit, top, w, h
		end
	end
	-- nunca passa da base da tela
	if bestTop + bestH * bestFit > H - 4 then
		bestFit = math.max(0.2, (H - 4 - bestTop) / bestH)
	end
	dockGrid.FillDirectionMaxCells = bestCols
	dock.Size = UDim2.fromOffset(bestW, bestH)
	dock.Position = UDim2.new(1, -DOCK_MARGIN, 0, bestTop)
	dockScale.Scale = bestFit
	local rightInset = DOCK_MARGIN + bestW * bestFit

	Hud.layout = {
		units = units,
		leftInset = leftInset,
		leftX = LEFT_MARGIN + leftGutter,
		leftTop = H - 16 - leftHeight * leftFit,
		rightInset = rightInset,
		dockTop = bestTop,
		dockBottom = bestTop + bestH * bestFit,
		bottomFit = bottomFit,
		bottomHeight = bottomHeight,
		bottomHalf = bottomHalf,
		centerFree = math.max(0, 2 * math.min(W / 2 - leftInset, W / 2 - rightInset) - 16),
	}
	layoutEvent:Fire(Hud.layout)
end
Hud.relayout = relayout

--[[
	<layout> Avisos: fila única. Ficam embaixo da pilha do topo (faixas, missão, voo, cartão) e
	acima da pilha de baixo; cabem no máximo Layout.TOAST_MAX, e se não tem lugar esperam na fila
	(até Layout.TOAST_WAIT s). Com painel aberto: 1 aviso no lugar da mochila, nunca em cima do painel.
	Mesmo texto repetido só renova o que já está na tela.
]]
type Toast = { text: string, frame: Frame, ends: number, fading: boolean }
local toastQueue: { { text: string, kind: string?, at: number } } = {}
local toasts: { Toast } = {}
local toastOrder = 0

function Hud.notify(text: string, kind: string?)
	for _, t in toasts do
		if t.text == text and not t.fading then
			t.ends = os.clock() + Layout.TOAST_TIME
			Ui.pop(t.frame)
			return
		end
	end
	for _, q in toastQueue do
		if q.text == text then
			return
		end
	end
	table.insert(toastQueue, { text = text, kind = kind, at = os.clock() })
end

local function makeToast(text: string, kind: string?): Frame
	local color = Ui.colors.panel
	if kind == "good" then
		color = Ui.colors.green
	elseif kind == "bad" then
		color = Ui.colors.red
	elseif kind == "tip" then
		color = Ui.colors.blue
	end
	toastOrder += 1
	local toast = Ui.frame({
		Name = "Toast",
		Size = UDim2.new(1, 0, 0, Layout.H.toast),
		BackgroundColor3 = Color3.new(1, 1, 1),
		LayoutOrder = toastOrder,
		ZIndex = 50,
		Parent = toastHolder,
	})
	Ui.corner(toast, 14)
	Ui.stroke(toast, 3)
	Ui.gradient(toast, Ui.shade(color, 0.1), Ui.shade(color, -0.1))
	Ui.label({
		Size = UDim2.new(1, -20, 1, -10),
		Position = UDim2.fromOffset(10, 5),
		Text = text,
		ZIndex = 51,
		Parent = toast,
		Font = Ui.TITLE_FONT,
	})
	Ui.pop(toast)
	return toast
end

-- a cada quadro: lugar da fila, quem entra, quem sai
local function stepToasts(incomeLabel: GuiObject)
	if not toastHolder then
		return
	end
	local focused = Layout.focused()
	incomeLabel.Visible = not focused -- com painel aberto o aviso usa o lugar da mochila
	local top, capacity = Layout.toastArea()
	toastHolder.Position = UDim2.new(0.5, 0, 0, top)
	toastHolder.Size = UDim2.fromOffset(Layout.TOAST_W, math.max(1, capacity) * (Layout.H.toast + Layout.GAP))
	local now = os.clock()
	-- acabou o tempo: some (conta na fila até sumir)
	for _, t in toasts do
		if not t.fading and now >= t.ends then
			t.fading = true
			local fade = TweenService:Create(t.frame, TweenInfo.new(0.25), { BackgroundTransparency = 1 })
			fade:Play()
			fade.Completed:Connect(function()
				t.frame:Destroy()
				local i = table.find(toasts, t)
				if i then
					table.remove(toasts, i)
				end
			end)
		end
	end
	-- o que não cabe agora fica escondido (o tempo dele continua correndo)
	for i, t in toasts do
		t.frame.Visible = i <= capacity
	end
	-- fila: velho demais é descartado; entra quando tem vaga
	for i = #toastQueue, 1, -1 do
		if now - toastQueue[i].at > Layout.TOAST_WAIT then
			table.remove(toastQueue, i)
		end
	end
	while #toastQueue > 0 and #toasts < capacity do
		local item = table.remove(toastQueue, 1) :: any
		table.insert(toasts, {
			text = item.text,
			frame = makeToast(item.text, item.kind),
			ends = now + Layout.TOAST_TIME,
			fading = false,
		})
	end
end

local function pill(icon: string, color: Color3, size: UDim2, position: UDim2, anchor: Vector2?): (Frame, TextLabel)
	local frame = Ui.frame({
		AnchorPoint = anchor or Vector2.zero,
		Position = position,
		Size = size,
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = canvas,
	})
	Ui.corner(frame, 20)
	Ui.stroke(frame, 4)
	Ui.gradient(frame, Ui.colors.panelLight, Ui.colors.dark)
	local iconBubble = Ui.frame({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 6, 0.5, 0),
		Size = UDim2.fromOffset(52, 52),
		BackgroundColor3 = color,
		ZIndex = 3,
		Parent = frame,
	})
	Ui.corner(iconBubble, 26)
	Ui.stroke(iconBubble, 3.5)
	Ui.label({
		Text = icon,
		Size = UDim2.fromScale(0.8, 0.8),
		Position = UDim2.fromScale(0.1, 0.1),
		ZIndex = 4,
		Parent = iconBubble,
		Stroke = 0,
	})
	local text = Ui.label({
		Size = UDim2.new(1, -52, 0.8, 0),
		Position = UDim2.new(0, 40, 0.1, 0),
		Font = Ui.TITLE_FONT,
		ZIndex = 3,
		Parent = frame,
		Stroke = 3.5,
	})
	return frame, text
end

function Hud.create(): ScreenGui
	local player = Players.LocalPlayer
	gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	-- tudo do Hud (e os painéis, via Ui.root) vai aqui dentro e cresce com a tela
	canvas = Ui.canvas(gui)

	-- moeda no topo
	local cashPill, cashLabel = pill(
		Config.Currency.icon,
		Config.Currency.color,
		UDim2.fromOffset(300, Layout.H.cash),
		UDim2.new(0.5, 12, 0, Layout.TOP.cash),
		Vector2.new(0.5, 0)
	)
	cashPill.Name = "Cash"
	cashLabel.TextColor3 = Ui.colors.yellow
	Hud.currencyTarget = cashPill
	-- mochila: barra logo embaixo da moeda ("12 / 50", vermelha quando cheia)
	local incomeLabel = Ui.frame({
		Name = "Backpack",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, -12, 1, Layout.TOP.income - Layout.TOP.cash - Layout.H.cash),
		Size = UDim2.fromOffset(260, Layout.H.income),
		BackgroundColor3 = Ui.colors.dark,
		Parent = cashPill,
	})
	Ui.corner(incomeLabel, 10)
	Ui.stroke(incomeLabel, 2.5)
	local bagFill = Ui.frame({
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Config.Resource.color,
		ZIndex = 2,
		Parent = incomeLabel,
	})
	Ui.corner(bagFill, 10)
	local bagLabel = Ui.label({
		Size = UDim2.new(1, -12, 1, -4),
		Position = UDim2.fromOffset(6, 2),
		Font = Ui.TITLE_FONT,
		ZIndex = 3,
		Parent = incomeLabel,
		Stroke = 2.5,
	})
	Hud.resourceTarget = incomeLabel

	-- coluna da esquerda: cartão de status e os boosts em cima.
	-- Presa no canto de baixo: o chat do Roblox abre no canto de cima.
	local left = Ui.frame({
		Name = "LeftColumn",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, LEFT_MARGIN, 1, -16),
		Size = UDim2.fromOffset(LEFT_W, CARD_H),
		BackgroundTransparency = 1,
		Parent = canvas,
	})
	leftColumn = left
	leftScale = Instance.new("UIScale")
	leftScale.Parent = left
	local leftList = Instance.new("UIListLayout")
	leftList.VerticalAlignment = Enum.VerticalAlignment.Bottom
	leftList.Padding = UDim.new(0, 12)
	leftList.SortOrder = Enum.SortOrder.LayoutOrder
	leftList.Parent = left

	local card = Ui.frame({
		Size = UDim2.fromOffset(LEFT_W, CARD_H),
		BackgroundColor3 = Color3.new(1, 1, 1),
		LayoutOrder = 20,
		Parent = left,
	})
	Ui.corner(card, 18)
	Ui.stroke(card, 4)
	Ui.gradient(card, Ui.colors.panelLight, Ui.colors.dark)
	local cardPad = Instance.new("UIPadding")
	cardPad.PaddingTop = UDim.new(0, 10)
	cardPad.PaddingLeft = UDim.new(0, 10)
	cardPad.PaddingRight = UDim.new(0, 10)
	cardPad.Parent = card
	local cardList = Instance.new("UIListLayout")
	cardList.Padding = UDim.new(0, 6)
	cardList.SortOrder = Enum.SortOrder.LayoutOrder
	cardList.Parent = card

	local function statRow(icon: string, color: Color3, order: number): (Frame, TextLabel)
		local row = Ui.frame({
			Size = UDim2.new(1, 0, 0, ROW_H),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0.65,
			LayoutOrder = order,
			Parent = card,
		})
		Ui.corner(row, 12)
		local bubble = Ui.frame({
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 3, 0.5, 0),
			Size = UDim2.fromOffset(ROW_H - 6, ROW_H - 6),
			BackgroundColor3 = color,
			Parent = row,
		})
		Ui.corner(bubble, (ROW_H - 6) // 2)
		Ui.stroke(bubble, 2.5)
		Ui.label({
			Text = icon,
			Size = UDim2.fromScale(0.78, 0.78),
			Position = UDim2.fromScale(0.11, 0.11),
			Parent = bubble,
			Stroke = 0,
		})
		local text = Ui.label({
			Size = UDim2.new(1, -ROW_H - 10, 0.76, 0),
			Position = UDim2.new(0, ROW_H + 4, 0.12, 0),
			Font = Ui.TITLE_FONT,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = row,
			Stroke = 3,
		})
		return row, text
	end
	-- linhas do cartão: Config.Hud.stats = { { icon, color, text = function(data) -> string } } ou o padrão
	local rows = Config.Hud.stats or {
		{
			icon = Config.Resource.icon,
			color = Ui.colors.cyan,
			text = function(data)
				return Format.mult(data.ResourceMult or 1) .. " " .. string.upper(Config.Resource.name)
			end,
		},
		{
			icon = Config.Currency.icon,
			color = Ui.colors.yellow,
			text = function(data)
				return Format.mult(data.CurrencyMult or 1) .. " " .. string.upper(Config.Currency.name)
			end,
		},
		{
			icon = "♻️",
			color = Ui.colors.purple,
			text = function(data)
				return "REBIRTH " .. (data.Rebirths or 0)
			end,
		},
	}
	local statLabels = {}
	for i = 1, math.min(#rows, STAT_ROWS) do
		local _, label = statRow(rows[i].icon, rows[i].color or Ui.colors.blue, i)
		statLabels[i] = label
	end

	-- boosts ativos: fileira de selos em cima do cartão ("⚡ 4:59")
	local boostRow = Ui.frame({
		Name = "Boosts",
		Size = UDim2.fromOffset(LEFT_W, 40),
		BackgroundTransparency = 1,
		LayoutOrder = 10,
		Visible = false,
		Parent = left,
	})
	local boostList = Instance.new("UIListLayout")
	boostList.FillDirection = Enum.FillDirection.Horizontal
	boostList.Padding = UDim.new(0, 6)
	boostList.Parent = boostRow
	leftExtra += 40 + 12
	local boostChips: { [string]: TextLabel } = {}

	-- evento (logo abaixo da moeda e da mochila)
	local eventBanner = Ui.frame({
		Name = "EventBanner",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, Layout.TOP.event),
		Size = UDim2.fromOffset(380, Layout.H.event),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Visible = false,
		Parent = canvas,
	})
	Ui.corner(eventBanner, 14)
	Ui.stroke(eventBanner, 3)
	Ui.gradient(eventBanner, Ui.colors.pink, Ui.colors.purple)
	local eventLabel = Ui.label({
		Size = UDim2.new(1, -20, 1, -10),
		Position = UDim2.fromOffset(10, 5),
		Font = Ui.TITLE_FONT,
		Parent = eventBanner,
	})

	Layout.trackTop(eventBanner)

	-- avisos: o lugar sai do Layout a cada quadro (embaixo da pilha do topo)
	toastHolder = Ui.frame({
		Name = "Toasts",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, Layout.TOP.toast),
		Size = UDim2.fromOffset(Layout.TOAST_W, 2 * (Layout.H.toast + Layout.GAP)),
		BackgroundTransparency = 1,
		ZIndex = 50,
		Parent = canvas,
	})
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, Layout.GAP)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = toastHolder
	RunService.Heartbeat:Connect(function()
		stepToasts(incomeLabel)
	end)

	-- grade de botões quadrados na direita (como os simuladores grandes)
	dock = Ui.frame({
		Name = "RightDock",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -DOCK_MARGIN, 0, 120),
		Size = UDim2.fromOffset(2 * CELL + GAP_X, 4 * CELL + 3 * GAP_Y + 6),
		BackgroundTransparency = 1,
		Parent = canvas,
	})
	dockScale = Instance.new("UIScale")
	dockScale.Parent = dock
	dockGrid = Instance.new("UIGridLayout")
	dockGrid.CellSize = UDim2.fromOffset(CELL, CELL)
	dockGrid.CellPadding = UDim2.fromOffset(GAP_X, GAP_Y)
	dockGrid.FillDirection = Enum.FillDirection.Horizontal
	dockGrid.FillDirectionMaxCells = 2
	dockGrid.HorizontalAlignment = Enum.HorizontalAlignment.Right
	dockGrid.VerticalAlignment = Enum.VerticalAlignment.Top
	dockGrid.SortOrder = Enum.SortOrder.LayoutOrder
	dockGrid.Parent = dock

	-- bloco de baixo no meio (botão de ação do jogo, AUTO e o tutorial penduram aqui)
	bottom = Ui.frame({
		Name = "BottomDock",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 0),
		Size = UDim2.fromOffset(BOTTOM_W, BOTTOM_H),
		BackgroundTransparency = 1,
		Parent = canvas,
	})
	bottomScale = Instance.new("UIScale")
	bottomScale.Parent = bottom
	Layout.setHud(canvas, bottom)

	Ui.scaleChanged:Connect(relayout)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)
	relayout()

	local function apply(data)
		cashLabel.Text = Format.short(data.Currency)
		local cap = data.Capacity or 0
		local res = math.floor(data.Resource or 0)
		if cap < 0 then
			bagLabel.Text = Config.Backpack.icon .. " " .. Format.short(res) .. " / ∞"
			bagFill.Size = UDim2.fromScale(0, 1)
		else
			local full = res >= cap and cap > 0
			bagLabel.Text = Config.Backpack.icon .. " " .. Format.short(res) .. " / " .. Format.short(cap)
				.. (if full then "  FULL!" else "")
			bagFill.Size = UDim2.fromScale(math.clamp(if cap > 0 then res / cap else 0, 0, 1), 1)
			bagFill.BackgroundColor3 = if full then Ui.colors.red else Config.Resource.color
		end
		for i, label in statLabels do
			local ok, text = pcall(rows[i].text, data)
			label.Text = if ok then tostring(text) else ""
		end
	end
	State.changed:Connect(apply)
	if State.data then
		apply(State.data)
	end

	-- 2x por segundo: relógio dos boosts e faixa do evento
	task.spawn(function()
		while true do
			local data = State.data
			local now = workspace:GetServerTimeNow()
			local any = false
			local seen = {}
			for id, ends in (if data then data.Boosts else nil) or {} do
				local def = Config.Boosts[id]
				local left = math.floor(ends - now)
				if def and left > 0 then
					any = true
					seen[id] = true
					local chip = boostChips[id]
					if not chip then
						chip = Ui.label({
							Name = id,
							Size = UDim2.fromOffset(76, 40),
							BackgroundTransparency = 0.25,
							BackgroundColor3 = Ui.colors.purple,
							Font = Ui.TITLE_FONT,
							Parent = boostRow,
							Stroke = 2,
						})
						Ui.corner(chip, 12)
						boostChips[id] = chip
					end
					chip.Text = def.icon .. " " .. Format.clock(left)
				end
			end
			for id, chip in boostChips do
				if not seen[id] then
					chip:Destroy()
					boostChips[id] = nil
				end
			end
			boostRow.Visible = any
			local name = ReplicatedStorage:GetAttribute("EventName")
			-- <layout> com painel aberto a faixa some
			local hasEvent = type(name) == "string" and name ~= ""
			eventBanner.Visible = hasEvent and not Layout.focused()
			if hasEvent then
				eventLabel.Text = name
			end
			task.wait(0.5)
		end
	end)

	local notifyRemote = ReplicatedStorage.Remotes:WaitForChild("Notify") :: RemoteEvent
	notifyRemote.OnClientEvent:Connect(Hud.notify)

	return gui
end

-- espaço na coluna da esquerda, embaixo do cartão. A coluna cresce pra cima.
function Hud.leftSlot(height: number): Frame
	local slot = Ui.frame({
		Size = UDim2.fromOffset(LEFT_W, height),
		BackgroundTransparency = 1,
		LayoutOrder = 10,
		Parent = leftColumn,
	})
	leftExtra += height + 12
	relayout()
	return slot
end

--[[
	Botão quadrado grande da grade da direita: ícone ocupando ~70% e o nome embaixo com contorno.
	icon = emoji de reserva; image ("rbxassetid://...", ver Config.Icons) ganha quando preenchido.
	Devolve o botão (pra .Activated, Ui.badge, Ui.setText) e a célula da grade (pra esconder:
	célula invisível sai da grade e o resto se reorganiza).
]]
function Hud.bigButton(text: string, icon: string, order: number, color: Color3, image: string?): (TextButton, Frame)
	local cell = Ui.frame({
		Name = (if text ~= "" then text else "Tile") .. "Cell",
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Parent = dock,
	})
	-- moldura centrada: o pulo/pulsar cresce a partir do meio (a célula da grade fica parada)
	local bob = Ui.frame({
		Name = "Bob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Parent = cell,
	})
	local button = Ui.button({
		Name = text,
		Text = text,
		Icon = if image and image ~= "" then image else icon,
		Color = color,
		Tile = true,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		Parent = bob,
	})
	table.insert(dockCells, cell)
	cell:GetPropertyChangedSignal("Visible"):Connect(relayout)
	relayout()
	return button, cell
end

-- pulsar contínuo de um botão da grade (presente pronto, oferta). Devolve o tween (não toca sozinho)
function Hud.pulse(button: GuiObject, amount: number?): (Tween, UIScale)
	local holder = button.Parent :: GuiObject
	local scale = holder:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = holder
	local tween = TweenService:Create(
		scale,
		TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Scale = amount or 1.07 }
	)
	return tween, scale
end

-- torre de recorde: reserva uma faixa na borda esquerda e empurra a coluna de status pra direita
function Hud.leftGutter(width: number)
	if width ~= leftGutter then
		leftGutter = width
		relayout()
	end
end

--[[
	Botão de ação do jogo no bloco de baixo (o "KICK" de cada jogo: MINERAR, ASPIRAR, CAVAR...).
	Devolve o botão; o jogo liga o .Activated (ou o InputBegan/InputEnded pra segurar).
]]
function Hud.actionButton(text: string?, icon: string?, color: Color3?): TextButton
	local button = Ui.button({
		Name = "Action",
		Text = text or Config.Hud.actionText,
		Icon = icon or Config.Hud.actionIcon,
		Color = color or Ui.colors.green,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -Layout.BOTTOM.action),
		Size = UDim2.fromOffset(260, Layout.BOTTOM.actionH),
		Parent = bottom,
	})
	Ui.shine(button)
	return button
end

-- botão menor do lado do de ação: side = -1 (esquerda) ou 1 (direita)
function Hud.sideBottomButton(side: number, name: string, text: string, icon: string, color: Color3): TextButton
	return Ui.button({
		Name = name,
		Text = text,
		Icon = icon,
		Color = color,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, side * 210, 1, -Layout.BOTTOM.side),
		Size = UDim2.fromOffset(150, 64),
		Parent = bottom,
	})
end

return Hud
