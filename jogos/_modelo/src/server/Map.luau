--[[
	Map: mapa PROVISÓRIO do jogo-modelo, feito com peças simples só pra testar o loop.
	Jogo de verdade usa modelos do Blender/CC0 (ReplicatedStorage.Assets) e cai aqui só quando
	o modelo não existe. O que importa pro molde são as TAGS que a base entende:
	GdevSpawn, GdevSell, GdevShop, GdevEgg, GdevPortal, GdevBoard, GdevLimited, GdevTarget
	(ver base/shared/GameApi.luau) e o atributo World = n em cada uma.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)

local Config = GameApi.config()

local Map = {}

Map.WORLD_GAP = 700 -- distância entre os mundos no eixo X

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

-- modelo importado (ReplicatedStorage.Assets.<nome>) se existir; senão nil
local function asset(name: string): Model?
	local folder = ReplicatedStorage:FindFirstChild("Assets")
	local found = folder and folder:FindFirstChild(name)
	return if found and found:IsA("Model") then found:Clone() else nil
end

local function buildWorld(index: number, def)
	local origin = Vector3.new((index - 1) * Map.WORLD_GAP, 0, 0)
	local folder = Instance.new("Folder")
	folder.Name = "World" .. index
	folder.Parent = workspace
	local ground = if index == 1 then Enum.Material.Grass else Enum.Material.Sand
	part(folder, {
		Name = "Ground",
		Size = Vector3.new(260, 4, 260),
		Position = origin + Vector3.new(0, -2, 0),
		Color = def.color,
		Material = ground,
	})
	local spawn = part(folder, {
		Name = "Spawn",
		Size = Vector3.new(10, 1, 10),
		Position = origin + Vector3.new(0, 0.5, 40),
		Color = Color3.fromRGB(240, 240, 240),
		CanCollide = true,
	})
	tag(spawn, "GdevSpawn", { World = index })

	-- balcão de venda
	local sell = part(folder, {
		Name = "SellCounter",
		Size = Vector3.new(14, 4, 6),
		Position = origin + Vector3.new(30, 2, 20),
		Color = Color3.fromRGB(255, 200, 60),
		Material = Enum.Material.SmoothPlastic,
	})
	tag(sell, "GdevSell", { World = index })
	-- barraca da loja
	local shop = part(folder, {
		Name = "ShopStand",
		Size = Vector3.new(12, 6, 6),
		Position = origin + Vector3.new(-30, 3, 20),
		Color = Color3.fromRGB(70, 215, 90),
	})
	tag(shop, "GdevShop", { World = index, Tab = "Upgrades" })

	-- pedras (a ação do jogo)
	local rng = Random.new(index * 99)
	for i = 1, 10 do
		local angle = (i / 10) * math.pi * 2
		local pos = origin + Vector3.new(math.cos(angle) * 55, 0, -30 + math.sin(angle) * 35)
		local model = asset("Rock")
		local rock: BasePart
		if model and model.PrimaryPart then
			model:PivotTo(CFrame.new(pos))
			model.Parent = folder
			rock = model.PrimaryPart
		else
			local size = rng:NextNumber(5, 8)
			rock = part(folder, {
				Name = "Rock",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * size,
				Position = pos + Vector3.new(0, size / 2 - 1, 0),
				Color = if index == 1 then Color3.fromRGB(150, 150, 160) else Color3.fromRGB(200, 150, 100),
				Material = Enum.Material.Slate,
			})
		end
		tag(rock, "ModeloRock", { World = index })
		tag(rock, "GdevTarget", { World = index, Target = "Rocks" })
	end

	-- portal pro próximo mundo e de volta
	if Config.Worlds[index + 1] then
		local portal = part(folder, {
			Name = "PortalNext",
			Size = Vector3.new(12, 16, 2),
			Position = origin + Vector3.new(0, 8, -95),
			Color = Config.Worlds[index + 1].color,
			Material = Enum.Material.Neon,
			Transparency = 0.3,
			CanCollide = false,
		})
		tag(portal, "GdevPortal", { World = index + 1 })
	end
	if index > 1 then
		local back = part(folder, {
			Name = "PortalBack",
			Size = Vector3.new(12, 16, 2),
			Position = origin + Vector3.new(0, 8, 90),
			Color = Config.Worlds[index - 1].color,
			Material = Enum.Material.Neon,
			Transparency = 0.3,
			CanCollide = false,
		})
		tag(back, "GdevPortal", { World = index - 1 })
	end
	return origin, folder
end

function Map.build()
	for i, def in Config.Worlds do
		local origin, folder = buildWorld(i, def)
		if i == 1 then
			-- ovo, placares e pedestal do limitado no mundo 1
			for _, egg in Config.Eggs do
				local stand = part(folder, {
					Name = egg.id,
					Shape = Enum.PartType.Ball,
					Size = Vector3.new(6, 6, 6),
					Position = origin + Vector3.new(-55, 3, 50),
					Color = egg.color,
				})
				tag(stand, "GdevEgg", { World = egg.world or 1, Egg = egg.id })
			end
			for k, b in Config.Leaderboards.boards do
				local board = part(folder, {
					Name = "Board_" .. b.key,
					Size = Vector3.new(14, 10, 1),
					Position = origin + Vector3.new(-45 + k * 16, 7, 100),
					Orientation = Vector3.new(0, 180, 0),
					Color = Color3.fromRGB(40, 40, 60),
				})
				tag(board, "GdevBoard", { Board = b.key })
			end
			for k, lim in Config.Limited do
				local pedestal = part(folder, {
					Name = "Limited_" .. lim.id,
					Size = Vector3.new(6, 3, 6),
					Position = origin + Vector3.new(55 + k * 10, 1.5, 50),
					Color = Color3.fromRGB(255, 215, 60),
					Material = Enum.Material.Marble,
				})
				tag(pedestal, "GdevLimited", { World = 1, Limited = lim.id })
			end
		end
	end
end

return Map
