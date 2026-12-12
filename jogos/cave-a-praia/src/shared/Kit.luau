--[[
	Kit: monta os modelos 3D do kit (assets/, Blender) pelo nome.

	1. Importado: o FBX (assets/out/CaveAPraia.fbx) entra no Studio em
	   ReplicatedStorage.Assets["cave-a-praia"] (ou direto em Assets) com as peças Grupo_Papel
	   (ex.: Pet_Crab_Body), soltas ou dentro de modelos. O Kit junta as peças do grupo, pinta cada papel com o
	   KitColors (+ as trocas de cor de quem chamou) e devolve um Model com o pivô no meio da base.
	2. Sem importação (teste antes do Studio): um placeholder simples e limpo, de poucas peças,
	   nas cores certas de cada papel. Mesmo tamanho aproximado, mesma origem.

	Kit.build(grupo, opts) -> (Model?, Vector3?)   opts = { paint, height, scale, cframe,
	                                                 collide, parent, name }
	Kit.has(grupo)          o grupo foi importado?
	Kit.material(part, nome, textura?)   material + MaterialVariant (se a textura subiu no Studio)
	Kit.paint(model, papel, cor, material?)
	Frente de todo modelo: -Z (Kit.YAW corrige se o importador girar).
]]

local MaterialService = game:GetService("MaterialService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KitColors = require(script.Parent.KitColors)

local Kit = {}

Kit.FOLDERS = { "cave-a-praia", "CaveAPraia" } -- ReplicatedStorage.Assets.<um desses>
Kit.YAW = 0 -- graus extras se o importador do Studio girar os modelos (conferir no Studio)

export type Paint = { color: Color3?, material: string? }

local index: { [string]: { [string]: BasePart } }? = nil
local indexedFrom: Instance? = nil

-- grupos do kit, do nome mais comprido pro mais curto (Pet_SandDragon_Limited antes de Pet_Sand...)
local GROUPS: { string } = {}
for group in KitColors do
	table.insert(GROUPS, group)
end
table.sort(GROUPS, function(a, b)
	return #a > #b
end)

local function source(): Instance?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if not assets then
		return nil
	end
	for _, name in Kit.FOLDERS do
		local f = assets:FindFirstChild(name)
		if f then
			return f
		end
	end
	-- importado direto em Assets (sem a pasta do jogo): procura lá mesmo
	return assets
end

-- índice grupo -> papel -> peça importada (refeito se a pasta mudar)
local function getIndex(): { [string]: { [string]: BasePart } }
	local src = source()
	if index and indexedFrom == src then
		return index
	end
	local out = {}
	if src then
		for _, d in src:GetDescendants() do
			if d:IsA("BasePart") then
				local name = string.gsub(d.Name, "%.%d+$", "") -- Pet_Crab_Body.001
				for _, group in GROUPS do
					local head = group .. "_"
					if string.sub(name, 1, #head) == head then
						local role = string.sub(name, #head + 1)
						if KitColors[group][role] then
							out[group] = out[group] or {}
							out[group][role] = d
							break
						end
					end
				end
			end
		end
	end
	index, indexedFrom = out, src
	return out
end

function Kit.has(group: string): boolean
	return getIndex()[group] ~= nil
end

local function enumMaterial(name: string?): Enum.Material
	if not name then
		return Enum.Material.SmoothPlastic
	end
	local ok, m = pcall(function()
		return (Enum.Material :: any)[name]
	end)
	return if ok and m then m else Enum.Material.SmoothPlastic
end

-- material do Roblox + textura do kit (MaterialVariant com o nome da textura ou CAP_<textura>)
function Kit.material(part: BasePart, material: string?, texture: string?)
	local base = enumMaterial(material)
	part.Material = base
	part.MaterialVariant = ""
	if texture then
		local variant = MaterialService:FindFirstChild(texture) or MaterialService:FindFirstChild("CAP_" .. texture)
		if variant and variant:IsA("MaterialVariant") then
			part.Material = variant.BaseMaterial
			part.MaterialVariant = variant.Name
		end
	end
end

local function styleOf(group: string, role: string, paint: { [string]: Paint }?): (Color3, string)
	local base = KitColors[group] and KitColors[group][role]
	local over = paint and paint[role]
	local color = (over and over.color) or (base and base.color) or Color3.fromRGB(200, 200, 200)
	local material = (over and over.material) or (base and base.material) or "SmoothPlastic"
	return color, material
end

local function setup(p: BasePart, collide: boolean)
	p.Anchored = true
	p.CanCollide = collide
	p.CanQuery = collide
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
end

---------------------------------------------------------------------------
-- placeholders: poucas peças por modelo, nas cores dos papéis (tamanho real do kit, em studs)
---------------------------------------------------------------------------

-- primitivas: { forma, papel, tamanho, centro (y a partir do chão), giro em graus }
type Prim = { shape: string, role: string, size: Vector3, at: Vector3, rot: Vector3? }
local function box(role: string, sx: number, sy: number, sz: number, x: number, y: number, z: number, rot: Vector3?): Prim
	return { shape = "Block", role = role, size = Vector3.new(sx, sy, sz), at = Vector3.new(x, y, z), rot = rot }
end
-- cilindro de pé (diâmetro d, altura h)
local function cyl(role: string, d: number, h: number, x: number, y: number, z: number, rot: Vector3?): Prim
	return { shape = "Cylinder", role = role, size = Vector3.new(h, d, d), at = Vector3.new(x, y, z), rot = rot or Vector3.new(0, 0, 90) }
end
-- elipsoide
local function ball(role: string, sx: number, sy: number, sz: number, x: number, y: number, z: number): Prim
	return { shape = "Sphere", role = role, size = Vector3.new(sx, sy, sz), at = Vector3.new(x, y, z) }
end

local SHAPES: { [string]: { Prim } } = {
	Tool_Glove = { box("Glove", 1.3, 1.4, 0.9, 0, 1.4, 0), cyl("Cuff", 1.4, 0.7, 0, 0.35, 0) },
	Tool_BeachShovel = { cyl("Handle", 0.3, 2.4, 0, 2, 0), box("Plastic", 1, 1.1, 0.25, 0, 0.55, 0) },
	Tool_Shovel = { cyl("Wood", 0.3, 4, 0, 3, 0), box("Metal", 1.1, 1.4, 0.2, 0, 0.7, 0) },
	Tool_Pickaxe = { cyl("Wood", 0.32, 3.1, 0, 1.55, 0), box("Metal", 3, 0.45, 0.45, 0, 3, 0) },
	Tool_Jackhammer = { box("Body", 1, 2, 1, 0, 2, 0), cyl("Metal", 0.3, 1.2, 0, 0.6, 0), box("Grip", 1.6, 0.25, 0.25, 0, 3.1, 0) },
	Tool_Drill = { box("Body", 1.1, 0.9, 1.1, 0, 3.1, 0), cyl("Metal", 0.6, 2.6, 0, 1.3, 0), box("Grip", 2.6, 0.25, 0.25, 0, 3, 0) },
	Vehicle_Excavator = {
		box("Track", 3.4, 0.9, 5.2, 0, 0.45, 0.8),
		box("Body", 3, 1.4, 3.6, 0, 1.6, 1.2),
		box("Seat", 0.9, 0.9, 0.8, 0, 2.6, 2.4),
		box("Body", 0.5, 0.5, 3.2, 0, 1.8, -2),
		box("Metal", 1.8, 1.1, 0.9, 0, 0.8, -3.4),
	},
	Bag_Pail = { cyl("Plastic", 1.5, 1.5, 0, 0.75, 0.75), cyl("Sand", 1.3, 0.15, 0, 1.45, 0.75) },
	Bag_Bucket = { cyl("Metal", 1.7, 1.8, 0, 0.9, 0.85), cyl("Sand", 1.5, 0.15, 0, 1.75, 0.85) },
	Bag_Backpack = { box("Bag", 1.8, 2.2, 1.2, 0, 1.1, 0.6), box("Sand", 1.5, 0.2, 1, 0, 2.2, 0.6) },
	Bag_MegaTank = { cyl("Body", 1.8, 2.8, 0, 1.4, 0.9), cyl("Glass", 1.5, 1.6, 0, 1.6, 0.9), cyl("Sand", 1.3, 1, 0, 1.4, 0.9) },
	Chest_Wood = { box("Body", 2.6, 1.6, 1.8, 0, 0.8, 0), box("Lid", 2.7, 0.7, 1.9, 0, 1.95, 0), box("Lock", 0.4, 0.5, 0.2, 0, 1.6, -0.95) },
	Chest_Silver = { box("Body", 2.6, 1.6, 1.8, 0, 0.8, 0), box("Lid", 2.7, 0.7, 1.9, 0, 1.95, 0), box("Gem", 0.5, 0.5, 0.2, 0, 1.6, -0.95) },
	Chest_Gold = { box("Body", 2.6, 1.6, 1.8, 0, 0.8, 0), box("Lid", 2.7, 0.7, 1.9, 0, 1.95, 0), box("Gem", 0.5, 0.5, 0.2, 0, 1.6, -0.95) },
	Fossil_Ammonite = { cyl("Stone", 2.4, 0.4, 0, 0.2, 0), cyl("Bone", 1.8, 0.6, 0, 0.9, 0, Vector3.new(0, 0, 0)) },
	Fossil_Skull = { cyl("Stone", 2.6, 0.4, 0, 0.2, 0), ball("Bone", 1.8, 1.3, 2.2, 0, 1, 0) },
	Fossil_Bone = { cyl("Stone", 2.6, 0.4, 0, 0.2, 0), box("Bone", 2.6, 0.45, 0.45, 0, 0.7, 0), ball("Bone", 0.8, 0.8, 0.8, 1.3, 0.7, 0) },
	Fossil_Trilobite = { cyl("Stone", 2.4, 0.4, 0, 0.2, 0), ball("Bone", 1.4, 0.6, 2, 0, 0.6, 0) },
	Shell_Scallop = { ball("Shell", 2, 0.6, 1.8, 0, 0.3, 0) },
	Shell_Conch = { ball("Shell", 1.2, 1.2, 2.2, 0, 0.6, 0), ball("Inner", 0.7, 0.7, 0.5, 0, 0.6, -1) },
	Gem_Pearl = { ball("Shell", 2, 0.5, 2, 0, 0.25, 0), ball("Pearl", 1, 1, 1, 0, 0.8, 0) },
	Gem_Diamond = { box("Gem", 1.1, 1.1, 1.1, 0, 1, 0, Vector3.new(45, 0, 45)), cyl("Stone", 1.6, 0.3, 0, 0.15, 0) },
	Egg_Beach = { ball("Shell", 2.6, 3.2, 2.6, 0, 1.6, 0), cyl("Detail", 2.62, 0.35, 0, 1.5, 0) },
	Egg_Desert = { ball("Shell", 2.6, 3.2, 2.6, 0, 1.6, 0), cyl("Detail", 2.62, 0.35, 0, 1.5, 0) },
	Egg_Ice = { ball("Shell", 2.6, 3.2, 2.6, 0, 1.6, 0), cyl("Detail", 2.62, 0.35, 0, 1.5, 0) },
	Egg_Volcano = { ball("Shell", 2.6, 3.2, 2.6, 0, 1.6, 0), cyl("Glow", 2.62, 0.3, 0, 1.5, 0) },
	Egg_Moon = { ball("Shell", 2.6, 3.2, 2.6, 0, 1.6, 0), cyl("Glow", 2.62, 0.3, 0, 1.5, 0) },
	Beach_Kiosk = {
		box("WoodDark", 14, 0.6, 12, 0, 0.3, 0),
		box("Wall", 10, 3.4, 1.2, 0, 2.3, -3.5),
		box("Wood", 11, 0.4, 2.4, 0, 4.2, -3.6),
		box("Wood", 0.6, 6.5, 0.6, -6, 3.6, -5),
		box("Wood", 0.6, 6.5, 0.6, 6, 3.6, -5),
		box("Wood", 0.6, 6.5, 0.6, -6, 3.6, 5),
		box("Wood", 0.6, 6.5, 0.6, 6, 3.6, 5),
		box("Straw", 15, 1.6, 15, 0, 7.6, 0),
		box("Sign", 9, 2.4, 0.4, 0, 10, -4),
	},
	Beach_Umbrella = { cyl("Pole", 0.25, 6, 0, 3, 0), cyl("Canopy", 6.8, 0.5, 0, 5.6, 0) },
	Beach_Palm = { cyl("Trunk", 0.8, 9, 0, 4.5, 0, Vector3.new(0, 0, 84)), ball("Leaf", 8, 1.6, 8, 0.4, 9.2, 0) },
	Beach_Chair = { box("Cloth", 2, 0.2, 2.2, 0, 0.9, 0, Vector3.new(-25, 0, 0)), box("Frame", 2.1, 0.15, 0.15, 0, 0.3, 1) },
	Beach_Boardwalk = { box("White", 16, 0.2, 16, 0, 0.1, 0) },
	Beach_SandCastle = { box("Sand", 4.6, 2.4, 4.6, 0, 1.2, 0), cyl("SandDark", 2.2, 4, 0, 4, 0), box("Flag", 0.8, 0.6, 0.1, 0.4, 6.6, 0) },
	Desert_Saguaro = { cyl("Cactus", 1.1, 7.6, 0, 3.8, 0), cyl("Cactus", 0.8, 2.6, -1.6, 4.6, 0), cyl("Cactus", 0.8, 2.2, 1.6, 4, 0) },
	Desert_PricklyPear = { ball("Cactus", 2, 2.6, 0.6, 0, 1.3, 0), ball("Cactus", 1.6, 2, 0.5, -1, 3.2, 0), ball("Cactus", 1.6, 2, 0.5, 1.1, 3.4, 0) },
	Desert_RuinColumn = { box("StoneDark", 3.6, 0.8, 3.2, 0, 0.4, 0), cyl("Stone", 2, 6, 0, 3.8, 0) },
	Desert_RuinArch = {
		box("Stone", 1.6, 6, 2.4, -2.5, 3, 0),
		box("Stone", 1.6, 6, 2.4, 2.5, 3, 0),
		box("StoneDark", 6.6, 1.3, 2.6, 0, 6.6, 0),
		box("Glyph", 0.3, 0.6, 2.5, -1.7, 3.5, 0),
		box("Glyph", 0.3, 0.6, 2.5, 1.7, 3.5, 0),
	},
	Desert_Rock = { ball("Rock", 5, 3, 3.4, 0, 1.4, 0), ball("RockDark", 1.6, 1.2, 1.6, 2.6, 0.6, 1) },
	Ice_Pine = { cyl("Trunk", 0.7, 2, 0, 1, 0), ball("Leaf", 4.6, 6, 4.6, 0, 4.6, 0), ball("Snow", 2.4, 1.6, 2.4, 0, 7.4, 0) },
	Ice_Crystals = {
		box("Crystal", 1, 4, 1, 0, 2, 0, Vector3.new(0, 45, 8)),
		box("CrystalLight", 0.8, 2.6, 0.8, 1, 1.3, 0.4, Vector3.new(0, 20, -20)),
		cyl("Snow", 3, 0.3, 0, 0.15, 0),
	},
	Ice_Igloo = { ball("Ice", 8, 7, 8, 0, 0.5, 0), box("Dark", 1.8, 2.2, 1, 0, 1.1, -3.8) },
	Ice_Rock = { ball("Rock", 3.4, 2.4, 3, 0, 1.1, 0), ball("Snow", 2.6, 0.8, 2.4, 0, 2.2, 0) },
	Ice_Snowman = {
		ball("Snow", 2.6, 2.6, 2.6, 0, 1.3, 0),
		ball("Snow", 2, 2, 2, 0, 3.2, 0),
		ball("Snow", 1.5, 1.5, 1.5, 0, 4.6, 0),
		box("Carrot", 0.25, 0.25, 0.8, 0, 4.6, -0.9),
		cyl("Hat", 1.1, 1, 0, 5.6, 0),
	},
	Volcano_Mini = { cyl("Rock", 5, 2.4, 0, 1.2, 0), cyl("Rock", 3, 2, 0, 3.4, 0), cyl("Glow", 1.6, 0.3, 0, 4.4, 0) },
	Volcano_LavaRock = { ball("Rock", 3, 2, 2.6, 0, 1, 0), box("Glow", 0.3, 1.2, 2.2, 0.4, 1, 0) },
	Volcano_Obsidian = { box("Crystal", 1.2, 3, 1.2, 0, 1.5, 0, Vector3.new(0, 30, 10)), ball("Rock", 2.4, 1, 2, 0, 0.4, 0) },
	Volcano_DeadTree = { cyl("Wood", 0.6, 5, 0, 2.5, 0), cyl("Wood", 0.35, 2, 0.7, 4, 0, Vector3.new(0, 0, 50)) },
	Volcano_LavaPool = { cyl("Rock", 7, 0.5, 0, 0.25, 0), cyl("Glow", 5.6, 0.2, 0, 0.55, 0) },
	Moon_Crater = { cyl("Regolith", 11, 1, 0, 0.5, 0), cyl("RegolithDark", 7, 0.3, 0, 1.0, 0) },
	Moon_Rocks = { ball("Rock", 3, 2, 2.6, 0, 1, 0), ball("RockDark", 1.4, 1, 1.4, 2, 0.5, 0.6) },
	Moon_Rover = {
		box("Body", 2.6, 1.2, 3.4, 0, 1.6, 0),
		box("Panel", 3.4, 0.15, 2.4, 0, 2.6, 0),
		cyl("Tire", 1.1, 0.5, -1.5, 0.55, 1.2, Vector3.new(0, 0, 0)),
		cyl("Tire", 1.1, 0.5, 1.5, 0.55, 1.2, Vector3.new(0, 0, 0)),
		cyl("Tire", 1.1, 0.5, -1.5, 0.55, -1.2, Vector3.new(0, 0, 0)),
		cyl("Tire", 1.1, 0.5, 1.5, 0.55, -1.2, Vector3.new(0, 0, 0)),
	},
	Moon_Dome = { ball("Dome", 8.8, 8.6, 8.8, 0, 0, 0), box("Body", 2, 2.4, 1.6, 0, 1.2, -4.2) },
	Moon_Dish = { box("Body", 2.4, 0.6, 2.4, 0, 0.3, 0), cyl("Metal", 0.5, 3, 0, 2, 0), cyl("Dish", 4.6, 0.3, 0, 4.4, 0, Vector3.new(0, 0, 60)) },
}

-- formas genéricas pros grupos sem desenho próprio (pets e o que vier de novo no kit)
local function genericShape(group: string): { Prim }
	local roles = KitColors[group] or {}
	local main = if roles.Body then "Body" elseif roles.Shell then "Shell" else (next(roles) or "Body")
	local shape = { ball(main, 2.2, 2, 2.2, 0, 1, 0) }
	-- bichinho: barriga e olhos na frente (-Z)
	if string.sub(group, 1, 4) == "Pet_" then
		if roles.Belly then
			table.insert(shape, ball("Belly", 1.4, 1.2, 0.6, 0, 0.8, -0.85))
		end
		local eye = if roles.Dark then "Dark" else main
		table.insert(shape, ball(eye, 0.35, 0.45, 0.3, -0.45, 1.35, -0.95))
		table.insert(shape, ball(eye, 0.35, 0.45, 0.3, 0.45, 1.35, -0.95))
	end
	return shape
end

local function placeholder(group: string, paint: { [string]: Paint }?, collide: boolean): Model
	local model = Instance.new("Model")
	model.Name = group
	for _, prim in SHAPES[group] or genericShape(group) do
		local p = Instance.new("Part")
		p.Name = prim.role
		if prim.shape == "Cylinder" then
			p.Shape = Enum.PartType.Cylinder
		end
		p.Size = prim.size
		local rot = prim.rot or Vector3.zero
		p.CFrame = CFrame.new(prim.at) * CFrame.Angles(math.rad(rot.X), math.rad(rot.Y), math.rad(rot.Z))
		if prim.shape == "Sphere" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		end
		local color, material = styleOf(group, prim.role, paint)
		p.Color = color
		p.Material = enumMaterial(material)
		setup(p, collide)
		p.Parent = model
	end
	return model
end

---------------------------------------------------------------------------

export type BuildOpts = {
	paint: { [string]: Paint }?,
	height: number?, -- altura final em studs (ou scale)
	scale: number?,
	cframe: CFrame?, -- onde fica o meio da base, frente -Z
	collide: boolean?,
	parent: Instance?,
	name: string?,
	noPlaceholder: boolean?, -- sem o modelo importado devolve nil
}

function Kit.build(group: string, opts: BuildOpts?): (Model?, Vector3?)
	local o: BuildOpts = opts or {}
	local collide = o.collide == true
	local parts = getIndex()[group]
	local model: Model
	if parts then
		model = Instance.new("Model")
		model.Name = group
		for role, template in parts do
			local c = template:Clone()
			c.Name = role
			for _, child in c:GetChildren() do
				if not child:IsA("DataModelMesh") and not child:IsA("SurfaceAppearance") then
					child:Destroy()
				end
			end
			-- o importador grava um pivô girado em cada peça (igual no Kick a Ball): zera
			c.PivotOffset = CFrame.new()
			local color, material = styleOf(group, role, o.paint)
			c.Color = color
			c.Material = enumMaterial(material)
			setup(c, collide)
			c.Parent = model
		end
	elseif o.noPlaceholder then
		return nil, nil
	else
		model = placeholder(group, o.paint, collide)
	end
	if o.name then
		model.Name = o.name
	end
	local cf, size = model:GetBoundingBox()
	model.WorldPivot = CFrame.new(cf.Position - Vector3.new(0, size.Y / 2, 0))
	-- maior peça vira a PrimaryPart (pets seguindo, solda da ferramenta)
	local biggest, volume = nil, -1
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			local v = p.Size.X * p.Size.Y * p.Size.Z
			if v > volume then
				biggest, volume = p, v
			end
		end
	end
	model.PrimaryPart = biggest
	local scale = o.scale or (if o.height then o.height / math.max(0.01, size.Y) else 1)
	if math.abs(scale - 1) > 1e-3 then
		model:ScaleTo(scale)
		size *= scale
	end
	model:PivotTo((o.cframe or CFrame.new()) * CFrame.Angles(0, math.rad(Kit.YAW), 0))
	if o.parent then
		model.Parent = o.parent
	end
	return model, size
end

-- repinta um papel (ex.: a areia do balde com a cor da camada)
function Kit.paint(model: Instance, role: string, color: Color3, material: string?)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name == role then
			d.Color = color
			if material then
				d.Material = enumMaterial(material)
			end
		end
	end
end

-- tamanho do modelo como ele sai do kit (sem escala), pra quem precisa medir antes de montar
function Kit.size(group: string): Vector3
	local model, size = Kit.build(group)
	if model then
		model:Destroy()
	end
	return size or Vector3.one
end

return Kit
