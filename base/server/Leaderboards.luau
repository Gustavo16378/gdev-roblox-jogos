--[[
	Leaderboards (servidor): placares do mapa e o valor da torre de recorde.
	- Placar: peça com a tag GdevBoard e o atributo Board = key de Config.Leaderboards.boards.
	  A base desenha a SurfaceGui (título + top 5 do servidor) na face da frente da peça e marca
	  com a tag GdevBoardGui, onde o cliente (Client/RankBoards) põe a linha "#7 VOCÊ".
	- Cada jogador ganha os atributos Rank_<key> e RankValue_<key> (posição e valor) e
	  RecordValue (valor da torre de recorde, Config.RecordTower.stat).
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Format = require(ReplicatedStorage.Shared.Base.Format)
local PlayerData = require(script.Parent.PlayerData)

local Config = GameApi.config()
local L = Config.Leaderboards

local Leaderboards = {}

Leaderboards.GUI_TAG = "GdevBoardGui"

local bodies: { [string]: { TextLabel } } = {} -- key -> corpo de cada placa com esse key

local function boardDef(key: string)
	for _, b in L.boards do
		if b.key == key then
			return b
		end
	end
	return nil
end

function Leaderboards.format(b, n: number): string
	if b.format == "time" then
		return Format.duration(n)
	elseif b.format == "currency" then
		return Format.amount(n, Config.Currency.icon)
	end
	return Format.short(n)
end

local function build(part: Instance)
	local key = part:GetAttribute("Board")
	local b = type(key) == "string" and boardDef(key)
	if not b or not part:IsA("BasePart") then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Board"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui:SetAttribute("Board", key)
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(26, 28, 52)
	bg.BackgroundTransparency = 0.1
	bg.Parent = gui
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundColor3 = Color3.fromRGB(54, 60, 104)
	title.Size = UDim2.fromScale(1, 0.18)
	title.Font = Enum.Font.LuckiestGuy
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(255, 215, 60)
	title.Text = b.title
	title.Parent = gui
	local body = Instance.new("TextLabel")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Position = UDim2.new(0, 20, 0.2, 0)
	body.Size = UDim2.new(1, -40, 0.62, 0)
	body.Font = Enum.Font.GothamBold
	body.TextScaled = true
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextYAlignment = Enum.TextYAlignment.Top
	body.TextColor3 = Color3.new(1, 1, 1)
	body.Text = "Be the first!"
	body.Parent = gui
	gui.Parent = part
	CollectionService:AddTag(gui, Leaderboards.GUI_TAG)
	bodies[key] = bodies[key] or {}
	table.insert(bodies[key], body)
end

local function refresh()
	local rows = {}
	for _, p in Players:GetPlayers() do
		local data = PlayerData.get(p)
		if data then
			table.insert(rows, { player = p, data = data })
			p:SetAttribute("RecordValue", tonumber(data[Config.RecordTower.stat]) or 0)
		end
	end
	for _, b in L.boards do
		table.sort(rows, function(x, y)
			return (tonumber(x.data[b.stat]) or 0) > (tonumber(y.data[b.stat]) or 0)
		end)
		local lines = {}
		for i, row in rows do
			local value = tonumber(row.data[b.stat]) or 0
			if i <= L.TOP then
				table.insert(lines, i .. ". " .. row.player.DisplayName .. "  " .. Leaderboards.format(b, value))
			end
			row.player:SetAttribute("Rank_" .. b.key, i)
			row.player:SetAttribute("RankValue_" .. b.key, value)
		end
		for _, body in bodies[b.key] or {} do
			body.Text = if #lines > 0 then table.concat(lines, "\n") else "Be the first!"
		end
	end
end

function Leaderboards.start(_core)
	for _, part in CollectionService:GetTagged("GdevBoard") do
		build(part)
	end
	CollectionService:GetInstanceAddedSignal("GdevBoard"):Connect(build)
	task.spawn(function()
		while true do
			pcall(refresh)
			task.wait(L.REFRESH)
		end
	end)
	-- torre de recorde: atualiza rápido (a foto anda junto)
	task.spawn(function()
		while true do
			task.wait(1)
			for _, p in Players:GetPlayers() do
				local data = PlayerData.get(p)
				if data then
					p:SetAttribute("RecordValue", tonumber(data[Config.RecordTower.stat]) or 0)
				end
			end
		end
	end)
end

return Leaderboards
