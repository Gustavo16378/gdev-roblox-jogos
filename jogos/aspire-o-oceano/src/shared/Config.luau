--[[
	Config do "Vacuum the Ocean" / "Aspire o Oceano".

	Loop: segura o clique perto da água -> a água entra no tanque das costas -> tanque cheio, leva
	até a bomba e vende os litros -> compra bico, tanque e nadadeiras. Conforme o nível baixa, o
	fundo aparece com conchas, peixes, ostras e baús pra pegar. Esvaziou: prêmio e enche de novo.
	Mundos: Piscina do Quintal -> Clube -> Parque Aquático -> Lago -> Oceano (cada um maior).

	O resto vem da base (base/shared/GameApi.luau, GameApi.DEFAULTS). O ritmo foi ajustado com a
	simulação em jogos/aspire-o-oceano/tests/pacing_test.luau (rode tools/test.sh aspire-o-oceano).
]]

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Config = {}

-- níveis com o preço acelerando: preço(i) = first x growth^(i-2) x accel^((i-2)(i-3)/2)
-- (o começo é rápido e o fim pede mundo novo e rebirth). value cresce valueGrowth por nível.
local function steep(names: { string }, first: number, growth: number, accel: number, firstValue: number, valueGrowth: number)
	local list = {}
	for i, name in names do
		local k = i - 2
		local price = if i == 1 then 0 else math.floor(first * growth ^ k * accel ^ (k * (k - 1) / 2))
		local value = math.floor(firstValue * valueGrowth ^ (i - 1) + 0.5)
		if i > 1 and value <= list[i - 1].value then
			value = list[i - 1].value + 1
		end
		table.insert(list, { price = price, value = value, name = name })
	end
	return list
end

Config.Slug = "aspire-o-oceano"
Config.Name = { en = "Vacuum the Ocean", pt = "Aspire o Oceano" }
-- nome do DataStore: único por jogo, nunca trocar depois de publicar (zera o progresso de todos)
Config.SAVE_KEY = "aspire-o-oceano_v1"

-- segurar o clique manda uma ação a cada ~0.15 s (o servidor aceita 1 a cada 0.1 s: folga pro ping)
Config.ACTION_COOLDOWN = 0.1
Config.HOLD_INTERVAL = 0.15
Config.AUTO_SECONDS = 0.3

Config.Currency = { id = "Coins", name = "Coins", icon = "🪙", color = rgb(255, 205, 60) }
Config.Resource = { id = "Liters", name = "Liters", icon = "💧", color = rgb(70, 190, 255), value = 1 }
Config.Backpack = { name = "Tank", icon = "🛢️", baseCapacity = 25 }

-- bico (ferramenta na mão): o model é o índice em Config.Gear.Tools
local NOZZLES = {
	"Straw",
	"Big Straw",
	"Hand Vac",
	"Hand Vac Pro",
	"Hand Vac Max",
	"Pool Vac",
	"Pool Vac Pro",
	"Pool Vac Max",
	"Vac Blaster",
	"Vac Blaster Pro",
	"Vac Blaster Max",
	"Twin Turbo",
	"Twin Turbo Pro",
	"Twin Turbo Max",
	"Industrial Vac",
	"Industrial Pro",
	"Industrial Max",
	"Ocean Eater",
}
local TANKS = {
	"Bottle Tank",
	"Jug Tank",
	"Bucket Tank",
	"Barrel Tank",
	"Mini Tank",
	"Small Tank",
	"Steel Tank",
	"Medium Tank",
	"Double Tank",
	"Turbo Tank",
	"Big Tank",
	"Mega Tank",
	"Large Tank",
	"Huge Tank",
	"Giant Tank",
	"Titan Tank",
	"Colossal Tank",
	"Ocean Tank",
}

-- { primeiro preço, crescimento, aceleração, crescimento do valor } (ajustado na simulação)
local NOZZLE_PRICE = { 30, 2.4, 1.025, 1.55 }
local TANK_PRICE = { 45, 2.4, 1.025, 1.6 }

Config.Upgrades = {
	{
		id = "Nozzle",
		name = "Nozzle",
		icon = "🌀",
		kind = "gain",
		desc = "More liters per suck",
		levels = steep(NOZZLES, NOZZLE_PRICE[1], NOZZLE_PRICE[2], NOZZLE_PRICE[3], 1, NOZZLE_PRICE[4]),
	},
	{
		id = "Tank",
		name = "Tank",
		icon = "🛢️",
		kind = "capacity",
		desc = "Carry more water",
		levels = steep(TANKS, TANK_PRICE[1], TANK_PRICE[2], TANK_PRICE[3], 25, TANK_PRICE[4]),
	},
	{
		id = "Flippers",
		name = "Flippers",
		icon = "🩴",
		kind = "speed",
		desc = "Walk faster to the pump",
		levels = {
			{ price = 0, value = 16 },
			{ price = 120, value = 18 },
			{ price = 900, value = 20 },
			{ price = 7500, value = 23 },
			{ price = 60000, value = 26 },
			{ price = 600000, value = 29 },
			{ price = 6000000, value = 32 },
		},
	},
}

Config.Worlds = {
	{ id = "Backyard", name = "Backyard Pool", icon = "🏊", color = rgb(90, 200, 255), price = 0, rebirths = 0, valueMult = 1 },
	{ id = "Club", name = "Swim Club", icon = "🏖️", color = rgb(60, 160, 240), price = 4000, rebirths = 0, valueMult = 4 },
	{ id = "Waterpark", name = "Water Park", icon = "🎢", color = rgb(255, 150, 80), price = 250000, rebirths = 0, valueMult = 14 },
	{ id = "Lake", name = "Lake", icon = "🏞️", color = rgb(80, 180, 110), price = 2.5e7, rebirths = 1, valueMult = 50 },
	{ id = "Ocean", name = "Ocean", icon = "🌊", color = rgb(30, 110, 200), price = 1.5e9, rebirths = 2, valueMult = 180 },
}

-- corpo d'água de cada mundo (ver Water.luau). size = { x, z } em studs, alturas relativas ao chão,
-- volume = litros pra esvaziar a primeira vez (cresce GROWTH a cada enchida, até GROWTH_CAP vezes)
Config.Water = {
	WORLD_GAP = 1000, -- distância entre os mundos no eixo X (studs)
	BASIN_SOUTH = 8, -- z da borda rasa (sul) da bacia; o spawn fica no sul, olhando pra água
	GROWTH = 1.3,
	GROWTH_CAP = 6,
	REFILL_SECONDS = 25, -- vazia: tempo pra pegar o tesouro antes de encher de novo
	REFILL_AFTER_ALL = 4, -- pegou tudo: enche depois disso
	REACH = 26, -- distância máxima da borda da água pra aspirar (studs)
	PICK_RANGE = 46, -- clicar numa coisa do fundo até essa distância
	DRAIN_REWARD = { seconds = 40, min = 60 },
	Worlds = {
		{ size = { 36, 22 }, top = -0.8, shallow = -2.4, deep = -9, strips = 6, volume = 700, lootPerStrip = 2,
			water = rgb(80, 200, 255), floor = rgb(150, 225, 250) },
		{ size = { 56, 30 }, top = -0.8, shallow = -2.6, deep = -12, strips = 7, volume = 9000, lootPerStrip = 2,
			water = rgb(40, 160, 240), floor = rgb(130, 205, 245) },
		{ size = { 74, 40 }, top = -0.8, shallow = -2.4, deep = -14, strips = 8, volume = 50000, lootPerStrip = 3, midChest = true,
			water = rgb(60, 210, 230), floor = rgb(255, 220, 150) },
		{ size = { 96, 60 }, top = -1, shallow = -2.6, deep = -18, strips = 9, volume = 800000, lootPerStrip = 3, midChest = true,
			water = rgb(70, 150, 120), floor = rgb(150, 130, 95) },
		{ size = { 150, 100 }, top = -1, shallow = -3, deep = -26, strips = 10, volume = 6.0e7, lootPerStrip = 4, midChest = true,
			water = rgb(30, 110, 200), floor = rgb(235, 215, 165) },
	},
	-- o que aparece em cada faixa de fundura (do raso pro fundo)
	LootByDepth = {
		{ "Seashell", "Seashell", "Starfish" },
		{ "Starfish", "BottomFish", "Seashell" },
		{ "Conch", "BottomFish", "Starfish" },
		{ "Conch", "PearlClam", "BottomFish" },
		{ "PearlClam", "Conch" },
	},
	-- prêmio: segundos do ritmo de ganho (mínimo do mundo garantido); pet = chance de um pet do ovo do mundo
	Loot = {
		Seashell = { seconds = 3, name = "Seashell", icon = "🐚" },
		Starfish = { seconds = 5, name = "Starfish", icon = "⭐" },
		BottomFish = { seconds = 6, name = "Lost Fish", icon = "🐟" },
		Conch = { seconds = 8, name = "Conch", icon = "🐚" },
		PearlClam = { seconds = 14, name = "Pearl", icon = "🦪" },
		Chest = { seconds = 30, name = "Treasure Chest", icon = "🧰", pet = 0.2 },
	},
}

-- modelos do kit (ReplicatedStorage.Assets.aspire-o-oceano) por nível de melhoria
Config.Gear = {
	-- índice do nível do bico -> modelo
	Tools = {
		"Tool_Straw",
		"Tool_Straw",
		"Tool_HandVac",
		"Tool_HandVac",
		"Tool_HandVac",
		"Tool_PoolVac",
		"Tool_PoolVac",
		"Tool_PoolVac",
		"Tool_VacBlaster",
		"Tool_VacBlaster",
		"Tool_VacBlaster",
		"Tool_TwinTurbo",
		"Tool_TwinTurbo",
		"Tool_TwinTurbo",
		"Tool_Industrial",
		"Tool_Industrial",
		"Tool_Industrial",
		"Tool_Industrial",
	},
	Tanks = { 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3 }, -- 1 Small, 2 Medium, 3 Large
}

Config.Rarities = {
	{ id = "Common", name = "Common", color = rgb(210, 214, 220) },
	{ id = "Uncommon", name = "Uncommon", color = rgb(90, 220, 110) },
	{ id = "Rare", name = "Rare", color = rgb(70, 160, 255) },
	{ id = "Epic", name = "Epic", color = rgb(185, 95, 255) },
	{ id = "Legendary", name = "Legendary", color = rgb(255, 196, 40) },
	{ id = "Mythic", name = "Mythic", color = rgb(255, 80, 120) },
	{ id = "Secret", name = "Secret", color = rgb(40, 40, 50) },
}

-- pets aquáticos inventados; bonus = +% de litros (soma entre os equipados)
Config.Pets = {
	{ id = "CoolFish", name = "Cool Fish", rarity = "Common", bonus = 0.05, color = rgb(255, 145, 45), accent = rgb(25, 25, 38) },
	{ id = "DuckFloat", name = "Duck Float", rarity = "Uncommon", bonus = 0.1, color = rgb(255, 214, 50), accent = rgb(255, 80, 80) },
	{ id = "SnorkelCrab", name = "Snorkel Crab", rarity = "Rare", bonus = 0.2, color = rgb(245, 80, 60), accent = rgb(40, 200, 190) },
	{ id = "GrumpyPuffer", name = "Grumpy Puffer", rarity = "Rare", bonus = 0.35, color = rgb(255, 205, 70), accent = rgb(255, 150, 50) },
	{ id = "JellyBow", name = "Jelly Bow", rarity = "Epic", bonus = 0.6, color = rgb(255, 150, 210), accent = rgb(255, 215, 60) },
	{ id = "CapShark", name = "Cap Shark", rarity = "Epic", bonus = 1, color = rgb(110, 160, 215), accent = rgb(235, 60, 60) },
	{ id = "SurfTurtle", name = "Surf Turtle", rarity = "Legendary", bonus = 1.6, color = rgb(70, 175, 90), accent = rgb(250, 250, 245) },
	{ id = "DJOctopus", name = "DJ Octopus", rarity = "Mythic", bonus = 2.5, color = rgb(170, 110, 245), accent = rgb(60, 255, 220) },
	-- só no pedestal do Natal (limitado)
	{ id = "XmasNarwhal", name = "Snowy Narwhal", rarity = "Legendary", bonus = 1.2, color = rgb(150, 195, 240), accent = rgb(225, 40, 55) },
}
Config.PetRules = { target = "resource" }

-- ovos: só moeda ganha jogando; as chances aparecem na tela
Config.Eggs = {
	{
		id = "PoolEgg",
		name = "Pool Egg",
		world = 1,
		price = 250,
		color = rgb(120, 215, 255),
		model = "Egg_Pool",
		pets = {
			{ pet = "CoolFish", weight = 72 },
			{ pet = "DuckFloat", weight = 25 },
			{ pet = "SnorkelCrab", weight = 3 },
		},
	},
	{
		id = "ClubEgg",
		name = "Club Egg",
		world = 2,
		price = 12000,
		color = rgb(255, 240, 200),
		model = "Egg_Club",
		pets = {
			{ pet = "DuckFloat", weight = 68 },
			{ pet = "SnorkelCrab", weight = 28 },
			{ pet = "GrumpyPuffer", weight = 4 },
		},
	},
	{
		id = "WaterparkEgg",
		name = "Water Park Egg",
		world = 3,
		price = 450000,
		color = rgb(255, 150, 90),
		model = "Egg_Waterpark",
		pets = {
			{ pet = "SnorkelCrab", weight = 66 },
			{ pet = "GrumpyPuffer", weight = 30 },
			{ pet = "JellyBow", weight = 4 },
		},
	},
	{
		id = "LakeEgg",
		name = "Lake Egg",
		world = 4,
		price = 2.0e7,
		color = rgb(170, 230, 150),
		model = "Egg_Lake",
		pets = {
			{ pet = "GrumpyPuffer", weight = 66 },
			{ pet = "JellyBow", weight = 29 },
			{ pet = "CapShark", weight = 5 },
		},
	},
	{
		id = "OceanEgg",
		name = "Ocean Egg",
		world = 5,
		price = 1.0e9,
		color = rgb(225, 215, 255),
		model = "Egg_Ocean",
		pets = {
			{ pet = "JellyBow", weight = 66 },
			{ pet = "CapShark", weight = 28 },
			{ pet = "SurfTurtle", weight = 5.5 },
			{ pet = "DJOctopus", weight = 0.5 },
		},
	},
}

Config.Rebirth = { baseCost = 1500000, growth = 4, currencyBonus = 0.5, resourceBonus = 0.25 }

-- passes e produtos: nomes e efeitos vêm do GameApi.DEFAULTS; aqui o que muda. id 0 = escondido.
Config.Passes = {
	VIP = { id = 0, desc = "+50% coins forever and a VIP tag" },
	DoubleCurrency = { id = 0 },
	DoubleResource = { id = 0, name = "2x Liters", desc = "Suck double water forever" },
	AutoAction = { id = 0, name = "Auto Vacuum", desc = "Vacuums the water for you" },
	BigBackpack = { id = 0, name = "2x Tank", desc = "Double tank space" },
	ExtraPets = { id = 0 },
	TripleHatch = { id = 0 },
}
Config.Products = {
	Starter = { id = 0 },
	Boost2x = { id = 0 },
	Potion = { id = 0, kind = "boost", boost = "infinite", seconds = 900, icon = "♾️", name = "Infinite Tank 15 min" },
	Liters2x = { id = 0, kind = "boost", boost = "x2Resource", seconds = 900, icon = "💧", name = "2x Liters 15 min" },
	SkipRebirth = { id = 0 },
	MutationReroll = { id = 0 },
}
Config.Boosts = {
	x2Resource = { name = "2x Liters", icon = "💧", resourceMult = 2 },
	infinite = { name = "Infinite Tank", icon = "♾️", infiniteBackpack = true },
}

Config.Quests = {
	Story = {
		{ kind = "action", goal = 20, text = "Suck water {n} times!", reward = { seconds = 15, min = 20 } },
		{ kind = "sell", goal = 1, text = "Sell your water at the pump!", reward = { seconds = 20, min = 30 } },
		{ kind = "upgrade", upgrade = "Nozzle", level = 2, text = "Buy the {name} in the SHOP!", reward = { seconds = 25, min = 40 } },
		{ kind = "loot", goal = 3, text = "Grab {n} things from the bottom!", reward = { seconds = 30, min = 50 } },
		{ kind = "upgrade", upgrade = "Tank", level = 2, text = "Buy the {name}!", reward = { seconds = 30, min = 60 } },
		{ kind = "drain", goal = 1, text = "Drain the whole pool!", reward = { seconds = 45, min = 120 } },
		{ kind = "hatch", goal = 1, text = "Hatch an egg!", reward = { seconds = 45, min = 150 } },
		{ kind = "chest", goal = 1, text = "Open a treasure chest!", reward = { seconds = 60, min = 200 } },
		{ kind = "upgrade", upgrade = "Nozzle", level = 4, text = "Get the {name}!", reward = { seconds = 60, min = 300 } },
		{ kind = "level", goal = 5, text = "Reach level {n}!", reward = { seconds = 60, min = 400 } },
		{ kind = "world", world = 2, text = "Unlock the {name}!", reward = { seconds = 90, min = 800 } },
		{ kind = "drain", goal = 3, text = "Drain {n} pools!", reward = { seconds = 90, min = 1500 } },
		{ kind = "pets", goal = 5, text = "Have {n} pets!", reward = { seconds = 90, min = 2000 } },
		{ kind = "world", world = 3, text = "Unlock the {name}!", reward = { seconds = 120, min = 20000 } },
		{ kind = "rebirthCount", goal = 1, text = "Rebirth for the first time!", reward = { seconds = 150, min = 50000 } },
		{ kind = "world", world = 4, text = "Unlock the {name}!", reward = { seconds = 150, min = 500000 } },
		{ kind = "world", world = 5, text = "Unlock the {name}!", reward = { seconds = 180, min = 5000000 } },
	},
	Repeat = {
		{ kind = "action", text = "Suck water {n} times!", goal = function(t: number)
			return math.min(60 + 20 * (t // 5), 300)
		end },
		{ kind = "loot", text = "Grab {n} things from the bottom!", goal = function(t: number)
			return math.min(5 + (t // 5), 15)
		end },
		{ kind = "sell", text = "Sell {n} times!", goal = function(t: number)
			return math.min(3 + (t // 5), 10)
		end },
		{ kind = "earn", text = "Earn {n} coins!", goal = function(_t: number, info)
			return math.max(200, info.rate * 240)
		end },
		{ kind = "drain", text = "Drain {n} pools!", goal = function(t: number)
			return math.min(1 + (t // 8), 3)
		end },
		{ kind = "hatch", text = "Hatch {n} eggs!", goal = function(t: number)
			return math.min(2 + (t // 10), 6)
		end },
	},
}

Config.Tutorial = {
	steps = {
		{
			title = "SUCK THE WATER!",
			text = "Go to the pool and HOLD the button (or click) to vacuum the water.",
			target = "Water",
			done = { kind = "action", count = 15 },
		},
		{
			title = "TANK FULL? SELL IT!",
			text = "Follow the arrows to the pump and sell your liters.",
			target = "Sell",
			done = { kind = "sell", count = 1 },
		},
		{
			title = "BIGGER NOZZLE!",
			text = "Open the SHOP and buy a better nozzle.",
			ui = "SHOP",
			done = { kind = "buy", count = 1 },
		},
		{
			title = "THE WATER IS GOING DOWN!",
			text = "Keep vacuuming: shells and fish show up at the bottom. Grab one!",
			target = "Water",
			done = { kind = "loot", count = 1 },
		},
		{
			title = "BIGGER TANK!",
			text = "A bigger tank means fewer trips. Buy one in the SHOP.",
			ui = "SHOP",
			done = { kind = "buy", count = 1 },
		},
		{
			title = "GET A PET!",
			text = "Pets multiply the water you suck. Hatch the Pool Egg!",
			target = "Egg",
			done = { kind = "hatch", count = 1 },
		},
		{
			title = "DRAIN THE POOL!",
			text = "Empty the whole pool: the treasure chest is at the deep end!",
			target = "Water",
			done = { kind = "drain", count = 1 },
		},
	},
	reward = {
		{ kind = "currency", seconds = 120, min = 300 },
		{ kind = "boost", boost = "luck", seconds = 600 },
		{ kind = "boost", boost = "x2Resource", seconds = 300 },
	},
	rewardText = "Coins + 10 min of LUCK + 2x Liters!",
	TRAIL_COLOR = rgb(80, 210, 255),
}

Config.Leaderboards = {
	boards = {
		{ key = "total", stat = "TotalResource", title = "💧 MOST WATER", format = "resource" },
		{ key = "earned", stat = "TotalEarned", title = "💰 RICHEST", format = "currency" },
		{ key = "rebirths", stat = "Rebirths", title = "♻️ REBIRTHS" },
		{ key = "time", stat = "PlayTime", title = "⏱️ TIME PLAYED", format = "time" },
	},
}

Config.RecordTower = {
	stat = "TotalResource",
	label = "liters",
	icon = "💧",
	marks = {
		{ value = 1000, icon = "🏊" },
		{ value = 100000, icon = "🏖️" },
		{ value = 1e7, icon = "🎢" },
		{ value = 1e9, icon = "🏞️" },
		{ value = 1e11, icon = "🌊" },
		{ value = 1e13, icon = "👑" },
	},
}

Config.Limited = {
	{ id = "XmasNarwhal", pet = "XmasNarwhal", name = "Snowy Narwhal", stock = 5000, currency = "coins", price = 400000, needRebirths = 1 },
}

Config.Hud = { actionText = "VACUUM", actionIcon = "🌀" }

-- sons (embutidos no Roblox; troque por ids próprios se quiser)
Config.Sounds = {
	suck = "rbxasset://sounds/action_swim.mp3",
	splash = "rbxasset://sounds/impact_water.mp3",
	pick = "rbxasset://sounds/electronicpingshort.wav",
}

Config.Texts = {
	pt = {
		["Vacuum the Ocean"] = "Aspire o Oceano",
		["Liters"] = "Litros",
		["liters"] = "litros",
		["Coins"] = "Moedas",
		["Tank"] = "Tanque",
		["Nozzle"] = "Bico",
		["Flippers"] = "Nadadeiras",
		["More liters per suck"] = "Mais litros por aspirada",
		["Carry more water"] = "Carrega mais água",
		["Walk faster to the pump"] = "Anda mais rápido até a bomba",
		-- bicos
		["Straw"] = "Canudo",
		["Big Straw"] = "Canudão",
		["Hand Vac"] = "Aspirador de Mão",
		["Hand Vac Pro"] = "Aspirador de Mão Pro",
		["Hand Vac Max"] = "Aspirador de Mão Max",
		["Pool Vac"] = "Aspirador de Piscina",
		["Pool Vac Pro"] = "Aspirador de Piscina Pro",
		["Pool Vac Max"] = "Aspirador de Piscina Max",
		["Vac Blaster"] = "Bazuca de Sucção",
		["Vac Blaster Pro"] = "Bazuca de Sucção Pro",
		["Vac Blaster Max"] = "Bazuca de Sucção Max",
		["Twin Turbo"] = "Turbo Duplo",
		["Twin Turbo Pro"] = "Turbo Duplo Pro",
		["Twin Turbo Max"] = "Turbo Duplo Max",
		["Industrial Vac"] = "Aspirador Industrial",
		["Industrial Pro"] = "Industrial Pro Turbinado",
		["Industrial Max"] = "Industrial Máximo",
		["Ocean Eater"] = "Devorador de Oceano",
		-- tanques
		["Bottle Tank"] = "Tanque Garrafa",
		["Jug Tank"] = "Tanque Galão",
		["Bucket Tank"] = "Tanque Balde",
		["Barrel Tank"] = "Tanque Barril",
		["Mini Tank"] = "Tanque Mini",
		["Small Tank"] = "Tanque Pequeno",
		["Steel Tank"] = "Tanque de Aço",
		["Medium Tank"] = "Tanque Médio",
		["Double Tank"] = "Tanque Duplo",
		["Turbo Tank"] = "Tanque Turbo",
		["Big Tank"] = "Tanque Grande",
		["Mega Tank"] = "Mega Tanque",
		["Large Tank"] = "Tanque Enorme",
		["Huge Tank"] = "Tanque Gigante",
		["Giant Tank"] = "Tanque Colossal",
		["Titan Tank"] = "Tanque Titã",
		["Colossal Tank"] = "Tanque Monstro",
		["Ocean Tank"] = "Tanque Oceano",
		-- mundos
		["Backyard Pool"] = "Piscina do Quintal",
		["Swim Club"] = "Clube",
		["Water Park"] = "Parque Aquático",
		["Lake"] = "Lago",
		["Ocean"] = "Oceano",
		-- pets e ovos
		["Cool Fish"] = "Peixe Descolado",
		["Duck Float"] = "Pato-Boia",
		["Snorkel Crab"] = "Caranguejo de Snorkel",
		["Grumpy Puffer"] = "Baiacu Bravo",
		["Jelly Bow"] = "Água-Viva de Laço",
		["Cap Shark"] = "Tubarão de Boné",
		["Surf Turtle"] = "Tartaruga Surfista",
		["DJ Octopus"] = "Polvo DJ",
		["Snowy Narwhal"] = "Narval de Neve",
		["Pool Egg"] = "Ovo da Piscina",
		["Club Egg"] = "Ovo do Clube",
		["Water Park Egg"] = "Ovo do Parque",
		["Lake Egg"] = "Ovo do Lago",
		["Ocean Egg"] = "Ovo do Oceano",
		-- coisas do fundo
		["Seashell"] = "Concha",
		["Starfish"] = "Estrela-do-mar",
		["Lost Fish"] = "Peixe Perdido",
		["Conch"] = "Búzio",
		["Pearl"] = "Pérola",
		["Treasure Chest"] = "Baú do Tesouro",
		-- passes e produtos
		["2x Liters"] = "2x Litros",
		["Suck double water forever"] = "Aspira o dobro de água pra sempre",
		["Auto Vacuum"] = "Aspirar Auto",
		["Vacuums the water for you"] = "Aspira a água pra você",
		["2x Tank"] = "2x Tanque",
		["Double tank space"] = "Tanque com o dobro de espaço",
		["Infinite Tank"] = "Tanque Infinito",
		["Infinite Tank 15 min"] = "Tanque Infinito 15 min",
		["2x Liters 15 min"] = "2x Litros 15 min",
		["+50% coins forever and a VIP tag"] = "+50% de moedas pra sempre e selo VIP",
		-- interface da mecânica
		["VACUUM"] = "ASPIRAR",
		["Pump"] = "Bomba",
		["SELL WATER"] = "VENDER ÁGUA",
		["Get closer to the water!"] = "Chegue mais perto da água!",
		["DRAINED!"] = "ESVAZIOU!",
		["Grab the treasure before it refills!"] = "Pegue o tesouro antes de encher de novo!",
		["It's filling up again!"] = "Está enchendo de novo!",
		["Refilling..."] = "Enchendo...",
		["FULL"] = "CHEIA",
		["EMPTY!"] = "VAZIA!",
		["Pets"] = "Pets",
		["Shop"] = "Loja",
		["Nozzles & Tanks"] = "Bicos e Tanques",
		["NEW PET FROM THE CHEST!"] = "PET NOVO NO BAÚ!",
		["Bonus pet from the chest!"] = "Pet bônus do baú!",
		-- missões e tutorial
		["Sell your water at the pump!"] = "Venda sua água na bomba!",
		["Drain the whole pool!"] = "Esvazie a piscina inteira!",
		["Hatch an egg!"] = "Choque um ovo!",
		["Open a treasure chest!"] = "Abra um baú do tesouro!",
		["Rebirth for the first time!"] = "Renasça pela primeira vez!",
		["SUCK THE WATER!"] = "ASPIRE A ÁGUA!",
		["Go to the pool and HOLD the button (or click) to vacuum the water."] = "Vá até a piscina e SEGURE o botão (ou clique) pra aspirar a água.",
		["TANK FULL? SELL IT!"] = "TANQUE CHEIO? VENDA!",
		["Follow the arrows to the pump and sell your liters."] = "Siga as setas até a bomba e venda seus litros.",
		["BIGGER NOZZLE!"] = "BICO MAIOR!",
		["Open the SHOP and buy a better nozzle."] = "Abra a LOJA e compre um bico melhor.",
		["THE WATER IS GOING DOWN!"] = "A ÁGUA ESTÁ BAIXANDO!",
		["Keep vacuuming: shells and fish show up at the bottom. Grab one!"] = "Continue aspirando: conchas e peixes aparecem no fundo. Pegue um!",
		["BIGGER TANK!"] = "TANQUE MAIOR!",
		["A bigger tank means fewer trips. Buy one in the SHOP."] = "Tanque maior é menos viagem. Compre um na LOJA.",
		["GET A PET!"] = "PEGUE UM PET!",
		["Pets multiply the water you suck. Hatch the Pool Egg!"] = "Pets multiplicam a água que você aspira. Choque o Ovo da Piscina!",
		["DRAIN THE POOL!"] = "ESVAZIE A PISCINA!",
		["Empty the whole pool: the treasure chest is at the deep end!"] = "Esvazie a piscina toda: o baú do tesouro está no fundo!",
		["Coins + 10 min of LUCK + 2x Liters!"] = "Moedas + 10 min de SORTE + 2x Litros!",
		-- placares
		["💧 MOST WATER"] = "💧 MAIS ÁGUA",
	},
	patterns = {
		{ "^Suck water (.+) times!$", "Aspire água {1} vezes!" },
		{ "^Grab (.+) things from the bottom!$", "Pegue {1} coisas do fundo!" },
		{ "^Drain (.+) pools!$", "Esvazie {1} piscinas!" },
		{ "^Buy the (.+) in the SHOP!$", "Compre o {t1} na LOJA!" },
		{ "^Buy the (.+)!$", "Compre o {t1}!" },
		{ "^Get the (.+)!$", "Pegue o {t1}!" },
		{ "^Unlock the (.+)!$", "Libere o {t1}!" },
		{ "^Have (.+) pets!$", "Tenha {1} pets!" },
		{ "^(.+) DRAINED!$", "{t1} VAZIA!" },
		{ "^Refilling in (%d+)s$", "Enche em {1}s" },
		{ "^(%d+)%% DRAINED$", "{1}% VAZIA" },
		{ "^Next: (.+) at (%d+)%%$", "Próximo: {t1} em {2}%" },
		{ "^Bonus pet: (.+)!$", "Pet bônus: {t1}!" },
		{ "^Refill #(%d+)$", "Enchida {1}" },
	},
}

return Config
