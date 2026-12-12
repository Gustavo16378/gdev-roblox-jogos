--[[
	Portals (servidor): portal do mapa pro mundo N. O jogo põe a peça (modelo do Blender ou um
	arco) com a tag GdevPortal e o atributo World = N; a base coloca a placa com o nome do mundo,
	o "E" e a viagem. Portal trancado: o "E" abre a janela de Mundos no mundo certo (lá mostra
	preço e rebirths). A linha de cadeado da placa é de cada jogador (Client/Portals reescreve).
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Rules = require(ReplicatedStorage.Shared.Base.Rules)
local Format = require(ReplicatedStorage.Shared.Base.Format)
local PlayerData = require(script.Parent.PlayerData)

local Config = GameApi.config()

local Portals = {}

Portals.SIGN_TAG = "GdevPortalSign"

local core: any
local lastUse: { [Player]: number } = {}

local function label(parent: Instance, text: string, y: number, h: number, color: Color3, name: string?): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name or "Line"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, h)
	t.Position = UDim2.fromScale(0, y)
	t.Font = Enum.Font.LuckiestGuy
	t.TextScaled = true
	t.TextColor3 = color
	t.Text = text
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = Color3.fromRGB(16, 16, 30)
	s.Parent = t
	t.Parent = parent
	return t
end

local function use(player: Player, world: number)
	local now = os.clock()
	if now - (lastUse[player] or 0) < 1 then
		return
	end
	lastUse[player] = now
	local data = PlayerData.get(player)
	if not data or not Config.Worlds[world] then
		return
	end
	if Rules.worldUnlocked(data, world) then
		if data.World ~= world then
			core.travel(player, world)
		end
	else
		core.openPanel(player, "Worlds", tostring(world))
	end
end

local function attach(part: Instance)
	local world = tonumber(part:GetAttribute("World"))
	local def = world and Config.Worlds[world]
	if not def or not (part:IsA("BasePart") or part:IsA("Model")) then
		return
	end
	local anchor: BasePart? = if part:IsA("BasePart") then part else (part :: Model).PrimaryPart
		or part:FindFirstChildWhichIsA("BasePart", true)
	if not anchor then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Travel"
	prompt.ObjectText = def.name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor
	prompt.Triggered:Connect(function(player)
		use(player, world :: number)
	end)

	local sign = Instance.new("BillboardGui")
	sign.Name = "PortalSign"
	sign.Size = UDim2.fromScale(16, 7)
	sign.StudsOffsetWorldSpace = Vector3.new(0, anchor.Size.Y / 2 + 5, 0)
	sign.MaxDistance = 260
	sign.LightInfluence = 0
	sign.AlwaysOnTop = false
	sign:SetAttribute("World", world)
	label(sign, (def.icon or "") .. " " .. def.name, 0, 0.55, Color3.new(1, 1, 1), "Name")
	local status = label(sign, "", 0.58, 0.4, Color3.fromRGB(255, 215, 60), "Status")
	-- texto padrão (o cliente troca pelo do jogador)
	status.Text = if (def.price or 0) > 0 then Format.amount(def.price, Config.Currency.icon) else ""
	sign.Parent = anchor
	CollectionService:AddTag(sign, Portals.SIGN_TAG)
end

function Portals.start(coreModule)
	core = coreModule
	for _, part in CollectionService:GetTagged("GdevPortal") do
		task.spawn(attach, part)
	end
	CollectionService:GetInstanceAddedSignal("GdevPortal"):Connect(attach)
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		lastUse[p] = nil
	end)
end

return Portals
