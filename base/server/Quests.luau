--[[
	Quests: missões na tela (uma ativa por vez) e nível/XP do jogador. Tudo decidido no servidor.

	Missões: primeiro a história (Config.Quests.Story, em ordem), depois repetíveis geradas
	(Config.Quests.Repeat, em rodízio). Completou: prêmio em moeda (Core.rewardCurrency), um pouco
	de XP, às vezes um boost de sorte, e já entra a próxima.
	Nível: XP por ação (XP_PER_ACTION) e por missão. Subir de nível dá umas moedas.
	O nível não zera no rebirth (é o progresso permanente do jogador).

	Kinds (texto com {n} = meta formatada, {name} = nome da melhoria/mundo):
	- contagem: qualquer kind emitido por Core.emit ("action", "gain", "sell", "earn", "hatch",
	  "evolve", "buy", "rebirth", "travel" ou um do jogo, ex. "jump")
	- estado (conferido a cada Core.push): "upgrade" (upgrade, level), "world" (world liberado),
	  "level" (goal), "rebirthCount" (goal), "pets" (goal = pets no inventário), "record" (goal)

	Save: data.Quest = { i = passo da história (0 = começar), p = progresso, n = repetíveis feitas,
	k/g = tipo e meta da repetível atual }, data.Level, data.Xp.
	Cliente (Remotes.Quests): FireClient("state", {...}), ("done", {...}), ("level", {...}); "ready".

	Teste no Studio (barra de comando, lado do servidor):
	  workspace:SetAttribute("QuestSkip", true)   -- completa a missão atual de todo mundo
	  workspace:SetAttribute("QuestXp", 500)      -- dá 500 de XP pra todo mundo
	  workspace:SetAttribute("QuestReset", true)  -- volta todo mundo pra primeira missão
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Rules = require(ReplicatedStorage.Shared.Base.Rules)
local Format = require(ReplicatedStorage.Shared.Base.Format)
local PlayerData = require(script.Parent.PlayerData)

local Config = GameApi.config()
local Q = Config.Quests

local Quests = {}

type Reward = { seconds: number, min: number, boost: boolean? }
type Quest = {
	kind: string,
	text: string, -- já com {n}/{name} trocados
	goal: number,
	p: number, -- progresso mostrado (nunca passa da meta)
	fmt: string, -- "n" (número), "currency", "resource"
	done: boolean,
	reward: Reward,
}

-- tipos de estado (o resto é contagem: soma a cada Core.emit do mesmo kind)
local STATE = { upgrade = true, world = true, level = true, rebirthCount = true, pets = true, record = true }

local core: any
local remote: RemoteEvent
local lastSent: { [Player]: string } = {}
local pending: { [Player]: boolean } = {}
local gapUntil: { [Player]: number } = {} -- intervalo entre uma missão completa e a próxima

-- 2 algarismos significativos, pra cima (1234 -> 1300)
local function roundNice(x: number): number
	if x < 100 then
		return math.ceil(x)
	end
	local mag = 10 ^ (math.floor(math.log10(x)) - 1)
	return math.ceil(x / mag) * mag
end

local function fmtValue(fmt: string, v: number): string
	if fmt == "currency" then
		return Format.amount(v, Config.Currency.icon)
	elseif fmt == "resource" then
		return Format.amount(v, Config.Resource.icon)
	end
	return Format.short(v)
end

local function repeatDef(kind: string?)
	for _, def in Q.Repeat do
		if def.kind == kind then
			return def
		end
	end
	return nil
end

-- missão de estado: progresso, meta, formato, cumprida?, nome ({name} no texto)
local function stateProgress(data, def): (number, number, string, boolean, string?)
	local kind = def.kind
	if kind == "upgrade" then
		local up = Config._upgradeById[def.upgrade]
		if not up then
			return 0, 1, "n", true, nil
		end
		local level = math.min(def.level or 2, #up.levels)
		local target = up.levels[level]
		local done = Rules.upgradeLevel(data, def.upgrade) >= level
		local price = target.price
		return if done then price else math.min(data.Currency, price), price, "currency", done, target.name or up.name
	elseif kind == "world" then
		local world = Config.Worlds[def.world] or Config.Worlds[#Config.Worlds]
		local done = Rules.worldUnlocked(data, def.world)
		local price = world.price or 0
		return if done then price else math.min(data.Currency, price), math.max(price, 1), "currency", done, world.name
	elseif kind == "level" then
		return math.min(data.Level, def.goal), def.goal, "n", data.Level >= def.goal, nil
	elseif kind == "rebirthCount" then
		local done = data.Rebirths >= def.goal
		local cost = Rules.rebirthCost(Config, data.Rebirths)
		return if done then cost else math.min(data.Currency, cost), cost, "currency", done, nil
	elseif kind == "pets" then
		return math.min(#data.Pets, def.goal), def.goal, "n", #data.Pets >= def.goal, nil
	elseif kind == "record" then
		return math.min(data.Record, def.goal), def.goal, "n", data.Record >= def.goal, nil
	end
	return 0, 1, "n", false, nil
end

-- sorteia a meta da próxima repetível (rodízio pela lista)
local function newRepeat(player: Player, data)
	local q = data.Quest
	local def = Q.Repeat[q.n % #Q.Repeat + 1]
	local info = { rate = data.EarnRate, capacity = core.capacity(player), level = data.Level }
	local goal = def.goal(q.n, info)
	q.k = def.kind
	q.g = if def.kind == "earn" or def.kind == "gain" then roundNice(goal) else math.max(1, math.floor(goal))
	q.p = 0
end

-- arruma o save (antigo ou novo) e começa as missões
local function ensure(player: Player, data)
	local q = data.Quest
	if type(q) ~= "table" then
		q = { i = 0, p = 0, n = 0 }
		data.Quest = q
	end
	q.i = math.floor(tonumber(q.i) or 0)
	q.p = tonumber(q.p) or 0
	q.n = math.floor(tonumber(q.n) or 0)
	data.Level = math.max(1, math.floor(tonumber(data.Level) or 1))
	data.Xp = math.max(0, tonumber(data.Xp) or 0)
	if q.i <= 0 then
		q.i = 1
		q.p = 0
	end
	if #Q.Repeat > 0 and q.i > #Q.Story and not repeatDef(q.k) then
		newRepeat(player, data)
	end
end

local function currentKind(data): string?
	local q = data.Quest
	if q.i >= 1 and q.i <= #Q.Story then
		return Q.Story[q.i].kind
	end
	return q.k
end

-- missão atual com progresso, texto e prêmio
local function resolve(data): Quest
	local q = data.Quest
	local story = q.i <= #Q.Story
	local def = if story then Q.Story[q.i] else repeatDef(q.k)
	if not def then
		return nil :: any
	end
	local reward: Reward = if story
		then { seconds = def.reward and def.reward.seconds or 30, min = def.reward and def.reward.min or 0, boost = def.reward and def.reward.boost }
		else {
			seconds = Q.REPEAT_REWARD.seconds,
			min = Q.REPEAT_REWARD.min,
			boost = (q.n + 1) % Q.REPEAT_BOOST_EVERY == 0,
		}
	local p, goal, fmt, done, name
	if not STATE[def.kind] then
		goal = if story then def.goal or 1 else q.g
		fmt = if def.kind == "earn" then "currency" elseif def.kind == "gain" then "resource" else "n"
		p = math.min(q.p, goal)
		done = q.p >= goal
	else
		p, goal, fmt, done, name = stateProgress(data, def)
	end
	local text = string.gsub(def.text, "{n}", function()
		return fmtValue(fmt, goal)
	end)
	text = string.gsub(text, "{name}", function()
		return name or ""
	end)
	return { kind = def.kind, text = text, goal = goal, p = p, fmt = fmt, done = done, reward = reward }
end

local function advance(player: Player, data)
	local q = data.Quest
	if q.i <= #Q.Story then
		q.i += 1
	else
		q.n += 1
	end
	q.p = 0
	q.k = nil
	q.g = nil
	if #Q.Repeat > 0 and q.i > #Q.Story then
		newRepeat(player, data)
	end
end

local function grantCash(player: Player, seconds: number, minimum: number): number
	local ok, cash = pcall(core.rewardCurrency, player, seconds, minimum)
	return if ok then cash else 0
end

local function levelUps(player: Player, data)
	local gained = 0
	while data.Xp >= Rules.xpNeeded(Config, data.Level) do
		data.Xp -= Rules.xpNeeded(Config, data.Level)
		data.Level += 1
		gained += 1
	end
	if gained > 0 then
		local cash = grantCash(player, Q.LEVEL_REWARD_SECONDS, 0)
		remote:FireClient(player, "level", { level = data.Level, cash = cash })
		core.emit(player, "levelUp", gained)
	end
end

local function complete(player: Player, data, quest: Quest)
	local boost = quest.reward.boost == true
	local xp = math.floor(Rules.xpNeeded(Config, data.Level) * Q.QUEST_XP_SHARE)
	advance(player, data)
	data.Xp += xp
	if boost then
		core.giveBoost(player, "luck", 300)
	end
	local cash = grantCash(player, quest.reward.seconds, quest.reward.min)
	gapUntil[player] = os.clock() + Q.NEXT_GAP
	remote:FireClient(player, "done", { text = quest.text, cash = cash, xp = xp, boost = boost })
	levelUps(player, data)
end

local function send(player: Player, data, force: boolean?)
	local quest = resolve(data)
	local q = data.Quest
	local payload
	if quest then
		local reward = math.max(
			quest.reward.min,
			Rules.rewardAmount(Config, data, quest.reward.seconds, data.EarnRate, core.mods(player))
		)
		payload = {
			text = quest.text,
			p = quest.p,
			goal = quest.goal,
			fmt = quest.fmt,
			number = if q.i <= #Q.Story then q.i else #Q.Story + q.n + 1,
			reward = reward,
			boost = quest.reward.boost == true,
			level = data.Level,
			xp = math.floor(data.Xp),
			need = Rules.xpNeeded(Config, data.Level),
		}
	else
		-- sem missão (história acabou e não tem repetíveis): só a barra de nível
		payload = {
			text = "",
			p = 0,
			goal = 1,
			fmt = "n",
			number = 0,
			reward = 0,
			level = data.Level,
			xp = math.floor(data.Xp),
			need = Rules.xpNeeded(Config, data.Level),
		}
	end
	local signature = table.concat({
		payload.text,
		tostring(payload.p),
		tostring(payload.goal),
		tostring(payload.reward),
		tostring(payload.level),
		tostring(payload.xp),
	}, "|")
	if not force and lastSent[player] == signature then
		return
	end
	lastSent[player] = signature
	remote:FireClient(player, "state", payload)
end

local function settleNow(player: Player)
	local data = PlayerData.get(player)
	if not data or not player.Parent then
		return
	end
	ensure(player, data)
	levelUps(player, data)
	local quest = resolve(data)
	if quest and quest.done then
		complete(player, data, quest)
	end
	send(player, data)
end

local schedule: (Player) -> ()

-- confere tudo (fica pendente até passar a espera do chute e o intervalo entre missões)
local function settle(player: Player)
	if not player.Parent then
		pending[player] = nil
		return
	end
	local wait = (gapUntil[player] or 0) - os.clock()
	if wait > 0 then
		task.delay(wait + 0.05, settle, player)
		return
	end
	local ok, err = pcall(settleNow, player)
	pending[player] = nil
	if not ok then
		warn("[Quests]", err)
	end
end

schedule = function(player: Player)
	if pending[player] then
		return
	end
	pending[player] = true
	task.defer(settle, player)
end

-- evento de progresso vindo do Core.emit
local function onProgress(player: Player, data, kind: string, amount: number, _extra: any?)
	if type(data.Quest) ~= "table" then
		return
	end
	local q = data.Quest
	-- moeda dada de prêmio não conta pra missão "earn" (o Core já não emite "earn" pra prêmio)
	ensure(player, data)
	if kind == "action" then
		data.Xp += Q.XP_PER_ACTION
	end
	local current = currentKind(data)
	if current == kind and not STATE[kind] then
		q.p += amount
	end
	schedule(player)
end

function Quests.start(coreModule)
	core = coreModule
	remote = core.remote("RemoteEvent", "Quests")
	-- progresso (o Core chama em cada Core.emit); erro aqui nunca quebra a ação
	core.onEmit(onProgress)
	-- missões de estado: confere a cada atualização do jogador
	core.onPush(schedule)

	remote.OnServerEvent:Connect(function(player: Player, kind: any)
		if kind == "ready" then
			lastSent[player] = nil
			schedule(player)
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		lastSent[player] = nil
		pending[player] = nil
		gapUntil[player] = nil
	end)

	-- atalhos de teste no Studio (atributos no Workspace)
	local function forEach(attr: string, fn: (Player, any, any) -> ())
		workspace:GetAttributeChangedSignal(attr):Connect(function()
			local value = workspace:GetAttribute(attr)
			if value == nil or value == false then
				return
			end
			workspace:SetAttribute(attr, nil)
			for _, player in Players:GetPlayers() do
				local data = PlayerData.get(player)
				if data then
					local ok, err = pcall(function()
						ensure(player, data)
						fn(player, data, value)
					end)
					if not ok then
						warn("[Quests]", err)
					end
					schedule(player)
				end
			end
		end)
	end
	forEach("QuestSkip", function(player, data)
		gapUntil[player] = nil
		local quest = resolve(data)
		if quest then
			complete(player, data, quest)
		end
	end)
	forEach("QuestXp", function(_player, data, value)
		data.Xp += math.max(0, tonumber(value) or 0)
	end)
	forEach("QuestReset", function(player, data)
		data.Quest = { i = 1, p = 0, n = 0 }
		gapUntil[player] = nil
		lastSent[player] = nil
	end)
end

return Quests
