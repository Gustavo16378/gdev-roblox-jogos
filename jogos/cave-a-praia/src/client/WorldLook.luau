--[[
	WorldLook: a luz e o céu de cada mundo, só na tela do jogador (o Lighting é de cada cliente).
	Praia de dia, deserto no fim de tarde quente, gelo claro e frio, vulcão no pôr do sol
	avermelhado e a Lua de noite com estrelas. Troca com uma transição quando o mundo muda.
]]

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local WorldLook = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- por mundo: Lighting, Atmosphere e ColorCorrection
WorldLook.LOOKS = {
	{
		light = { ClockTime = 14, Brightness = 3, Ambient = rgb(120, 115, 110), OutdoorAmbient = rgb(150, 150, 150) },
		air = { Density = 0.28, Haze = 0.6, Color = rgb(199, 224, 240), Decay = rgb(110, 140, 170) },
		grade = { Saturation = 0.12, Contrast = 0.05, TintColor = rgb(255, 252, 242) },
	},
	{
		light = { ClockTime = 16, Brightness = 3.2, Ambient = rgb(140, 110, 90), OutdoorAmbient = rgb(170, 140, 110) },
		air = { Density = 0.34, Haze = 1.6, Color = rgb(255, 214, 170), Decay = rgb(200, 130, 80) },
		grade = { Saturation = 0.15, Contrast = 0.06, TintColor = rgb(255, 240, 220) },
	},
	{
		light = { ClockTime = 12.5, Brightness = 3, Ambient = rgb(120, 135, 160), OutdoorAmbient = rgb(160, 175, 200) },
		air = { Density = 0.36, Haze = 1.2, Color = rgb(220, 236, 255), Decay = rgb(150, 190, 240) },
		grade = { Saturation = 0.05, Contrast = 0.04, TintColor = rgb(235, 245, 255) },
	},
	{
		light = { ClockTime = 18.1, Brightness = 2.4, Ambient = rgb(120, 70, 60), OutdoorAmbient = rgb(150, 90, 70) },
		air = { Density = 0.42, Haze = 2.2, Color = rgb(255, 130, 90), Decay = rgb(120, 40, 30) },
		grade = { Saturation = 0.2, Contrast = 0.08, TintColor = rgb(255, 228, 210) },
	},
	{
		light = { ClockTime = 0.2, Brightness = 2, Ambient = rgb(95, 95, 130), OutdoorAmbient = rgb(130, 130, 165) },
		air = { Density = 0.12, Haze = 0, Color = rgb(40, 40, 80), Decay = rgb(20, 20, 50) },
		grade = { Saturation = 0.05, Contrast = 0.1, TintColor = rgb(230, 230, 255) },
	},
}

local current = 0

function WorldLook.apply(world: number, instant: boolean?)
	if world == current then
		return
	end
	current = world
	local look = WorldLook.LOOKS[world] or WorldLook.LOOKS[1]
	local info = TweenInfo.new(if instant then 0 else 1.2, Enum.EasingStyle.Sine)
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmosphere then
		atmosphere = Instance.new("Atmosphere")
		atmosphere.Parent = Lighting
	end
	local grade = Lighting:FindFirstChild("CapGrade") :: ColorCorrectionEffect?
	if not grade then
		local g = Instance.new("ColorCorrectionEffect")
		g.Name = "CapGrade"
		g.Parent = Lighting
		grade = g
	end
	TweenService:Create(Lighting, info, look.light):Play()
	TweenService:Create(atmosphere :: Atmosphere, info, look.air):Play()
	TweenService:Create(grade :: ColorCorrectionEffect, info, look.grade):Play()
end

function WorldLook.start(app)
	local State = app.State
	local function onState(data)
		if data and data.World then
			WorldLook.apply(data.World, current == 0)
		end
	end
	State.changed:Connect(onState)
	onState(State.data)
end

return WorldLook
