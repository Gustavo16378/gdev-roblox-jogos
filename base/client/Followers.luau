--[[
	Followers: pets equipados seguindo cada jogador do servidor (só na tela de cada um, sem física).
	Lê o atributo Pets do jogador ("id:tier#mut/tam,..." que o Core publica) e monta os modelos
	com o PetModel (modelo importado em ReplicatedStorage.Assets.Pets ou placeholder).
	Só desenha quem está a menos de RANGE studs.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Mutations = require(ReplicatedStorage.Shared.Base.Mutations)
local PetModel = require(ReplicatedStorage.Shared.Base.PetModel)

local Config = GameApi.config()

local Followers = {}

Followers.HEIGHT = 2.2
Followers.RANGE = 160

type Entry = { model: Model, offset: Vector3, cf: CFrame }
local folder: Folder
local byPlayer: { [Player]: { Entry } } = {}

local function clear(p: Player)
	for _, e in byPlayer[p] or {} do
		e.model:Destroy()
	end
	byPlayer[p] = nil
end

local function build(p: Player)
	clear(p)
	local keys = p:GetAttribute("Pets")
	if type(keys) ~= "string" or keys == "" then
		return
	end
	local list = {}
	local parts = string.split(keys, ",")
	for i, key in parts do
		local base, m, sz = Mutations.splitKey(key)
		local id, e = string.match(base, "^([^:]+):?(%d*)$")
		if id and Config._petById[id] then
			local model = PetModel.build(Config, { id = id, e = tonumber(e) or 0, m = m, sz = sz }, Followers.HEIGHT)
			model.Parent = folder
			local n = #parts
			local angle = (i - (n + 1) / 2) * 0.7
			local offset = Vector3.new(math.sin(angle) * 4.5, 0, 4 + math.cos(angle) * 1.5)
			table.insert(list, { model = model, offset = offset, cf = model:GetPivot() })
		end
	end
	byPlayer[p] = list
end

-- selo "👑 VIP" em cima da cabeça de quem tem o passe VIP (atributo VIP, do Core)
local function vipTag(p: Player)
	local function apply()
		local character = p.Character
		local head = character and character:FindFirstChild("Head")
		if not head then
			return
		end
		local old = head:FindFirstChild("VipTag")
		if p:GetAttribute("VIP") ~= true then
			if old then
				old:Destroy()
			end
			return
		end
		if old then
			return
		end
		local tag = Instance.new("BillboardGui")
		tag.Name = "VipTag"
		tag.Size = UDim2.fromOffset(90, 30)
		tag.StudsOffset = Vector3.new(0, 2.6, 0)
		tag.MaxDistance = 80
		tag.LightInfluence = 0
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.LuckiestGuy
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(255, 215, 60)
		label.Text = "👑 VIP"
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2.5
		stroke.Parent = label
		label.Parent = tag
		tag.Parent = head
	end
	p:GetAttributeChangedSignal("VIP"):Connect(apply)
	p.CharacterAdded:Connect(function(character)
		character:WaitForChild("Head", 5)
		apply()
	end)
	apply()
end

local function track(p: Player)
	build(p)
	vipTag(p)
	p:GetAttributeChangedSignal("Pets"):Connect(function()
		build(p)
	end)
end

function Followers.start()
	folder = Instance.new("Folder")
	folder.Name = "Followers"
	folder.Parent = workspace
	for _, p in Players:GetPlayers() do
		track(p)
	end
	Players.PlayerAdded:Connect(track)
	Players.PlayerRemoving:Connect(clear)
	local camera = workspace.CurrentCamera
	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		for p, list in byPlayer do
			local character = p.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local near = root ~= nil and camera ~= nil and (root.Position - camera.CFrame.Position).Magnitude < Followers.RANGE
			for i, e in list do
				if not root or not near then
					e.model.Parent = nil
				else
					e.model.Parent = folder
					local rcf = root.CFrame
					local hip = root.Position.Y - root.Size.Y / 2 - 2.6
					local goalPos = (rcf * CFrame.new(e.offset)).Position
					goalPos = Vector3.new(goalPos.X, hip + math.sin(t * 3 + i) * 0.35 + 0.4, goalPos.Z)
					local goal = CFrame.lookAt(goalPos, goalPos + rcf.LookVector)
					e.cf = e.cf:Lerp(goal, math.clamp(dt * 8, 0, 1))
					e.model:PivotTo(e.cf)
				end
			end
		end
	end)
end

return Followers
