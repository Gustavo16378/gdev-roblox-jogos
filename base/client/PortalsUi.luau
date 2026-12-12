--[[
	PortalsUi: a linha de status da placa de cada portal, do jeito do jogador:
	"✅ OPEN", "🔒 1.2K 🪙" ou "🔒 Needs 2 rebirths". Placas: tag GdevPortalSign (Server/Portals).
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Rules = require(ReplicatedStorage.Shared.Base.Rules)
local Format = require(ReplicatedStorage.Shared.Base.Format)
local Lang = require(ReplicatedStorage.Shared.Base.Lang)
local State = require(script.Parent.State)

local Config = GameApi.config()

Lang.add({ ["OPEN"] = "ABERTO", ["Travel"] = "Viajar" })

local PortalsUi = {}

local function refresh(sign: Instance)
	local data = State.data
	local status = sign:FindFirstChild("Status")
	local world = tonumber(sign:GetAttribute("World"))
	local def = world and Config.Worlds[world]
	if not data or not status or not status:IsA("TextLabel") or not def then
		return
	end
	if Rules.worldUnlocked(data, world :: number) then
		status.Text = "✅ OPEN"
	elseif (data.Rebirths or 0) < (def.rebirths or 0) then
		status.Text = "🔒 Needs " .. def.rebirths .. " rebirths"
	else
		status.Text = "🔒 " .. Format.amount(def.price or 0, Config.Currency.icon)
	end
end

function PortalsUi.start()
	local function all()
		for _, sign in CollectionService:GetTagged("GdevPortalSign") do
			refresh(sign)
		end
	end
	CollectionService:GetInstanceAddedSignal("GdevPortalSign"):Connect(refresh)
	State.changed:Connect(all)
	all()
end

return PortalsUi
