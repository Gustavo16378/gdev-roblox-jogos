--[[
	DigUi: o lado do cliente da escavação.
	- Cavar: segurar o botão CAVAR (ou a tecla F) cava o bloco embaixo do jogador; clicar/tocar
	  e segurar num bloco do SEU terreno cava aquele bloco. O ritmo é o da ferramenta
	  (DigRules.interval); o servidor confere tudo.
	- No PC, o bloco embaixo do mouse ganha um contorno.
	- Efeitos (remote DigFx, pra todo mundo ver): poeira e pedrinhas na cor da camada a cada
	  golpe e bloco quebrado, ferramenta balançando, som; tesouro sobe girando com o nome e o
	  valor, o baú abre a tampa.
	- Profundímetro no bloco de baixo: "⛏️ 12 m · ARGILA" e quanto falta pra próxima camada.
	- Botão do lado: SUBIR (no fundo do buraco: vai pro quiosque), MEU BURACO (volta onde parou)
	  e AREIA NOVA (terreno quase todo cavado).
	- Alvo "Dig" do tutorial e a placa "SEU TERRENO" só na tela do dono.
]]

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Format = require(ReplicatedStorage.Shared.Base.Format)
local DigRules = require(ReplicatedStorage.Shared.DigRules)
local Kit = require(ReplicatedStorage.Shared.Kit)

local Config = GameApi.config()
local D = Config.Dig
local B = D.BLOCK
local DEPTH = DigRules.depthMax(Config)

local DigUi = {}

DigUi.FX_RANGE = 140 -- studs: efeito de golpe dos outros só perto da câmera

local player = Players.LocalPlayer

---------------------------------------------------------------------------
-- terreno do jogador
---------------------------------------------------------------------------

local function plotsFolder(): Instance?
	return workspace:FindFirstChild("CapPlots")
end

local function myPlot(): Model?
	local f = plotsFolder()
	local m = f and f:FindFirstChild(tostring(player.UserId))
	return if m and m:IsA("Model") then m else nil
end

local function rootOf(): (BasePart?, Humanoid?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return if root and root:IsA("BasePart") then root else nil, humanoid
end

local function isMine(part: Instance?): boolean
	local plot = myPlot()
	return part ~= nil and plot ~= nil and part:IsDescendantOf(plot) and CollectionService:HasTag(part, "CapBlock")
end

---------------------------------------------------------------------------
-- sons e efeitos
---------------------------------------------------------------------------

local function play(id: string?, volume: number, pitch: number?)
	if not id or id == "" then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = (pitch or 1) * (0.92 + math.random() * 0.16)
	s.Parent = SoundService
	s:Play()
	Debris:AddItem(s, 2)
end

local function near(pos: Vector3): boolean
	local camera = workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - pos).Magnitude <= DigUi.FX_RANGE
end

-- pedrinhas voando na cor da camada
local function debris(pos: Vector3, color: Color3, count: number)
	for _ = 1, count do
		local c = Instance.new("Part")
		c.Size = Vector3.one * (0.45 + math.random() * 0.5)
		c.Color = color
		c.Material = Enum.Material.SmoothPlastic
		c.CanCollide = false
		c.CanQuery = false
		c.CanTouch = false
		c.CastShadow = false
		c.CFrame = CFrame.new(pos + Vector3.new(math.random() * 2 - 1, 1.5, math.random() * 2 - 1))
			* CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		c.Parent = workspace
		c.AssemblyLinearVelocity = Vector3.new(math.random(-12, 12), math.random(16, 26), math.random(-12, 12))
		c.AssemblyAngularVelocity = Vector3.new(math.random(-8, 8), math.random(-8, 8), math.random(-8, 8))
		TweenService:Create(c, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.one * 0.1 }):Play()
		Debris:AddItem(c, 0.85)
	end
end

-- ferramenta balançando (Weld "CapToolWeld" que o servidor pôs na mão ou embaixo do jogador)
local baseC0: { [Weld]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
local swingTween: Tween? = nil
local function swing()
	local character = player.Character
	local tool = character and character:FindFirstChild("CapTool")
	local weld = tool and tool:FindFirstChild("CapToolWeld", true)
	if not weld or not weld:IsA("Weld") then
		return
	end
	local base = baseC0[weld]
	if not base then
		base = weld.C0
		baseC0[weld] = base
	end
	if swingTween then
		swingTween:Cancel()
	end
	local hit
	local gripY = weld:GetAttribute("GripY")
	if type(gripY) == "number" then
		-- gira em volta da pegada, pra frente e pra baixo
		local grip = CFrame.new(0, gripY, 0)
		hit = grip * CFrame.Angles(math.rad(-55), 0, 0) * grip:Inverse() * base
	else
		-- escavadeira: dá um pulinho
		hit = base * CFrame.new(0, 0.35, 0) * CFrame.Angles(math.rad(-6), 0, 0)
	end
	weld.C0 = hit
	swingTween = TweenService:Create(weld, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { C0 = base })
	;(swingTween :: Tween):Play()
end

-- tesouro: sobe girando, o baú abre, mostra nome e valor e voa pro jogador
local function reveal(app, id: string, pos: Vector3, coins: number, mine: boolean)
	local t = DigRules.treasureById(Config, id)
	if not t then
		return
	end
	local model = Kit.build(t.model, { height = 2.6, cframe = CFrame.new(pos) })
	if not model then
		return
	end
	model.Parent = workspace
	local pivot0 = model:GetPivot()
	local lids = {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "Lid" or p.Name == "LidBand") then
			table.insert(lids, { part = p, offset = pivot0:ToObjectSpace(p.CFrame) })
		end
	end
	local primary = model.PrimaryPart
	if primary then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 220, 120)
		light.Range = 12
		light.Brightness = 2
		light.Parent = primary
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromScale(9, 3.2)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 4.5, 0)
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		gui.Adornee = primary
		local function line(text: string, y: number, h: number, color: Color3)
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency = 1
			l.Size = UDim2.fromScale(1, h)
			l.Position = UDim2.fromScale(0, y)
			l.Font = Enum.Font.LuckiestGuy
			l.TextScaled = true
			l.TextColor3 = color
			l.Text = text
			local s = Instance.new("UIStroke")
			s.Thickness = 3
			s.Color = Color3.fromRGB(16, 16, 30)
			s.Parent = l
			l.Parent = gui
		end
		line(t.icon .. " " .. t.name, 0, 0.55, Color3.new(1, 1, 1))
		line("+" .. Format.amount(coins, Config.Currency.icon), 0.55, 0.45, Color3.fromRGB(255, 215, 60))
		gui.Parent = model
	end
	if mine then
		play(Config.Sounds.treasure, 0.7, 1)
		app.Effects.confetti(app.gui, 24)
	end
	app.Effects.burst(pos, Color3.fromRGB(255, 220, 90), 26)
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local a = os.clock() - t0
		local root = rootOf()
		local p, s, open = pos, 1, 0
		if a < 0.45 then
			local f = a / 0.45
			local ease = 1 - (1 - f) ^ 3
			p = pos + Vector3.new(0, 5 * ease, 0)
			s = 0.4 + 0.9 * ease
		elseif a < 1.7 then
			p = pos + Vector3.new(0, 5 + math.sin((a - 0.45) * 4) * 0.3, 0)
			s = 1.3 - 0.2 * math.min(1, (a - 0.45) * 4)
			open = math.min(1, (a - 0.45) * 3)
		elseif a < 2.1 then
			local f = (a - 1.7) / 0.4
			local goal = if mine and root then root.Position else pos + Vector3.new(0, 12, 0)
			p = (pos + Vector3.new(0, 5, 0)):Lerp(goal, f * f)
			s = 1.1 * (1 - f) + 0.05
			open = 1
		else
			conn:Disconnect()
			model:Destroy()
			return
		end
		model:ScaleTo(math.max(0.05, s))
		model:PivotTo(CFrame.new(p) * CFrame.Angles(0, a * 3, 0))
		local pivot = model:GetPivot()
		for _, lid in lids do
			local off = lid.offset
			local scaled = CFrame.new(off.Position * s) * off.Rotation
			lid.part.CFrame = pivot * scaled * CFrame.new(0, 0.7 * open * s, 0.4 * open * s) * CFrame.Angles(-1.1 * open, 0, 0)
		end
	end)
end

---------------------------------------------------------------------------

function DigUi.start(app)
	local Net, Hud, Ui, State, Effects = app.Net, app.Hud, app.Ui, app.State, app.Effects
	local Layout = app.Layout

	-- golpes: botão, tecla F, clique/toque no bloco
	local holding: string? = nil -- "down" | "pointer"
	local pointer: Vector2? = nil -- posição do toque/mouse (tela)
	local nextHit = 0

	local function interval(): number
		local data = State.data
		return if data and data.Upgrades then DigRules.interval(Config, data) else 0.35
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local function blockAtScreen(screen: Vector2, viewport: boolean): BasePart?
		local camera = workspace.CurrentCamera
		local f = plotsFolder()
		if not camera or not f then
			return nil
		end
		params.FilterDescendantsInstances = { f }
		local ray = if viewport then camera:ViewportPointToRay(screen.X, screen.Y) else camera:ScreenPointToRay(screen.X, screen.Y)
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 250, params)
		if hit and CollectionService:HasTag(hit.Instance, "CapBlock") then
			return hit.Instance :: BasePart
		end
		return nil
	end

	local function currentPointerBlock(): BasePart?
		if UserInputService.MouseEnabled and not UserInputService.TouchEnabled then
			return blockAtScreen(UserInputService:GetMouseLocation(), true)
		end
		return if pointer then blockAtScreen(pointer, false) else nil
	end

	local function hit()
		if holding == "down" then
			Net.action({ down = true })
			swing()
		elseif holding == "pointer" then
			local block = currentPointerBlock()
			if block then
				Net.action({ block = block })
				swing()
			end
		end
	end

	local function startHold(kind: string)
		holding = kind
		local now = os.clock()
		if now >= nextHit then
			hit()
			nextHit = now + interval()
		end
	end
	local function stopHold(kind: string?)
		if not kind or holding == kind then
			holding = nil
		end
	end

	local button = Hud.actionButton()
	button.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			startHold("down")
		end
	end)
	button.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			stopHold("down")
		end
	end)
	button.MouseLeave:Connect(function()
		stopHold("down")
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local t = input.UserInputType
		if input.KeyCode == Enum.KeyCode.F then
			startHold("down")
		elseif t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			local block = blockAtScreen(Vector2.new(input.Position.X, input.Position.Y), false)
			if block then
				pointer = Vector2.new(input.Position.X, input.Position.Y)
				startHold("pointer")
			end
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if holding == "pointer" and input.UserInputType == Enum.UserInputType.Touch then
			pointer = Vector2.new(input.Position.X, input.Position.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if input.KeyCode == Enum.KeyCode.F then
			stopHold("down")
		elseif t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			stopHold("pointer")
			if t == Enum.UserInputType.MouseButton1 then
				stopHold("down")
			end
		end
	end)

	-- contorno no bloco embaixo do mouse (PC)
	local box = Instance.new("SelectionBox")
	box.Name = "DigHover"
	box.LineThickness = 0.06
	box.Color3 = Color3.new(1, 1, 1)
	box.SurfaceTransparency = 0.9
	box.SurfaceColor3 = Color3.new(1, 1, 1)
	box.Transparency = 0.2
	box.Parent = player:WaitForChild("PlayerGui")

	RunService.Heartbeat:Connect(function()
		if holding then
			local now = os.clock()
			if now >= nextHit then
				hit()
				nextHit = now + interval()
			end
		end
		if UserInputService.MouseEnabled then
			local block = blockAtScreen(UserInputService:GetMouseLocation(), true)
			box.Adornee = if isMine(block) then block else nil
		end
	end)

	-- efeitos do servidor
	Net.on("DigFx", function(kind: string, owner: number, a: any, b: any, c: any)
		local mine = owner == player.UserId
		if kind == "hit" then
			local pos, color = a :: Vector3, b :: Color3
			if mine or near(pos) then
				Effects.burst(pos + Vector3.new(0, B / 2, 0), color, 5)
			end
			if mine then
				play(Config.Sounds.hit, 0.35, 1.2)
			end
		elseif kind == "break" then
			local pos, color = a :: Vector3, b :: Color3
			if mine or near(pos) then
				Effects.burst(pos, color, 12)
				debris(pos, color, if mine then 5 else 3)
			end
			if mine then
				play(Config.Sounds.dig, 0.55, 1)
				Effects.shake(0.08, 0.12)
			end
		elseif kind == "treasure" then
			local pos = b :: Vector3
			if mine or near(pos) then
				reveal(app, a :: string, pos, c :: number, mine)
			end
		end
	end)

	-- profundímetro (bloco de baixo, faixa livre pro jogo)
	local meter = Ui.frame({
		Name = "DepthMeter",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -Layout.BOTTOM.quick),
		Size = UDim2.fromOffset(330, 62),
		BackgroundColor3 = Ui.colors.dark,
		BackgroundTransparency = 0.25,
		Parent = Hud.bottom(),
	})
	Ui.corner(meter, 16)
	local meterStroke = Ui.stroke(meter, 3)
	local depthLabel = Ui.label({
		Size = UDim2.new(1, -16, 0.6, 0),
		Position = UDim2.fromOffset(8, 2),
		Font = Ui.TITLE_FONT,
		Parent = meter,
		Stroke = 3,
	})
	local nextLabel = Ui.label({
		Size = UDim2.new(1, -16, 0.36, 0),
		Position = UDim2.new(0, 8, 0.6, 0),
		TextColor3 = Color3.fromRGB(215, 225, 255),
		Parent = meter,
		Stroke = 2,
	})

	-- botão SUBIR / MEU BURACO / AREIA NOVA
	local tp = Hud.sideBottomButton(1, "DigTeleport", "SURFACE", "⬆️", Ui.colors.orange)
	tp.Visible = false
	local tpMode = "surface"
	local function setIcon(icon: string)
		local face = tp:FindFirstChild("Face")
		local label = face and face:FindFirstChild("Icon")
		if label and label:IsA("TextLabel") then
			label.Text = icon
		end
	end
	tp.Activated:Connect(function()
		local result = Net.invoke("DigTeleport", tpMode)
		if result and result.ok and tpMode == "surface" then
			Effects.shake(0.15, 0.3)
		end
	end)

	-- alvo do tutorial e placa "SEU TERRENO" só pra mim
	local marker = Instance.new("Part")
	marker.Name = "CapDigTarget"
	marker.Anchored = true
	marker.CanCollide = false
	marker.CanQuery = false
	marker.CanTouch = false
	marker.Transparency = 1
	marker.Size = Vector3.one
	marker.Parent = workspace
	local sign = Instance.new("BillboardGui")
	sign.Size = UDim2.fromScale(14, 3)
	sign.StudsOffsetWorldSpace = Vector3.new(0, 9, 0)
	sign.LightInfluence = 0
	sign.MaxDistance = 400
	sign.Adornee = marker
	local signLabel = Ui.label({
		Size = UDim2.fromScale(1, 1),
		Font = Ui.TITLE_FONT,
		Text = "⬇️ YOUR PLOT ⬇️",
		TextColor3 = Color3.fromRGB(120, 255, 140),
		Parent = sign,
		Stroke = 3,
	})
	signLabel.Name = "YourPlot"
	sign.Parent = player:WaitForChild("PlayerGui")
	local markedWorld = nil

	local last = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now - last < 0.1 then
			return
		end
		last = now
		local plot = myPlot()
		local root, humanoid = rootOf()
		local origin = plot and plot:GetAttribute("Origin")
		local world = (plot and plot:GetAttribute("World")) or (State.data and State.data.World) or 1
		if typeof(origin) == "Vector3" then
			marker.Position = origin + Vector3.new(0, 1, 0)
			if markedWorld ~= world then
				markedWorld = world
				marker:SetAttribute("World", world)
				marker:SetAttribute("Target", "Dig")
				CollectionService:AddTag(marker, "GdevTarget")
			end
		end
		-- <layout> com painel aberto o profundímetro some (igual à barra de nível)
		meter.Visible = not Layout.focused()
		-- profundidade: metros abaixo do chão (y = 0 em todos os mundos)
		local depth = 0
		if root and humanoid then
			local feet = root.Position.Y - humanoid.HipHeight - root.Size.Y / 2
			depth = math.clamp(math.floor(-feet / B + 0.5), 0, DEPTH)
		end
		local look = DigRules.layerLook(Config, world, depth + 1)
		local li = DigRules.layerIndex(Config, depth + 1)
		depthLabel.Text = "⛏️ " .. depth .. " m · " .. string.upper(look.name)
		meterStroke.Color = look.color
		if depth >= DEPTH then
			nextLabel.Text = "BEDROCK"
		elseif li < #D.Layers then
			local nextLook = DigRules.layerLook(Config, world, li * D.LAYER_DEPTH + 1)
			nextLabel.Text = string.upper(nextLook.name) .. " in " .. (li * D.LAYER_DEPTH - depth) .. " m"
		else
			nextLabel.Text = "BEDROCK in " .. (DEPTH - depth) .. " m"
		end
		-- botão do lado
		local mode = nil
		local far = true
		if root and typeof(origin) == "Vector3" then
			local flat = Vector3.new(root.Position.X - origin.X, 0, root.Position.Z - origin.Z)
			far = flat.Magnitude > 26
		end
		local data = State.data
		local extra = data and data.Game
		local dug = (plot and plot:GetAttribute("Dug")) or 0
		local maxDepth = (plot and plot:GetAttribute("MaxDepth")) or 0
		if depth >= 2 then
			mode = "surface"
		elseif not far and (maxDepth >= DEPTH or DigRules.dugFraction(Config, dug) >= 0.6) then
			mode = "refill"
		elseif far and extra and extra.HasHole then
			mode = "hole"
		end
		tp.Visible = mode ~= nil
		if mode and mode ~= tpMode then
			tpMode = mode
			if mode == "surface" then
				Ui.setText(tp, "SURFACE")
				Ui.setColor(tp, Ui.colors.orange)
				setIcon("⬆️")
			elseif mode == "hole" then
				Ui.setText(tp, "MY HOLE")
				Ui.setColor(tp, Ui.colors.cyan)
				setIcon("⬇️")
			else
				Ui.setText(tp, "NEW SAND")
				Ui.setColor(tp, Ui.colors.blue)
				setIcon("🌊")
			end
		end
		sign.Enabled = far and typeof(origin) == "Vector3"
	end)
end

return DigUi
