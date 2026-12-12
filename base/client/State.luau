-- State: última foto dos dados do jogador que veio do servidor.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local State = {}

State.data = nil :: any
local changed = Instance.new("BindableEvent")
State.changed = changed.Event

function State.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("State") :: RemoteEvent
	stateRemote.OnClientEvent:Connect(function(data)
		State.data = data
		changed:Fire(data)
	end)
end

return State
