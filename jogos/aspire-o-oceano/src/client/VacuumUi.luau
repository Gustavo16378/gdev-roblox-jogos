--[[
	VacuumUi: o lado do cliente da mecânica do Aspire o Oceano.
	- Segurar o botão ASPIRAR (ou o clique/toque no mundo, ou R2 no controle) manda Net.action a
	  cada HOLD_INTERVAL. Clique numa coisa do fundo pega ela em vez de aspirar.
	- Jato de água do bico até a superfície (Beam + gotas) e som de sucção enquanto segura.
	- Barra da bacia no bloco de baixo: "% VAZIA", próximo tesouro e contagem pra encher de novo.
	- Efeitos do servidor: "drained" (faixa grande + splash), "refill", "loot", "pump" (roda gira).
	Textos em inglês: o Localize da base traduz na tela (padrões em Config.Texts).
	As pílulas de ganho, a mochila (tanque) e o resto vêm da base.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Format = require(ReplicatedStorage.Shared.Base.Format)
local Water = require(ReplicatedStorage.Shared.Water)
local WaterView = require(script.Parent.WaterView)

local Config = GameApi.config()
local W = Config.Water

local VacuumUi = {}

local player = Players.LocalPlayer

local function sound(id: string?, volume: number, speed: number?, looped: boolean?): Sound?
	if type(id) ~= "string" or id == "" then
		return nil
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = speed or 1
	s.Looped = looped == true
	s.Parent = SoundService
	return s
end

local function playOnce(id: string?, volume: number, speed: number?)
	local s = sound(id, volume, speed, false)
	if s then
		s:Play()
		s.Ended:Once(function()
			s:Destroy()
		end)
		task.delay(4, function()
			if s.Parent then
				s:Destroy()
			end
		end)
	end
end

function VacuumUi.start(app)
	local Net, Hud, Effects, Ui, State = app.Net, app.Hud, app.Effects, app.Ui, app.State
	local gui = app.gui

	---------------------------------------------------------------------------
	-- segurar pra aspirar
	---------------------------------------------------------------------------
	local holding = 0 -- quantos "dedos" seguram (botão, mouse, toque, controle)
	local held: { [any]: boolean } = {}
	local function press(key: any, on: boolean)
		if on and not held[key] then
			held[key] = true
			holding += 1
		elseif not on and held[key] then
			held[key] = nil
			holding -= 1
		end
	end

	local button = Hud.actionButton()
	button.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			press(input, true)
		end
	end)
	button.InputEnded:Connect(function(input)
		press(input, false)
	end)
	-- tecla/clique solto também conta 1 aspirada (quem só clica sem segurar)
	button.Activated:Connect(function()
		if holding == 0 then
			Net.action()
		end
	end)

	local mouse = player:GetMouse()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			-- clicou numa coisa do fundo? pega
			local w, index = WaterView.lootFromPart(mouse.Target)
			if w and index then
				task.spawn(function()
					local r = WaterView.pick(w, index)
					if r then
						VacuumUi.picked(r)
					end
				end)
				return
			end
			-- toque na tela do celular: só o botão aspira (senão girar a câmera aspira)
			if t == Enum.UserInputType.MouseButton1 then
				press(input, true)
			end
		elseif input.KeyCode == Enum.KeyCode.ButtonR2 then
			press(input, true)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		press(input, false)
	end)
	-- perdeu o foco (alt-tab): solta tudo
	UserInputService.WindowFocusReleased:Connect(function()
		table.clear(held)
		holding = 0
	end)

	---------------------------------------------------------------------------
	-- jato de água e som
	---------------------------------------------------------------------------
	local fxFolder = Instance.new("Folder")
	fxFolder.Name = "AsoVacuumFx"
	fxFolder.Parent = workspace
	local waterPoint = Instance.new("Part")
	waterPoint.Name = "WaterPoint"
	waterPoint.Anchored = true
	waterPoint.CanCollide = false
	waterPoint.CanQuery = false
	waterPoint.CanTouch = false
	waterPoint.Transparency = 1
	waterPoint.Size = Vector3.one
	waterPoint.Parent = fxFolder
	local a1 = Instance.new("Attachment")
	a1.Parent = waterPoint
	local drops = Instance.new("ParticleEmitter")
	drops.Rate = 0
	drops.Speed = NumberRange.new(5, 9)
	drops.SpreadAngle = Vector2.new(25, 25)
	drops.EmissionDirection = Enum.NormalId.Top
	drops.Lifetime = NumberRange.new(0.35, 0.6)
	drops.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
	drops.Transparency = NumberSequence.new(0.1, 0.8)
	drops.LightEmission = 0.3
	drops.Parent = a1
	local beam = Instance.new("Beam")
	beam.Attachment1 = a1
	beam.FaceCamera = true
	beam.Segments = 12
	beam.Width0 = 0.35
	beam.Width1 = 1.1
	beam.CurveSize0 = 2.5
	beam.CurveSize1 = 0
	beam.LightEmission = 0.25
	beam.Transparency = NumberSequence.new(0.15, 0.45)
	beam.TextureSpeed = 3
	beam.Enabled = false
	beam.Parent = fxFolder
	local a0: Attachment? = nil
	local suckSound = sound(Config.Sounds.suck, 0.35, 1.5, true)

	-- ponto da superfície mais perto (ou na frente do jogador, se ele está em cima da água)
	local function surfacePoint(root: BasePart, w: number): Vector3?
		local basin = Water.basin(Config, w)
		local c = Water.center(Config, w)
		local ahead = root.Position + root.CFrame.LookVector * 7
		local hx, hz = basin.size.x / 2 - 1, basin.size.z / 2 - 1
		local x = math.clamp(ahead.X, c.X - hx, c.X + hx)
		local z = math.clamp(ahead.Z, c.Z - hz, c.Z + hz)
		local y = WaterView.surface(w)
		local p = Vector3.new(x, y, z)
		if (p - root.Position).Magnitude > W.REACH + 14 then
			return nil
		end
		return p
	end

	local lastFire = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		local data = State.data
		local g = data and data.Game
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local active = false
		if holding > 0 and root and root:IsA("BasePart") and g and type(g.W) == "number" then
			if now - lastFire >= Config.HOLD_INTERVAL then
				lastFire = now
				Net.action()
			end
			local f = WaterView.level(g.W)
			local p = if f < 0.999 and not g.RefillIn then surfacePoint(root, g.W) else nil
			if p then
				active = true
				waterPoint.CFrame = CFrame.new(p)
				-- bico: frente da ferramenta na mão (ou na frente do peito)
				if not a0 or not a0.Parent then
					a0 = Instance.new("Attachment")
					a0.Name = "AsoNozzle"
					a0.Parent = root
				end
				local tool = character:FindFirstChild("AsoTool")
				local tip = root.CFrame * CFrame.new(1, 0.3, -2.5)
				if tool and tool:IsA("Model") then
					local cf, size = tool:GetBoundingBox()
					tip = cf * CFrame.new(0, 0, -size.Z / 2)
				end
				;(a0 :: Attachment).WorldPosition = tip.Position
				beam.Attachment0 = a0
			end
		end
		beam.Enabled = active
		drops.Rate = if active then 45 else 0
		if suckSound then
			if active and not suckSound.IsPlaying then
				suckSound:Play()
			elseif not active and suckSound.IsPlaying then
				suckSound:Stop()
			end
		end
		local world = if g and type(g.W) == "number" then g.W else 1
		local color = W.Worlds[world] and W.Worlds[world].water or Config.Resource.color
		beam.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.35), color)
		drops.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.5))
	end)

	---------------------------------------------------------------------------
	-- barra da bacia (bloco de baixo, faixa livre pro jogo 252..320)
	---------------------------------------------------------------------------
	local bar = Ui.frame({
		Name = "BasinBar",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -256),
		Size = UDim2.fromOffset(440, 58),
		BackgroundColor3 = Ui.colors.dark,
		BackgroundTransparency = 0.15,
		Parent = Hud.bottom(),
	})
	Ui.corner(bar, 14)
	Ui.stroke(bar, 3)
	local track = Ui.frame({
		Name = "Track",
		Position = UDim2.fromOffset(8, 30),
		Size = UDim2.new(1, -16, 0, 20),
		BackgroundColor3 = Color3.fromRGB(16, 40, 70),
		Parent = bar,
	})
	Ui.corner(track, 10)
	-- a barra mostra a água que SOBROU (vai esvaziando junto com a piscina)
	local level = Ui.frame({
		Name = "Water",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Config.Resource.color,
		Parent = track,
	})
	Ui.corner(level, 10)
	local marker = Ui.label({
		Name = "Next",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(26, 26),
		Text = "🧰",
		Stroke = 0,
		ZIndex = 3,
		Parent = track,
	})
	local title = Ui.label({
		Name = "Title",
		Position = UDim2.fromOffset(10, 4),
		Size = UDim2.new(0.62, -10, 0, 24),
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Ui.TITLE_FONT,
		Stroke = 2,
		Parent = bar,
	})
	local hint = Ui.label({
		Name = "Hint",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 6),
		Size = UDim2.new(0.38, -10, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = Color3.fromRGB(255, 220, 90),
		Stroke = 2,
		Parent = bar,
	})
	local refillEnds = 0
	State.changed:Connect(function(data)
		local g = data and data.Game
		if type(g) == "table" and g.RefillIn then
			refillEnds = os.clock() + g.RefillIn
		elseif type(g) == "table" then
			refillEnds = 0
		end
	end)
	task.spawn(function()
		while true do
			local data = State.data
			local g = data and data.Game
			if type(g) == "table" and type(g.W) == "number" then
				local w = g.W
				local f = WaterView.level(w)
				local name = Config.Worlds[w].name
				level.Size = UDim2.fromScale(math.clamp(1 - f, 0, 1), 1)
				title.Text = (Config.Worlds[w].icon or "💧") .. " " .. name .. "  " .. math.floor(f * 100 + 1e-6) .. "% DRAINED"
				if refillEnds > 0 then
					local left = math.max(0, math.ceil(refillEnds - os.clock()))
					hint.Text = "Refilling in " .. left .. "s"
					marker.Visible = false
				else
					local nextF, kind = Water.nextReveal(Config, w, g.F or 0)
					if nextF and kind then
						local def = Water.loot(Config, kind)
						marker.Visible = true
						marker.Text = def.icon or "✨"
						marker.Position = UDim2.fromScale(1 - nextF, 0.5)
						hint.Text = "Next: " .. def.icon .. " " .. def.name .. " at " .. math.floor(nextF * 100 + 0.5) .. "%"
					else
						marker.Visible = false
						hint.Text = if (g.C or 0) > 0 then "Refill #" .. g.C else ""
					end
				end
			end
			task.wait(0.1)
		end
	end)

	---------------------------------------------------------------------------
	-- coisas do fundo, esvaziou, encheu, bomba
	---------------------------------------------------------------------------
	local function onReveal(spot, pos: Vector3)
		local color = if spot.kind == "Chest" then Color3.fromRGB(255, 205, 60) else Color3.fromRGB(150, 230, 255)
		Effects.burst(pos + Vector3.new(0, 1, 0), color, if spot.kind == "Chest" then 30 else 12)
		playOnce(Config.Sounds.splash, 0.4, 1.3)
	end

	function VacuumUi.picked(r)
		Effects.burst(r.position + Vector3.new(0, 1, 0), Color3.fromRGB(255, 220, 80), if r.kind == "Chest" then 40 else 16)
		playOnce(Config.Sounds.pick, 0.5, if r.kind == "Chest" then 0.8 else 1.2)
		if r.kind == "Chest" then
			Effects.confetti(gui, 30)
		end
	end

	WaterView.start(State, onReveal, VacuumUi.picked)

	-- faixa grande no meio da tela quando esvazia
	local function banner(text: string, color: Color3)
		local root = Ui.root(gui)
		local label = Ui.label({
			Name = "DrainBanner",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.36),
			Size = UDim2.fromOffset(640, 90),
			Font = Ui.TITLE_FONT,
			TextColor3 = color,
			Text = text,
			Stroke = 4,
			ZIndex = 60,
			Parent = root,
		})
		local scale = Instance.new("UIScale")
		scale.Scale = 0.2
		scale.Parent = label
		TweenService:Create(scale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		task.delay(2.2, function()
			TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
			task.wait(0.45)
			label:Destroy()
		end)
	end

	Net.on("Fx", function(kind: string, a: any, b: any)
		if kind == "drained" then
			local w = tonumber(a) or 1
			banner(string.upper(Config.Worlds[w].name) .. " DRAINED!", Color3.fromRGB(110, 220, 255))
			Hud.notify("+" .. Format.amount(tonumber(b) or 0, Config.Currency.icon) .. "  " .. "Grab the treasure before it refills!", "good")
			playOnce(Config.Sounds.splash, 0.7, 0.8)
			Effects.shake(0.4, 0.4)
		elseif kind == "refill" then
			Hud.notify("It's filling up again!", "info")
			playOnce(Config.Sounds.splash, 0.5, 0.6)
		elseif kind == "pump" then
			WaterView.pumpSpin(tonumber(a) or 1)
			playOnce(Config.Sounds.splash, 0.35, 1.6)
		end
	end)
end

return VacuumUi
