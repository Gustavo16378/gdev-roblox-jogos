--[[
	Map: os 5 mundos montados por código a partir do kit 3D (Kit.luau). Cada mundo é um corpo d'água
	(bacia com o fundo em degraus, ver shared/Water.luau) no meio de uma praça.

	Caminho de cada mundo (o jogador nasce olhando pra água):
	  spawn (sul) -> bacia (aspirar) -> bomba à direita (vender) -> loja à esquerda -> ovos -> portal
	Tags da base: GdevSpawn, GdevSell, GdevShop, GdevEgg, GdevPortal, GdevBoard, GdevLimited,
	GdevTarget (Target = "Water" na borda da água, pras setas do tutorial).
	Tags do jogo: AsoWater / AsoWaterTop (água que o cliente abaixa), AsoLootSpot (lugar de cada coisa
	do fundo: o cliente desenha), AsoFloat (boia que desce com a água), AsoPump (roda que gira).

	Mundo w fica em x = (w - 1) * WORLD_GAP. A bacia tem a borda sul em z = BASIN_SOUTH.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Water = require(ReplicatedStorage.Shared.Water)
local Kit = require(ReplicatedStorage.Shared.Kit)

local Config = GameApi.config()

local Map = {}

Map.WORLD_GAP = Config.Water.WORLD_GAP
Map.BASIN_SOUTH = Config.Water.BASIN_SOUTH -- z da borda sul (rasa) da bacia
Map.SPAWN_Z = 66
Map.PLAZA_Z = 28 -- linha da bomba e da loja
Map.basins = {} :: { [number]: { center: Vector3, hx: number, hz: number, basin: any } }

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- cara de cada mundo: chão, deck, parede da bacia
local THEMES = {
	{ ground = rgb(110, 200, 95), groundMat = Enum.Material.Grass, deck = rgb(240, 236, 226), deckMat = Enum.Material.Concrete,
		wall = rgb(120, 215, 250), wallMat = Enum.Material.SmoothPlastic, floorMat = Enum.Material.SmoothPlastic, path = rgb(250, 220, 170), tiles = true },
	{ ground = rgb(95, 190, 105), groundMat = Enum.Material.Grass, deck = rgb(235, 225, 205), deckMat = Enum.Material.Concrete,
		wall = rgb(90, 190, 245), wallMat = Enum.Material.SmoothPlastic, floorMat = Enum.Material.SmoothPlastic, path = rgb(255, 235, 200), tiles = true },
	{ ground = rgb(255, 225, 160), groundMat = Enum.Material.Sand, deck = rgb(255, 245, 230), deckMat = Enum.Material.SmoothPlastic,
		wall = rgb(255, 190, 120), wallMat = Enum.Material.SmoothPlastic, floorMat = Enum.Material.SmoothPlastic, path = rgb(120, 210, 255) },
	{ ground = rgb(95, 165, 80), groundMat = Enum.Material.Grass, deck = rgb(150, 110, 70), deckMat = Enum.Material.WoodPlanks,
		wall = rgb(120, 100, 75), wallMat = Enum.Material.Ground, floorMat = Enum.Material.Ground, path = rgb(190, 160, 115) },
	{ ground = rgb(240, 220, 170), groundMat = Enum.Material.Sand, deck = rgb(230, 210, 160), deckMat = Enum.Material.Sand,
		wall = rgb(170, 150, 120), wallMat = Enum.Material.Slate, floorMat = Enum.Material.Sand, path = rgb(250, 235, 200) },
}

local function part(parent: Instance, props: { [string]: any }): Part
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

-- peça invisível (zona de venda, alvo, lugar de coisa do fundo)
local function marker(parent: Instance, name: string, size: Vector3, pos: Vector3): Part
	return part(parent, {
		Name = name,
		Size = size,
		Position = pos,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	})
end

local function tag(inst: Instance, name: string, attrs: { [string]: any }?)
	for k, v in attrs or {} do
		inst:SetAttribute(k, v)
	end
	CollectionService:AddTag(inst, name)
end

-- placa flutuante (nome da bomba, da loja, do ovo)
local function sign(adornee: Instance, lines: { string }, color: Color3, height: number)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Sign"
	gui.Size = UDim2.fromScale(10, 1.8 * #lines)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.MaxDistance = 140
	gui.LightInfluence = 0
	for i, text in lines do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1 / #lines)
		t.Position = UDim2.fromScale(0, (i - 1) / #lines)
		t.Font = Enum.Font.LuckiestGuy
		t.TextScaled = true
		t.TextColor3 = if i == 1 then color else Color3.new(1, 1, 1)
		t.Text = text
		local s = Instance.new("UIStroke")
		s.Thickness = 3
		s.Color = Color3.fromRGB(16, 16, 30)
		s.Parent = t
		t.Parent = gui
	end
	gui.Parent = adornee
	return gui
end

---------------------------------------------------------------------------
-- chão com o buraco da bacia, deck, paredes, fundo em degraus e a água
---------------------------------------------------------------------------

local function buildBasin(w: number, origin: Vector3, folder: Folder, theme)
	local def = Water.def(Config, w)
	local basin = Water.basin(Config, w)
	local hx, hz = basin.size.x / 2, basin.size.z / 2
	local center = Water.center(Config, w)
	Map.basins[w] = { center = center, hx = hx, hz = hz, basin = basin }

	-- chão em volta (4 pedaços: o buraco da bacia fica no meio)
	local R = math.max(170, hx + 90)
	local north, south = center.Z - hz, center.Z + hz
	local zMin, zMax = origin.Z - R, origin.Z + R * 0.8
	local function slab(name: string, x0: number, x1: number, z0: number, z1: number, y: number, h: number, color: Color3, mat: Enum.Material)
		if x1 - x0 < 0.05 or z1 - z0 < 0.05 then
			return
		end
		part(folder, {
			Name = name,
			Size = Vector3.new(x1 - x0, h, z1 - z0),
			Position = Vector3.new((x0 + x1) / 2, y - h / 2, (z0 + z1) / 2),
			Color = color,
			Material = mat,
		})
	end
	local deck = 7
	local ox = origin.X
	-- deck (anel em volta da água) um pouquinho acima do chão
	slab("DeckN", ox - hx - deck, ox + hx + deck, north - deck, north, 0.15, 1, theme.deck, theme.deckMat)
	slab("DeckS", ox - hx - deck, ox + hx + deck, south, south + deck, 0.15, 1, theme.deck, theme.deckMat)
	slab("DeckW", ox - hx - deck, ox - hx, north, south, 0.15, 1, theme.deck, theme.deckMat)
	slab("DeckE", ox + hx, ox + hx + deck, north, south, 0.15, 1, theme.deck, theme.deckMat)
	-- chão (fora do deck)
	slab("GroundN", ox - R, ox + R, zMin, north - deck, 0, 4, theme.ground, theme.groundMat)
	slab("GroundS", ox - R, ox + R, south + deck, zMax, 0, 4, theme.ground, theme.groundMat)
	slab("GroundW", ox - R, ox - hx - deck, north - deck, south + deck, 0, 4, theme.ground, theme.groundMat)
	slab("GroundE", ox + hx + deck, ox + R, north - deck, south + deck, 0, 4, theme.ground, theme.groundMat)

	-- paredes de dentro (da borda até abaixo do fundo)
	local bottom = basin.deep - 3
	local wallH = 0 - bottom
	local wallY = bottom + wallH / 2
	local walls = {
		{ Vector3.new(basin.size.x + 2, wallH, 1), Vector3.new(ox, wallY, north - 0.5), Vector3.new(0, 0, 1) },
		{ Vector3.new(basin.size.x + 2, wallH, 1), Vector3.new(ox, wallY, south + 0.5), Vector3.new(0, 0, -1) },
		{ Vector3.new(1, wallH, basin.size.z), Vector3.new(ox - hx - 0.5, wallY, center.Z), Vector3.new(1, 0, 0) },
		{ Vector3.new(1, wallH, basin.size.z), Vector3.new(ox + hx + 0.5, wallY, center.Z), Vector3.new(-1, 0, 0) },
	}
	for i, wdef in walls do
		part(folder, { Name = "Wall" .. i, Size = wdef[1], Position = wdef[2], Color = theme.wall, Material = theme.wallMat })
	end
	-- azulejo do kit na faixa de cima das paredes (piscinas)
	if theme.tiles and Kit.has("PoolWall_Tile") then
		local tiles = Instance.new("Folder")
		tiles.Name = "Tiles"
		tiles.Parent = folder
		local function row(a: Vector3, b: Vector3, inward: Vector3)
			local len = (b - a).Magnitude
			local n = math.max(1, math.floor(len / 8 + 0.5))
			local scale = len / (n * 8)
			for k = 0, n - 1 do
				local p = a + (b - a) * ((k + 0.5) / n)
				Kit.place("PoolWall_Tile", tiles, p + Vector3.new(0, -6 * scale - 0.05, 0) + inward * 0.05, inward, { scale = scale })
			end
		end
		row(Vector3.new(ox - hx, 0, north), Vector3.new(ox + hx, 0, north), Vector3.new(0, 0, 1))
		row(Vector3.new(ox - hx, 0, south), Vector3.new(ox + hx, 0, south), Vector3.new(0, 0, -1))
		row(Vector3.new(ox - hx, 0, north), Vector3.new(ox - hx, 0, south), Vector3.new(1, 0, 0))
		row(Vector3.new(ox + hx, 0, north), Vector3.new(ox + hx, 0, south), Vector3.new(-1, 0, 0))
	end
	-- borda de pedra boleada em volta da água (piscinas)
	if theme.tiles and Kit.has("PoolEdge") then
		local edges = Instance.new("Folder")
		edges.Name = "Edges"
		edges.Parent = folder
		local function rim(a: Vector3, b: Vector3, inward: Vector3)
			local len = (b - a).Magnitude
			local n = math.max(1, math.floor(len / 8 + 0.5))
			for k = 0, n - 1 do
				local p = a + (b - a) * ((k + 0.5) / n) - inward * 0.6
				Kit.place("PoolEdge", edges, p + Vector3.new(0, 0.15, 0), inward, { scale = len / (n * 8) })
			end
		end
		rim(Vector3.new(ox - hx, 0, north), Vector3.new(ox + hx, 0, north), Vector3.new(0, 0, 1))
		rim(Vector3.new(ox - hx, 0, south), Vector3.new(ox + hx, 0, south), Vector3.new(0, 0, -1))
		rim(Vector3.new(ox - hx, 0, north), Vector3.new(ox - hx, 0, south), Vector3.new(1, 0, 0))
		rim(Vector3.new(ox + hx, 0, north), Vector3.new(ox + hx, 0, south), Vector3.new(-1, 0, 0))
	end

	-- fundo em degraus (do raso ao fundo); cada degrau é um bloco sólido até lá embaixo
	for i, strip in basin.strips do
		local z0, z1 = center.Z + strip.z0, center.Z + strip.z1
		local h = strip.h - bottom
		local shade = 1 - 0.06 * (i - 1) / math.max(1, #basin.strips - 1)
		part(folder, {
			Name = "Floor" .. i,
			Size = Vector3.new(basin.size.x, h, math.abs(z0 - z1)),
			Position = Vector3.new(ox, bottom + h / 2, (z0 + z1) / 2),
			Color = Color3.new(def.floor.R * shade, def.floor.G * shade, def.floor.B * shade),
			Material = theme.floorMat,
		})
	end

	-- água (o servidor deixa cheia; o cliente abaixa até o nível de cada jogador)
	local top = basin.top
	local waterH = top - (basin.deep - 0.05)
	local water = part(folder, {
		Name = "Water",
		Size = Vector3.new(basin.size.x - 0.02, waterH, basin.size.z - 0.02),
		Position = Vector3.new(ox, basin.deep - 0.05 + waterH / 2, center.Z),
		Color = def.water,
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.35,
		Reflectance = 0.05,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
	})
	tag(water, "AsoWater", { World = w })
	local surface = part(folder, {
		Name = "WaterTop",
		Size = Vector3.new(basin.size.x - 0.04, 0.12, basin.size.z - 0.04),
		Position = Vector3.new(ox, top - 0.06, center.Z),
		Color = def.water:Lerp(Color3.new(1, 1, 1), 0.35),
		Material = Enum.Material.Glass,
		Transparency = 0.25,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
	})
	tag(surface, "AsoWaterTop", { World = w })

	-- alvo das setas do tutorial: a borda rasa da água
	local target = marker(folder, "WaterTarget", Vector3.new(4, 1, 4), Vector3.new(ox, 0.6, south + 2))
	tag(target, "GdevTarget", { World = w, Target = "Water" })

	-- lugar de cada coisa do fundo (o cliente desenha e mostra quando a água baixa)
	local spots = Instance.new("Folder")
	spots.Name = "LootSpots"
	spots.Parent = folder
	for _, s in Water.spots(Config, w) do
		local m = marker(spots, "Spot" .. s.index, Vector3.new(1, 1, 1), Vector3.new(ox + s.x, s.h + 0.5, center.Z + s.z))
		tag(m, "AsoLootSpot", { World = w, Index = s.index, Kind = s.kind })
	end
	return center, basin
end

---------------------------------------------------------------------------
-- pontos da praça: bomba (venda), loja, ovos, portais, placares
---------------------------------------------------------------------------

local function buildPump(w: number, origin: Vector3, folder: Folder)
	local pos = origin + Vector3.new(26, 0, Map.PLAZA_Z)
	local facing = Vector3.new(-1, 0, 0) -- frente pro caminho do meio
	local tint = Config.Worlds[w].color
	local model = Kit.place("PumpStation", folder, pos, facing, { colors = { Body = tint }, collide = true })
	if model then
		model.Name = "PumpStation"
		local wheel = model:FindFirstChild("Wheel")
		if wheel then
			tag(wheel, "AsoPumpWheel", { World = w })
		end
		local glassWater = model:FindFirstChild("Water")
		if glassWater then
			tag(glassWater, "AsoPumpWater", { World = w })
		end
	end
	-- zona de venda: na frente da bomba (encostar vende; "E" também)
	local zone = marker(folder, "SellZone", Vector3.new(10, 5, 10), pos + facing * 8 + Vector3.new(0, 2.5, 0))
	zone.CanTouch = true
	tag(zone, "GdevSell", { World = w })
	-- anel no chão marcando onde vender (o Pad do kit já faz isso quando existe)
	if not model or model:GetAttribute("Placeholder") then
		part(folder, {
			Name = "SellRing",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.2, 9, 9),
			CFrame = CFrame.new(pos + facing * 8 + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			Color = Color3.fromRGB(110, 230, 255),
			Material = Enum.Material.Neon,
			Transparency = 0.35,
			CanCollide = false,
			CanQuery = false,
		})
	end
	local anchor = marker(folder, "PumpSign", Vector3.new(1, 1, 1), pos + Vector3.new(0, 11, 0))
	sign(anchor, { "💧 PUMP", "SELL WATER" }, Color3.fromRGB(110, 220, 255), 2)
end

local function buildShop(w: number, origin: Vector3, folder: Folder)
	local pos = origin + Vector3.new(-26, 0, Map.PLAZA_Z)
	local facing = Vector3.new(1, 0, 0)
	-- balcão + guarda-sol do kit + o bico em exposição (a loja vende bico e tanque)
	local counter = part(folder, {
		Name = "ShopCounter",
		Size = Vector3.new(4, 3.4, 10),
		Position = pos + Vector3.new(0, 1.7, 0),
		Color = Color3.fromRGB(70, 200, 110),
		Material = Enum.Material.SmoothPlastic,
	})
	part(folder, {
		Name = "ShopTop",
		Size = Vector3.new(4.6, 0.5, 10.6),
		Position = pos + Vector3.new(0, 3.65, 0),
		Color = Color3.fromRGB(255, 255, 255),
		Material = Enum.Material.SmoothPlastic,
	})
	tag(counter, "GdevShop", { World = w, Tab = "Upgrades" })
	Kit.place("Parasol", folder, pos + Vector3.new(-3, 0, 0), facing)
	local tools = Config.Gear.Tools
	local display = Kit.place(tools[math.min(#tools, 3 + 3 * (w - 1))], folder, pos + Vector3.new(0, 5.2, -2), Vector3.new(0, 0, 1), { origin = true })
	if display then
		tag(display, "AsoSpin", {})
	end
	local tank = Kit.place(if w >= 3 then "Tank_Large" elseif w == 2 then "Tank_Medium" else "Tank_Small", folder, pos + Vector3.new(0, 4.4, 2.5), facing, { origin = true })
	if tank then
		tag(tank, "AsoSpin", {})
	end
	local anchor = marker(folder, "ShopSign", Vector3.new(1, 1, 1), pos + Vector3.new(0, 9, 0))
	sign(anchor, { "🛒 SHOP", "Nozzles & Tanks" }, Color3.fromRGB(120, 240, 130), 2)
end

local function buildEggs(w: number, origin: Vector3, folder: Folder)
	local k = 0
	for _, egg in Config.Eggs do
		if (egg.world or 1) == w then
			local pos = origin + Vector3.new(-46 - k * 9, 0, Map.PLAZA_Z)
			k += 1
			local pedestal = part(folder, {
				Name = egg.id,
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(2, 7, 7),
				CFrame = CFrame.new(pos + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.pi / 2),
				Color = Color3.fromRGB(245, 245, 250),
				Material = Enum.Material.SmoothPlastic,
			})
			tag(pedestal, "GdevEgg", { World = w, Egg = egg.id })
			local model = Kit.place(egg.model, folder, pos + Vector3.new(0, 2, 0), Vector3.new(1, 0, 0), {
				height = 5,
				colors = { Shell = egg.color },
			})
			if model then
				tag(model, "AsoSpin", {})
			end
			local anchor = marker(folder, egg.id .. "Sign", Vector3.new(1, 1, 1), pos + Vector3.new(0, 8, 0))
			sign(anchor, { "🥚 " .. egg.name, Config.Currency.icon .. " " .. tostring(egg.price) }, egg.color, 1.5)
		end
	end
end

-- arco do portal: dois pilares, um aro e o disco brilhando (tag GdevPortal no disco)
local function buildPortal(folder: Folder, pos: Vector3, facing: Vector3, toWorld: number)
	local def = Config.Worlds[toWorld]
	local right = Vector3.new(-facing.Z, 0, facing.X)
	for _, side in { -1, 1 } do
		part(folder, {
			Name = "PortalPillar",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(14, 2, 2),
			CFrame = CFrame.new(pos + right * side * 7 + Vector3.new(0, 7, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			Color = Color3.fromRGB(250, 250, 255),
			Material = Enum.Material.SmoothPlastic,
		})
	end
	part(folder, {
		Name = "PortalTop",
		Size = Vector3.new(16, 1.6, 2.4),
		CFrame = CFrame.lookAt(pos + Vector3.new(0, 14.4, 0), pos + Vector3.new(0, 14.4, 0) + facing),
		Color = def.color,
		Material = Enum.Material.SmoothPlastic,
	})
	local disk = part(folder, {
		Name = "Portal_" .. def.id,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 12, 12),
		CFrame = CFrame.lookAt(pos + Vector3.new(0, 7, 0), pos + Vector3.new(0, 7, 0) + facing) * CFrame.Angles(0, math.pi / 2, 0),
		Color = def.color,
		Material = Enum.Material.Neon,
		Transparency = 0.3,
		CanCollide = false,
	})
	tag(disk, "GdevPortal", { World = toWorld })
end

-- caminho de piso claro ligando os pontos (spawn -> água, bomba <-> loja <-> ovos, até os portais)
local function buildPaths(origin: Vector3, folder: Folder, theme)
	local function path(a: Vector3, b: Vector3, width: number)
		local mid = (a + b) / 2
		local len = (b - a).Magnitude
		part(folder, {
			Name = "Path",
			Size = Vector3.new(width, 0.2, len + width),
			CFrame = CFrame.lookAt(Vector3.new(mid.X, 0.08, mid.Z), Vector3.new(b.X, 0.08, b.Z)),
			Color = theme.path,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
		})
	end
	local o = origin
	local z = Map.BASIN_SOUTH + 7
	path(o + Vector3.new(0, 0, Map.SPAWN_Z), o + Vector3.new(0, 0, z), 8)
	path(o + Vector3.new(-56, 0, Map.PLAZA_Z), o + Vector3.new(26, 0, Map.PLAZA_Z), 6)
	path(o + Vector3.new(-56, 0, Map.PLAZA_Z), o + Vector3.new(-56, 0, 54), 6)
	path(o + Vector3.new(56, 0, Map.PLAZA_Z), o + Vector3.new(26, 0, Map.PLAZA_Z), 6)
	path(o + Vector3.new(56, 0, Map.PLAZA_Z), o + Vector3.new(56, 0, 54), 6)
end

---------------------------------------------------------------------------
-- enfeites de cada mundo (só com o kit; sem kit a praça fica limpa)
---------------------------------------------------------------------------

local function floats(folder: Folder, w: number, center: Vector3, hx: number, hz: number, list: { { number } }, group: string)
	for _, xz in list do
		local pos = center + Vector3.new(xz[1] * hx, 0, xz[2] * hz)
		local model = Kit.place(group, folder, pos, Vector3.new(0, 0, -1))
		if model then
			tag(model, "AsoFloat", { World = w, X = pos.X, Z = pos.Z })
		end
	end
end

local DECOR: { [number]: (Folder, Vector3, number, number, Vector3) -> () } = {
	[1] = function(f, c, hx, hz, o)
		Kit.place("Parasol", f, c + Vector3.new(-hx - 3.5, 0.15, -hz + 3), Vector3.new(1, 0, 0))
		Kit.place("Parasol", f, c + Vector3.new(hx + 3.5, 0.15, -hz + 3), Vector3.new(-1, 0, 0))
		Kit.place("PoolLadder", f, c + Vector3.new(-hx + 3, 0.15, hz), Vector3.new(0, 0, -1), { origin = true })
		Kit.place("PoolLadder", f, c + Vector3.new(hx - 3, 0.15, -hz), Vector3.new(0, 0, 1), { origin = true })
		floats(f, 1, c, hx, hz, { { -0.5, 0.3 }, { 0.45, -0.4 } }, "PoolFloat")
		Kit.place("Lounger", f, o + Vector3.new(-14, 0.05, 48), Vector3.new(1, 0, 0))
	end,
	[2] = function(f, c, hx, hz, _o)
		Kit.place("DivingBoard", f, c + Vector3.new(0, 0.15, -hz - 3), Vector3.new(0, 0, 1))
		Kit.place("LifeguardChair", f, c + Vector3.new(hx + 3.5, 0.15, 0), Vector3.new(-1, 0, 0))
		for k = 0, 3 do
			Kit.place("Lounger", f, c + Vector3.new(-hx - 3.5, 0.15, -hz + 5 + k * 6), Vector3.new(1, 0, 0))
		end
		Kit.place("Parasol", f, c + Vector3.new(-hx - 3.5, 0.15, hz - 2), Vector3.new(1, 0, 0))
		Kit.place("PoolLadder", f, c + Vector3.new(hx - 4, 0.15, hz), Vector3.new(0, 0, -1), { origin = true })
		floats(f, 2, c, hx, hz, { { -0.6, 0.2 }, { 0.3, -0.5 }, { 0.6, 0.5 } }, "PoolFloat")
	end,
	[3] = function(f, c, hx, hz, _o)
		Kit.place("WaterCastle", f, c + Vector3.new(0, 0, -hz - 14), Vector3.new(0, 0, 1))
		Kit.place("SlideShort", f, c + Vector3.new(-hx - 8, 0, -hz * 0.4), Vector3.new(1, 0, 0))
		Kit.place("SlideShort", f, c + Vector3.new(hx + 8, 0, -hz * 0.4), Vector3.new(-1, 0, 0))
		Kit.place("Parasol", f, c + Vector3.new(-hx - 3.5, 0.15, hz - 3), Vector3.new(1, 0, 0))
		Kit.place("Parasol", f, c + Vector3.new(hx + 3.5, 0.15, hz - 3), Vector3.new(-1, 0, 0))
		floats(f, 3, c, hx, hz, { { -0.6, 0.3 }, { 0, -0.3 }, { 0.55, 0.45 }, { 0.4, -0.7 } }, "PoolFloat")
	end,
	[4] = function(f, c, hx, hz, _o)
		Kit.place("Pier", f, c + Vector3.new(hx * 0.45, 0.15, hz - 2), Vector3.new(0, 0, -1), { collide = true, origin = true })
		local rng = Random.new(44)
		for k = 0, 9 do
			local a = k / 10 * math.pi * 2
			local p = c + Vector3.new(math.cos(a) * (hx + 5), 0.15, math.sin(a) * (hz + 5))
			if not (math.abs(p.X - c.X) < 12 and p.Z > c.Z) then -- caminho livre na borda sul
				Kit.place(if k % 2 == 0 then "LakeRocks" else "Reeds", f, p, Vector3.new(c.X - p.X, 0, c.Z - p.Z), { scale = rng:NextNumber(1, 1.6) })
			end
		end
		floats(f, 4, c, hx, hz, { { -0.55, 0.1 }, { -0.2, -0.5 }, { 0.6, -0.2 }, { 0.25, 0.4 } }, "LilyPads")
	end,
	[5] = function(f, c, hx, hz, _o)
		Kit.place("Lighthouse", f, c + Vector3.new(hx + 14, 0, -hz + 6), Vector3.new(-1, 0, 0), { scale = 1.5 })
		local rng = Random.new(55)
		for k = 0, 13 do
			local a = k / 14 * math.pi * 2
			local p = c + Vector3.new(math.cos(a) * (hx + 6), 0.4, math.sin(a) * (hz + 6))
			if not (math.abs(p.X - c.X) < 14 and p.Z > c.Z) then
				Kit.place("OceanRock", f, p, Vector3.new(c.X - p.X, 0, c.Z - p.Z), { scale = rng:NextNumber(1, 1.8) })
			end
		end
		-- corais no fundo: aparecem quando a água baixa
		local basin = Water.basin(Config, 5)
		for k = 1, 16 do
			local strip = basin.strips[1 + (k * 3) % #basin.strips]
			local x = rng:NextNumber(-hx + 6, hx - 6)
			local z = rng:NextNumber(math.min(strip.z0, strip.z1) + 2, math.max(strip.z0, strip.z1) - 2)
			Kit.place("Coral", f, Vector3.new(c.X + x, strip.h, c.Z + z), Vector3.new(rng:NextNumber(-1, 1), 0, -1), { scale = rng:NextNumber(0.9, 1.5) })
		end
	end,
}

---------------------------------------------------------------------------

local function buildWorld(w: number)
	local origin = Vector3.new((w - 1) * Map.WORLD_GAP, 0, 0)
	local theme = THEMES[w] or THEMES[1]
	local folder = Instance.new("Folder")
	folder.Name = "World" .. w .. "_" .. Config.Worlds[w].id
	folder.Parent = workspace

	local center, basin = buildBasin(w, origin, folder, theme)
	buildPaths(origin, folder, theme)

	-- spawn (no mundo 1 é um SpawnLocation de verdade: o Roblox já nasce aqui)
	local spawnProps = {
		Name = "Spawn",
		Size = Vector3.new(10, 0.4, 10),
		Position = origin + Vector3.new(0, 0.2, Map.SPAWN_Z),
		Color = Color3.fromRGB(255, 255, 255),
		Material = Enum.Material.SmoothPlastic,
	}
	local spawn: BasePart
	if w == 1 then
		local s = Instance.new("SpawnLocation")
		s.Anchored = true
		s.Neutral = true
		s.Duration = 0
		s.TopSurface = Enum.SurfaceType.Smooth
		for k, v in spawnProps do
			(s :: any)[k] = v
		end
		s.Parent = folder
		spawn = s
	else
		spawn = part(folder, spawnProps)
	end
	tag(spawn, "GdevSpawn", { World = w })

	buildPump(w, origin, folder)
	buildShop(w, origin, folder)
	buildEggs(w, origin, folder)
	-- portal pro próximo mundo (esquerda, depois dos ovos) e de volta (direita, depois da bomba)
	if Config.Worlds[w + 1] then
		buildPortal(folder, origin + Vector3.new(-56, 0, 56), Vector3.new(0, 0, -1), w + 1)
	end
	if w > 1 then
		buildPortal(folder, origin + Vector3.new(56, 0, 56), Vector3.new(0, 0, -1), w - 1)
	end

	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	decor.Parent = folder
	local fn = DECOR[w]
	if fn then
		fn(decor, center, basin.size.x / 2, basin.size.z / 2, origin)
	end
	return origin, folder, center, basin
end

function Map.build()
	for w in Config.Worlds do
		local origin, folder, center, basin = buildWorld(w)
		if w == 1 then
			-- placares atrás da piscina (dá pra ler do spawn) e o pedestal do limitado
			local north = center.Z - basin.size.z / 2 - 16
			for k, b in Config.Leaderboards.boards do
				local x = origin.X + (k - (#Config.Leaderboards.boards + 1) / 2) * 17
				local board = part(folder, {
					Name = "Board_" .. b.key,
					Size = Vector3.new(15, 11, 1),
					CFrame = CFrame.lookAt(Vector3.new(x, 8, north), Vector3.new(x, 8, north + 10)),
					Color = Color3.fromRGB(40, 44, 70),
				})
				tag(board, "GdevBoard", { Board = b.key })
				for _, side in { -1, 1 } do
					part(folder, {
						Name = "BoardPost",
						Size = Vector3.new(0.8, 3, 0.8),
						Position = Vector3.new(x + side * 6, 1.5, north),
						Color = Color3.fromRGB(230, 230, 240),
					})
				end
			end
			for k, lim in Config.Limited do
				local pos = origin + Vector3.new(-46, 0, Map.PLAZA_Z + 14 + (k - 1) * 9)
				local pedestal = part(folder, {
					Name = "Limited_" .. lim.id,
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(2.4, 7, 7),
					CFrame = CFrame.new(pos + Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
					Color = Color3.fromRGB(255, 215, 70),
					Material = Enum.Material.SmoothPlastic,
				})
				tag(pedestal, "GdevLimited", { World = 1, Limited = lim.id })
				local pet = Kit.place("Pet_" .. lim.pet, folder, pos + Vector3.new(0, 2.4, 0), Vector3.new(1, 0, 0), { height = 4 })
				if pet then
					tag(pet, "AsoSpin", {})
				end
			end
		end
	end
end

-- a bacia do mundo w no espaço do mapa (pra conferir distância no servidor)
function Map.basinOf(w: number)
	return Map.basins[w]
end

-- distância horizontal do ponto até a água do mundo w (0 = em cima da água)
function Map.distanceToWater(w: number, pos: Vector3): number
	local b = Map.basins[w]
	if not b then
		return math.huge
	end
	local dx = math.max(0, math.abs(pos.X - b.center.X) - b.hx)
	local dz = math.max(0, math.abs(pos.Z - b.center.Z) - b.hz)
	return math.sqrt(dx * dx + dz * dz)
end

-- posição de uma coisa do fundo no mapa
function Map.spotPosition(w: number, spot): Vector3?
	local b = Map.basins[w]
	if not b then
		return nil
	end
	return Vector3.new(b.center.X + spot.x, spot.h, b.center.Z + spot.z)
end

return Map
