--[[
	Map: os 5 mundos montados por código a partir do kit 3D (Kit.build: modelo importado ou
	placeholder limpo). Chão de Terrain, calçadão, terrenos de escavação, quiosques, ovos,
	portal, placares e cenário de cada mundo.

	Caminho de cada mundo (eixo -Z, o jogador nasce olhando pra frente):
	  nascer (z +92) -> terrenos de escavação dos dois lados do calçadão (8 por mundo) ->
	  quiosque de VENDER (esquerda) e LOJA (direita) -> ovo e pet limitado -> portal (z -140).
	  Atrás do nascer: placares e o portal de volta.

	Tags da base: GdevSpawn, GdevSell, GdevShop, GdevEgg, GdevPortal, GdevBoard, GdevLimited.
	Cada terreno (slot 1..8) tem paredes com a cor de cada camada, moldura, fundo, tampa (quando
	ninguém está usando) e uma plaquinha com o dono e o botão "Areia nova".
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local DigRules = require(ReplicatedStorage.Shared.DigRules)
local Kit = require(ReplicatedStorage.Shared.Kit)

local Config = GameApi.config()
local D = Config.Dig

local Map = {}

Map.WORLD_GAP = 1000 -- distância entre os mundos no eixo X (múltiplo de 4: grade do Terrain)
Map.PLOT_X = 28 -- centro dos terrenos (esquerda -28, direita +28)
Map.PLOT_Z = { 44, 12, -20, -52 }
Map.SPAWN_Z = 92
Map.KIOSK_Z = -88
Map.KIOSK_X = 26
Map.EGG_Z = -114
Map.PORTAL_Z = -142
Map.BACK_Z = 122
Map.BOUNDS = { x = 120, zMin = -168, zMax = 148 } -- múltiplos de 4 (grade do Terrain)

local B = D.BLOCK
local HALF = D.WIDTH * B / 2 -- metade da largura do buraco (12)
local DEPTH = DigRules.depthMax(Config)

-- cor da moldura, do caminho e tintas do quiosque por mundo
local THEME = {
	{ frame = Color3.fromRGB(176, 112, 64), frameMat = "Wood", kiosk = nil },
	{
		frame = Color3.fromRGB(196, 150, 100),
		frameMat = "Sandstone",
		kiosk = { Straw = { color = Color3.fromRGB(232, 190, 120) }, Wall = { color = Color3.fromRGB(230, 120, 70) } },
	},
	{
		frame = Color3.fromRGB(150, 205, 245),
		frameMat = "Ice",
		kiosk = { Straw = { color = Color3.fromRGB(245, 250, 255), material = "Snow" }, Wall = { color = Color3.fromRGB(90, 150, 230) } },
	},
	{
		frame = Color3.fromRGB(44, 34, 46),
		frameMat = "Basalt",
		kiosk = {
			Straw = { color = Color3.fromRGB(60, 50, 56) },
			StrawDark = { color = Color3.fromRGB(255, 120, 30), material = "Neon" },
			Wall = { color = Color3.fromRGB(200, 70, 40) },
		},
	},
	{
		frame = Color3.fromRGB(170, 175, 195),
		frameMat = "DiamondPlate",
		kiosk = {
			Straw = { color = Color3.fromRGB(220, 224, 236), material = "Metal" },
			Wall = { color = Color3.fromRGB(110, 80, 220) },
			Wood = { color = Color3.fromRGB(150, 155, 175), material = "Metal" },
		},
	},
}

export type PlotSlot = {
	world: number,
	slot: number,
	center: Vector3, -- meio do buraco no nível do chão
	cover: BasePart,
	post: BasePart,
	title: TextLabel,
	sub: TextLabel,
	prompt: ProximityPrompt,
}
Map.slots = {} :: { [number]: { [number]: PlotSlot } }

---------------------------------------------------------------------------
-- utilidades
---------------------------------------------------------------------------

local function part(parent: Instance, props: { [string]: any }): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function tag(inst: Instance, name: string, attrs: { [string]: any }?)
	for k, v in attrs or {} do
		inst:SetAttribute(k, v)
	end
	CollectionService:AddTag(inst, name)
end

local function material(name: string): Enum.Material
	local ok, m = pcall(function()
		return (Enum.Material :: any)[name]
	end)
	return if ok and m then m else Enum.Material.SmoothPlastic
end

function Map.origin(world: number): Vector3
	return Vector3.new((world - 1) * Map.WORLD_GAP, 0, 0)
end

-- meio do buraco do slot (1..4 à esquerda, 5..8 à direita), no nível do chão
function Map.plotCenter(world: number, slot: number): Vector3
	local side = if slot <= 4 then -1 else 1
	local row = (slot - 1) % 4 + 1
	return Map.origin(world) + Vector3.new(side * Map.PLOT_X, 0, Map.PLOT_Z[row])
end

-- onde o jogador nasce/chega no mundo (olhando pra frente: -Z)
function Map.spawnCFrame(world: number): CFrame
	local pos = Map.origin(world) + Vector3.new(0, 3.5, Map.SPAWN_Z)
	return CFrame.lookAt(pos, pos + Vector3.new(0, 0, -1))
end

-- de frente pro balcão de vender (um passo e vende)
function Map.sellCFrame(world: number): CFrame
	local pos = Map.origin(world) + Vector3.new(-(Map.KIOSK_X - 10), 3.5, Map.KIOSK_Z)
	return CFrame.lookAt(pos, pos + Vector3.new(-1, 0, 0))
end

local function billboard(parent: Instance, offset: Vector3, size: UDim2, lines: { { text: string, color: Color3, h: number } }): { TextLabel }
	local gui = Instance.new("BillboardGui")
	gui.Size = size
	gui.StudsOffsetWorldSpace = offset
	gui.MaxDistance = 140
	gui.LightInfluence = 0
	local labels = {}
	local y = 0
	for _, line in lines do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, line.h)
		t.Position = UDim2.fromScale(0, y)
		t.Font = Enum.Font.LuckiestGuy
		t.TextScaled = true
		t.TextColor3 = line.color
		t.Text = line.text
		local s = Instance.new("UIStroke")
		s.Thickness = 3
		s.Color = Color3.fromRGB(16, 16, 30)
		s.Parent = t
		t.Parent = gui
		y += line.h
		table.insert(labels, t)
	end
	gui.Parent = parent
	return labels
end

---------------------------------------------------------------------------
-- chão (Terrain), mar e limites
---------------------------------------------------------------------------

local TERRAIN_COLORS = {
	Sand = Color3.fromRGB(246, 222, 160),
	Sandstone = Color3.fromRGB(236, 186, 110),
	Snow = Color3.fromRGB(240, 248, 255),
	Basalt = Color3.fromRGB(70, 62, 66),
	Rock = Color3.fromRGB(176, 176, 190),
}

local function buildGround(world: number, folder: Instance)
	local terrain = workspace.Terrain
	local o = Map.origin(world)
	local dig = DigRules.worldDig(Config, world)
	local mat = material(dig.ground)
	local zCenter = (Map.BOUNDS.zMin + Map.BOUNDS.zMax) / 2
	local zSize = Map.BOUNDS.zMax - Map.BOUNDS.zMin
	terrain:FillBlock(CFrame.new(o + Vector3.new(0, -6, zCenter)), Vector3.new(Map.BOUNDS.x * 2, 12, zSize), mat)
	-- buracos dos terrenos (com a faixa da parede: 24 + 4 de cada lado)
	for slot = 1, D.SLOTS do
		local c = Map.plotCenter(world, slot)
		terrain:FillBlock(CFrame.new(c + Vector3.new(0, -6, 0)), Vector3.new(D.WIDTH * B + 8, 12, D.WIDTH * B + 8), Enum.Material.Air)
	end
	local seaEdge = Map.BOUNDS.x
	if world == 1 then
		-- mar do lado direito: água, fundo de areia e a rampinha da praia
		terrain:FillBlock(CFrame.new(o + Vector3.new(seaEdge + 160, -8, zCenter)), Vector3.new(320, 8, zSize + 200), Enum.Material.Water)
		terrain:FillBlock(CFrame.new(o + Vector3.new(seaEdge + 160, -14, zCenter)), Vector3.new(320, 4, zSize + 200), Enum.Material.Sand)
		terrain:FillWedge(
			CFrame.new(o + Vector3.new(seaEdge + 20, -6, zCenter)) * CFrame.Angles(0, math.rad(-90), 0),
			Vector3.new(zSize, 12, 40),
			Enum.Material.Sand
		)
	end
	-- paredes invisíveis (ninguém cai pro vazio)
	local far = if world == 1 then seaEdge + 300 else Map.BOUNDS.x
	local walls = {
		{ Vector3.new(-Map.BOUNDS.x - 2, 40, zCenter), Vector3.new(4, 100, zSize + 8) },
		{ Vector3.new(far + 2, 40, zCenter), Vector3.new(4, 100, zSize + 8) },
		{ Vector3.new((far - Map.BOUNDS.x) / 2, 40, Map.BOUNDS.zMin - 2), Vector3.new(far + Map.BOUNDS.x + 8, 100, 4) },
		{ Vector3.new((far - Map.BOUNDS.x) / 2, 40, Map.BOUNDS.zMax + 2), Vector3.new(far + Map.BOUNDS.x + 8, 100, 4) },
	}
	for _, w in walls do
		part(folder, { Name = "Bound", Position = o + w[1], Size = w[2], Transparency = 1, CanQuery = false })
	end
end

---------------------------------------------------------------------------
-- terrenos de escavação
---------------------------------------------------------------------------

local function buildPlot(world: number, slot: number, folder: Instance): PlotSlot
	local c = Map.plotCenter(world, slot)
	local theme = THEME[world] or THEME[1]
	local model = Instance.new("Model")
	model.Name = "Plot" .. slot
	model.Parent = folder
	local ring = HALF + 2 -- centro da parede (4 de espessura)
	-- paredes com a cor de cada camada (é o que aparece nas bordas do buraco)
	for li = 1, #D.Layers do
		local look = DigRules.layerLook(Config, world, (li - 1) * D.LAYER_DEPTH + 1)
		local h = D.LAYER_DEPTH * B
		local y = -(li - 0.5) * h
		local sides = {
			{ Vector3.new(0, y, -ring), Vector3.new(2 * ring + 4, h, 4) },
			{ Vector3.new(0, y, ring), Vector3.new(2 * ring + 4, h, 4) },
			{ Vector3.new(-ring, y, 0), Vector3.new(4, h, 2 * HALF) },
			{ Vector3.new(ring, y, 0), Vector3.new(4, h, 2 * HALF) },
		}
		for _, s in sides do
			local wall = part(model, { Name = "Wall", Position = c + s[1], Size = s[2], Color = look.color })
			Kit.material(wall, look.material, look.texture)
		end
	end
	-- moldura no nível do chão
	local frame = {
		{ Vector3.new(0, 0, -ring), Vector3.new(2 * ring + 4, 0.6, 4) },
		{ Vector3.new(0, 0, ring), Vector3.new(2 * ring + 4, 0.6, 4) },
		{ Vector3.new(-ring, 0, 0), Vector3.new(4, 0.6, 2 * HALF) },
		{ Vector3.new(ring, 0, 0), Vector3.new(4, 0.6, 2 * HALF) },
	}
	for _, f in frame do
		part(model, { Name = "Frame", Position = c + f[1], Size = f[2], Color = theme.frame, Material = material(theme.frameMat) })
	end
	-- fundo (rocha de baixo)
	part(model, {
		Name = "Bedrock",
		Position = c + Vector3.new(0, -DEPTH * B - 2, 0),
		Size = Vector3.new(2 * HALF, 4, 2 * HALF),
		Color = Color3.fromRGB(34, 30, 40),
		Material = Enum.Material.Basalt,
	})
	-- tampa: areia lisa quando ninguém está cavando aqui
	local top = DigRules.layerLook(Config, world, 1)
	local cover = part(model, {
		Name = "Cover",
		Position = c + Vector3.new(0, -B / 2, 0),
		Size = Vector3.new(2 * HALF, B, 2 * HALF),
		Color = top.color,
	})
	Kit.material(cover, top.material, top.texture)
	-- plaquinha no canto do lado do calçadão
	local side = if slot <= 4 then 1 else -1
	local postPos = c + Vector3.new(side * (ring + 1), 2.6, ring - 1)
	local post = part(model, {
		Name = "Post",
		Position = postPos,
		Size = Vector3.new(0.6, 5.2, 0.6),
		Color = theme.frame,
		Material = material(theme.frameMat),
	})
	local labels = billboard(post, Vector3.new(0, 4.6, 0), UDim2.fromScale(9, 3), {
		{ text = "FREE PLOT", color = Color3.new(1, 1, 1), h = 0.58 },
		{ text = "", color = Color3.fromRGB(255, 215, 60), h = 0.42 },
	})
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Refill"
	prompt.ObjectText = "New Sand"
	prompt.HoldDuration = 0.6
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = post
	return {
		world = world,
		slot = slot,
		center = c,
		cover = cover,
		post = post,
		title = labels[1],
		sub = labels[2],
		prompt = prompt,
	}
end

-- abre (alguém cavando: a tampa some) ou fecha o terreno
function Map.setPlotOpen(world: number, slot: number, open: boolean)
	local s = Map.slots[world] and Map.slots[world][slot]
	if not s then
		return
	end
	s.cover.Transparency = if open then 1 else 0
	s.cover.CanCollide = not open
	s.cover.CanQuery = not open
	s.prompt.Enabled = open
end

function Map.setPlotSign(world: number, slot: number, title: string, sub: string)
	local s = Map.slots[world] and Map.slots[world][slot]
	if s then
		s.title.Text = title
		s.sub.Text = sub
	end
end

---------------------------------------------------------------------------
-- pontos da base: nascer, vender, loja, ovos, portal, placares, limitado
---------------------------------------------------------------------------

local function buildPath(world: number, folder: Instance)
	local o = Map.origin(world)
	local zFrom, zTo = Map.BACK_Z - 8, Map.PORTAL_Z + 8
	local dig = DigRules.worldDig(Config, world)
	if dig.path == "Boardwalk" then
		-- calçadão de ondas: placas de 16x16 que emendam
		local z = zFrom
		while z >= zTo do
			Kit.build("Beach_Boardwalk", {
				cframe = CFrame.new(o + Vector3.new(0, 0.02, z)),
				collide = true,
				parent = folder,
			})
			z -= 16
		end
	else
		local len = zFrom - zTo + 16
		part(folder, {
			Name = "Path",
			Position = o + Vector3.new(0, 0.1, (zFrom + zTo) / 2),
			Size = Vector3.new(16, 0.4, len),
			Color = dig.path,
			Material = Enum.Material.Slate,
		})
	end
end

local function buildKiosk(world: number, folder: Instance, side: number, kind: string)
	local o = Map.origin(world)
	local theme = THEME[world] or THEME[1]
	local paint = table.clone(theme.kiosk or {})
	if kind == "shop" then
		paint.Wall = { color = Color3.fromRGB(70, 200, 100) }
	end
	-- frente do quiosque virada pro calçadão
	local pos = o + Vector3.new(side * (Map.KIOSK_X + 4), 0, Map.KIOSK_Z)
	Kit.build("Beach_Kiosk", {
		cframe = CFrame.new(pos) * CFrame.Angles(0, math.rad(if side < 0 then -90 else 90), 0),
		height = 12,
		paint = paint,
		collide = true,
		parent = folder,
	})
	-- área do balcão (encostar vende / abre a loja)
	local hit = part(folder, {
		Name = if kind == "sell" then "SellCounter" else "ShopCounter",
		Position = o + Vector3.new(side * (Map.KIOSK_X - 6), 4, Map.KIOSK_Z),
		Size = Vector3.new(4, 8, 14),
		Transparency = 1,
		CanCollide = false,
	})
	if kind == "sell" then
		tag(hit, "GdevSell", { World = world })
	else
		tag(hit, "GdevShop", { World = world, Tab = "Upgrades" })
	end
	billboard(hit, Vector3.new(side * 10, 13, 0), UDim2.fromScale(12, 4), {
		{
			text = if kind == "sell" then "💰 SELL" else "🛒 SHOP",
			color = if kind == "sell" then Color3.fromRGB(255, 215, 60) else Color3.fromRGB(110, 240, 130),
			h = 1,
		},
	})
end

local function buildEgg(world: number, folder: Instance)
	local o = Map.origin(world)
	for _, egg in Config.Eggs do
		if (egg.world or 1) == world then
			local base = o + Vector3.new(-16, 0, Map.EGG_Z)
			local pedestal = part(folder, {
				Name = egg.id,
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(2, 9, 9),
				CFrame = CFrame.new(base + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
				Color = Config.Worlds[world].color,
				Material = Enum.Material.Marble,
			})
			tag(pedestal, "GdevEgg", { World = world, Egg = egg.id })
			tag(pedestal, "GdevTarget", { World = world, Target = "Egg" })
			local model = Kit.build(egg.model, { cframe = CFrame.new(base + Vector3.new(0, 2, 0)), height = 7, parent = folder })
			if model and model.PrimaryPart then
				local light = Instance.new("PointLight")
				light.Color = egg.color
				light.Range = 14
				light.Brightness = 1.2
				light.Parent = model.PrimaryPart
			end
			billboard(pedestal, Vector3.new(0, 10.5, 0), UDim2.fromScale(12, 3.6), {
				{ text = egg.icon .. " " .. egg.name, color = Color3.new(1, 1, 1), h = 0.55 },
				{ text = "🪙 " .. tostring(egg.price), color = Color3.fromRGB(255, 215, 60), h = 0.45 },
			})
		end
	end
end

local function buildLimited(folder: Instance)
	for k, lim in Config.Limited do
		local pet = Config._petById[lim.pet]
		local base = Map.origin(1) + Vector3.new(16 + (k - 1) * 12, 0, Map.EGG_Z)
		local pedestal = part(folder, {
			Name = "Limited_" .. lim.id,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(2, 9, 9),
			CFrame = CFrame.new(base + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(255, 205, 60),
			Material = Enum.Material.Foil,
		})
		tag(pedestal, "GdevLimited", { World = 1, Limited = lim.id })
		if pet then
			Kit.build(pet.model, {
				cframe = CFrame.new(base + Vector3.new(0, 2, 0)) * CFrame.Angles(0, math.rad(180), 0),
				height = 6,
				paint = pet.paint,
				parent = folder,
			})
		end
	end
end

local function buildPortal(world: number, folder: Instance, target: number, z: number)
	local o = Map.origin(world)
	local def = Config.Worlds[target]
	local color = def.color
	local dark = Color3.new(color.R * 0.6, color.G * 0.6, color.B * 0.6)
	local pos = o + Vector3.new(0, 0, z)
	Kit.build("Desert_RuinArch", {
		cframe = CFrame.new(pos),
		height = 20,
		paint = {
			Stone = { color = color },
			StoneDark = { color = dark },
			Glyph = { color = Color3.new(1, 1, 1), material = "Neon" },
			Sand = { color = dark },
		},
		collide = true,
		parent = folder,
	})
	local plane = part(folder, {
		Name = "Portal" .. target,
		Position = pos + Vector3.new(0, 8, 0),
		Size = Vector3.new(8.5, 14, 0.6),
		Color = color,
		Material = Enum.Material.Neon,
		Transparency = 0.35,
		CanCollide = false,
	})
	tag(plane, "GdevPortal", { World = target })
	-- alvo das setas do tutorial numa peça à parte: no portal, World é o DESTINO
	local anchor = part(folder, {
		Name = "PortalTarget" .. target,
		Position = pos + Vector3.new(0, 1, 0),
		Size = Vector3.one,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
	})
	tag(anchor, "GdevTarget", { World = world, Target = "Portal" })
	local swirl = Instance.new("ParticleEmitter")
	swirl.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	swirl.LightEmission = 1
	swirl.Size = NumberSequence.new(0.6, 0)
	swirl.Rate = 12
	swirl.Lifetime = NumberRange.new(1, 1.6)
	swirl.Speed = NumberRange.new(1, 3)
	swirl.SpreadAngle = Vector2.new(180, 180)
	swirl.Parent = plane
end

local function buildBoards(world: number, folder: Instance)
	local o = Map.origin(world)
	for k, b in Config.Leaderboards.boards do
		local left = k <= 2
		local z = Map.SPAWN_Z + (if k % 2 == 1 then 10 else -8)
		local x = if left then -22 else 22
		local board = part(folder, {
			Name = "Board_" .. b.key,
			Size = Vector3.new(14, 10, 1),
			CFrame = CFrame.new(o + Vector3.new(x, 7, z)) * CFrame.Angles(0, math.rad(if left then -90 else 90), 0),
			Color = Color3.fromRGB(40, 40, 60),
		})
		tag(board, "GdevBoard", { Board = b.key })
		local theme = THEME[world] or THEME[1]
		for _, dx in { -5.5, 5.5 } do
			part(folder, {
				Name = "BoardLeg",
				Size = Vector3.new(0.8, 12, 0.8),
				CFrame = board.CFrame * CFrame.new(dx, -1, 0.8),
				Color = theme.frame,
				Material = material(theme.frameMat),
			})
		end
	end
end

---------------------------------------------------------------------------
-- cenário (espalhado fora do caminho, dos terrenos e dos pontos da base)
---------------------------------------------------------------------------

local KEEP_OUT = {
	{ -12, 12, -150, 150 }, -- calçadão
	{ -48, -8, -72, 64 }, -- terrenos da esquerda
	{ 8, 48, -72, 64 }, -- terrenos da direita
	{ -48, 48, -100, -76 }, -- quiosques
	{ -30, 30, -126, -100 }, -- ovo e limitado
	{ -16, 16, -156, -128 }, -- portal
	{ -32, 32, 76, 108 }, -- nascer e placares
	{ -16, 16, 108, 136 }, -- portal de volta
}

local function free(x: number, z: number, r: number, placed: { Vector3 }): boolean
	for _, k in KEEP_OUT do
		if x + r > k[1] and x - r < k[2] and z + r > k[3] and z - r < k[4] then
			return false
		end
	end
	for _, p in placed do
		if (Vector3.new(x, 0, z) - p).Magnitude < r + p.Y then
			return false
		end
	end
	return math.abs(x) < Map.BOUNDS.x - r and z > Map.BOUNDS.zMin + r and z < Map.BOUNDS.zMax - r
end

-- { grupo, quantos, altura mín, altura máx, raio livre, x mín (|x|), y }
local SCENERY = {
	{
		{ "Beach_Palm", 16, 16, 24, 6 },
		{ "Beach_Umbrella", 8, 7, 8, 5, 60 },
		{ "Beach_Chair", 10, 2.6, 3, 2.5, 60 },
		{ "Beach_SandCastle", 5, 5, 8, 4 },
	},
	{
		{ "Desert_Saguaro", 14, 10, 18, 5 },
		{ "Desert_PricklyPear", 10, 5, 7, 4 },
		{ "Desert_RuinColumn", 8, 12, 20, 4 },
		{ "Desert_Rock", 10, 4, 9, 6 },
	},
	{
		{ "Ice_Pine", 18, 14, 24, 6 },
		{ "Ice_Crystals", 10, 6, 11, 4 },
		{ "Ice_Igloo", 3, 9, 10, 8 },
		{ "Ice_Rock", 8, 4, 7, 4 },
		{ "Ice_Snowman", 5, 6, 8, 3 },
	},
	{
		{ "Volcano_Mini", 5, 30, 46, 22, 70 },
		{ "Volcano_LavaRock", 12, 4, 8, 4 },
		{ "Volcano_Obsidian", 10, 6, 10, 4 },
		{ "Volcano_DeadTree", 10, 8, 12, 4 },
		{ "Volcano_LavaPool", 6, 1.5, 2, 9 },
	},
	{
		{ "Moon_Crater", 8, 2.5, 3.5, 14 },
		{ "Moon_Rocks", 12, 4, 7, 5 },
		{ "Moon_Rover", 3, 6, 7, 6 },
		{ "Moon_Dome", 4, 12, 16, 12, 60 },
		{ "Moon_Dish", 3, 14, 18, 6, 60 },
	},
}

local function buildScenery(world: number, folder: Instance)
	local o = Map.origin(world)
	local rng = Random.new(world * 7919)
	local placed: { Vector3 } = {} -- X, Z = lugar; Y = raio
	for _, item in SCENERY[world] or {} do
		local group, count, hMin, hMax, radius, xMin = item[1], item[2], item[3], item[4], item[5], item[6] or 0
		local done, tries = 0, 0
		while done < count and tries < count * 60 do
			tries += 1
			local x = rng:NextNumber(-Map.BOUNDS.x + 4, Map.BOUNDS.x - 4)
			local z = rng:NextNumber(Map.BOUNDS.zMin + 4, Map.BOUNDS.zMax - 4)
			if math.abs(x) >= xMin and free(x, z, radius, placed) then
				done += 1
				table.insert(placed, Vector3.new(x, radius, z))
				Kit.build(group, {
					cframe = CFrame.new(o + Vector3.new(x, 0, z)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0),
					height = rng:NextNumber(hMin, hMax),
					collide = radius >= 4,
					parent = folder,
				})
			end
		end
	end
	-- praia: guarda-sóis com cadeiras na beira do mar
	if world == 1 then
		for i = 1, 5 do
			local z = -110 + i * 42
			local x = Map.BOUNDS.x - 10
			Kit.build("Beach_Umbrella", { cframe = CFrame.new(o + Vector3.new(x, 0, z)), height = 8, parent = folder })
			for _, dz in { -2.2, 2.2 } do
				Kit.build("Beach_Chair", {
					cframe = CFrame.new(o + Vector3.new(x - 3, 0, z + dz)) * CFrame.Angles(0, math.rad(-90), 0),
					height = 3,
					parent = folder,
				})
			end
		end
	end
end

---------------------------------------------------------------------------

local built = false

function Map.build()
	if built then
		return
	end
	built = true
	local root = Instance.new("Folder")
	root.Name = "Worlds"
	root.Parent = workspace
	local terrain = workspace.Terrain
	for name, color in TERRAIN_COLORS do
		pcall(function()
			terrain:SetMaterialColor((Enum.Material :: any)[name], color)
		end)
	end
	terrain.WaterColor = Color3.fromRGB(40, 200, 210)
	terrain.WaterTransparency = 0.6
	terrain.WaterWaveSize = 0.15
	for world = 1, #Config.Worlds do
		local folder = Instance.new("Folder")
		folder.Name = "World" .. world
		folder.Parent = root
		local o = Map.origin(world)
		buildGround(world, folder)
		buildPath(world, folder)
		local spawn = part(folder, {
			Name = "Spawn",
			Position = o + Vector3.new(0, 0.5, Map.SPAWN_Z),
			Size = Vector3.new(12, 1, 12),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
		})
		tag(spawn, "GdevSpawn", { World = world })
		Map.slots[world] = {}
		local plots = Instance.new("Folder")
		plots.Name = "Plots"
		plots.Parent = folder
		for slot = 1, D.SLOTS do
			Map.slots[world][slot] = buildPlot(world, slot, plots)
		end
		buildKiosk(world, folder, -1, "sell")
		buildKiosk(world, folder, 1, "shop")
		buildEgg(world, folder)
		if world == 1 then
			buildLimited(folder)
		end
		if Config.Worlds[world + 1] then
			buildPortal(world, folder, world + 1, Map.PORTAL_Z)
		end
		if world > 1 then
			buildPortal(world, folder, world - 1, Map.BACK_Z)
		end
		buildBoards(world, folder)
		buildScenery(world, folder)
	end
end

return Map
