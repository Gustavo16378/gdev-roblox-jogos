--[[
	Gear: a ferramenta na mão e o balde nas costas do personagem (modelos do kit, via Kit.build).
	- Ferramenta de mão (Tool_*): pegada na mão direita (RightHand no R15, Right Arm no R6),
	  presa por uma Weld "CapToolWeld" (o cliente balança ela a cada golpe).
	- Escavadeira (Vehicle_Excavator): o jogador vai "montado", assento embaixo do quadril.
	- Balde (Bag_*): nas costas; o papel Sand mostra a areia com a cor da última camada cavada.
	Os números de encaixe ficam aqui em cima pra acertar no Studio sem caçar no código.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Rules = require(ReplicatedStorage.Shared.Base.Rules)
local DigRules = require(ReplicatedStorage.Shared.DigRules)
local Kit = require(ReplicatedStorage.Shared.Kit)

local Config = GameApi.config()

local Gear = {}

-- cada ferramenta na mão: altura (studs), onde a mão fecha (0 = base, 1 = topo do modelo) e o giro
-- em X (graus, no espaço da mão; a mão fica pendurada do lado do corpo, frente = -Z):
-- pás com a lâmina pra frente e pra baixo, picareta com a cabeça pra cima e pra frente,
-- britadeira e furadeira em pé com a ponta no chão, luva vestindo a mão (dedos pra baixo)
local function rx(deg: number): CFrame
	return CFrame.Angles(math.rad(deg), 0, 0)
end
Gear.TOOLS = {
	Tool_Glove = { height = 1.6, grip = 0.5, rot = rx(180) },
	Tool_BeachShovel = { height = 3.4, grip = 0.88, rot = rx(45) },
	Tool_Shovel = { height = 4.6, grip = 0.9, rot = rx(45) },
	Tool_Pickaxe = { height = 4, grip = 0.15, rot = rx(-30) },
	Tool_Jackhammer = { height = 3.6, grip = 0.92, rot = rx(12) },
	Tool_Drill = { height = 3.8, grip = 0.88, rot = rx(12) },
}
Gear.EXCAVATOR_HEIGHT = 4.4
Gear.EXCAVATOR_FORWARD = 2.2 -- empurra o modelo pra frente pra o assento ficar embaixo do jogador
-- balde: altura por modelo e quanto as alças passam pra frente das costas
Gear.BAGS = {
	Bag_Pail = { height = 1.7 },
	Bag_Bucket = { height = 2 },
	Bag_Backpack = { height = 2.4 },
	Bag_MegaTank = { height = 2.9 },
}
Gear.BAG_FORWARD = 0.6

type State = { toolKey: string?, bagKey: string?, legendary: boolean?, sandColor: Color3?, sandVisible: boolean? }
local state: { [Player]: State } = {}

local function prep(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.Massless = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
end

-- solda todas as peças na PrimaryPart (já no lugar) e devolve a PrimaryPart
local function rigid(model: Model): BasePart?
	local primary = model.PrimaryPart
	if not primary then
		return nil
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d ~= primary then
			local w = Instance.new("WeldConstraint")
			w.Part0 = primary
			w.Part1 = d
			w.Parent = d
		end
	end
	return primary
end

local function clear(character: Model, name: string)
	local old = character:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end

local function legendaryFx(model: Model)
	local primary = model.PrimaryPart
	if not primary then
		return
	end
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Color = ColorSequence.new(Color3.fromRGB(255, 220, 80), Color3.new(1, 1, 1))
	sparkle.LightEmission = 1
	sparkle.Size = NumberSequence.new(0.35, 0)
	sparkle.Rate = 8
	sparkle.Lifetime = NumberRange.new(0.5, 0.9)
	sparkle.Speed = NumberRange.new(0.5, 1.5)
	sparkle.SpreadAngle = Vector2.new(180, 180)
	sparkle.Parent = primary
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 210, 90)
	light.Range = 6
	light.Brightness = 1
	light.Parent = primary
end

local function equipTool(character: Model, def, legendary: boolean)
	clear(character, "CapTool")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		return
	end
	if def.model == "Vehicle_Excavator" then
		local model = Kit.build(def.model, { paint = def.tint, height = Gear.EXCAVATOR_HEIGHT, name = "CapTool" })
		if not model then
			return
		end
		prep(model)
		-- pés no chão: quadril + metade do tronco abaixo do centro do HumanoidRootPart
		local feet = humanoid.HipHeight + root.Size.Y / 2
		model:PivotTo(root.CFrame * CFrame.new(0, -feet, -Gear.EXCAVATOR_FORWARD))
		local primary = rigid(model)
		if not primary then
			model:Destroy()
			return
		end
		local weld = Instance.new("Weld")
		weld.Name = "CapToolWeld"
		weld.Part0 = root
		weld.Part1 = primary
		weld.C0 = root.CFrame:ToObjectSpace(primary.CFrame)
		weld.Parent = primary
		if legendary then
			legendaryFx(model)
		end
		model.Parent = character
		return
	end
	local hand = (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")) :: BasePart?
	if not hand then
		return
	end
	local spec = Gear.TOOLS[def.model] or { height = 3, grip = 0.8, rot = rx(45) }
	local model, size = Kit.build(def.model, { paint = def.tint, height = spec.height, name = "CapTool" })
	if not model or not size then
		return
	end
	prep(model)
	-- ponto da pegada (no espaço do modelo, que tem o pivô no meio da base) vai pra mão
	local grip = CFrame.new(0, spec.grip * size.Y, 0)
	local handGrip = hand.CFrame * CFrame.new(0, -hand.Size.Y / 2, 0) * spec.rot
	model:PivotTo(handGrip * grip:Inverse())
	local primary = rigid(model)
	if not primary then
		model:Destroy()
		return
	end
	local weld = Instance.new("Weld")
	weld.Name = "CapToolWeld"
	weld.Part0 = hand
	weld.Part1 = primary
	weld.C0 = hand.CFrame:ToObjectSpace(primary.CFrame)
	weld:SetAttribute("GripY", -hand.Size.Y / 2)
	weld.Parent = primary
	if legendary then
		legendaryFx(model)
	end
	model.Parent = character
end

local function equipBag(player: Player, character: Model, def)
	clear(character, "CapBag")
	local torso = (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")) :: BasePart?
	if not torso then
		return
	end
	local spec = Gear.BAGS[def.model] or { height = 2 }
	local model, size = Kit.build(def.model, { paint = def.tint, height = spec.height, name = "CapBag" })
	if not model or not size then
		return
	end
	prep(model)
	-- frente do balde (alças) um pouco pra dentro das costas, base na altura da cintura
	local cf, box = model:GetBoundingBox()
	local pivot = model:GetPivot()
	local frontZ = cf.Position.Z - box.Z / 2 - pivot.Position.Z -- quanto a frente está à frente do pivô
	local back = torso.CFrame * CFrame.new(0, -torso.Size.Y / 2, torso.Size.Z / 2 - Gear.BAG_FORWARD)
	model:PivotTo(back * CFrame.new(0, 0, -frontZ))
	local primary = rigid(model)
	if not primary then
		model:Destroy()
		return
	end
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = torso
	weld.Part1 = primary
	weld.Parent = primary
	model.Parent = character
	local s = state[player]
	if s then
		Gear.setSand(player, s.sandColor, s.sandVisible == true)
	end
end

-- coloca (ou troca) ferramenta e balde conforme o save. force = refaz mesmo sem mudança
function Gear.equip(player: Player, data, legendary: boolean, force: boolean?)
	local character = player.Character
	if not character or not data then
		return
	end
	local s = state[player] or {}
	state[player] = s
	local tool = DigRules.tool(Config, data)
	local up = Config._upgradeById.Bucket
	local bag = up.levels[math.min(Rules.upgradeLevel(data, "Bucket"), #up.levels)]
	local toolKey = tool.name .. (if legendary then "*" else "")
	local bagKey = bag.name
	local hasTool = character:FindFirstChild("CapTool") ~= nil
	local hasBag = character:FindFirstChild("CapBag") ~= nil
	if force or toolKey ~= s.toolKey or not hasTool then
		equipTool(character, tool, legendary)
		s.toolKey = toolKey
	end
	if force or bagKey ~= s.bagKey or not hasBag then
		equipBag(player, character, bag)
		s.bagKey = bagKey
	end
	s.legendary = legendary
end

-- areia aparecendo no balde (cor da camada) ou balde vazio
function Gear.setSand(player: Player, color: Color3?, visible: boolean)
	local s = state[player]
	if s then
		s.sandColor = color or s.sandColor
		s.sandVisible = visible
	end
	local character = player.Character
	local bag = character and character:FindFirstChild("CapBag")
	if not bag then
		return
	end
	for _, d in bag:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Sand" then
			if color then
				d.Color = color
			end
			d.Transparency = if visible then 0 else 1
		end
	end
end

function Gear.forget(player: Player)
	state[player] = nil
end

return Gear
