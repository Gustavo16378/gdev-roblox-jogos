--[[
	PlayerData: carrega, guarda em memória e salva o progresso de cada jogador.
	O nome do DataStore vem do Config do jogo (SAVE_KEY): cada jogo tem o seu.
	Se o DataStore falhar na hora de carregar, o jogador joga normal mas a sessão
	NÃO salva (pra nunca sobrescrever um save bom com um save vazio).
	O estado próprio do jogo fica em data.Game (hooks.defaultData do Core).
]]

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)

local Config = GameApi.config()

local PlayerData = {}

local sessions: { [Player]: { data: any, canSave: boolean } } = {}

local store: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.SAVE_KEY)
	end)
	if ok and Config.SAVE_KEY ~= "" then
		store = result
	else
		warn(
			"[PlayerData] DataStore indisponível (no Studio, ative Game Settings > Security > Enable Studio Access to API Services):",
			result
		)
	end
end

-- estado inicial do jogo (data.Game): o Core põe aqui o hooks.defaultData
PlayerData.gameDefault = function(): { [string]: any }
	return {}
end

local function defaultData()
	return {
		Currency = 0,
		Resource = 0, -- na mochila agora
		TotalResource = 0, -- coletado em todas as voltas (placar)
		TotalEarned = 0, -- moedas ganhas no total (placar)
		Record = 0, -- recorde do jogo (Core.setRecord: altura, profundidade...)
		EarnRate = 0, -- média móvel de moedas por segundo (prêmios "em segundos")
		Upgrades = {}, -- [id] = nível (1 = inicial)
		Worlds = {}, -- ["2"] = true (o 1 é sempre liberado)
		World = 1,
		Rebirths = 0,
		Pets = {}, -- { id = pet, u = id único, e = tier (0 normal), m = mutação tipo, sz = mutação tamanho }
		Equipped = {}, -- uids
		Index = {}, -- [petId] = true (já teve)
		NextUid = 1,
		LastPet = 0, -- uid do último pet chocado (rerrolar mutação)
		EggsOpened = 0,
		Boosts = {}, -- [id] = os.time() do fim
		Limited = {}, -- [id] = true (pets limitados comprados)
		Stats = {}, -- contadores livres (ações, vendas...)
		PlayTime = 0,
		StarterSeenAt = 0,
		StarterBought = false,
		FreeGifts = { Day = 0, Last = 0, Streak = 0, Best = 0, PlayDay = 0, PlaySecs = 0, PlayClaimed = 0 },
		Quest = { i = 0, p = 0, n = 0 },
		Level = 1,
		Xp = 0,
		TutorialStep = 0, -- 0 = nunca começou, 1..N = etapa, -1 = terminou/pulou
		TutorialProgress = 0,
		TutorialRewarded = false,
		AdAt = 0,
		Game = PlayerData.gameDefault(),
		Version = 1,
	}
end

-- completa campos que faltam em saves antigos
local function reconcile(data, template)
	for key, value in template do
		if data[key] == nil then
			data[key] = if type(value) == "table" then table.clone(value) else value
		end
	end
	return data
end

local function key(player: Player): string
	return "u_" .. player.UserId
end

function PlayerData.load(player: Player)
	local data = nil
	local canSave = store ~= nil
	if store then
		local loaded = false
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return store:GetAsync(key(player))
			end)
			if ok then
				data = result
				loaded = true
				break
			end
			warn(`[PlayerData] Falha ao carregar {player.Name} (tentativa {attempt}):`, result)
			task.wait(attempt)
		end
		if not loaded then
			canSave = false
		end
	end
	data = reconcile(type(data) == "table" and data or defaultData(), defaultData())
	if type(data.Game) == "table" then
		reconcile(data.Game, PlayerData.gameDefault())
	end
	-- todo pet tem id único e tier válido. Pet que saiu do Config continua no save (não some se
	-- alguém apagar sem querer), mas não rende, não aparece e é desequipado.
	local maxTier = #Config.PetRules.tiers
	local kept = {}
	for _, c in data.Pets do
		if type(c) == "table" then
			if not c.u then
				c.u = data.NextUid
				data.NextUid += 1
			end
			c.e = math.clamp(math.floor(tonumber(c.e) or 0), 0, maxTier)
			table.insert(kept, c)
		end
	end
	data.Pets = kept
	local equipped = {}
	for _, uid in data.Equipped do
		for _, c in kept do
			if c.u == uid and Config._petById[c.id] and not table.find(equipped, uid) then
				table.insert(equipped, uid)
			end
		end
	end
	data.Equipped = equipped
	data.World = math.clamp(math.floor(tonumber(data.World) or 1), 1, #Config.Worlds)
	sessions[player] = { data = data, canSave = canSave }
	return data
end

function PlayerData.get(player: Player)
	local session = sessions[player]
	return session and session.data
end

function PlayerData.save(player: Player)
	local session = sessions[player]
	if not session or not session.canSave or not store then
		return
	end
	local ok, err = pcall(function()
		store:UpdateAsync(key(player), function()
			return session.data
		end)
	end)
	if not ok then
		warn(`[PlayerData] Falha ao salvar {player.Name}:`, err)
	end
end

function PlayerData.release(player: Player)
	PlayerData.save(player)
	sessions[player] = nil
end

function PlayerData.all()
	return sessions
end

return PlayerData
