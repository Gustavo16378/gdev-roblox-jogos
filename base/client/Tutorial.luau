--[[
	Tutorial (cliente): uma etapa por vez, do Config do jogo (Config.Tutorial.steps).
	- Balão em cima do botão de ação (título, texto, progresso "2/5" e "Skip").
	- target: trilha de setas no chão (Beam) do pé do jogador até o alvo + marcador flutuando
	  em cima dele com o nome e a distância. Alvos: Sell, Shop, Egg, Portal ou um GdevTarget.
	- ui: anel piscando em volta do botão da grade com esse nome ("SHOP", "PETS"...).
	- done.kind = "arrive": quando chega perto, avisa o servidor (que confere a distância).
	- Botão "?" (coluna da esquerda) recomeça quando quiser. Pular: não ganha o prêmio do fim.
	Estado no servidor (Server/Tutorial).
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Lang = require(ReplicatedStorage.Shared.Base.Lang)
local Ui = require(script.Parent.Ui)
local State = require(script.Parent.State)
local Hud = require(script.Parent.Hud)
local Net = require(script.Parent.Net)
local Layout = require(script.Parent.Layout)
local Effects = require(script.Parent.Effects)

local Config = GameApi.config()
local T = Config.Tutorial
local TAGS = { Sell = "GdevSell", Shop = "GdevShop", Egg = "GdevEgg", Portal = "GdevPortal" }
local NAMES = { Sell = "SELL", Shop = "SHOP", Egg = "EGG", Portal = "PORTAL" }

Lang.add({
	["Skip tutorial"] = "Pular tutorial",
	["TUTORIAL COMPLETE!"] = "TUTORIAL COMPLETO!",
	["EGG"] = "OVO",
	["PORTAL"] = "PORTAL",
	["Press ? to see the tutorial again"] = "Aperte ? pra ver o tutorial de novo",
}, {
	{ "^STEP (%d+)/(%d+)$", "PASSO {1}/{2}" },
})

local Tutorial = {}

local player = Players.LocalPlayer
local state = { step = 0, progress = 0, count = 0 }

function Tutorial.isWindowOpen(): boolean
	return false
end

local function running(): boolean
	return state.step >= 1 and T.steps[state.step] ~= nil
end

local function positionOf(inst: Instance): Vector3?
	if inst:IsA("BasePart") then
		return inst.Position
	elseif inst:IsA("Model") then
		return inst:GetPivot().Position
	elseif inst:IsA("Attachment") then
		return inst.WorldPosition
	end
	return nil
end

-- alvo mais perto com esse nome (no mundo atual, quando a peça diz o mundo)
local function findTarget(name: string, from: Vector3): (Vector3?, Instance?)
	local list = {}
	if TAGS[name] then
		for _, inst in CollectionService:GetTagged(TAGS[name]) do
			table.insert(list, inst)
		end
	end
	for _, inst in CollectionService:GetTagged("GdevTarget") do
		if inst:GetAttribute("Target") == name then
			table.insert(list, inst)
		end
	end
	local world = State.data and State.data.World or 1
	local best, bestInst, bestD = nil, nil, math.huge
	for _, inst in list do
		local w = inst:GetAttribute("World")
		if w == nil or w == world then
			local pos = positionOf(inst)
			if pos then
				local d = (pos - from).Magnitude
				if d < bestD then
					best, bestInst, bestD = pos, inst, d
				end
			end
		end
	end
	return best, bestInst
end

local function groundY(position: Vector3, ignore: { Instance }): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(position + Vector3.new(0, 6, 0), Vector3.new(0, -200, 0), params)
	return if hit then hit.Position.Y else position.Y
end

-- botão da grade pelo nome (Hud.bigButton: célula "<NOME>Cell" > botão "<NOME>")
local function dockButton(name: string): GuiObject?
	local hud = Hud.gui()
	local cell = hud and hud:FindFirstChild(name .. "Cell", true)
	local button = cell and cell:FindFirstChild(name, true)
	return if button and button:IsA("GuiObject") then button else nil
end

function Tutorial.create(gui: ScreenGui)
	if not T.enabled or #T.steps == 0 then
		return
	end
	-- balão
	local balloon = Ui.frame({
		Name = "TutorialBalloon",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -Layout.BOTTOM.balloon),
		Size = UDim2.fromOffset(520, Layout.BOTTOM.balloonH - 8),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Visible = false,
		Parent = Hud.bottom(),
	})
	Ui.corner(balloon, 18)
	Ui.stroke(balloon, 4)
	Ui.gradient(balloon, Ui.colors.yellow, Ui.colors.orange)
	local stepLabel = Ui.label({ Position = UDim2.fromOffset(14, 8), Size = UDim2.fromOffset(160, 22), TextXAlignment = Enum.TextXAlignment.Left, Parent = balloon, Stroke = 2 })
	local title = Ui.label({ Font = Ui.TITLE_FONT, Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -28, 0, 38), Parent = balloon, Stroke = 3 })
	local body = Ui.label({ Position = UDim2.fromOffset(14, 70), Size = UDim2.new(1, -28, 0, 48), Parent = balloon, Stroke = 2 })
	local progress = Ui.label({ Font = Ui.TITLE_FONT, Position = UDim2.new(0, 14, 1, -32), Size = UDim2.fromOffset(120, 26), TextXAlignment = Enum.TextXAlignment.Left, Parent = balloon })
	local skip = Instance.new("TextButton")
	skip.Text = "Skip tutorial"
	skip.Font = Ui.FONT
	skip.TextScaled = true
	skip.TextColor3 = Color3.fromRGB(60, 30, 0)
	skip.BackgroundTransparency = 1
	skip.AnchorPoint = Vector2.new(1, 1)
	skip.Position = UDim2.new(1, -14, 1, -6)
	skip.Size = UDim2.fromOffset(150, 24)
	skip.Parent = balloon
	skip.Activated:Connect(function()
		Net.invoke("Tutorial", "skip")
		Hud.notify("Press ? to see the tutorial again", "tip")
	end)
	Layout.hint("tutorial", 100, nil)

	-- botão "?" pra recomeçar
	local helpSlot = Hud.leftSlot(48)
	local help = Ui.button({ Text = "?", Color = Ui.colors.blue, Size = UDim2.fromOffset(52, 48), Parent = helpSlot })
	help.Activated:Connect(function()
		Net.invoke("Tutorial", "restart")
	end)

	-- anel em volta do botão da grade
	local ring = Ui.frame({
		Name = "TutorialRing",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 80,
		Parent = Ui.root(gui),
	})
	Ui.corner(ring, 24)
	Ui.stroke(ring, 5, Ui.colors.yellow)
	TweenService:Create(ring, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 4 }):Play()

	-- trilha no chão + marcador
	local from = Instance.new("Attachment")
	from.Parent = workspace.Terrain
	local to = Instance.new("Attachment")
	to.Parent = workspace.Terrain
	local beam = Instance.new("Beam")
	beam.Name = "TutorialTrail"
	beam.Attachment0 = from
	beam.Attachment1 = to
	beam.Texture = T.TRAIL_TEXTURE
	beam.TextureMode = Enum.TextureMode.Static
	beam.TextureLength = 4
	beam.TextureSpeed = 1.2
	beam.Width0 = 3
	beam.Width1 = 3
	beam.FaceCamera = false
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Color = ColorSequence.new(T.TRAIL_COLOR)
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.08, 0.15),
		NumberSequenceKeypoint.new(0.9, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	beam.Segments = 1
	beam.Enabled = false
	beam.Parent = workspace.Terrain
	local markerAtt = Instance.new("Attachment")
	markerAtt.Parent = workspace.Terrain
	local marker = Instance.new("BillboardGui")
	marker.Name = "TutorialMarker"
	marker.Adornee = markerAtt
	marker.AlwaysOnTop = true
	marker.LightInfluence = 0
	marker.Size = UDim2.fromOffset(150, 90)
	marker.StudsOffset = Vector3.new(0, 6, 0)
	marker.ResetOnSpawn = false
	marker.Enabled = false
	marker.Parent = gui.Parent
	local markerName = Ui.label({ Font = Ui.TITLE_FONT, Size = UDim2.new(1, 0, 0.4, 0), TextColor3 = Ui.colors.yellow, Parent = marker, Stroke = 3 })
	local markerDist = Ui.label({ Font = Ui.TITLE_FONT, Position = UDim2.fromScale(0, 0.4), Size = UDim2.new(1, 0, 0.3, 0), Parent = marker, Stroke = 2.5 })
	Ui.label({ Text = "⬇️", Position = UDim2.fromScale(0, 0.68), Size = UDim2.new(1, 0, 0.32, 0), Parent = marker, Stroke = 0 })

	local lastArrive = 0
	local function refreshBalloon()
		local step = T.steps[state.step]
		if not step then
			return
		end
		stepLabel.Text = "STEP " .. state.step .. "/" .. #T.steps
		title.Text = step.title or ""
		body.Text = step.text
		progress.Text = if (step.done.count or 1) > 1 then state.progress .. "/" .. step.done.count else ""
	end

	Net.on("TutorialState", function(s)
		state = s
		if s.finished then
			Hud.notify("🎉 TUTORIAL COMPLETE! " .. (if s.items then T.rewardText or "" else ""), "good")
			Effects.confetti(gui, 80)
		end
		refreshBalloon()
	end)
	Net.invoke("Tutorial", "state")

	RunService.Heartbeat:Connect(function()
		local step = if running() then T.steps[state.step] else nil
		local paused = Layout.focused() or Layout.inFlight()
		local show = step ~= nil and not paused
		if balloon.Visible ~= show then
			balloon.Visible = show
			Layout.want("tutorial", show)
			if show then
				Ui.pop(balloon)
			end
		end
		helpSlot.Visible = not running()
		-- anel no botão
		local target = if step and step.ui and not paused then dockButton(step.ui) else nil
		if target and Layout.shown(target) then
			local s = Ui.scale
			local root = Ui.root(gui) :: GuiObject
			local pos = (target.AbsolutePosition - root.AbsolutePosition) / s
			local size = target.AbsoluteSize / s
			ring.Position = UDim2.fromOffset(pos.X + size.X / 2, pos.Y + size.Y / 2)
			ring.Size = UDim2.fromOffset(size.X + 16, size.Y + 16)
			ring.Visible = true
		else
			ring.Visible = false
		end
		-- trilha até o alvo do mapa
		local character = player.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not step or not step.target or not rootPart then
			beam.Enabled = false
			marker.Enabled = false
			return
		end
		local goal, inst = findTarget(step.target, rootPart.Position)
		if not goal then
			beam.Enabled = false
			marker.Enabled = false
			return
		end
		markerAtt.WorldPosition = goal
		markerName.Text = NAMES[step.target] or string.upper(step.target)
		local flat = Vector3.new(goal.X - rootPart.Position.X, 0, goal.Z - rootPart.Position.Z)
		local distance = flat.Magnitude
		markerDist.Text = math.floor(distance) .. "m"
		marker.Enabled = true
		if distance < T.ARRIVE_DIST then
			beam.Enabled = false
			if step.done.kind == "arrive" and os.clock() - lastArrive > 1 then
				lastArrive = os.clock()
				task.spawn(Net.invoke, "Tutorial", "arrive")
			end
			return
		end
		local ignore: { Instance } = { character :: Instance }
		if inst then
			table.insert(ignore, inst)
		end
		local dir = flat.Unit
		local y0 = groundY(rootPart.Position, ignore) + 0.3
		local a = Vector3.new(rootPart.Position.X, y0, rootPart.Position.Z) + dir * 2
		local b = Vector3.new(goal.X, groundY(goal, ignore) + 0.3, goal.Z) - dir * 5
		-- Beam deitado: largura no eixo Y do attachment (Y = de lado, X = pra cima)
		local side = dir:Cross(Vector3.yAxis)
		from.WorldCFrame = CFrame.fromMatrix(a, Vector3.yAxis, side)
		to.WorldCFrame = CFrame.fromMatrix(b, Vector3.yAxis, side)
		beam.Enabled = true
	end)
end

return Tutorial
