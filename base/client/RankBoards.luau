--[[
	RankBoards: nos placares do mapa, uma linha a mais só na tela de cada jogador:
	"#7 YOU  1.2K" quando ele está fora do top da placa.
	O servidor (Server/Leaderboards) publica no jogador Rank_<placar> e RankValue_<placar>;
	as SurfaceGuis das placas têm a tag GdevBoardGui e o atributo Board = chave do placar.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Format = require(ReplicatedStorage.Shared.Base.Format)
local Lang = require(ReplicatedStorage.Shared.Base.Lang)

local Config = GameApi.config()
local L = Config.Leaderboards
local TAG = "GdevBoardGui"

Lang.add({
	["TOP COLLECTORS"] = "MAIORES COLETORES",
	["RICHEST"] = "MAIS RICOS",
	["REBIRTHS"] = "RENASCIMENTOS",
	["TIME PLAYED"] = "TEMPO DE JOGO",
	["LEVEL"] = "NÍVEL",
}, {
	{ "^#(%d+) YOU  (.+)$", "#{1} VOCÊ  {2}" },
	{ "^#99%+ YOU  (.+)$", "#99+ VOCÊ  {1}" },
})

local function formatBoard(key: string, n: number): string
	for _, b in L.boards do
		if b.key == key then
			if b.format == "time" then
				return Format.duration(n)
			elseif b.format == "currency" then
				return Format.amount(n, Config.Currency.icon)
			end
		end
	end
	return Format.short(n)
end

local RankBoards = {}

local player = Players.LocalPlayer
local lines: { [Instance]: TextLabel } = {}

local function refresh(gui: Instance)
	local line = lines[gui]
	local key = gui:GetAttribute("Board")
	if not line or type(key) ~= "string" then
		return
	end
	local rank = player:GetAttribute("Rank_" .. key)
	local value = player:GetAttribute("RankValue_" .. key)
	if type(rank) == "number" and type(value) == "number" and rank > L.TOP then
		local pos = if rank > 99 then "#99+" else "#" .. rank
		line.Text = pos .. " YOU  " .. formatBoard(key, value)
		line.Visible = true
	else
		line.Visible = false
	end
end

local function attach(gui: Instance)
	if lines[gui] or not gui:IsA("SurfaceGui") then
		return
	end
	-- faixa embaixo da lista do top
	local line = Instance.new("TextLabel")
	line.Name = "YouLine"
	line.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	line.BackgroundTransparency = 0.55
	line.Size = UDim2.new(1, -20, 0, 52)
	line.Position = UDim2.new(0, 10, 1, -64)
	line.Font = Enum.Font.GothamBold
	line.TextSize = 30
	line.TextColor3 = Color3.fromRGB(255, 215, 60)
	line.TextXAlignment = Enum.TextXAlignment.Left
	line.TextTruncate = Enum.TextTruncate.AtEnd
	line.Visible = false
	line.Text = ""
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = line
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = line
	line.Parent = gui
	lines[gui] = line
	refresh(gui)
end

local function detach(gui: Instance)
	local line = lines[gui]
	if line then
		lines[gui] = nil
		line:Destroy()
	end
end

local function refreshAll()
	for gui in lines do
		refresh(gui)
	end
end

function RankBoards.start()
	for _, gui in CollectionService:GetTagged(TAG) do
		attach(gui)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(attach)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(detach)
	player.AttributeChanged:Connect(function(name: string)
		if string.sub(name, 1, 4) == "Rank" then
			refreshAll()
		end
	end)
end

return RankBoards
