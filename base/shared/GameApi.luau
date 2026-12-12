--[[
	GameApi: o CONTRATO entre a base e cada jogo.

	============================================================================================
	1. O QUE O JOGO FORNECE
	============================================================================================

	a) src/shared/Config.luau (ReplicatedStorage.Shared.Config): só dados (e funções pequenas).
	   Tudo que o jogo não mandar vem do GameApi.DEFAULTS abaixo (mesclado campo a campo:
	   tabela com chave de texto mescla, lista troca inteira). Campos:

	   Slug, Name { en, pt }          nome do jogo (pt aparece pra quem joga em português)
	   SAVE_KEY                       nome do DataStore do jogo. OBRIGATÓRIO e único por jogo.
	                                  Trocar depois de publicar = todo mundo começa do zero.
	   Currency { id, name, icon, image, color }   moeda ganha vendendo (compra melhoria, ovo, mundo).
	                                  NUNCA é vendida por Robux (ovo é sorteio: só moeda ganha jogando).
	   Resource { id, name, icon, image, color, value }   o que a ação principal coleta.
	                                  value = moedas por unidade vendida no mundo 1 (antes dos bônus).
	   Backpack { name, icon, baseCapacity }   "mochila" (tanque, balde...). A capacidade sobe com
	                                  uma melhoria kind = "capacity".
	   Upgrades = { { id, name, icon, kind, levels = { { price, value, name? } } } }
	                                  kind: "gain" (recurso por ação), "capacity" (mochila),
	                                  "speed" (WalkSpeed), "custom" (o jogo lê com Core.upgradeValue).
	                                  levels[1] é o nível inicial (price 0). GameApi.levels gera listas.
	   Worlds = { { id, name, icon, color, price, rebirths, valueMult } }
	                                  price em moeda pra liberar no portal, rebirths mínimos,
	                                  valueMult = quanto cada unidade vale a mais naquele mundo.
	   Rarities = { { id, name, color } }   do mais comum pro mais raro.
	   Pets = { { id, name, rarity, bonus, color, accent, icon?, model? } }
	                                  bonus = 0.05 = +5% (soma entre os pets equipados).
	   PetRules { target, equipMax, inventoryMax, evolveNeeded, tiers }
	                                  target = "resource" | "currency" | "both": o que o pet multiplica.
	   Eggs = { { id, name, world, price, color, pets = { { pet, weight } } } }
	                                  price em moeda ganha jogando. As chances (%) aparecem na tela.
	   Rebirth { baseCost, growth, currencyBonus, resourceBonus, keepWorlds, keepUpgrades }
	   Passes / Products / Boosts     ver DEFAULTS. id = 0 = ESCONDIDO (nunca inventar id).
	                                  random = true marca sorteio pago: some pra quem tem
	                                  ArePaidRandomItemsRestricted (PolicyService).
	   FreeGifts { Daily, Playtime }  login de 7 dias com sequência e presentes por tempo de jogo.
	   Quests { Story, Repeat }       missões (kinds abaixo) + nível/XP.
	   Tutorial { steps, reward }     etapas declaradas: texto + alvo (setas no chão) + condição.
	   Leaderboards, RecordTower      placares do mapa ("#N VOCÊ") e torre de recorde na esquerda.
	   Limited = { { id, pet, stock, currency, price, productId } }   estoque global.
	   Events, Offers, Social, Rewards, Icons, Hud, Mutations, Texts { pt, patterns }.

	b) Ganchos do servidor (tabela passada pra Core.start(hooks) no src/server/init.server.luau).
	   Todos opcionais; erro num gancho nunca derruba a base (pcall + warn).

	   defaultData() -> table            estado próprio do jogo, salvo em data.Game
	   onPlayerReady(player, data)        jogador carregou (dar ferramenta, montar terreno...)
	   onCharacter(player, character, data)
	   onAction(player, data, payload) -> number?
	                                      o cliente chamou Net.action(payload) (clique, segurar...).
	                                      Devolva a quantidade BASE de recurso (a base aplica
	                                      multiplicadores, mochila e pílula) ou nil se não deu nada.
	   getResourceGain(player, data, ctx) -> number
	                                      quanto UMA ação rende antes dos multiplicadores
	                                      (padrão: valor da melhoria kind "gain").
	   canAct(player, data) -> boolean    trava de ritmo/anti-macro (padrão: ACTION_COOLDOWN)
	   onSell(player, data, sold, earned) depois de vender
	   onRebirth(player, data)            depois de renascer (zere o que for do jogo em data.Game)
	   onWorldChanged(player, data, world)
	   onUpgrade(player, data, id, level)
	   onHatch(player, data, pets)
	   extraState(player, data) -> table  vai pro cliente em State.data.Game
	   spawnCFrame(player, world) -> CFrame?   onde nascer/viajar (padrão: peça com tag GdevSpawn)
	   autoTick(player, data)             1x por AUTO_SECONDS pra quem tem o passe/boost de auto

	c) Cliente: src/client/init.client.luau chama App.start({...}) e cria a interface da mecânica
	   (botão de ação no Hud.bottom, efeitos). Ver jogos/_modelo/src/client.

	d) Mapa (servidor do jogo): peças com tags do CollectionService que a base entende:
	   GdevSpawn (World = n)       onde o jogador nasce/chega no mundo n
	   GdevSell (World = n)        ponto de venda (a base põe o "E" e o toque)
	   GdevShop (Tab = "Upgrades") barraca que abre a loja na aba
	   GdevEgg (Egg = id)          ovo do mapa (abre a janela do ovo com as chances)
	   GdevPortal (World = n)      portal pro mundo n (a base põe placa, "E" e viagem)
	   GdevBoard (Board = key)     placar do mapa (a base desenha a SurfaceGui)
	   GdevLimited (Limited = id)  pedestal do pet limitado
	   GdevTarget (Target = nome)  destino das setas do tutorial (Sell, Shop, Egg e Portal já valem)

	============================================================================================
	2. O QUE A BASE OFERECE PRO JOGO
	============================================================================================

	Servidor (ServerScriptService.Server.Base.Core): Core.data, Core.giveResource,
	Core.giveCurrency, Core.spend, Core.sell, Core.capacity, Core.isFull, Core.resourceMultiplier,
	Core.currencyMultiplier, Core.luck, Core.upgradeValue, Core.upgradeLevel, Core.hasPass,
	Core.boostActive, Core.giveBoost, Core.grantPet, Core.emit (missões/tutorial), Core.notify,
	Core.fx (pílula de ganho, confete), Core.openPanel, Core.setRecord, Core.push, Core.remote,
	Core.rewardCurrency, Core.travel, Core.isRandomRestricted, Core.setEvent, Core.isAuto.

	Cliente (StarterPlayerScripts.Client.Base): App (monta tudo), State (dados), Net (remotes),
	Hud (avisos, grade de botões, botão de ação, bloco de baixo), Panels.open(nome, aba),
	Effects (pill, confetti, burst, shake), Ui (kit visual), Layout (lugares sem sobreposição).

	Compartilhado (ReplicatedStorage.Shared.Base): GameApi (este), Rules (contas puras),
	Format, Lang, Mutations, PetModel.

	Tipos de missão/tutorial (Core.emit(player, kind, amount)): contadores "action", "gain",
	"sell", "earn", "hatch", "evolve", "buy", "rebirth", "travel" e qualquer kind do jogo;
	de estado (conferidos sozinhos): "upgrade" (upgrade, level), "world" (world), "level",
	"rebirthCount", "pets", "record", "arrive" (só tutorial: chegou no alvo).
]]

local Lang = require(script.Parent.Lang)
local Mutations = require(script.Parent.Mutations)

local GameApi = {}

GameApi.VERSION = 1

-- nomes de gancho que a base conhece (Core.start avisa se o jogo mandar um nome errado)
GameApi.HOOKS = {
	"defaultData",
	"onPlayerReady",
	"onCharacter",
	"onAction",
	"getResourceGain",
	"canAct",
	"onSell",
	"onRebirth",
	"onWorldChanged",
	"onUpgrade",
	"onHatch",
	"extraState",
	"spawnCFrame",
	"autoTick",
}

-- tipos de produto que a base sabe entregar
GameApi.PRODUCT_KINDS = {
	starter = true, -- pacote inicial (rewards, uma vez só)
	boost = true, -- poção/2x por tempo (boost, seconds)
	pet = true, -- pet específico, preço fixo (pet)
	skipRebirth = true, -- renasce sem pagar o custo
	mutationReroll = true, -- rerrola a mutação do último pet (sorteio: random = true)
	limited = true, -- pet limitado com estoque (usado pelo LimitedStock)
	custom = true, -- o jogo entrega (hooks.grantProduct)
	adReward = true, -- recompensa de anúncio (AdService)
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- gera níveis de melhoria: n níveis, preço e valor crescendo em progressão geométrica.
-- GameApi.levels(10, 25, 2.6, 1, 1.7) -> { {price=0,value=1}, {price=25,value=2}, ... }
-- names (opcional) = nome de cada nível (ex.: ferramentas). round arredonda o valor (default true).
function GameApi.levels(
	n: number,
	firstPrice: number,
	priceGrowth: number,
	firstValue: number,
	valueGrowth: number,
	names: { string }?,
	round: boolean?
): { any }
	local list = {}
	for i = 1, n do
		local price = if i == 1 then 0 else math.floor(firstPrice * priceGrowth ^ (i - 2))
		local value = firstValue * valueGrowth ^ (i - 1)
		if round ~= false then
			value = math.floor(value + 0.5)
			if i > 1 and value <= list[i - 1].value then
				value = list[i - 1].value + 1
			end
		end
		table.insert(list, { price = price, value = value, name = if names then names[i] else nil })
	end
	return list
end

-- Tudo que o jogo não mandar vem daqui.
GameApi.DEFAULTS = {
	Slug = "jogo",
	Name = { en = "Simulator", pt = "Simulador" },
	SAVE_KEY = "",
	AUTOSAVE_SECONDS = 120,
	ACTION_COOLDOWN = 0.12, -- segundos mínimos entre ações (servidor)
	AUTO_SECONDS = 0.5, -- ritmo do auto (passe/boost)

	Currency = { id = "Coins", name = "Coins", icon = "🪙", image = "", color = rgb(255, 205, 60) },
	Resource = { id = "Resource", name = "Resource", icon = "⭐", image = "", color = rgb(90, 200, 255), value = 1 },
	Backpack = { name = "Backpack", icon = "🎒", baseCapacity = 10 },

	Upgrades = {},
	Worlds = {},

	Rarities = {
		{ id = "Common", name = "Common", color = rgb(210, 214, 220) },
		{ id = "Uncommon", name = "Uncommon", color = rgb(90, 220, 110) },
		{ id = "Rare", name = "Rare", color = rgb(70, 160, 255) },
		{ id = "Epic", name = "Epic", color = rgb(185, 95, 255) },
		{ id = "Legendary", name = "Legendary", color = rgb(255, 196, 40) },
		{ id = "Mythic", name = "Mythic", color = rgb(255, 80, 120) },
		{ id = "Secret", name = "Secret", color = rgb(40, 40, 50) },
	},
	Pets = {},
	PetRules = {
		target = "resource", -- o que o bônus dos pets multiplica: "resource", "currency" ou "both"
		equipMax = 3,
		inventoryMax = 60,
		evolveNeeded = 3, -- 3 iguais (mesmo pet e tier) viram 1 do tier seguinte
		tiers = {
			{ id = "Golden", name = "Golden", icon = "⭐", mult = 4, scale = 1.3, color = rgb(255, 215, 60) },
			{ id = "Rainbow", name = "Rainbow", icon = "🌈", mult = 16, scale = 1.6, color = rgb(255, 90, 200), rainbow = true },
		},
		luckPerRarity = 1, -- sorte: peso de cada raridade acima da primeira x (1 + sorte * isso * degrau)
	},
	Eggs = {},

	Rebirth = {
		baseCost = 10000, -- moedas pro 1º rebirth
		growth = 3, -- cada rebirth custa x3
		currencyBonus = 0.5, -- +50% de moeda por rebirth (soma)
		resourceBonus = 0.25, -- +25% de recurso por ação por rebirth (soma)
		keepWorlds = true, -- mundos liberados continuam liberados
		keepUpgrades = {}, -- ids de melhoria que NÃO zeram (ex.: { "Speed" })
	},

	-- passes (game passes). effects que a base entende: currencyMult, resourceMult, capacityMult,
	-- equipExtra, hatchCount, auto, luck, walkSpeed. tag = mostra o selo VIP em cima da cabeça.
	Passes = {
		VIP = {
			id = 0,
			order = 1,
			icon = "👑",
			name = "VIP",
			desc = "+50% coins forever and a VIP tag",
			effects = { currencyMult = 1.5 },
			tag = true,
		},
		DoubleCurrency = { id = 0, order = 2, icon = "💰", name = "2x Coins", desc = "Double coins forever", effects = { currencyMult = 2 } },
		DoubleResource = { id = 0, order = 3, icon = "✨", name = "2x Collect", desc = "Collect double forever", effects = { resourceMult = 2 } },
		AutoAction = { id = 0, order = 4, icon = "🤖", name = "Auto", desc = "Does the main action for you", effects = { auto = true } },
		BigBackpack = { id = 0, order = 5, icon = "🎒", name = "2x Backpack", desc = "Double backpack space", effects = { capacityMult = 2 } },
		ExtraPets = { id = 0, order = 6, icon = "🐾", name = "+3 Pets", desc = "Equip 3 more pets", effects = { equipExtra = 3 } },
		-- sorteio (mais ovos por vez): some pra quem tem a trava de item aleatório pago
		TripleHatch = { id = 0, order = 7, icon = "🥚", name = "Triple Hatch", desc = "Open 3 eggs at once", effects = { hatchCount = 3 }, random = true },
	},

	-- produtos (developer products). id = 0 = escondido.
	Products = {
		Starter = {
			id = 0,
			kind = "starter",
			icon = "🎁",
			name = "Starter Pack",
			rewards = {
				{ kind = "boost", boost = "x2Currency", seconds = 1800 },
				{ kind = "boost", boost = "x2Resource", seconds = 1800 },
			},
		},
		Boost2x = { id = 0, kind = "boost", boost = "x2Currency", seconds = 900, icon = "⚡", name = "2x Coins 15 min" },
		Potion = { id = 0, kind = "boost", boost = "x2Resource", seconds = 900, icon = "🧪", name = "2x Collect 15 min" },
		SkipRebirth = { id = 0, kind = "skipRebirth", icon = "♻️", name = "Skip Rebirth" },
		MutationReroll = { id = 0, kind = "mutationReroll", icon = "🎲", name = "New Mutation", random = true },
	},

	-- poções/boosts por tempo (comprados, presente, missão, anúncio). Mesmo boost soma o tempo.
	Boosts = {
		x2Currency = { name = "2x Coins", icon = "⚡", currencyMult = 2 },
		x2Resource = { name = "2x Collect", icon = "🧪", resourceMult = 2 },
		luck = { name = "Lucky", icon = "🍀", luck = 1 },
		infinite = { name = "Infinite Backpack", icon = "♾️", infiniteBackpack = true },
		auto = { name = "Auto", icon = "🤖", auto = true },
	},

	-- prêmio "em segundos": vale X segundos do ritmo de ganho do jogador (média dos últimos minutos),
	-- nunca menos que minPerSecond x segundos x multiplicador do mundo.
	Rewards = { minPerSecond = 2, horizon = 180 },

	FreeGifts = {
		DAILY_COOLDOWN = 20 * 3600,
		DAILY_GRACE = 48 * 3600,
		-- kinds: currency { seconds }, boost { boost, seconds }, egg (do melhor ovo liberado)
		Daily = {
			{ color = rgb(80, 200, 100), items = { { kind = "currency", seconds = 120 } } },
			{ color = rgb(255, 160, 40), items = { { kind = "boost", boost = "x2Resource", seconds = 300 } } },
			{ color = rgb(40, 200, 220), items = { { kind = "currency", seconds = 240 } } },
			{ color = rgb(60, 140, 255), items = { { kind = "boost", boost = "luck", seconds = 600 } } },
			{ color = rgb(80, 200, 100), items = { { kind = "currency", seconds = 420 } } },
			{ color = rgb(165, 95, 255), tag = "2x!", items = { { kind = "boost", boost = "x2Currency", seconds = 600 } } },
			{
				color = rgb(255, 200, 40),
				big = true,
				tag = "OP!",
				items = { { kind = "egg" }, { kind = "currency", seconds = 900 }, { kind = "boost", boost = "x2Currency", seconds = 900 } },
			},
		},
		Playtime = {
			{ minutes = 2, color = rgb(80, 200, 100), items = { { kind = "currency", seconds = 60 } } },
			{ minutes = 5, color = rgb(40, 200, 220), items = { { kind = "currency", seconds = 120 } } },
			{ minutes = 10, color = rgb(60, 140, 255), items = { { kind = "boost", boost = "x2Resource", seconds = 300 } } },
			{ minutes = 15, color = rgb(255, 160, 40), items = { { kind = "egg" } } },
			{ minutes = 25, color = rgb(165, 95, 255), tag = "2x!", items = { { kind = "boost", boost = "x2Currency", seconds = 300 } } },
			{ minutes = 40, color = rgb(255, 100, 190), tag = "LUCK", items = { { kind = "boost", boost = "luck", seconds = 600 } } },
			{
				minutes = 60,
				color = rgb(255, 200, 40),
				tag = "MEGA!",
				big = true,
				items = { { kind = "currency", seconds = 900 }, { kind = "egg" }, { kind = "boost", boost = "x2Currency", seconds = 600 } },
			},
		},
	},

	-- missões: Story em ordem (primeira hora), depois Repeat em rodízio. reward.seconds = Core.rewardCurrency.
	-- goal(t, info) das repetíveis: t = quantas já fez, info = { rate = moedas/s, capacity }
	Quests = {
		Story = {},
		Repeat = {
			{ kind = "action", text = "Collect {n} times!", goal = function(t: number)
				return math.min(30 + 10 * (t // 5), 200)
			end },
			{ kind = "sell", text = "Sell {n} times!", goal = function(t: number)
				return math.min(3 + (t // 5), 10)
			end },
			{ kind = "earn", text = "Earn {n} coins!", goal = function(_t: number, info)
				return math.max(200, info.rate * 240)
			end },
			{ kind = "hatch", text = "Hatch {n} eggs!", goal = function(t: number)
				return math.min(2 + (t // 10), 6)
			end },
		},
		REPEAT_REWARD = { seconds = 60, min = 100 },
		REPEAT_BOOST_EVERY = 5, -- a cada X repetíveis, ganha também um boost de sorte
		QUEST_XP_SHARE = 0.35, -- missão dá 35% da barra do nível
		XP_PER_ACTION = 1,
		XP_BASE = 20,
		XP_EXP = 1.45,
		LEVEL_REWARD_SECONDS = 30,
		NEXT_GAP = 1.6,
	},

	-- tutorial: etapas na ordem. target = alvo do mapa (setas no chão): "Sell", "Shop", "Egg",
	-- "Portal" ou um nome de GdevTarget. ui = botão da grade que pisca ("SHOP", "PETS"...).
	-- done = { kind, count } (mesmos kinds das missões; "arrive" = chegou no alvo).
	Tutorial = {
		enabled = true,
		steps = {},
		reward = { { kind = "boost", boost = "luck", seconds = 600 } },
		rewardText = "10 min of LUCK!",
		ARRIVE_DIST = 14,
		TRAIL_TEXTURE = "",
		TRAIL_COLOR = rgb(255, 215, 60),
	},

	-- placares do mapa (peças GdevBoard com Board = key). stat = campo do save.
	Leaderboards = {
		TOP = 5,
		REFRESH = 10,
		boards = {
			{ key = "total", stat = "TotalResource", title = "🏆 TOP COLLECTORS" },
			{ key = "earned", stat = "TotalEarned", title = "💰 RICHEST", format = "currency" },
			{ key = "rebirths", stat = "Rebirths", title = "♻️ REBIRTHS" },
			{ key = "time", stat = "PlayTime", title = "⏱️ TIME PLAYED", format = "time" },
		},
	},

	-- torre de recorde (lateral esquerda): foto de cada jogador na altura do recorde.
	-- stat = "Record" (o jogo chama Core.setRecord) ou outro campo do save. marks = régua (log).
	RecordTower = {
		enabled = true,
		stat = "TotalResource",
		label = "",
		icon = "🏆",
		marks = {},
	},

	-- pets limitados com estoque global (todos os servidores)
	Limited = {},
	LIMITED_POLL = 30,

	-- eventos por data (UTC). Ativo: multiplica moeda e liga a mutação de Natal.
	Events = {
		{
			id = "Christmas",
			name = "CHRISTMAS EVENT",
			icon = "🎄",
			currencyMult = 1.25,
			from = { year = 2026, month = 12, day = 10 },
			to = { year = 2027, month = 1, day = 6 },
		},
	},

	Offers = {
		STARTER_MIN_PLAYTIME = 300, -- Starter Pack aparece depois de 5 min de jogo...
		STARTER_WINDOW = 24 * 3600, -- ...e fica 24 h de tempo de jogo
		OFFER_MIN_PLAYTIME = 300,
		OFFER_SESSION_DELAY = 90,
		OFFER_GAP = 180,
	},

	-- ganchos sociais, desligados até alguém conferir no Studio
	Social = {
		invite = false, -- botão "Invite friends" (SocialService:PromptGameInvite), sem prêmio
		rewardedAds = false, -- anúncio com recompensa (AdService); precisa de adProductId
		adProductId = 0,
		adReward = { kind = "boost", boost = "x2Currency", seconds = 600 },
		adCooldown = 900,
	},

	-- imagens dos botões grandes ("rbxassetid://..."); vazio = emoji
	Icons = {
		Gift = "",
		Shop = "",
		Pets = "",
		Worlds = "",
		Rebirth = "",
		Quests = "",
		Starter = "",
		VIP = "",
		Invite = "",
		Ad = "",
	},

	Hud = {
		actionText = "COLLECT",
		actionIcon = "👆",
	},

	Mutations = {},
	Texts = { pt = {}, patterns = {} },
}

---------------------------------------------------------------------------
-- mescla
---------------------------------------------------------------------------

local function isList(t: any): boolean
	if type(t) ~= "table" then
		return false
	end
	if #t > 0 then
		return true
	end
	return next(t) == nil
end

local function deepCopy(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = deepCopy(x)
	end
	return out
end

-- tabela com chave de texto: mescla campo a campo; lista ou valor: o do jogo ganha inteiro
local function merge(default: any, given: any): any
	if given == nil then
		return deepCopy(default)
	end
	if type(default) ~= "table" or type(given) ~= "table" or isList(default) or isList(given) then
		return given
	end
	local out = {}
	for k, v in default do
		out[k] = merge(v, given[k])
	end
	for k, v in given do
		if out[k] == nil then
			out[k] = v
		end
	end
	return out
end

-- Config do jogo + DEFAULTS (sem efeito colateral: dá pra testar fora do Roblox)
function GameApi.resolve(raw: { [string]: any }): { [string]: any }
	local cfg = merge(GameApi.DEFAULTS, raw)
	-- índices rápidos
	cfg._petById = {}
	for i, pet in cfg.Pets do
		pet.index = i
		cfg._petById[pet.id] = pet
	end
	cfg._rarityIndex = {}
	for i, r in cfg.Rarities do
		cfg._rarityIndex[r.id] = i
	end
	cfg._eggById = {}
	for _, egg in cfg.Eggs do
		cfg._eggById[egg.id] = egg
	end
	cfg._upgradeById = {}
	for _, up in cfg.Upgrades do
		cfg._upgradeById[up.id] = up
	end
	cfg._limitedById = {}
	for _, lim in cfg.Limited do
		cfg._limitedById[lim.id] = lim
	end
	return cfg
end

---------------------------------------------------------------------------
-- validação (tools/test.sh confere o Config de cada jogo; Core.start avisa no Output)
---------------------------------------------------------------------------

function GameApi.validate(cfg: { [string]: any }): { string }
	local errors = {}
	local function err(msg: string)
		table.insert(errors, msg)
	end
	if type(cfg.SAVE_KEY) ~= "string" or cfg.SAVE_KEY == "" then
		err("SAVE_KEY vazio: cada jogo precisa de um nome de DataStore próprio")
	end
	if type(cfg.Name) ~= "table" or type(cfg.Name.en) ~= "string" then
		err("Name.en faltando")
	end
	if #cfg.Worlds < 1 then
		err("Worlds: precisa de pelo menos 1 mundo")
	elseif (cfg.Worlds[1].price or 0) ~= 0 or (cfg.Worlds[1].rebirths or 0) ~= 0 then
		err("Worlds[1] tem que ser grátis (price 0, rebirths 0)")
	end
	for i, w in cfg.Worlds do
		if type(w.id) ~= "string" or type(w.name) ~= "string" then
			err(`Worlds[{i}] sem id/name`)
		end
		if type(w.valueMult) ~= "number" or w.valueMult <= 0 then
			err(`Worlds[{i}].valueMult inválido`)
		end
	end
	local kinds = { gain = 0, capacity = 0 }
	for _, up in cfg.Upgrades do
		if type(up.id) ~= "string" or type(up.levels) ~= "table" or #up.levels < 1 then
			err(`Upgrade {tostring(up.id)} sem levels`)
			continue
		end
		if kinds[up.kind] then
			kinds[up.kind] += 1
		end
		if up.levels[1].price ~= 0 then
			err(`Upgrade {up.id}: o nível 1 é o inicial e tem que ter price 0`)
		end
		for i = 2, #up.levels do
			if up.levels[i].price < up.levels[i - 1].price then
				err(`Upgrade {up.id}: preço do nível {i} menor que o anterior`)
			end
		end
	end
	if kinds.capacity > 1 or kinds.gain > 1 then
		err("Upgrades: no máximo uma melhoria kind 'gain' e uma kind 'capacity'")
	end
	local seen = {}
	for _, pet in cfg.Pets do
		if seen[pet.id] then
			err(`Pet repetido: {pet.id}`)
		end
		seen[pet.id] = true
		if not cfg._rarityIndex[pet.rarity] then
			err(`Pet {pet.id}: raridade {tostring(pet.rarity)} não existe em Rarities`)
		end
		if type(pet.bonus) ~= "number" or pet.bonus < 0 then
			err(`Pet {pet.id}: bonus inválido`)
		end
	end
	for _, egg in cfg.Eggs do
		if type(egg.price) ~= "number" or egg.price <= 0 then
			err(`Ovo {egg.id}: price precisa ser moeda do jogo (> 0)`)
		end
		if egg.robux or egg.productId then
			err(`Ovo {egg.id}: ovo NUNCA é vendido por Robux (sorteio pago)`)
		end
		if not cfg.Worlds[egg.world or 1] then
			err(`Ovo {egg.id}: mundo {tostring(egg.world)} não existe`)
		end
		if type(egg.pets) ~= "table" or #egg.pets == 0 then
			err(`Ovo {egg.id}: sem pets`)
		else
			for _, e in egg.pets do
				if not cfg._petById[e.pet] then
					err(`Ovo {egg.id}: pet {tostring(e.pet)} não existe em Pets`)
				end
				if type(e.weight) ~= "number" or e.weight <= 0 then
					err(`Ovo {egg.id}: peso inválido pra {tostring(e.pet)}`)
				end
			end
		end
	end
	for name, pass in cfg.Passes do
		if type(pass.id) ~= "number" then
			err(`Passe {name}: id precisa ser número (0 = escondido)`)
		end
	end
	for name, product in cfg.Products do
		if type(product.id) ~= "number" then
			err(`Produto {name}: id precisa ser número (0 = escondido)`)
		end
		if product.kind == "currency" then
			err(`Produto {name}: não vender moeda por Robux (a moeda compra ovo, que é sorteio)`)
		elseif not GameApi.PRODUCT_KINDS[product.kind] then
			err(`Produto {name}: kind {tostring(product.kind)} desconhecido`)
		end
		if product.kind == "pet" and not cfg._petById[product.pet] then
			err(`Produto {name}: pet {tostring(product.pet)} não existe`)
		end
		if product.kind == "boost" and not cfg.Boosts[product.boost] then
			err(`Produto {name}: boost {tostring(product.boost)} não existe em Boosts`)
		end
		if product.kind == "mutationReroll" and product.random ~= true then
			err(`Produto {name}: rerrolar mutação é sorteio pago, precisa de random = true`)
		end
	end
	local function checkItems(where: string, items: any)
		for _, item in items or {} do
			if item.kind == "boost" and not cfg.Boosts[item.boost] then
				err(`{where}: boost {tostring(item.boost)} não existe`)
			elseif item.kind == "pet" and not cfg._petById[item.pet] then
				err(`{where}: pet {tostring(item.pet)} não existe`)
			end
		end
	end
	for i, day in cfg.FreeGifts.Daily do
		checkItems(`FreeGifts.Daily[{i}]`, day.items)
	end
	for i, gift in cfg.FreeGifts.Playtime do
		checkItems(`FreeGifts.Playtime[{i}]`, gift.items)
	end
	checkItems("Tutorial.reward", cfg.Tutorial.reward)
	checkItems("Products.Starter", cfg.Products.Starter and cfg.Products.Starter.rewards)
	for i, step in cfg.Tutorial.steps do
		if type(step.text) ~= "string" or type(step.done) ~= "table" or type(step.done.kind) ~= "string" then
			err(`Tutorial.steps[{i}]: precisa de text e done = \{ kind, count \}`)
		end
	end
	for i, q in cfg.Quests.Story do
		if type(q.kind) ~= "string" or type(q.text) ~= "string" then
			err(`Quests.Story[{i}]: precisa de kind e text`)
		end
	end
	for _, lim in cfg.Limited do
		if not cfg._petById[lim.pet] then
			err(`Limited {lim.id}: pet {tostring(lim.pet)} não existe`)
		end
		if type(lim.stock) ~= "number" or lim.stock <= 0 then
			err(`Limited {lim.id}: stock inválido`)
		end
	end
	return errors
end

---------------------------------------------------------------------------
-- Config do jogo resolvido (uma vez por máquina). Registra as traduções e as mutações do jogo.
---------------------------------------------------------------------------

local cached: { [string]: any }? = nil

function GameApi.config(): { [string]: any }
	if cached then
		return cached
	end
	local raw = require(script.Parent.Parent.Config) :: any
	local cfg = GameApi.resolve(raw)
	Mutations.configure(cfg.Mutations)
	local texts = cfg.Texts or {}
	Lang.add(texts.pt, texts.patterns)
	-- nomes do Config que viram texto na tela: o jogo traduz em Texts.pt
	cached = cfg
	return cfg
end

-- nome do jogo no idioma (pt = português)
function GameApi.title(cfg: { [string]: any }, pt: boolean): string
	return if pt and cfg.Name.pt then cfg.Name.pt else cfg.Name.en
end

return GameApi
