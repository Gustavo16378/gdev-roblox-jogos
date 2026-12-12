--[[
	Gear: o bico na mão e o tanque nas costas do jogador (modelos do kit, ou placeholder).
	Troca quando compra nível novo (o modelo de cada nível está em Config.Gear). Peças soldadas no
	personagem, sem massa e sem colisão. O cliente do dono enche/esvazia a água do tanque.

	Kit: ferramenta com a origem na empunhadura e o bico pra frente; tanque com a origem no meio das
	costas, crescendo pra trás (Kit.build(..., { origin = true })).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Rules = require(ReplicatedStorage.Shared.Base.Rules)
local Kit = require(ReplicatedStorage.Shared.Kit)

local Config = GameApi.config()

local Gear = {}

Gear.TANKS = { "Tank_Small", "Tank_Medium", "Tank_Large" }
Gear.TOOL_NAME = "AsoTool"
Gear.TANK_NAME = "AsoTank"

local function weldTo(model: Model, attach: BasePart, cf: CFrame)
	model:PivotTo(cf)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = attach
			weld.Part1 = d
			weld.Parent = d
		end
	end
end

local function first(character: Model, names: { string }): BasePart?
	for _, n in names do
		local p = character:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			return p
		end
	end
	return nil
end

-- nomes do modelo do bico e do tanque no nível atual
function Gear.models(data): (string, string)
	local nozzle = Rules.upgradeLevel(data, "Nozzle")
	local tank = Rules.upgradeLevel(data, "Tank")
	local tools, tanks = Config.Gear.Tools, Config.Gear.Tanks
	local tool = tools[math.min(nozzle, #tools)] or tools[1]
	local tankIndex = tanks[math.min(tank, #tanks)] or 1
	return tool, Gear.TANKS[tankIndex] or Gear.TANKS[1]
end

function Gear.equip(player: Player, data)
	local character = player.Character
	if not character or not data then
		return
	end
	local toolName, tankName = Gear.models(data)
	-- já está certo: não remonta (evita piscar a cada compra de outra coisa)
	local oldTool = character:FindFirstChild(Gear.TOOL_NAME)
	local oldTank = character:FindFirstChild(Gear.TANK_NAME)
	local hand = first(character, { "RightHand", "Right Arm" })
	local torso = first(character, { "UpperTorso", "Torso" })
	local root = first(character, { "HumanoidRootPart" })
	if not hand or not torso or not root then
		return
	end
	if not oldTool or oldTool:GetAttribute("Group") ~= toolName then
		if oldTool then
			oldTool:Destroy()
		end
		local tool = Kit.build(toolName, { origin = true })
		if tool then
			tool.Name = Gear.TOOL_NAME
			tool:SetAttribute("Group", toolName)
			-- empunhadura na mão, bico apontando pra frente do personagem
			local grip = hand.CFrame * CFrame.new(0, -hand.Size.Y / 2 + 0.1, -0.2)
			weldTo(tool, hand, CFrame.new(grip.Position) * root.CFrame.Rotation)
			tool.Parent = character
		end
	end
	if not oldTank or oldTank:GetAttribute("Group") ~= tankName then
		if oldTank then
			oldTank:Destroy()
		end
		local tank = Kit.build(tankName, { origin = true })
		if tank then
			tank.Name = Gear.TANK_NAME
			tank:SetAttribute("Group", tankName)
			-- encosta no meio das costas (o tanque cresce pra trás, +Z do personagem)
			local back = torso.CFrame * CFrame.new(0, 0, torso.Size.Z / 2)
			weldTo(tank, torso, back)
			tank.Parent = character
		end
	end
end

return Gear
