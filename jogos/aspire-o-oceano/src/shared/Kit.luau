--[[
	Kit: monta os modelos 3D do jogo (feitos no Blender, assets/*.py) a partir das peças importadas
	em ReplicatedStorage.Assets.aspire-o-oceano. Cada peça se chama Grupo_Papel (Pet_CoolFish_Body,
	PumpStation_Wheel); aqui o jogo junta as peças do grupo, pinta cada papel com a cor do
	KitColors e devolve um Model com o pivô no chão, no meio (ou na origem do Blender, pra
	ferramenta e tanque).

	Sem o kit importado (teste antes do Studio), Kit.build cai num placeholder simples e limpo
	(poucas peças, cores certas) só pros modelos que o jogo precisa pra funcionar (bomba, coisas
	do fundo, ovos, bico, tanque). Cenário sem kit simplesmente não aparece.

	Convenções do kit: 1 unidade do Blender = 1 stud. Todos os modelos foram exportados na origem,
	então a posição relativa entre as peças guarda a origem de cada um. Depois de importar, a frente
	do modelo fica em -Z (como no Kick a Ball): Kit.place(grupo, posição, direção) vira a frente
	pra direção pedida. Se no Studio tudo aparecer de costas, troque Kit.YAW pra math.pi.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KitColors = require(script.Parent.KitColors)

local Kit = {}

Kit.SLUG = "aspire-o-oceano"
Kit.YAW = 0 -- giro extra de todo modelo do kit (radianos), se o importador virar tudo
Kit.NEON = { Glow = true, Lamp = true, Bulb = true, Pearl = true }
Kit.SEE_THROUGH = { Glass = 0.5, Bubble = 0.55, Water = 0.25 }

export type Opts = {
	height: number?, -- altura final (escala o modelo inteiro)
	scale: number?, -- ou escala direta
	colors: { [string]: Color3 }?, -- cor por papel (troca a do KitColors)
	origin: boolean?, -- pivô na origem do Blender (ferramenta, tanque) em vez do chão no meio
	collide: boolean?, -- peças sólidas (cenário que dá pra pisar)
}

local function rgb(t: { number }): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end

-- cor e material do papel
function Kit.paint(group: string, role: string, override: { [string]: Color3 }?): (Color3, Enum.Material, number)
	local c = override and override[role]
	if not c then
		local g = KitColors[group]
		local t = g and g[role]
		c = if t then rgb(t) else Color3.fromRGB(200, 200, 200)
	end
	local material = if Kit.NEON[role] then Enum.Material.Neon else Enum.Material.SmoothPlastic
	return c :: Color3, material, Kit.SEE_THROUGH[role] or 0
end

---------------------------------------------------------------------------
-- índice das peças importadas
---------------------------------------------------------------------------

local groupsByLength: { string } = {}
for name in KitColors do
	table.insert(groupsByLength, name)
end
table.sort(groupsByLength, function(a, b)
	return #a > #b
end)

local index: { [string]: { [string]: BasePart } }? = nil
local indexedFolder: Instance? = nil

local function folder(): Instance?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if not assets then
		return nil
	end
	return assets:FindFirstChild(Kit.SLUG) or assets:FindFirstChild("AspireOceano_Kit")
end

-- grupo de uma peça pelo nome (o prefixo mais comprido que bate: PoolEdge_Corner antes de PoolEdge)
local function split(name: string): (string?, string?)
	for _, group in groupsByLength do
		local head = group .. "_"
		if string.sub(name, 1, #head) == head then
			return group, string.sub(name, #head + 1)
		end
	end
	return nil, nil
end

local function getIndex(): { [string]: { [string]: BasePart } }
	local f = folder()
	if index and indexedFolder == f then
		return index
	end
	local out = {}
	if f then
		for _, d in f:GetDescendants() do
			if d:IsA("BasePart") then
				local group, role = split(d.Name)
				if group and role then
					out[group] = out[group] or {}
					out[group][role] = d
				end
			end
		end
	end
	index = out
	indexedFolder = f
	return out
end

function Kit.has(group: string): boolean
	return getIndex()[group] ~= nil
end

-- origem do Blender no espaço do import: chão no meio de um modelo "de chão" (o baú)
local originCache: Vector3? = nil
local function blenderOrigin(): Vector3?
	local parts = getIndex().Chest
	if not parts then
		return nil
	end
	if originCache and indexedFolder == folder() then
		return originCache
	end
	local m = Instance.new("Model")
	for _, p in parts do
		local c = p:Clone()
		c.Parent = m
	end
	local cf, size = m:GetBoundingBox()
	m:Destroy()
	originCache = cf.Position - Vector3.new(0, size.Y / 2, 0)
	return originCache
end

local function finish(model: Model, opts: Opts?, pivot: CFrame)
	model.WorldPivot = pivot
	local o = opts or {}
	if o.scale and o.scale ~= 1 then
		model:ScaleTo(o.scale)
	elseif o.height then
		local _, size = model:GetBoundingBox()
		model:ScaleTo(o.height / math.max(0.01, size.Y))
	end
end

-- modelo importado (nil se o grupo não existe no kit)
function Kit.imported(group: string, opts: Opts?): Model?
	local parts = getIndex()[group]
	if not parts then
		return nil
	end
	local o = opts or {}
	local model = Instance.new("Model")
	model.Name = group
	for role, p in parts do
		local c = p:Clone()
		c.Name = role
		c.Anchored = true
		c.PivotOffset = CFrame.new() -- o importador grava um pivô girado em cada peça
		c.CanCollide = o.collide == true
		c.CanQuery = o.collide == true
		c.CanTouch = false
		c.CastShadow = true
		local color, material, transparency = Kit.paint(group, role, o.colors)
		c.Color = color
		c.Material = material
		c.Transparency = transparency
		for _, child in c:GetChildren() do
			if child:IsA("SurfaceAppearance") or child:IsA("Decal") or child:IsA("Texture") then
				child:Destroy()
			end
		end
		c.Parent = model
	end
	local cf, size = model:GetBoundingBox()
	local pivot = CFrame.new(cf.Position - Vector3.new(0, size.Y / 2, 0))
	if o.origin then
		local origin = blenderOrigin()
		if origin then
			pivot = CFrame.new(origin)
		end
	end
	finish(model, opts, pivot)
	return model
end

---------------------------------------------------------------------------
-- placeholders (sem o kit): poucas peças, cores do KitColors
---------------------------------------------------------------------------

local function part(model: Model, role: string, group: string, shape: Enum.PartType, size: Vector3, cf: CFrame, o: Opts?): Part
	local p = Instance.new("Part")
	p.Name = role
	p.Shape = shape
	p.Size = size
	p.CFrame = cf
	p.Anchored = true
	p.CanCollide = o ~= nil and o.collide == true
	p.CanQuery = o ~= nil and o.collide == true
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	local color, material, transparency = Kit.paint(group, role, o and o.colors)
	p.Color = color
	p.Material = material
	p.Transparency = transparency
	p.Parent = model
	return p
end

local BLOCK, BALL, CYL = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local UP = CFrame.Angles(0, 0, math.pi / 2) -- cilindro em pé (o eixo do cilindro é o X)

local function egg(model: Model, group: string, o: Opts?)
	local shell = part(model, "Shell", group, BALL, Vector3.new(2.4, 2.4, 2.4), CFrame.new(0, 1.5, 0), o)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Scale = Vector3.new(1, 1.25, 1)
	mesh.Parent = shell
	part(model, "Accent", group, CYL, Vector3.new(0.4, 2.3, 2.3), CFrame.new(0, 1.4, 0) * UP, o)
end

local PLACEHOLDERS: { [string]: (Model, string, Opts?) -> () } = {
	PumpStation = function(m, g, o)
		part(m, "Base", g, BLOCK, Vector3.new(12, 0.6, 9), CFrame.new(0, 0.3, 0), o)
		part(m, "Body", g, BLOCK, Vector3.new(5, 4, 4), CFrame.new(1.5, 2.6, 0.5), o)
		part(m, "Accent", g, BLOCK, Vector3.new(5.2, 0.6, 4.2), CFrame.new(1.5, 4.9, 0.5), o)
		part(m, "Glass", g, CYL, Vector3.new(6, 3.4, 3.4), CFrame.new(-3, 3.6, 1) * UP, o)
		part(m, "Water", g, CYL, Vector3.new(5, 3, 3), CFrame.new(-3, 3.1, 1) * UP, o)
		part(m, "Wheel", g, CYL, Vector3.new(0.4, 2.4, 2.4), CFrame.new(4.2, 2.6, -0.2) * CFrame.Angles(0, math.pi / 2, 0), o)
		part(m, "Post", g, BLOCK, Vector3.new(0.6, 9, 0.6), CFrame.new(5.2, 4.8, 2.5), o)
		part(m, "Sign", g, BLOCK, Vector3.new(9, 3.2, 0.4), CFrame.new(1, 9.5, 2.5), o)
		part(m, "Pad", g, CYL, Vector3.new(0.2, 5, 5), CFrame.new(-3.5, 0.1, -4) * UP, o)
	end,
	Chest = function(m, g, o)
		part(m, "Wood", g, BLOCK, Vector3.new(2.6, 1.4, 1.7), CFrame.new(0, 0.7, 0), o)
		part(m, "Lid", g, BLOCK, Vector3.new(2.7, 0.7, 1.8), CFrame.new(0, 1.75, 0), o)
		part(m, "Gold", g, BLOCK, Vector3.new(0.5, 0.6, 0.15), CFrame.new(0, 1.4, -0.92), o)
	end,
	Seashell = function(m, g, o)
		part(m, "Shell", g, CYL, Vector3.new(0.35, 1.6, 1.6), CFrame.new(0, 0.3, 0) * UP, o)
	end,
	Starfish = function(m, g, o)
		for k = 0, 4 do
			part(m, "Body", g, BLOCK, Vector3.new(0.55, 0.35, 1.1), CFrame.Angles(0, k * math.pi * 2 / 5, 0) * CFrame.new(0, 0.2, -0.55), o)
		end
	end,
	Conch = function(m, g, o)
		part(m, "Shell", g, BALL, Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, 0.6, 0), o)
		part(m, "Inner", g, CYL, Vector3.new(0.3, 0.7, 0.7), CFrame.new(0, 0.6, -0.5) * CFrame.Angles(0, math.pi / 2, 0), o)
	end,
	BottomFish = function(m, g, o)
		part(m, "Body", g, BALL, Vector3.new(1.3, 1.3, 1.3), CFrame.new(0, 0.65, 0), o)
		part(m, "Fin", g, BLOCK, Vector3.new(0.2, 0.9, 0.7), CFrame.new(0, 0.65, 0.85), o)
	end,
	PearlClam = function(m, g, o)
		part(m, "Shell", g, CYL, Vector3.new(0.4, 2, 2), CFrame.new(0, 0.2, 0) * UP, o)
		part(m, "Pearl", g, BALL, Vector3.new(0.7, 0.7, 0.7), CFrame.new(0, 0.6, 0), o)
	end,
	Tool_Straw = function(m, g, o)
		part(m, "Body", g, CYL, Vector3.new(2.4, 0.3, 0.3), CFrame.new(0, 0, -1) * CFrame.Angles(0, math.pi / 2, 0), o)
	end,
	Tank_Small = function(m, g, o)
		part(m, "Glass", g, CYL, Vector3.new(2.2, 1.4, 1.4), CFrame.new(0, 0, 0.9) * UP, o)
		part(m, "Water", g, CYL, Vector3.new(2, 1.2, 1.2), CFrame.new(0, 0, 0.9) * UP, o)
		part(m, "Metal", g, CYL, Vector3.new(0.3, 1.5, 1.5), CFrame.new(0, 1.15, 0.9) * UP, o)
	end,
}
-- bicos e tanques maiores e ovos usam o mesmo desenho
for _, name in { "Tool_HandVac", "Tool_PoolVac", "Tool_VacBlaster", "Tool_TwinTurbo", "Tool_Industrial" } do
	PLACEHOLDERS[name] = function(m, g, o)
		part(m, "Body", g, CYL, Vector3.new(2.6, 0.7, 0.7), CFrame.new(0, 0, -1.1) * CFrame.Angles(0, math.pi / 2, 0), o)
		part(m, "Grip", g, BLOCK, Vector3.new(0.35, 0.9, 0.4), CFrame.new(0, -0.3, 0), o)
	end
end
for _, name in { "Tank_Medium", "Tank_Large" } do
	PLACEHOLDERS[name] = function(m, g, o)
		local r = if name == "Tank_Large" then 2.2 else 1.8
		part(m, "Glass", g, CYL, Vector3.new(2.8, r, r), CFrame.new(0, 0, r / 2 + 0.2) * UP, o)
		part(m, "Water", g, CYL, Vector3.new(2.6, r - 0.2, r - 0.2), CFrame.new(0, 0, r / 2 + 0.2) * UP, o)
		part(m, "Metal", g, CYL, Vector3.new(0.3, r + 0.1, r + 0.1), CFrame.new(0, 1.45, r / 2 + 0.2) * UP, o)
	end
end
for _, name in { "Egg_Pool", "Egg_Club", "Egg_Waterpark", "Egg_Lake", "Egg_Ocean" } do
	PLACEHOLDERS[name] = function(m, g, o)
		egg(m, g, o)
	end
end

function Kit.placeholder(group: string, opts: Opts?): Model?
	local fn = PLACEHOLDERS[group]
	if not fn then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = group
	fn(model, group, opts)
	local pivot = CFrame.new()
	if not (opts and opts.origin) then
		local cf, size = model:GetBoundingBox()
		pivot = CFrame.new(cf.Position.X, cf.Position.Y - size.Y / 2, cf.Position.Z)
	end
	finish(model, opts, pivot)
	model:SetAttribute("Placeholder", true)
	return model
end

-- o modelo do kit, ou o placeholder (nil quando não tem nenhum dos dois: cenário opcional)
function Kit.build(group: string, opts: Opts?): Model?
	return Kit.imported(group, opts) or Kit.placeholder(group, opts)
end

-- monta e põe no mundo: pos = ponto do chão, facing = pra onde a frente olha
function Kit.place(group: string, parent: Instance, pos: Vector3, facing: Vector3?, opts: Opts?): Model?
	local model = Kit.build(group, opts)
	if not model then
		return nil
	end
	local dir = facing or Vector3.new(0, 0, -1)
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude < 1e-3 then
		flat = Vector3.new(0, 0, -1)
	end
	model:PivotTo(CFrame.lookAt(pos, pos + flat.Unit) * CFrame.Angles(0, Kit.YAW, 0))
	model.Parent = parent
	return model
end

---------------------------------------------------------------------------
-- pets: a base procura ReplicatedStorage.Assets.Pets.<petId> (PetModel); o kit chama Pet_<Nome>.
-- O servidor monta cada pet do kit (pintado) e guarda lá uma vez. Sem kit, a base usa o placeholder.
---------------------------------------------------------------------------

function Kit.installPets(cfg)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if not assets or not folder() then
		return 0
	end
	local pets = assets:FindFirstChild("Pets")
	if not pets then
		pets = Instance.new("Folder")
		pets.Name = "Pets"
		pets.Parent = assets
	end
	local count = 0
	for _, def in cfg.Pets do
		if not pets:FindFirstChild(def.id) then
			local model = Kit.imported("Pet_" .. def.id)
			if model then
				-- sem PrimaryPart: o pivô fica no chão no meio (o Followers da base apoia o pet pelo pivô)
				model.Name = def.id
				model.Parent = pets
				count += 1
			end
		end
	end
	return count
end

return Kit
