--[[
	RecordTower: torre de recorde na borda esquerda do HUD.
	Régua vertical com as marcas de Config.RecordTower.marks (escala log entre elas) e a foto
	(headshot) de cada jogador do servidor presa na altura do recorde dele, com setinha. Troféu
	no topo e coroa no líder. O valor é o campo Config.RecordTower.stat do save (Record,
	TotalResource...): dos outros vem do atributo RecordValue (Server/Leaderboards), o próprio
	do State. O jogo pode mostrar um valor "ao vivo" com RecordTower.live = número (ex.: altura
	durante a subida) e nil pra esconder.
	Lugar: reserva a faixa com Hud.leftGutter (a coluna de status anda pra direita); some
	em tela baixa/estreita.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Format = require(ReplicatedStorage.Shared.Base.Format)
local Rules = require(ReplicatedStorage.Shared.Base.Rules)
local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local State = require(script.Parent.State)

local Config = GameApi.config()

local RecordTower = {}
RecordTower.live = nil :: number?

-- medidas e comportamento (mesmos números da torre do Kick a Ball)
local CFG = {
	enabled = Config.RecordTower.enabled,
	margin = 6,
	chatReserve = 260,
	minTop = 80,
	minHeight = 240,
	minWidth = 900,
	headSize = 30,
	stagger = 14,
	maxColumns = 2,
	moveTime = 0.45,
	topIcon = Config.RecordTower.icon or "🏆",
	crownIcon = "👑",
	liveIcon = Config.Resource.icon,
}
local MARKS = Rules.towerMarks(Config)
local player = Players.LocalPlayer

-- medidas dentro da torre (unidades)
local TICK_W = 36 -- coluna dos ícones das zonas
local BAR_X, BAR_W = 38, 8
local HEAD_X = BAR_X + BAR_W + 6 -- foto à direita da régua
local HEAD_PAD = 6 -- espaço da setinha antes da foto
local TOP_PAD = 40 -- espaço do troféu em cima da régua
local BOTTOM_PAD = 18
local TICK_LABEL_MIN = 34 -- abaixo dessa distância entre zonas, só o ícone

type Head = {
	frame: Frame,
	ring: Frame,
	arrow: Frame,
	crown: GuiObject,
	value: number,
}

local root: Frame
local track: Frame
local live: GuiObject
local tickLabels: { TextLabel } = {}
local heads: { [Player]: Head } = {}
local thumbs: { [number]: string } = {}
local trackHeight = 300
local scheduled = false

local function towerWidth(): number
	return HEAD_X + HEAD_PAD + CFG.headSize + (CFG.maxColumns - 1) * CFG.stagger + 4
end

local function round(parent: Instance)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = parent
end

-- foto do jogador (cache por userId)
local function thumbnail(userId: number, image: ImageLabel)
	local cached = thumbs[userId]
	if cached then
		image.Image = cached
		return
	end
	if userId <= 0 then
		return -- jogador de teste do Studio: fica a inicial
	end
	task.spawn(function()
		local ok, content = pcall(function()
			return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
		end)
		if ok and type(content) == "string" and content ~= "" then
			thumbs[userId] = content
			if image.Parent then
				image.Image = content
			end
		end
	end)
end

local function valueOf(p: Player): number
	if p == player and State.data then
		return tonumber(State.data[Config.RecordTower.stat]) or 0
	end
	return tonumber(p:GetAttribute("RecordValue")) or 0
end

local function relayoutHeads()
	if not track then
		return
	end
	local list = {}
	for p, h in heads do
		h.value = valueOf(p)
		table.insert(list, { p = p, h = h, frac = Rules.towerFrac(MARKS, h.value) })
	end
	table.sort(list, function(a, b)
		if a.h.value ~= b.h.value then
			return a.h.value > b.h.value
		end
		return a.p.UserId < b.p.UserId
	end)
	-- fotos que se encostam vão pra coluna do lado
	local placed: { { y: number, col: number } } = {}
	for i, e in list do
		local y = e.frac * trackHeight
		local col = 0
		while col < CFG.maxColumns - 1 do
			local clash = false
			for _, q in placed do
				if q.col == col and math.abs(q.y - y) < CFG.headSize * 0.85 then
					clash = true
					break
				end
			end
			if not clash then
				break
			end
			col += 1
		end
		table.insert(placed, { y = y, col = col })
		local h = e.h
		h.crown.Visible = i == 1 and h.value > 0
		h.frame.ZIndex = if e.p == player then 30 else 10 + col
		local goal = UDim2.new(0, HEAD_X + col * CFG.stagger, 1 - e.frac, 0)
		if h.frame.Position ~= goal then
			TweenService:Create(
				h.frame,
				TweenInfo.new(CFG.moveTime, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
				{ Position = goal }
			):Play()
		end
	end
end

-- junta vários avisos no mesmo frame numa atualização só
local function schedule()
	if scheduled then
		return
	end
	scheduled = true
	task.defer(function()
		scheduled = false
		relayoutHeads()
	end)
end

local function addHead(p: Player)
	if heads[p] or not track then
		return
	end
	local me = p == player
	local size = CFG.headSize
	local color = if me then Ui.colors.yellow else Ui.colors.white
	local frame = Ui.frame({
		Name = "Head_" .. p.UserId,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, HEAD_X, 1, 0),
		Size = UDim2.fromOffset(HEAD_PAD + size, size),
		BackgroundTransparency = 1,
		ZIndex = if me then 30 else 10,
		Parent = track,
	})
	-- setinha apontando pra régua (quadrado girado, metade escondida atrás da foto)
	local arrow = Ui.frame({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, HEAD_PAD, 0.5, 0),
		Size = UDim2.fromOffset(10, 10),
		Rotation = 45,
		BackgroundColor3 = color,
		ZIndex = 1,
		Parent = frame,
	})
	Ui.stroke(arrow, 1.5)
	local ring = Ui.frame({
		Name = "Ring",
		Position = UDim2.fromOffset(HEAD_PAD, 0),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = color,
		ZIndex = 2,
		Parent = frame,
	})
	round(ring)
	Ui.stroke(ring, 2)
	local inner = Ui.frame({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -5, 1, -5),
		BackgroundColor3 = Ui.colors.panelLight,
		ZIndex = 3,
		Parent = ring,
	})
	round(inner)
	-- inicial do nome por baixo (aparece se a foto não carregar)
	Ui.label({
		Size = UDim2.fromScale(0.7, 0.7),
		Position = UDim2.fromScale(0.15, 0.15),
		Text = string.upper(string.sub(p.DisplayName, 1, 1)),
		Font = Ui.TITLE_FONT,
		ZIndex = 4,
		Parent = inner,
	})
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.ZIndex = 5
	image.Parent = inner
	round(image)
	thumbnail(p.UserId, image)
	local crownIcon = CFG.crownIcon
	local crown = Ui.icon(crownIcon, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(20, 20),
		Rotation = 12,
		ZIndex = 6,
		Visible = false,
		Parent = ring,
	})
	heads[p] = { frame = frame, ring = ring, arrow = arrow, crown = crown, value = 0 }
	p:GetAttributeChangedSignal("RecordValue"):Connect(schedule)
	schedule()
end

local function removeHead(p: Player)
	local h = heads[p]
	if h then
		heads[p] = nil
		h.frame:Destroy()
		schedule()
	end
end

-- posição e tamanho da torre (muda com a tela, a escala e o resto do HUD)
local function place()
	if not root then
		return
	end
	local units = Hud.layout.units
	local top = math.max(CFG.minTop, CFG.chatReserve / Ui.scale + 8)
	local height = units.Y - 16 - top
	local width = towerWidth()
	local ok = CFG.enabled and height >= CFG.minHeight and units.X >= CFG.minWidth
	root.Visible = ok
	if ok then
		root.Position = UDim2.fromOffset(CFG.margin, top)
		root.Size = UDim2.fromOffset(width, height)
		trackHeight = height - TOP_PAD - BOTTOM_PAD
		local spacing = trackHeight / math.max(#MARKS, 1)
		for _, label in tickLabels do
			label.Visible = spacing >= TICK_LABEL_MIN
		end
	end
	-- a coluna de status anda pra direita só quando a torre aparece (Hud ignora valor repetido)
	Hud.leftGutter(if ok then width + CFG.margin else 0)
	schedule()
end

function RecordTower.create()
	if not CFG.enabled then
		return
	end
	local gui = Hud.gui()
	root = Ui.frame({
		Name = "RecordTower",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(towerWidth(), 400),
		Parent = Ui.root(gui),
	})
	-- troféu em cima da régua
	local topIcon = CFG.topIcon
	Ui.icon(topIcon, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(BAR_X + BAR_W / 2, TOP_PAD / 2),
		Size = UDim2.fromOffset(32, 32),
		Parent = root,
	})
	track = Ui.frame({
		Name = "Track",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, TOP_PAD),
		Size = UDim2.new(1, 0, 1, -(TOP_PAD + BOTTOM_PAD)),
		Parent = root,
	})
	-- a régua: um pedaço por trecho entre marcas, do escuro pro dourado
	local bar = Ui.frame({
		Name = "Bar",
		Position = UDim2.fromOffset(BAR_X, 0),
		Size = UDim2.new(0, BAR_W, 1, 0),
		BackgroundColor3 = Ui.colors.dark,
		ClipsDescendants = true,
		Parent = track,
	})
	Ui.corner(bar, 4)
	Ui.stroke(bar, 2.5)
	local n = #MARKS
	for i, mark in MARKS do
		Ui.frame({
			Position = UDim2.fromScale(0, 1 - i / n),
			Size = UDim2.fromScale(1, 1 / n),
			BackgroundColor3 = Ui.colors.cyan:Lerp(Ui.colors.yellow, (i - 1) / math.max(n - 1, 1)),
			Parent = bar,
		})
		local frac = i / n
		Ui.frame({
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, BAR_X - 3, 1 - frac, 0),
			Size = UDim2.fromOffset(BAR_W + 6, 2),
			BackgroundColor3 = Ui.colors.outline,
			ZIndex = 2,
			Parent = track,
		})
		local tick = Ui.frame({
			Name = "Tick" .. i,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 0, 1 - frac, 0),
			Size = UDim2.fromOffset(TICK_W, 32),
			BackgroundTransparency = 1,
			Parent = track,
		})
		if mark.icon then
			Ui.icon(mark.icon, {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0),
				Size = UDim2.fromOffset(18, 18),
				Parent = tick,
			})
		end
		table.insert(
			tickLabels,
			Ui.label({
				Position = UDim2.fromOffset(0, 18),
				Size = UDim2.new(1, 0, 0, 13),
				Text = Format.short(mark.value),
				Stroke = 1.5,
				Parent = tick,
			})
		)
	end
	-- bolinha ao vivo (o jogo põe RecordTower.live = valor)
	local liveIcon = CFG.liveIcon
	live = Ui.icon(liveIcon, {
		Name = "Live",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(22, 22),
		Visible = false,
		ZIndex = 40,
		Parent = track,
	})

	for _, p in Players:GetPlayers() do
		addHead(p)
	end
	Players.PlayerAdded:Connect(addHead)
	Players.PlayerRemoving:Connect(removeHead)
	State.changed:Connect(schedule)
	Hud.layoutChanged:Connect(place)
	place()

	RunService.RenderStepped:Connect(function()
		local d = RecordTower.live
		if d and root.Visible then
			live.Visible = true
			live.Position = UDim2.new(0, BAR_X + BAR_W / 2, 1 - Rules.towerFrac(MARKS, d), 0)
		elseif live.Visible then
			live.Visible = false
		end
	end)
end

return RecordTower
