--[[
	FreeGifts: presentes grátis no servidor. Tudo é conferido e entregue aqui (Core.grantItems).
	Números e prêmios: Config.FreeGifts (padrão no GameApi.DEFAULTS).

	Login diário (Daily): ciclo de #Daily dias (7). Cada resgate libera o próximo DAILY_COOLDOWN
	(20 h) depois; se passar DAILY_GRACE (48 h) sem resgatar, a sequência zera e volta pro Dia 1.
	Janela de 20 a 48 h em vez de "dia UTC": o dia UTC vira às 21h de Brasília (dava pra resgatar
	20:59 e 21:01). Salvo em data.FreeGifts: Day (dias resgatados no ciclo), Last (os.time do
	último resgate), Streak (dias seguidos), Best (maior sequência).

	Tempo de jogo (Playtime): segundos jogados HOJE (dia UTC) em data.FreeGifts.PlaySecs, presentes
	resgatados hoje em PlayClaimed (bits). Virou o dia: zera os dois. Sair e voltar não farma.

	Remotes (ReplicatedStorage.Remotes):
	- FreeGiftsState (RemoteEvent): servidor -> cliente com o estado (ver snapshot abaixo)
	- FreeGiftsClaim (RemoteFunction): ("daily") ou ("play", índice) -> { ok, items, egg?, msg? }

	Teste no Studio (só no Studio): no Workspace, atributo string FreeGiftsDebug =
	"day" (libera o próximo dia), "miss" (passa 48 h: perde a sequência), "play:N" (soma N min de
	jogo hoje), "newday" (vira o dia do tempo de jogo), "reset" (zera tudo). Vale pra todo mundo.
	Ex.: workspace:SetAttribute("FreeGiftsDebug", "play:30")
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local PlayerData = require(script.Parent.PlayerData)

local GiftsConfig = GameApi.config().FreeGifts
local CYCLE = #GiftsConfig.Daily

local FreeGifts = {}

local core: any
local stateRemote: RemoteEvent
local notifyRemote: RemoteEvent?
local busy: { [Player]: boolean } = {}
local lastKey: { [Player]: string } = {} -- o que mudou desde o último envio (pronto/perdeu/dia)

local function now(): number
	return workspace:GetServerTimeNow()
end

local function today(): number
	return os.time() // 86400
end

-- save antigo, campo faltando ou com tipo errado: conserta sem perder o que dá pra aproveitar
local function ensure(data)
	local g = data.FreeGifts
	if type(g) ~= "table" then
		g = {}
		data.FreeGifts = g
	end
	local function num(key: string)
		local v = tonumber(g[key])
		g[key] = if v and v == v then math.max(0, math.floor(v)) else 0
	end
	for _, key in { "Day", "Last", "Streak", "Best", "PlayDay", "PlaySecs", "PlayClaimed" } do
		num(key)
	end
	g.Day = math.min(g.Day, CYCLE)
	if g.PlayDay ~= today() then
		g.PlayDay = today()
		g.PlaySecs = 0
		g.PlayClaimed = 0
	end
	return g
end

-- situação do login diário agora
type Daily = { ready: boolean, broken: boolean, nextDay: number, done: number, streak: number }
local function dailyStatus(g): Daily
	local t = os.time()
	if g.Last <= 0 then
		return { ready = true, broken = false, nextDay = 1, done = 0, streak = 0 }
	end
	local since = t - g.Last
	if since > GiftsConfig.DAILY_GRACE then
		-- perdeu um dia: sequência zera, ciclo volta pro Dia 1
		return { ready = true, broken = true, nextDay = 1, done = 0, streak = 0 }
	end
	if since >= GiftsConfig.DAILY_COOLDOWN then
		local nextDay = g.Day % CYCLE + 1
		-- ciclo completo: começa de novo (os ✓ somem quando o Dia 1 libera)
		return { ready = true, broken = false, nextDay = nextDay, done = if nextDay == 1 then 0 else g.Day, streak = g.Streak }
	end
	-- esperando (since < 0 = relógio de outro servidor atrasado: espera também)
	return { ready = false, broken = false, nextDay = g.Day % CYCLE + 1, done = g.Day, streak = g.Streak }
end

local function push(player: Player)
	local data = PlayerData.get(player)
	if not data then
		return
	end
	local g = ensure(data)
	local d = dailyStatus(g)
	local t, s = now(), os.time()
	lastKey[player] = `{d.ready}{d.broken}{g.PlayDay}`
	stateRemote:FireClient(player, {
		daily = {
			nextDay = d.nextDay,
			done = d.done,
			streak = d.streak,
			best = g.Best,
			ready = d.ready,
			-- horários no relógio do servidor (workspace:GetServerTimeNow), igual aos boosts
			readyAt = if d.ready then 0 else t + (g.Last + GiftsConfig.DAILY_COOLDOWN - s),
			resetAt = if g.Last > 0 and not d.broken then t + (g.Last + GiftsConfig.DAILY_GRACE - s) else 0,
		},
		play = {
			secs = g.PlaySecs,
			at = t, -- hora em que secs foi medido (o cliente conta a partir daqui)
			claimed = g.PlayClaimed,
			dayEnds = t + ((g.PlayDay + 1) * 86400 - s),
		},
	})
end
FreeGifts.push = push

local function notify(player: Player, text: string, kind: string?)
	if notifyRemote then
		notifyRemote:FireClient(player, text, kind or "good")
	end
end

-- entrega uma lista de itens. Devolve o que saiu (pra mostrar).
local function grant(player: Player, _data, items): ({ { kind: string, text: string } }, any)
	local given = core.grantItems(player, items)
	local pets = nil
	for _, g in given do
		if g.pets then
			pets = g.pets
		end
	end
	return given, pets
end

local function claimDaily(player: Player, data)
	local g = ensure(data)
	local d = dailyStatus(g)
	if not d.ready then
		return { ok = false, msg = "Come back tomorrow for the next gift!" }
	end
	local reward = GiftsConfig.Daily[d.nextDay]
	g.Streak = d.streak + 1
	g.Best = math.max(g.Best, g.Streak)
	g.Day = d.nextDay
	g.Last = os.time()
	local items, egg = grant(player, data, reward.items)
	push(player)
	-- resgate diário vale muito: salva na hora (1x por dia, não pesa no DataStore)
	task.spawn(PlayerData.save, player)
	return { ok = true, day = d.nextDay, streak = g.Streak, items = items, egg = egg }
end

local function claimPlay(player: Player, data, index: number)
	local g = ensure(data)
	local gift = GiftsConfig.Playtime[index]
	if not gift then
		return { ok = false }
	end
	local bit = bit32.lshift(1, index - 1)
	if bit32.band(g.PlayClaimed, bit) ~= 0 then
		return { ok = false, msg = "Already claimed today!" }
	end
	-- 1 s de folga pro relógio do cliente
	if g.PlaySecs < gift.minutes * 60 - 1 then
		return { ok = false, msg = "Keep playing to unlock this gift!" }
	end
	g.PlayClaimed = bit32.bor(g.PlayClaimed, bit)
	local items, egg = grant(player, data, gift.items)
	push(player)
	return { ok = true, index = index, items = items, egg = egg }
end

local function onClaim(player: Player, kind: any, index: any)
	local data = PlayerData.get(player)
	if not data or busy[player] then
		return { ok = false }
	end
	busy[player] = true
	local ok, result = pcall(function()
		if kind == "daily" then
			return claimDaily(player, data)
		elseif kind == "play" and type(index) == "number" and index == math.floor(index) then
			return claimPlay(player, data, index)
		end
		return { ok = false }
	end)
	busy[player] = nil
	if not ok then
		warn("[FreeGifts] erro no resgate:", result)
		return { ok = false }
	end
	return result
end

-- teste no Studio: workspace:SetAttribute("FreeGiftsDebug", "play:30") etc.
local function debugCommand(command: string)
	for _, player in Players:GetPlayers() do
		local data = PlayerData.get(player)
		if data then
			local g = ensure(data)
			if command == "day" then
				g.Last -= GiftsConfig.DAILY_COOLDOWN
			elseif command == "miss" then
				g.Last -= GiftsConfig.DAILY_GRACE + 1
			elseif command == "newday" then
				g.PlayDay = 0
				ensure(data)
			elseif command == "reset" then
				data.FreeGifts = nil
				ensure(data)
			else
				local minutes = tonumber(string.match(command, "^play:(%d+)$"))
				if minutes then
					g.PlaySecs += minutes * 60
				end
			end
			push(player)
			notify(player, "[Studio] FreeGifts: " .. command, "tip")
		end
	end
end

function FreeGifts.start(coreModule)
	core = coreModule
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	notifyRemote = remotes:FindFirstChild("Notify") :: RemoteEvent?
	stateRemote = Instance.new("RemoteEvent")
	stateRemote.Name = "FreeGiftsState"
	stateRemote.Parent = remotes
	local claim = Instance.new("RemoteFunction")
	claim.Name = "FreeGiftsClaim"
	claim.Parent = remotes
	claim.OnServerInvoke = onClaim
	-- o cliente pede o estado quando o painel nasce (o PlayerData pode ter carregado antes)
	local ask = Instance.new("RemoteEvent")
	ask.Name = "FreeGiftsAsk"
	ask.Parent = remotes
	ask.OnServerEvent:Connect(push)

	Players.PlayerRemoving:Connect(function(player)
		busy[player] = nil
		lastKey[player] = nil
	end)

	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("FreeGiftsDebug"):Connect(function()
			local command = workspace:GetAttribute("FreeGiftsDebug")
			if type(command) == "string" and command ~= "" then
				debugCommand(command)
				workspace:SetAttribute("FreeGiftsDebug", "")
			end
		end)
	end

	-- relógio: conta o tempo de jogo de hoje e avisa o cliente quando algo muda
	-- (dia liberou, sequência perdida, virou o dia). Ressincroniza o tempo a cada 60 s.
	task.spawn(function()
		local beat = 0
		while true do
			task.wait(1)
			beat += 1
			for _, player in Players:GetPlayers() do
				local data = PlayerData.get(player)
				if data then
					local g = ensure(data)
					g.PlaySecs += 1
					local d = dailyStatus(g)
					local key = `{d.ready}{d.broken}{g.PlayDay}`
					if key ~= lastKey[player] or beat % 60 == 0 then
						push(player)
					end
				end
			end
		end
	end)
end

return FreeGifts
