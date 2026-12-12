--[[
	MiningUi: o lado do cliente da mecânica do jogo-modelo.
	- Botão MINERAR (Hud.actionButton) e clique/toque direto na pedra mandam Net.action.
	- A pedra "pula" e solta faíscas quando alguém bate (remote RockHit do servidor).
	As pílulas de ganho, a mochila e o resto vêm da base.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local MiningUi = {}

function MiningUi.start(app)
	local Net, Hud, Effects = app.Net, app.Hud, app.Effects
	local player = Players.LocalPlayer
	local mouse = player:GetMouse()

	local button = Hud.actionButton()
	button.Activated:Connect(function()
		Net.action()
	end)

	-- clique/toque numa pedra (sem estar em cima de um botão da interface)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local t = input.UserInputType
		if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then
			return
		end
		local target = mouse.Target
		if target and CollectionService:HasTag(target, "ModeloRock") then
			Net.action({ rock = target })
		end
	end)

	-- pedra pulando quando alguém bate
	task.spawn(function()
		local rockHit = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RockHit") :: RemoteEvent
		rockHit.OnClientEvent:Connect(function(rock: BasePart)
			if not rock or not rock.Parent then
				return
			end
			local base = rock:GetAttribute("BaseSize") or rock.Size
			rock:SetAttribute("BaseSize", base)
			rock.Size = base * 1.12
			TweenService:Create(rock, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Size = base }):Play()
			Effects.burst(rock.Position + Vector3.new(0, rock.Size.Y / 2, 0), rock.Color, 10)
		end)
	end)
end

return MiningUi
