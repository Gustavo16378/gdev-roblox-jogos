--[[
	PetModel: o modelo 3D de um pet (segue o jogador, aparece no painel e na revelação do ovo).
	1. Se existir ReplicatedStorage.Assets.Pets.<petId> (Model feito no Blender ou CC0, importado
	   no Studio), usa uma cópia dele, escalada pra altura pedida.
	2. Senão, monta um placeholder simples (corpo redondo na cor do pet, olhinhos e brilho da
	   raridade). É provisório: cada jogo deve trocar pelos modelos dele.
	Evolução (tier) aumenta o tamanho e dá brilho; mutação pinta e solta faísca (Mutations.applyFx).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mutations = require(script.Parent.Mutations)

local PetModel = {}

local function part(model: Model, name: string, shape: Enum.PartType, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = model
	return p
end

local function imported(petId: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local pets = assets and assets:FindFirstChild("Pets")
	local found = pets and pets:FindFirstChild(petId)
	return if found and found:IsA("Model") then found else nil
end

-- cfg = Config resolvido; entry = { id, e, m, sz }; height = altura em studs (antes da evolução)
function PetModel.build(cfg, entry, height: number): Model
	local def = cfg._petById[entry.id] or { color = Color3.fromRGB(200, 200, 200), accent = Color3.new(1, 1, 1) }
	local tier = if entry.e and entry.e > 0 then cfg.PetRules.tiers[entry.e] else nil
	local evoScale = if tier then tier.scale or 1 else 1
	local s = height * evoScale * Mutations.scale(entry.sz, evoScale)
	local model: Model
	local body: BasePart?
	local template = imported(entry.id)
	if template then
		model = template:Clone()
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
			elseif d:IsA("Script") or d:IsA("LocalScript") then
				d:Destroy()
			end
		end
		local _, size = model:GetBoundingBox()
		model:ScaleTo(model:GetScale() * s / math.max(0.01, size.Y))
		body = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	else
		model = Instance.new("Model")
		model.Name = entry.id
		local color = def.color or Color3.fromRGB(200, 200, 200)
		body = part(model, "Body", Enum.PartType.Ball, Vector3.one * s, CFrame.new(0, s / 2, 0), color)
		local eye = s * 0.16
		for _, x in { -1, 1 } do
			local e = part(model, "Eye", Enum.PartType.Ball, Vector3.one * eye, CFrame.new(x * s * 0.18, s * 0.6, -s * 0.42), Color3.new(1, 1, 1))
			part(model, "Pupil", Enum.PartType.Ball, Vector3.one * eye * 0.55, e.CFrame * CFrame.new(0, 0, -eye * 0.3), Color3.fromRGB(20, 20, 30))
		end
		part(model, "Belly", Enum.PartType.Ball, Vector3.new(s * 0.6, s * 0.5, s * 0.3), CFrame.new(0, s * 0.35, -s * 0.3), def.accent or Color3.new(1, 1, 1))
		model.PrimaryPart = body
	end
	if body and tier then
		local light = Instance.new("PointLight")
		light.Color = tier.color
		light.Range = 6 * s
		light.Brightness = 1
		light.Parent = body
		if tier.rainbow then
			local sparkles = Instance.new("Sparkles")
			sparkles.SparkleColor = tier.color
			sparkles.Parent = body
		end
	end
	Mutations.applyFx(model, body, entry.m, entry.sz, s)
	return model
end

return PetModel
