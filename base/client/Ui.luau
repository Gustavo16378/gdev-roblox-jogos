--[[
	Ui: o kit visual (igual em todos os jogos; as cores dos botões vêm de quem chama).
	Botões "gordinhos" com profundidade (base mais escura embaixo), gradiente,
	contorno grosso, fonte cartoon, ícone, animação de hover/clique e brilho.
	Painéis com faixa de título colorida e botão de fechar.

	Escala: Ui.scale cresce com a tela (1x até 720p, 1.5x em 1080p, 2x em 1440p, máx 2.2x).
	Quem usa é o Ui.canvas(gui): um Frame "Canvas" do tamanho da tela dividido pela escala,
	com um UIScale que devolve ao tamanho da tela. Tudo que vai dentro dele é desenhado em
	"unidades" (como se a tela fosse ~1280x680) e sai ampliado. Ui.root(gui) devolve o canvas.
]]

local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local Ui = {}

Ui.TITLE_FONT = Enum.Font.LuckiestGuy
Ui.FONT = Enum.Font.FredokaOne
Ui.colors = {
	dark = Color3.fromRGB(26, 28, 52),
	panel = Color3.fromRGB(38, 42, 78),
	panelLight = Color3.fromRGB(54, 60, 104),
	white = Color3.fromRGB(255, 255, 255),
	green = Color3.fromRGB(70, 215, 90),
	yellow = Color3.fromRGB(255, 200, 40),
	orange = Color3.fromRGB(255, 140, 40),
	blue = Color3.fromRGB(50, 140, 255),
	cyan = Color3.fromRGB(40, 210, 230),
	red = Color3.fromRGB(255, 70, 80),
	purple = Color3.fromRGB(165, 95, 255),
	pink = Color3.fromRGB(255, 100, 190),
	gray = Color3.fromRGB(120, 125, 150),
	outline = Color3.fromRGB(16, 16, 30),
}

-- escala global: (altura da tela / 720) ou (largura / 1280), o que for menor, entre 1 e 2.2
local BASE_WIDTH, BASE_HEIGHT = 1280, 720
local MIN_SCALE = 0.55 -- <layout> celular
local MAX_SCALE = 2.2
Ui.scale = 1
local scaleEvent = Instance.new("BindableEvent")
Ui.scaleChanged = scaleEvent.Event -- (scale: number)

local function viewportSize(): Vector2
	local camera = workspace.CurrentCamera
	local v = if camera then camera.ViewportSize else Vector2.new(BASE_WIDTH, BASE_HEIGHT)
	-- no primeiro frame o ViewportSize pode vir 1x1
	if v.X < 100 or v.Y < 100 then
		v = Vector2.new(BASE_WIDTH, BASE_HEIGHT)
	end
	return v
end

local function computeScale(): number
	local v = viewportSize()
	-- <layout> encolhe abaixo de 1 em tela baixa (celular deitado tem ~390 de altura): sem isso a HUD não cabia
	local s = math.clamp(math.min(v.Y / BASE_HEIGHT, v.X / BASE_WIDTH), MIN_SCALE, MAX_SCALE)
	return math.floor(s * 100 + 0.5) / 100
end

local function refreshScale()
	local s = computeScale()
	if s ~= Ui.scale then
		Ui.scale = s
		scaleEvent:Fire(s)
	end
end

local viewportConn: RBXScriptConnection? = nil
local function watchCamera()
	if viewportConn then
		viewportConn:Disconnect()
		viewportConn = nil
	end
	local camera = workspace.CurrentCamera
	if camera then
		viewportConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(refreshScale)
	end
	refreshScale()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
watchCamera()

-- tamanho da área da ScreenGui em unidades do canvas (tela / escala)
function Ui.unitSize(gui: GuiBase2d?): Vector2
	local size = if gui then gui.AbsoluteSize else Vector2.zero
	if size.X < 100 or size.Y < 100 then
		local inset = GuiService:GetGuiInset()
		size = viewportSize() - Vector2.new(0, inset.Y)
	end
	return size / Ui.scale
end

local function shade(c: Color3, dv: number, ds: number?): Color3
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, math.clamp(s + (ds or 0), 0, 1), math.clamp(v + dv, 0, 1))
end
Ui.shade = shade

function Ui.corner(parent: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 12)
	c.Parent = parent
	return c
end

function Ui.stroke(parent: Instance, thickness: number?, color: Color3?)
	local s = Instance.new("UIStroke")
	s.Thickness = thickness or 3
	s.Color = color or Ui.colors.outline
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = parent
	return s
end

function Ui.textStroke(parent: Instance, thickness: number?)
	local s = Instance.new("UIStroke")
	s.Thickness = thickness or 2.5
	s.Color = Ui.colors.outline
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = parent
	return s
end

function Ui.gradient(parent: Instance, top: Color3, bottom: Color3)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(top, bottom)
	g.Rotation = 90
	g.Parent = parent
	return g
end

function Ui.frame(props: { [string]: any }): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = Ui.colors.panel
	for k, v in props do
		(f :: any)[k] = v
	end
	return f
end

-- Canvas da ScreenGui (cria na primeira chamada). Centro preso no centro da tela, então
-- o UIScale amplia por igual pros quatro lados e o canvas sempre cobre a tela inteira.
function Ui.canvas(gui: ScreenGui, zIndex: number?): Frame
	local existing = gui:FindFirstChild("Canvas")
	if existing and existing:IsA("Frame") then
		return existing :: Frame
	end
	local canvas = Ui.frame({
		Name = "Canvas",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1 / Ui.scale, 1 / Ui.scale),
		BackgroundTransparency = 1,
		ZIndex = zIndex or 1,
		Parent = gui,
	})
	local scale = Instance.new("UIScale")
	scale.Scale = Ui.scale
	scale.Parent = canvas
	Ui.scaleChanged:Connect(function(s: number)
		canvas.Size = UDim2.fromScale(1 / s, 1 / s)
		scale.Scale = s
	end)
	return canvas
end

-- onde pendurar elementos da interface: o canvas da ScreenGui, se ela tiver um
function Ui.root(gui: Instance): Instance
	local canvas = gui:FindFirstChild("Canvas")
	return canvas or gui
end

-- é imagem (rbxassetid://, rbxthumb://, http)? Senão o ícone é texto/emoji
function Ui.isImage(icon: string?): boolean
	if type(icon) ~= "string" then
		return false
	end
	return string.find(icon, "^rbxasset") ~= nil
		or string.find(icon, "^rbxthumb") ~= nil
		or string.find(icon, "^https?://") ~= nil
end

-- props.Stroke = espessura do contorno do texto (0 = sem contorno)
function Ui.label(props: { [string]: any }): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Ui.FONT
	t.TextColor3 = Ui.colors.white
	t.TextScaled = true
	t.Text = ""
	local strokeSize = props.Stroke
	for k, v in props do
		if k ~= "Stroke" then
			(t :: any)[k] = v
		end
	end
	if strokeSize ~= 0 then
		Ui.textStroke(t, strokeSize)
	end
	return t
end

-- Ícone: ImageLabel quando for imagem (rbxassetid://...), senão TextLabel com o emoji
function Ui.icon(icon: string, props: { [string]: any }): GuiObject
	if Ui.isImage(icon) then
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.ScaleType = Enum.ScaleType.Fit
		image.Image = icon
		for k, v in props do
			(image :: any)[k] = v
		end
		return image
	end
	local p = table.clone(props)
	p.Text = icon
	p.Stroke = 0
	return Ui.label(p)
end

-- Botão com profundidade. Use Ui.setText / Ui.setColor pra mudar depois.
-- props: Text, Color, Icon, Size, Position, AnchorPoint, Parent, Name, ZIndex, LayoutOrder, Font, Visible
-- props.Tile = true: botão quadrado (grade da direita) com ícone grande em cima e o nome embaixo.
-- Icon aceita emoji ou imagem ("rbxassetid://...").
function Ui.button(props: { [string]: any }): TextButton
	local color: Color3 = props.Color or Ui.colors.green
	local z = props.ZIndex or 1
	local tile = props.Tile == true
	local radius = if tile then 20 else 14

	local button = Instance.new("TextButton")
	button.Name = props.Name or "Button"
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	button.Size = props.Size or UDim2.fromOffset(160, 60)
	button.Position = props.Position or UDim2.new()
	button.AnchorPoint = props.AnchorPoint or Vector2.zero
	button.ZIndex = z
	button.Visible = if props.Visible == nil then true else props.Visible
	if props.LayoutOrder then
		button.LayoutOrder = props.LayoutOrder
	end

	local scale = Instance.new("UIScale")
	scale.Parent = button

	local depth = Ui.frame({
		Name = "Depth",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromOffset(0, 6),
		BackgroundColor3 = shade(color, -0.35),
		ZIndex = z,
		Parent = button,
	})
	Ui.corner(depth, radius)
	Ui.stroke(depth, if tile then 3.5 else 3)

	local face = Ui.frame({
		Name = "Face",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = z + 1,
		ClipsDescendants = true,
		Parent = button,
	})
	Ui.corner(face, radius)
	Ui.stroke(face, if tile then 3.5 else 3)
	local grad = Ui.gradient(face, shade(color, 0.12, -0.08), shade(color, -0.08))
	grad.Name = "Fill"

	local gloss = Ui.frame({
		Name = "Gloss",
		Size = UDim2.new(1, -10, 0.38, 0),
		Position = UDim2.fromOffset(5, 3),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.78,
		ZIndex = z + 2,
		Parent = face,
	})
	Ui.corner(gloss, 10)

	local hasIcon = props.Icon ~= nil and props.Icon ~= ""
	if hasIcon then
		Ui.icon(props.Icon, {
			Name = "Icon",
			-- no quadrado o ícone ocupa ~70% de cima; no botão comprido fica à esquerda
			Size = if tile then UDim2.fromScale(0.8, 0.64) else UDim2.new(0.3, 0, 0.8, 0),
			Position = if tile then UDim2.fromScale(0.1, 0.05) else UDim2.fromScale(0.04, 0.1),
			ZIndex = z + 3,
			Parent = face,
		})
	end
	local labelSize, labelPos
	if tile then
		labelSize, labelPos = UDim2.fromScale(0.94, 0.29), UDim2.fromScale(0.03, 0.67)
	elseif hasIcon then
		labelSize, labelPos = UDim2.fromScale(0.64, 0.7), UDim2.fromScale(0.32, 0.15)
	else
		labelSize, labelPos = UDim2.fromScale(0.9, 0.7), UDim2.fromScale(0.05, 0.15)
	end
	Ui.label({
		Name = "Label",
		Text = props.Text or "",
		Font = props.Font or Ui.TITLE_FONT,
		Size = labelSize,
		Position = labelPos,
		ZIndex = z + 3,
		Parent = face,
		Stroke = if tile then 3.5 else 3,
	})

	local function tweenScale(to: number, time: number, style: Enum.EasingStyle?)
		TweenService
			:Create(
				scale,
				TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Scale = to }
			)
			:Play()
	end
	button.MouseEnter:Connect(function()
		tweenScale(1.06, 0.12)
	end)
	button.MouseLeave:Connect(function()
		tweenScale(1, 0.12)
		face.Position = UDim2.new()
	end)
	button.MouseButton1Down:Connect(function()
		tweenScale(0.94, 0.06)
		face.Position = UDim2.fromOffset(0, 4)
	end)
	button.MouseButton1Up:Connect(function()
		tweenScale(1.06, 0.18, Enum.EasingStyle.Back)
		face.Position = UDim2.new()
	end)

	if props.Parent then
		button.Parent = props.Parent
	end
	return button
end

function Ui.setText(button: GuiObject, text: string)
	local face = button:FindFirstChild("Face")
	local label = face and face:FindFirstChild("Label") :: TextLabel?
	if label then
		label.Text = text
	end
end

function Ui.setColor(button: GuiObject, color: Color3)
	local face = button:FindFirstChild("Face")
	local fill = face and face:FindFirstChild("Fill") :: UIGradient?
	local depth = button:FindFirstChild("Depth") :: Frame?
	if fill then
		fill.Color = ColorSequence.new(shade(color, 0.12, -0.08), shade(color, -0.08))
	end
	if depth then
		depth.BackgroundColor3 = shade(color, -0.35)
	end
end

-- bolinha vermelha de aviso no canto do botão
function Ui.badge(button: GuiObject): Frame
	local dot = Ui.frame({
		Name = "Badge",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -4, 0, 4),
		Size = UDim2.fromOffset(22, 22),
		BackgroundColor3 = Ui.colors.red,
		ZIndex = button.ZIndex + 10,
		Visible = false,
		Parent = button,
	})
	Ui.corner(dot, 11)
	Ui.stroke(dot, 2.5, Color3.new(1, 1, 1))
	Ui.label({ Text = "!", Size = UDim2.fromScale(1, 1), ZIndex = dot.ZIndex + 1, Parent = dot, Font = Ui.TITLE_FONT })
	local s = Instance.new("UIScale")
	s.Parent = dot
	TweenService
		:Create(s, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.25 })
		:Play()
	return dot
end

-- faixa de brilho passando pelo botão de tempos em tempos
function Ui.shine(button: GuiObject)
	local face = button:FindFirstChild("Face")
	if not face then
		return
	end
	local streak = Ui.frame({
		Name = "Shine",
		Size = UDim2.new(0.22, 0, 2, 0),
		Position = UDim2.new(-0.4, 0, -0.5, 0),
		Rotation = 20,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.55,
		ZIndex = button.ZIndex + 2,
		Parent = face,
	})
	task.spawn(function()
		while streak.Parent do
			streak.Position = UDim2.new(-0.4, 0, -0.5, 0)
			TweenService
				:Create(streak, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { Position = UDim2.new(1.2, 0, -0.5, 0) })
				:Play()
			task.wait(2.6)
		end
	end)
end

-- elemento "pula" (entrada de painel, aviso)
function Ui.pop(target: GuiObject)
	local scale = target:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = target
	scale.Scale = 0.85
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
end

-- Janela padrão: faixa de título colorida + corpo + botão X. Devolve (janela, corpo)
-- Vai pro canvas da gui (Ui.root), com teto width x height em unidades.
-- <layout> Lugar e tamanho: Client/Layout.luau (entre a barra de dinheiro e o rodapé, encolhe em
-- tela baixa) e ZIndex acima de tudo do Hud.
function Ui.panel(gui: ScreenGui, title: string, color: Color3, width: number, height: number): (Frame, Frame)
	local Layout = require(script.Parent.Layout) :: any -- aqui dentro: o Layout usa o Ui
	local window = Ui.frame({
		Name = title,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.53),
		Size = UDim2.new(0.9, 0, 0.8, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Visible = false,
		ZIndex = Layout.PANEL_Z,
		Parent = Ui.root(gui),
	})
	Ui.corner(window, 20)
	Ui.stroke(window, 4)
	Ui.gradient(window, Ui.colors.panelLight, Ui.colors.dark)
	local constraint = Instance.new("UISizeConstraint")
	constraint.MaxSize = Vector2.new(width, height)
	constraint.Parent = window
	Layout.fitPanel(window, width, height)

	local header = Ui.frame({
		Name = "Header",
		Size = UDim2.new(1, 0, 0, 58),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 21,
		Parent = window,
	})
	Ui.corner(header, 20)
	Ui.gradient(header, shade(color, 0.1, -0.05), shade(color, -0.1))
	local cover = Ui.frame({
		Size = UDim2.new(1, 0, 0, 20),
		Position = UDim2.new(0, 0, 1, -20),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 21,
		Parent = header,
	})
	Ui.gradient(cover, shade(color, -0.06), shade(color, -0.1))
	Ui.label({
		Name = "Title",
		Text = title,
		Font = Ui.TITLE_FONT,
		Size = UDim2.new(1, -90, 0, 40),
		Position = UDim2.fromOffset(18, 9),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 23,
		Parent = header,
		Stroke = 3.5,
	})

	local close = Ui.button({
		Name = "Close",
		Text = "X",
		Color = Ui.colors.red,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 10, 0, -12),
		Size = UDim2.fromOffset(52, 52),
		ZIndex = 30,
		Parent = window,
	})
	close.Activated:Connect(function()
		window.Visible = false
	end)

	local body = Ui.frame({
		Name = "Body",
		Position = UDim2.fromOffset(14, 70),
		Size = UDim2.new(1, -28, 1, -84),
		BackgroundTransparency = 1,
		ZIndex = 21,
		Parent = window,
	})
	return window, body
end

-- cartão (item de lista/grade dentro de painel): fundo com gradiente, canto e contorno
function Ui.card(parent: Instance, size: UDim2, order: number?, color: Color3?, z: number?): Frame
	local c = color or Ui.colors.panelLight
	local card = Ui.frame({
		Size = size,
		BackgroundColor3 = Color3.new(1, 1, 1),
		LayoutOrder = order or 0,
		ZIndex = z or 22,
		Parent = parent,
	})
	Ui.corner(card, 16)
	Ui.stroke(card, 3)
	Ui.gradient(card, shade(c, 0.08), shade(c, -0.12))
	return card
end

-- fileira de abas (botões) no topo de um corpo de painel. Devolve a fileira e select(nome).
-- tabs = { { name, text, color } }; onSelect(nome) é chamado ao trocar.
function Ui.tabs(parent: Instance, tabs: { any }, onSelect: (string) -> (), z: number?): (Frame, (string) -> ())
	local row = Ui.frame({
		Name = "Tabs",
		Size = UDim2.new(1, 0, 0, 50),
		BackgroundTransparency = 1,
		ZIndex = z or 22,
		Parent = parent,
	})
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.Padding = UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = row
	local buttons: { [string]: TextButton } = {}
	local function select(name: string)
		for n, b in buttons do
			local def
			for _, t in tabs do
				if t.name == n then
					def = t
				end
			end
			Ui.setColor(b, if n == name then (def.color or Ui.colors.green) else Ui.colors.gray)
		end
		onSelect(name)
	end
	for i, t in tabs do
		local b = Ui.button({
			Name = t.name,
			Text = t.text,
			Color = Ui.colors.gray,
			Size = UDim2.fromOffset(t.width or 140, 42),
			LayoutOrder = i,
			ZIndex = (z or 22) + 1,
			Parent = row,
		})
		buttons[t.name] = b
		b.Activated:Connect(function()
			select(t.name)
		end)
	end
	return row, select
end

-- lista rolável dentro de um painel
function Ui.scroll(parent: Instance, z: number, padding: number?): ScrollingFrame
	local list = Instance.new("ScrollingFrame")
	list.Size = UDim2.fromScale(1, 1)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 8
	list.ScrollBarImageColor3 = Color3.new(1, 1, 1)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ZIndex = z
	list.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, padding or 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = list
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = list
	return list
end

-- só um painel aberto por vez
local panels: { Frame } = {}
function Ui.registerPanel(window: Frame)
	table.insert(panels, window)
end
function Ui.togglePanel(window: Frame)
	local show = not window.Visible
	for _, other in panels do
		other.Visible = false
	end
	window.Visible = show
	if show then
		Ui.pop(window)
	end
end

-- algum painel registrado está aberto? (as ofertas esperam ele fechar)
function Ui.anyPanelOpen(): boolean
	for _, window in panels do
		if window.Visible then
			return true
		end
	end
	return false
end

return Ui
