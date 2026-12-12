--[[
	Effects: os "momentos de recompensa".
	Explosão de partículas no mundo, confete na tela, tremida de câmera, número subindo em cima
	da cabeça e a PÍLULA DE GANHO ("+368 🪨" que nasce no meio da tela e voa até o contador).
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Effects = {}

local player = Players.LocalPlayer

-- explosão de partículas num ponto do mundo
function Effects.burst(position: Vector3, color: Color3, count: number?)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = position
	anchor.Parent = workspace

	local sparks = Instance.new("ParticleEmitter")
	sparks.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	sparks.LightEmission = 0.8
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
	sparks.Transparency = NumberSequence.new(0, 1)
	sparks.Speed = NumberRange.new(14, 26)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Lifetime = NumberRange.new(0.5, 0.9)
	sparks.Drag = 4
	sparks.Rate = 0
	sparks.Shape = Enum.ParticleEmitterShape.Sphere
	sparks.Parent = anchor

	local stars = sparks:Clone()
	stars.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0) })
	stars.Speed = NumberRange.new(6, 12)
	stars.Lifetime = NumberRange.new(0.8, 1.3)
	stars.Acceleration = Vector3.new(0, -12, 0)
	stars.Parent = anchor

	sparks:Emit(count or 30)
	stars:Emit(math.floor((count or 30) * 0.7))
	task.delay(2, function()
		anchor:Destroy()
	end)
end

-- confete caindo na tela (recorde, rebirth)
function Effects.confetti(gui: ScreenGui, amount: number?)
	local colors = {
		Color3.fromRGB(255, 80, 90),
		Color3.fromRGB(255, 210, 50),
		Color3.fromRGB(70, 200, 255),
		Color3.fromRGB(110, 230, 120),
		Color3.fromRGB(200, 120, 255),
	}
	for _ = 1, amount or 60 do
		local piece = Instance.new("Frame")
		piece.BorderSizePixel = 0
		piece.Size = UDim2.fromOffset(math.random(8, 14), math.random(14, 22))
		piece.Position = UDim2.new(math.random(), 0, -0.05, 0)
		piece.Rotation = math.random(0, 360)
		piece.BackgroundColor3 = colors[math.random(1, #colors)]
		piece.ZIndex = 100
		piece.Parent = gui
		local time = 1.6 + math.random() * 1.2
		local tween = TweenService:Create(piece, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(piece.Position.X.Scale + (math.random() - 0.5) * 0.2, 0, 1.1, 0),
			Rotation = piece.Rotation + math.random(-360, 360),
		})
		tween:Play()
		tween.Completed:Connect(function()
			piece:Destroy()
		end)
	end
end

-- tremidinha de câmera
function Effects.shake(duration: number, magnitude: number)
	local camera = workspace.CurrentCamera
	local started = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - started
		if t > duration then
			conn:Disconnect()
			return
		end
		local fade = 1 - t / duration
		local offset = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * magnitude * fade
		camera.CFrame *= CFrame.new(offset)
	end)
end

-- "+123" subindo em cima da cabeça do jogador
function Effects.floatOverHead(text: string, color: Color3)
	local character = player.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(140, 40)
	gui.StudsOffset = Vector3.new(math.random(-10, 10) / 10, 2.5, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Adornee = head
	gui.Parent = player:WaitForChild("PlayerGui")
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.LuckiestGuy
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = text
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2.5
	stroke.Color = Color3.fromRGB(16, 16, 30)
	stroke.Parent = label
	TweenService
		:Create(
			gui,
			TweenInfo.new(0.8, Enum.EasingStyle.Quad),
			{ StudsOffset = gui.StudsOffset + Vector3.new(0, 3, 0) }
		)
		:Play()
	local fade = TweenService:Create(label, TweenInfo.new(0.8), { TextTransparency = 1 })
	TweenService:Create(stroke, TweenInfo.new(0.8), { Transparency = 1 }):Play()
	fade:Play()
	fade.Completed:Connect(function()
		gui:Destroy()
	end)
end

--[[
	Pílula de ganho: "+368" com ícone, nasce perto do meio da tela (ou em cima do ponto do mundo),
	pula e voa até o alvo (o contador da mochila ou da moeda) e some. Várias juntas se espalham.
	gui = ScreenGui do Hud; target = GuiObject de destino (ou nil = só sobe e some).
]]
local pillCount = 0
function Effects.pill(gui: ScreenGui, text: string, color: Color3, target: GuiObject?, world: Vector3?)
	pillCount += 1
	if pillCount > 12 then
		pillCount -= 1
		return -- muita pílula ao mesmo tempo: pula (não pesa no celular)
	end
	local camera = workspace.CurrentCamera
	local start = Vector2.new(gui.AbsoluteSize.X / 2, gui.AbsoluteSize.Y * 0.55)
	if world and camera then
		local p, onScreen = camera:WorldToViewportPoint(world)
		if onScreen then
			start = Vector2.new(p.X, p.Y - 40)
		end
	end
	start += Vector2.new(math.random(-40, 40), math.random(-20, 20))
	local pill = Instance.new("TextLabel")
	pill.Name = "GainPill"
	pill.AnchorPoint = Vector2.new(0.5, 0.5)
	pill.Position = UDim2.fromOffset(start.X, start.Y)
	pill.Size = UDim2.fromOffset(150, 46)
	pill.BackgroundColor3 = Color3.fromRGB(26, 28, 52)
	pill.BackgroundTransparency = 0.15
	pill.Font = Enum.Font.LuckiestGuy
	pill.TextScaled = true
	pill.TextColor3 = color
	pill.Text = text
	pill.ZIndex = 90
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = pill
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(16, 16, 30)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = pill
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.Parent = pill
	local scale = Instance.new("UIScale")
	scale.Scale = 0.3
	scale.Parent = pill
	pill.Parent = gui
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(0.45, function()
		local goal = UDim2.fromOffset(start.X, start.Y - 90)
		if target and target.Parent then
			local c = target.AbsolutePosition + target.AbsoluteSize / 2 - gui.AbsolutePosition
			goal = UDim2.fromOffset(c.X, c.Y)
		end
		local fly = TweenService:Create(pill, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = goal,
			BackgroundTransparency = 0.6,
		})
		TweenService:Create(scale, TweenInfo.new(0.5), { Scale = 0.5 }):Play()
		fly:Play()
		fly.Completed:Connect(function()
			pill:Destroy()
			pillCount -= 1
			if target and target.Parent then
				-- o contador dá um pulinho quando a pílula chega
				local s = target:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
				s.Parent = target
				s.Scale = 1.12
				TweenService:Create(s, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			end
		end)
	end)
end

return Effects
