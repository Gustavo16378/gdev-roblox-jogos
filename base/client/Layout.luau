--[[
	Layout: o dono do lugar de cada coisa na tela (nada sobreposto).

	Tudo em "unidades" do canvas (Ui.canvas): a tela vira ~1280 x 660..690 unidades e o Ui.scale
	amplia (1x em 720p, 1.5x em 1080p, 2x em 1440p). Os números aqui valem pra qualquer tela.

	TOPO (y a partir do topo da área da ScreenGui), fixos, de cima pra baixo, no meio da tela:
	  moeda 8..70 · mochila (barra) 74..98 · faixa de evento 104..146 · faixa de dica 150..196
	  (uma só: tutorial > resto) · linha da missão / LEVEL UP / cartão 200..266 ·
	  avisos (Hud.notify) a partir de 272, 42 de altura cada, no máximo 2.
	BAIXO ("lift" = distância da base do bloco de baixo, Hud.bottom, que encolhe junto):
	  botão de ação 82..174 (AUTO do lado) · barra de nível 180..246 · livre pro jogo 252..320 ·
	  balão do tutorial 326..484.
	ESQUERDA: torre de recorde (Hud.leftGutter), coluna de status e boosts, "?" do tutorial.
	DIREITA: grade de botões grandes (Hud), abaixo da reserva do placar de jogadores do Roblox.

	Modos:
	- foco (painel aberto, cartão de ovo, janela do tutorial): somem faixas, dicas, missão,
	  barra de nível, balão, cartões; o aviso vai pro lugar da mochila (1 por vez).
	- "flight" (o jogo diz, ex.: voando/caindo): some a faixa de dica.
	Avisos: fila única no Hud; quantos cabem sai do espaço livre entre a pilha do topo e a de baixo.
	Painéis: ZIndex PANEL_Z, sempre acima da HUD.
]]

local RunService = game:GetService("RunService")

local Ui = require(script.Parent.Ui)

local Layout = {}

---------------------------------------------------------------------------
-- números (unidades)
---------------------------------------------------------------------------

Layout.GAP = 6

-- topo de cada faixa da pilha do topo
Layout.TOP = {
	cash = 8, -- moeda 8..70
	income = 74, -- mochila 74..98
	panelToast = 76, -- com painel aberto: um aviso aqui (76..118), no lugar da mochila
	event = 104, -- faixa de evento 104..146
	hint = 150, -- faixa de dica 150..196
	quest = 200, -- missão / LEVEL UP / cartão 200..266
	toast = 272, -- avisos (primeira linha)
}
-- altura de cada faixa
Layout.H = {
	cash = 62,
	income = 24,
	event = 42,
	hint = 46,
	quest = 66,
	toast = 42,
}
Layout.TOAST_W = 440
Layout.TOAST_MAX = 2
Layout.TOAST_TIME = 3.5 -- s na tela
Layout.TOAST_WAIT = 8 -- s no máximo esperando lugar na fila (depois descarta)

-- meia largura da coluna do meio no topo (avisos 440): a grade não entra
Layout.CENTER_HALF = 232

-- painéis (Ui.panel) e cartão do ovo: entre a barra de moeda e o rodapé
Layout.PANEL_TOP = 136 -- topo da janela (o X sobe 12; o aviso fica em 76..118)
Layout.PANEL_BOTTOM = 12 -- folga embaixo
Layout.PANEL_Z = 100 -- ZIndex das janelas no canvas: acima de tudo do Hud

-- pilha de baixo (lift dentro do Hud.bottom)
Layout.BOTTOM = {
	width = 600, -- AUTO e VENDER vão até ±286
	action = 82, -- botão de ação 82..174
	actionH = 92,
	side = 88, -- AUTO / VENDER 88..152
	level = 180, -- barra de nível 180..246
	quick = 252, -- livre pro jogo (ex.: barra de força) 252..320
	quickTop = 320,
	balloon = 326, -- balão do tutorial
	balloonH = 158,
}

-- direita: placar de jogadores do Roblox (canto de cima, em pixels de verdade)
Layout.DOCK = {
	playerListPx = 110, -- a grade começa abaixo disso
	playerListWidthPx = 260, -- só pro LayoutCheck desenhar a reserva
}

---------------------------------------------------------------------------
-- estado do jogo (App liga em Layout.start)
---------------------------------------------------------------------------

local providers = {
	reveal = function(): boolean
		return false
	end,
	flight = function(): boolean
		return false
	end,
	modal = function(): boolean
		return false
	end,
}

local canvas: Frame? = nil -- canvas do Hud (referência das medidas)
local bottomDock: Frame? = nil -- bloco de baixo (botão de ação)

-- Hud.create chama: canvas e bloco de baixo do Hud
function Layout.setHud(hudCanvas: Frame, bottom: Frame)
	canvas = hudCanvas
	bottomDock = bottom
end

-- fileira que o jogo pôr no lugar "quick" (o balão do tutorial fica em cima dela)
Layout.quickBuyRow = nil :: GuiObject?

-- painel aberto, cartão do ovo ou janela do tutorial
function Layout.focused(): boolean
	return Ui.anyPanelOpen() or providers.reveal() or providers.modal()
end

-- o jogo diz que está num momento de "voo" (contador grande na tela etc.)
function Layout.inFlight(): boolean
	return providers.flight()
end

---------------------------------------------------------------------------
-- medidas de verdade (pra fila de avisos e cartões)
---------------------------------------------------------------------------

-- visível de verdade (ele e os pais, até a ScreenGui ligada)
function Layout.shown(obj: Instance?): boolean
	local node = obj
	while node do
		if node:IsA("GuiObject") then
			if not node.Visible then
				return false
			end
		elseif node:IsA("LayerCollector") then
			return (node :: LayerCollector).Enabled
		end
		node = node.Parent
	end
	return false
end

local function unitsY(absY: number): number
	local originY = if canvas then canvas.AbsolutePosition.Y else 0
	return (absY - originY) / Ui.scale
end

local function screenH(): number
	if canvas then
		local gui = canvas:FindFirstAncestorOfClass("ScreenGui")
		return Ui.unitSize(gui).Y
	end
	return 680
end

-- coisas da coluna do meio, no topo (faixas, missão, voo, cartões): os avisos ficam embaixo delas
local tracked: { [GuiObject]: boolean } = setmetatable({}, { __mode = "k" }) :: any
function Layout.trackTop(obj: GuiObject)
	tracked[obj] = true
end

-- base (unidades) da coisa mais baixa da pilha do topo que está na tela
local function topStackBottom(): number
	local bottom = Layout.TOP.income + Layout.H.income
	for obj in tracked do
		if obj.Parent and Layout.shown(obj) then
			bottom = math.max(bottom, unitsY(obj.AbsolutePosition.Y + obj.AbsoluteSize.Y))
		end
	end
	return bottom
end

-- topo (unidades) da coisa mais alta da pilha de baixo que está na tela, menos a folga
function Layout.bottomLimit(): number
	local limit = screenH() - 12
	if bottomDock and Layout.shown(bottomDock) then
		for _, child in bottomDock:GetChildren() do
			if child:IsA("GuiObject") and child.Visible then
				limit = math.min(limit, unitsY(child.AbsolutePosition.Y))
			end
		end
	end
	return limit - Layout.GAP
end

-- onde a fila de avisos começa (unidades) e quantos cabem agora (0 = esperam)
function Layout.toastArea(): (number, number)
	if Layout.focused() then
		return Layout.TOP.panelToast, 1
	end
	local top = math.max(Layout.TOP.event, topStackBottom() + Layout.GAP)
	local row = Layout.H.toast + Layout.GAP
	local n = math.floor((Layout.bottomLimit() - top + Layout.GAP) / row)
	return top, math.clamp(n, 0, Layout.TOAST_MAX)
end

-- área dos painéis (unidades): do topo à base
function Layout.panelArea(height: number): (number, number)
	local top = Layout.PANEL_TOP
	return top, math.max(top + 200, height - Layout.PANEL_BOTTOM)
end

-- janela do Ui.panel: largura até 94% da tela, altura até caber na área (encolhe em tela baixa)
function Layout.fitPanel(window: GuiObject, width: number, height: number)
	window:SetAttribute("LayoutPanel", true)
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	local function fit()
		local gui = window:FindFirstAncestorOfClass("ScreenGui")
		local units = Ui.unitSize(gui)
		local top, bottom = Layout.panelArea(units.Y)
		window.Size = UDim2.fromOffset(math.min(width, units.X * 0.94), math.min(height, bottom - top))
		window.Position = UDim2.new(0.5, 0, 0, (top + bottom) / 2)
	end
	fit()
	Ui.scaleChanged:Connect(fit)
	local gui = window:FindFirstAncestorOfClass("ScreenGui")
	if gui then
		gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	end
end

--[[
	Moldura pra um cartão solto no meio (cartão do ovo): do tamanho w x h, centrada na área
	dos painéis e encolhida se não couber. O cartão vai dentro dela, no meio; quando o cartão
	for destruído a moldura vai junto.
]]
function Layout.centerHolder(parent: Instance, name: string, w: number, h: number, z: number): Frame
	local gui = (parent :: any):FindFirstAncestorOfClass("ScreenGui")
	local units = Ui.unitSize(gui)
	local top, bottom = Layout.panelArea(units.Y)
	local fit = math.min(1, (bottom - top) / h, units.X * 0.94 / w)
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.new(0.5, 0, 0, (top + bottom) / 2)
	holder.Size = UDim2.fromOffset(w, h)
	holder.ZIndex = z
	holder:SetAttribute("LayoutPanel", true)
	holder:SetAttribute("LayoutAllowOver", true) -- pode ficar por cima de um painel (LayoutCheck)
	local scale = Instance.new("UIScale")
	scale.Name = "LayoutFit"
	scale.Scale = fit
	scale.Parent = holder
	holder.Parent = parent
	return holder
end

---------------------------------------------------------------------------
-- faixa de dica: uma por vez (maior prioridade ganha)
---------------------------------------------------------------------------

type Claim = { name: string, priority: number, frame: GuiObject?, wanted: boolean }
local claims: { Claim } = {}

local function claim(name: string): Claim?
	for _, c in claims do
		if c.name == name then
			return c
		end
	end
	return nil
end

-- registra quem disputa a faixa de dica. frame = nil: só ocupa (ex.: balão do tutorial embaixo,
-- que esconde a roleta). O Layout põe o frame no lugar e decide o Visible.
-- prioridades: tutorial 100, jogo 50, resto 10
function Layout.hint(name: string, priority: number, frame: GuiObject?)
	local c = claim(name)
	if not c then
		c = { name = name, priority = priority, frame = frame, wanted = false }
		table.insert(claims, c :: Claim)
	end
	if frame then
		frame.AnchorPoint = Vector2.new(0.5, 0)
		frame.Position = UDim2.new(0.5, 0, 0, Layout.TOP.hint)
		frame.Visible = false
		Layout.trackTop(frame)
	end
end

-- quer (ou não) aparecer na faixa de dica
function Layout.want(name: string, on: boolean)
	local c = claim(name)
	if not c then
		Layout.hint(name, 10, nil)
		c = claim(name)
	end
	(c :: Claim).wanted = on
end

function Layout.wanted(name: string): boolean
	local c = claim(name)
	return c ~= nil and c.wanted
end

local function hintWinner(): Claim?
	local best: Claim? = nil
	for _, c in claims do
		if c.wanted and (best == nil or c.priority > best.priority) then
			best = c
		end
	end
	return best
end

local function stepHints()
	local blocked = Layout.focused() or Layout.inFlight()
	local winner = hintWinner()
	for _, c in claims do
		local frame = c.frame
		if frame then
			local show = not blocked and c == winner
			if frame.Visible ~= show then
				frame.Visible = show
			end
		end
	end
end

---------------------------------------------------------------------------
-- cartão no meio (oferta, convite, aviso grande do jogo): um por vez,
-- no lugar da linha da missão (que some enquanto ele está na tela)
---------------------------------------------------------------------------

local cards: { [string]: GuiObject } = {}
local wanting: { [string]: boolean } = {}

function Layout.cardOpen(name: string, obj: GuiObject)
	cards[name] = obj
	Layout.trackTop(obj)
end

function Layout.cardClose(name: string)
	cards[name] = nil
end

-- pede o lugar do cartão: os outros esperam
function Layout.cardWant(name: string, on: boolean)
	wanting[name] = if on then true else nil
end

-- outro cartão (fora o `except`) está pedindo o lugar?
function Layout.cardWanted(except: string?): boolean
	for name in wanting do
		if name ~= except then
			return true
		end
	end
	return false
end

-- tem cartão na tela (fora o `except`)?
function Layout.cardShown(except: string?): boolean
	for name, obj in cards do
		if name ~= except then
			if not obj.Parent then
				cards[name] = nil
			elseif Layout.shown(obj) then
				return true
			end
		end
	end
	return false
end

-- onde o cartão de altura h fica (topo em unidades) e quanto encolhe (sobra 1 linha de aviso embaixo)
function Layout.cardFit(h: number): (number, number)
	local top = Layout.TOP.quest
	local room = Layout.bottomLimit() - (Layout.H.toast + Layout.GAP) - top
	return top, math.clamp(room / h, 0.6, 1)
end

-- a linha da missão (e o LEVEL UP) some: painel, cartão, tutorial na tela ou "voo"
function Layout.questBlocked(): boolean
	return Layout.focused() or Layout.cardShown() or Layout.wanted("tutorial") or Layout.inFlight()
end

---------------------------------------------------------------------------

local started = false
-- p = { reveal = () -> boolean, flight = () -> boolean, modal = () -> boolean }
function Layout.start(p: { [string]: () -> boolean })
	for k, fn in p do
		(providers :: any)[k] = fn
	end
	if started then
		return
	end
	started = true
	RunService.Heartbeat:Connect(stepHints)
end

return Layout
