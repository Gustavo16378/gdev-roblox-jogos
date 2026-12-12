--[[
	Config do "Dig the Beach" / "Cave a Praia".
	Tudo que é do jogo fica aqui (números, nomes, textos); o resto vem da base
	(base/shared/GameApi.luau, GameApi.DEFAULTS).

	Loop: cava os blocos do SEU buraco (grade de blocos por jogador) -> areia no balde ->
	vende no quiosque -> compra ferramenta (mão -> pazinha -> pá -> picareta -> britadeira ->
	furadeira -> escavadeira), balde, chinelo e detector de metal -> tesouros enterrados
	(conchas, fósseis, baús, joias; mais fundo = mais valioso) -> mundos novos no portal ->
	renasce pra ganhar multiplicador. Camadas mudam de cor, dureza e valor a cada 8 metros.
]]

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Config = {}

Config.Slug = "cave-a-praia"
Config.Name = { en = "Dig the Beach", pt = "Cave a Praia" }
-- nome do DataStore: único por jogo, nunca trocar depois de publicar (zera o progresso de todos)
Config.SAVE_KEY = "cave-a-praia_v1"
-- o ritmo de cada golpe é da ferramenta (DigRules.interval); o servidor confere no canAct
Config.ACTION_COOLDOWN = 0.1
Config.AUTO_SECONDS = 0.4

Config.Currency = { id = "Coins", name = "Coins", icon = "🪙", color = rgb(255, 205, 60) }
Config.Resource = { id = "Sand", name = "Sand", icon = "🏖️", color = rgb(246, 214, 140), value = 1 }
Config.Backpack = { name = "Bucket", icon = "🪣", baseCapacity = 20 }

---------------------------------------------------------------------------
-- melhorias
---------------------------------------------------------------------------

-- ferramentas: value = força por golpe, rate = golpes por segundo, area 3 = escava 3x3.
-- model = modelo do kit (assets: Tool_* / Vehicle_Excavator), tint = troca de cor por papel.
local GOLD = rgb(255, 200, 50)
local function excavator(price: number, power: number, rate: number, name: string, tint: any)
	return { price = price, value = power, rate = rate, area = 3, name = name, model = "Vehicle_Excavator", tint = tint }
end
Config.Upgrades = {
	{
		id = "Tool",
		name = "Tool",
		icon = "⛏️",
		kind = "gain",
		desc = "Dig power",
		levels = {
			{ price = 0, value = 1, rate = 3, name = "Bare Hands", model = "Tool_Glove" },
			{ price = 40, value = 2, rate = 3.5, name = "Beach Shovel", model = "Tool_BeachShovel" },
			{ price = 220, value = 4, rate = 4, name = "Shovel", model = "Tool_Shovel" },
			{ price = 900, value = 7, rate = 4.5, name = "Pickaxe", model = "Tool_Pickaxe" },
			{
				price = 3500,
				value = 12,
				rate = 4.5,
				name = "Diamond Pickaxe",
				model = "Tool_Pickaxe",
				tint = { Metal = { color = rgb(120, 230, 255), material = "Glass" }, Band = { color = rgb(255, 255, 255) } },
			},
			{ price = 12000, value = 20, rate = 5.5, name = "Jackhammer", model = "Tool_Jackhammer" },
			{ price = 40000, value = 32, rate = 6, name = "Drill", model = "Tool_Drill" },
			{
				price = 130000,
				value = 50,
				rate = 6.5,
				name = "Turbo Drill",
				model = "Tool_Drill",
				tint = { Body = { color = rgb(60, 130, 255) }, Glow = { color = rgb(255, 240, 120), material = "Neon" } },
			},
			{ price = 450000, value = 80, rate = 4, area = 3, name = "Excavator", model = "Vehicle_Excavator" },
			excavator(1500000, 130, 4.5, "Golden Excavator", { Body = { color = GOLD, material = "Foil" } }),
			excavator(5000000, 210, 4.5, "Crystal Excavator", {
				Body = { color = rgb(120, 220, 255), material = "Glass" },
				Accent = { color = rgb(60, 120, 220) },
			}),
			excavator(18000000, 340, 5, "Ruby Excavator", { Body = { color = rgb(230, 40, 70) }, Light = { color = rgb(255, 160, 180), material = "Neon" } }),
			excavator(65000000, 550, 5, "Magma Excavator", {
				Body = { color = rgb(60, 45, 55) },
				Accent = { color = rgb(255, 120, 30), material = "Neon" },
			}),
			excavator(240000000, 900, 5.5, "Cosmic Excavator", {
				Body = { color = rgb(110, 70, 220) },
				Accent = { color = rgb(120, 240, 255), material = "Neon" },
			}),
			excavator(900000000, 1500, 6, "Galaxy Excavator", {
				Body = { color = rgb(30, 20, 60) },
				Accent = { color = rgb(255, 120, 220), material = "Neon" },
				Light = { color = rgb(120, 240, 255), material = "Neon" },
			}),
		},
	},
	{
		id = "Bucket",
		name = "Bucket",
		icon = "🪣",
		kind = "capacity",
		desc = "Carry more sand",
		levels = {
			{ price = 0, value = 20, name = "Small Pail", model = "Bag_Pail" },
			{ price = 60, value = 50, name = "Pail", model = "Bag_Pail" },
			{ price = 350, value = 110, name = "Bucket", model = "Bag_Bucket" },
			{ price = 1500, value = 250, name = "Big Bucket", model = "Bag_Bucket" },
			{ price = 6000, value = 550, name = "Sand Backpack", model = "Bag_Backpack" },
			{ price = 25000, value = 1200, name = "Big Backpack", model = "Bag_Backpack" },
			{ price = 100000, value = 2600, name = "Explorer Pack", model = "Bag_Backpack", tint = { Bag = { color = rgb(60, 170, 110) } } },
			{ price = 400000, value = 6000, name = "Mega Tank", model = "Bag_MegaTank" },
			{ price = 1600000, value = 14000, name = "Giga Tank", model = "Bag_MegaTank" },
			{ price = 7000000, value = 32000, name = "Ultra Tank", model = "Bag_MegaTank" },
			{ price = 30000000, value = 75000, name = "Titan Tank", model = "Bag_MegaTank" },
			{ price = 130000000, value = 170000, name = "Cosmic Tank", model = "Bag_MegaTank" },
		},
	},
	{
		id = "Sandals",
		name = "Flip-Flops",
		icon = "🩴",
		kind = "speed",
		desc = "Walk faster",
		levels = {
			{ price = 0, value = 16 },
			{ price = 150, value = 18 },
			{ price = 1200, value = 20 },
			{ price = 8000, value = 22 },
			{ price = 50000, value = 24 },
			{ price = 300000, value = 27 },
			{ price = 2000000, value = 30 },
		},
	},
	{
		id = "Detector",
		name = "Metal Detector",
		icon = "📡",
		kind = "custom",
		desc = "More buried treasure",
		levels = {
			{ price = 0, value = 1 },
			{ price = 200, value = 1.2 },
			{ price = 1500, value = 1.4 },
			{ price = 8000, value = 1.65 },
			{ price = 40000, value = 1.9 },
			{ price = 200000, value = 2.2 },
			{ price = 1000000, value = 2.6 },
			{ price = 5000000, value = 3 },
			{ price = 25000000, value = 3.5 },
		},
	},
}

---------------------------------------------------------------------------
-- mundos e o buraco de cada um
---------------------------------------------------------------------------

Config.Worlds = {
	{ id = "Beach", name = "Tropical Beach", icon = "🏖️", color = rgb(255, 214, 120), price = 0, rebirths = 0, valueMult = 1 },
	{ id = "Desert", name = "Desert", icon = "🏜️", color = rgb(240, 170, 90), price = 3500, rebirths = 0, valueMult = 5 },
	{ id = "Ice", name = "Ice Land", icon = "🧊", color = rgb(150, 215, 255), price = 250000, rebirths = 1, valueMult = 18 },
	{ id = "Volcano", name = "Volcano", icon = "🌋", color = rgb(255, 110, 50), price = 40000000, rebirths = 3, valueMult = 80 },
	{ id = "Moon", name = "The Moon", icon = "🌙", color = rgb(190, 190, 230), price = 1500000000, rebirths = 6, valueMult = 400 },
}

-- texture = nome da MaterialVariant (assets/out/textures, subida no Studio); sem ela fica o material
local function layer(name: string, color: Color3, material: string, texture: string?, glow: boolean?)
	return { name = name, color = color, material = material, texture = texture, glow = glow }
end

Config.Dig = {
	BLOCK = 4, -- studs por bloco (1 bloco = 1 metro)
	WIDTH = 6, -- colunas do terreno de cada jogador (6 x 6)
	LAYER_DEPTH = 8, -- metros de cada camada
	REACH = 18, -- studs: até onde a ferramenta alcança (do centro do jogador ao centro do bloco)
	REACH_AREA = 22, -- escavadeira
	SLOTS = 8, -- terrenos por mundo (jogadores por servidor: 8)
	LEGENDARY_POWER = 1.5, -- passe da ferramenta lendária
	TELEPORT_COOLDOWN = 2,
	REFILL_COOLDOWN = 5,
	-- comum a todos os mundos: areia por bloco e dureza (golpes de força 1) de cada camada
	Layers = {
		{ sand = 1, hp = 1 },
		{ sand = 3, hp = 3 },
		{ sand = 8, hp = 10 },
		{ sand = 20, hp = 35 },
		{ sand = 50, hp = 120 },
	},
	-- chance de tesouro por bloco em cada camada (x detector)
	TreasureChance = { 0.02, 0.025, 0.03, 0.035, 0.04 },
	-- cada mundo: dureza x hpMult, chão e as 5 camadas (nome, cor, material, textura)
	Worlds = {
		{
			hpMult = 1,
			ground = "Sand",
			groundColor = rgb(246, 222, 160),
			path = "Boardwalk",
			layers = {
				layer("Dry Sand", rgb(246, 222, 160), "Sand", "sand_light"),
				layer("Wet Sand", rgb(206, 172, 112), "Sand", "sand_wet"),
				layer("Clay", rgb(222, 128, 74), "Sand", "clay"),
				layer("Stone", rgb(140, 148, 170), "Slate", "stone"),
				layer("Coral Rock", rgb(255, 130, 150), "Rock", "stone"),
			},
		},
		{
			hpMult = 2,
			ground = "Sandstone",
			groundColor = rgb(236, 186, 110),
			path = rgb(200, 150, 100),
			layers = {
				layer("Dune Sand", rgb(244, 200, 120), "Sand", "sand_light"),
				layer("Red Sand", rgb(226, 140, 80), "Sand", "clay"),
				layer("Sandstone", rgb(196, 150, 100), "Sandstone", "sand_wet"),
				layer("Ruin Stone", rgb(170, 150, 130), "Limestone", "stone"),
				layer("Gold Vein", rgb(255, 200, 70), "Foil", nil),
			},
		},
		{
			hpMult = 5,
			ground = "Snow",
			groundColor = rgb(240, 248, 255),
			path = rgb(160, 200, 235),
			layers = {
				layer("Snow", rgb(245, 250, 255), "Snow", nil),
				layer("Packed Snow", rgb(214, 232, 250), "Snow", "ice"),
				layer("Blue Ice", rgb(150, 210, 255), "Ice", "ice"),
				layer("Frozen Rock", rgb(110, 130, 160), "Slate", "stone"),
				layer("Deep Ice", rgb(70, 120, 220), "Glacier", "ice"),
			},
		},
		{
			hpMult = 12,
			ground = "Basalt",
			groundColor = rgb(70, 62, 66),
			path = rgb(50, 44, 50),
			layers = {
				layer("Ash", rgb(130, 120, 120), "Slate", "volcanic"),
				layer("Basalt", rgb(78, 68, 72), "Basalt", "volcanic"),
				layer("Magma Rock", rgb(140, 60, 44), "CrackedLava", "volcanic"),
				layer("Obsidian", rgb(44, 32, 56), "Glass", nil),
				layer("Lava Core", rgb(255, 120, 30), "Neon", nil, true),
			},
		},
		{
			hpMult = 30,
			ground = "Rock",
			groundColor = rgb(176, 176, 190),
			path = rgb(120, 124, 140),
			layers = {
				layer("Moon Dust", rgb(205, 205, 215), "Sand", "regolith"),
				layer("Regolith", rgb(160, 160, 176), "Slate", "regolith"),
				layer("Crater Rock", rgb(118, 118, 140), "Rock", "stone"),
				layer("Moon Crystal", rgb(170, 120, 255), "Glass", nil),
				layer("Star Core", rgb(255, 230, 120), "Neon", nil, true),
			},
		},
	},
	-- tesouros: mult = vale quantos blocos da camada (em areia, pago direto em moeda).
	-- minLayer/maxLayer = em que camadas aparece. model = modelo do kit.
	Treasures = {
		{ id = "Scallop", name = "Scallop Shell", icon = "🐚", model = "Shell_Scallop", mult = 8, minLayer = 1, maxLayer = 3, weight = 40 },
		{ id = "Conch", name = "Conch Shell", icon = "🐚", model = "Shell_Conch", mult = 14, minLayer = 1, maxLayer = 4, weight = 25 },
		{ id = "WoodChest", name = "Wooden Chest", icon = "📦", model = "Chest_Wood", mult = 25, minLayer = 1, weight = 20 },
		{ id = "Bone", name = "Dino Bone", icon = "🦴", model = "Fossil_Bone", mult = 30, minLayer = 2, weight = 18 },
		{ id = "Ammonite", name = "Ammonite", icon = "🐌", model = "Fossil_Ammonite", mult = 40, minLayer = 2, weight = 15 },
		{ id = "Trilobite", name = "Trilobite", icon = "🪲", model = "Fossil_Trilobite", mult = 50, minLayer = 3, weight = 12 },
		{ id = "Pearl", name = "Giant Pearl", icon = "🫧", model = "Gem_Pearl", mult = 60, minLayer = 3, weight = 10 },
		{ id = "SilverChest", name = "Silver Chest", icon = "🧰", model = "Chest_Silver", mult = 80, minLayer = 3, weight = 8 },
		{ id = "Skull", name = "Dino Skull", icon = "💀", model = "Fossil_Skull", mult = 120, minLayer = 4, weight = 6 },
		{
			id = "GoldChest",
			name = "Golden Chest",
			icon = "👑",
			model = "Chest_Gold",
			mult = 200,
			minLayer = 4,
			weight = 4,
			boost = { boost = "luck", seconds = 120 },
		},
		{ id = "Diamond", name = "Diamond", icon = "💎", model = "Gem_Diamond", mult = 350, minLayer = 5, weight = 2 },
	},
}

-- sons (rbxasset:// vêm com o Roblox; vazio = sem som)
Config.Sounds = {
	hit = "rbxasset://sounds/action_footsteps_plastic.mp3",
	dig = "rbxasset://sounds/action_jump_land.mp3",
	treasure = "rbxasset://sounds/electronicpingshort.wav",
}

---------------------------------------------------------------------------
-- pets (multiplicam a areia por bloco). model = modelo do kit, paint = troca de cor por papel
---------------------------------------------------------------------------

local function pet(id: string, name: string, rarity: string, bonus: number, icon: string, model: string, color: Color3, accent: Color3, paint: any?)
	return { id = id, name = name, rarity = rarity, bonus = bonus, icon = icon, model = model, color = color, accent = accent, paint = paint }
end
local function p(r: number, g: number, b: number, material: string?)
	return { color = rgb(r, g, b), material = material }
end

Config.Pets = {
	-- Praia
	pet("Crab", "Beach Crab", "Common", 0.05, "🦀", "Pet_Crab", rgb(255, 96, 70), rgb(255, 196, 160)),
	pet("Hermit", "Hermit Crab", "Uncommon", 0.1, "🐚", "Pet_Crab", rgb(170, 110, 230), rgb(255, 220, 240), {
		Body = p(170, 110, 230),
		Hat = p(255, 236, 200),
		Accent = p(255, 120, 170),
	}),
	pet("Pillbug", "Pill Bug", "Rare", 0.2, "🐛", "Pet_Pillbug", rgb(110, 124, 160), rgb(255, 200, 90)),
	pet("Turtle", "Snorkel Turtle", "Epic", 0.4, "🐢", "Pet_Turtle", rgb(70, 180, 100), rgb(240, 220, 150)),
	-- Deserto
	pet("Cactus", "Cactus Buddy", "Common", 0.1, "🌵", "Pet_Cactus", rgb(90, 190, 100), rgb(226, 120, 80)),
	pet("SandBug", "Sand Bug", "Uncommon", 0.2, "🐞", "Pet_Pillbug", rgb(226, 180, 110), rgb(160, 110, 60), {
		Body = p(226, 180, 110),
		Belly = p(244, 214, 160),
		Head = p(180, 130, 80),
	}),
	pet("Mole", "Miner Mole", "Rare", 0.45, "⛑️", "Pet_Mole", rgb(126, 98, 86), rgb(255, 210, 60)),
	pet("Scarab", "Golden Scarab", "Legendary", 1, "🪲", "Pet_Pillbug", rgb(255, 200, 50), rgb(60, 170, 170), {
		Body = p(255, 200, 50, "Foil"),
		Belly = p(255, 230, 140),
		Head = p(60, 170, 170),
	}),
	-- Gelo
	pet("Seal", "Beanie Seal", "Common", 0.2, "🦭", "Pet_Seal", rgb(232, 238, 248), rgb(230, 60, 70)),
	pet("FrostCrab", "Frost Crab", "Uncommon", 0.35, "❄️", "Pet_Crab", rgb(120, 190, 255), rgb(230, 245, 255), {
		Body = p(120, 190, 255),
		Belly = p(230, 245, 255),
		Hat = p(255, 255, 255, "Snow"),
		Accent = p(60, 110, 220),
	}),
	pet("SnowMole", "Snow Mole", "Rare", 0.7, "⛄", "Pet_Mole", rgb(235, 240, 250), rgb(90, 150, 230), {
		Body = p(235, 240, 250),
		Belly = p(200, 220, 245),
		Hat = p(90, 150, 230),
	}),
	pet("PolarTurtle", "Polar Turtle", "Epic", 1.3, "🧊", "Pet_Turtle", rgb(150, 210, 255), rgb(240, 250, 255), {
		Shell = p(150, 210, 255, "Glass"),
		Accent = p(90, 150, 230),
		Body = p(220, 240, 255),
	}),
	-- Vulcão
	pet("Magma", "Magma Blob", "Common", 0.45, "🌋", "Pet_Magma", rgb(72, 60, 70), rgb(255, 140, 30)),
	pet("LavaCrab", "Lava Crab", "Uncommon", 0.8, "🔥", "Pet_Crab", rgb(60, 45, 55), rgb(255, 130, 30), {
		Body = p(60, 45, 55),
		Belly = p(255, 130, 30, "Neon"),
		Hat = p(40, 34, 42),
		Accent = p(255, 180, 60),
	}),
	pet("LavaMole", "Lava Mole", "Rare", 1.4, "🌶️", "Pet_Mole", rgb(170, 60, 40), rgb(255, 180, 60), {
		Body = p(170, 60, 40),
		Belly = p(255, 180, 120),
		Hat = p(50, 44, 50),
		Glow = p(255, 140, 30, "Neon"),
	}),
	pet("FireCactus", "Fire Cactus", "Legendary", 2.8, "🌶️", "Pet_Cactus", rgb(255, 90, 40), rgb(255, 230, 90), {
		Body = p(255, 90, 40),
		Pot = p(50, 44, 50),
		Flower = p(255, 230, 90, "Neon"),
	}),
	-- Lua
	pet("MoonBunny", "Moon Bunny", "Common", 1, "🐰", "Pet_MoonBunny", rgb(226, 214, 255), rgb(110, 255, 210)),
	pet("AstroMole", "Astro Mole", "Uncommon", 1.7, "🚀", "Pet_Mole", rgb(150, 120, 230), rgb(220, 220, 240), {
		Body = p(150, 120, 230),
		Belly = p(220, 210, 255),
		Hat = p(230, 235, 245),
		Glow = p(110, 255, 210, "Neon"),
	}),
	pet("StarSeal", "Star Seal", "Rare", 2.8, "⭐", "Pet_Seal", rgb(200, 180, 255), rgb(255, 230, 120), {
		Body = p(200, 180, 255),
		Belly = p(230, 220, 255),
		Hat = p(255, 220, 90, "Neon"),
	}),
	pet("CosmicTurtle", "Cosmic Turtle", "Epic", 4.5, "🌌", "Pet_Turtle", rgb(70, 50, 150), rgb(120, 240, 255), {
		Shell = p(70, 50, 150),
		Accent = p(120, 240, 255, "Neon"),
		Body = p(170, 150, 255),
	}),
	pet("GalaxyBlob", "Galaxy Blob", "Mythic", 8, "🪐", "Pet_Magma", rgb(60, 40, 120), rgb(255, 120, 220), {
		Body = p(60, 40, 120),
		Glow = p(255, 120, 220, "Neon"),
		Flame = p(120, 240, 255, "Neon"),
		Horn = p(30, 20, 60),
	}),
	-- limitado (estoque global) e o de preço fixo (Robux, resultado certo)
	pet("SandDragon", "Sand Dragon", "Legendary", 1.5, "🐉", "Pet_SandDragon_Limited", rgb(255, 200, 60), rgb(120, 230, 255)),
	pet("KingCrab", "King Crab", "Legendary", 0.6, "👑", "Pet_Crab", rgb(255, 200, 50), rgb(255, 240, 190), {
		Body = p(255, 200, 50, "Foil"),
		Belly = p(255, 240, 190),
		Hat = p(230, 50, 70),
		Accent = p(255, 255, 255),
	}),
}

Config.PetRules = { target = "resource" }

Config.Eggs = {
	{
		id = "BeachEgg",
		name = "Beach Egg",
		world = 1,
		price = 150,
		icon = "🥚",
		model = "Egg_Beach",
		color = rgb(255, 246, 222),
		pets = {
			{ pet = "Crab", weight = 60 },
			{ pet = "Hermit", weight = 28 },
			{ pet = "Pillbug", weight = 10 },
			{ pet = "Turtle", weight = 2 },
		},
	},
	{
		id = "DesertEgg",
		name = "Desert Egg",
		world = 2,
		price = 4000,
		icon = "🥚",
		model = "Egg_Desert",
		color = rgb(244, 206, 140),
		pets = {
			{ pet = "Cactus", weight = 60 },
			{ pet = "SandBug", weight = 28 },
			{ pet = "Mole", weight = 11 },
			{ pet = "Scarab", weight = 1 },
		},
	},
	{
		id = "IceEgg",
		name = "Ice Egg",
		world = 3,
		price = 80000,
		icon = "🥚",
		model = "Egg_Ice",
		color = rgb(186, 230, 255),
		pets = {
			{ pet = "Seal", weight = 60 },
			{ pet = "FrostCrab", weight = 28 },
			{ pet = "SnowMole", weight = 10 },
			{ pet = "PolarTurtle", weight = 2 },
		},
	},
	{
		id = "VolcanoEgg",
		name = "Volcano Egg",
		world = 4,
		price = 2500000,
		icon = "🥚",
		model = "Egg_Volcano",
		color = rgb(70, 58, 66),
		pets = {
			{ pet = "Magma", weight = 60 },
			{ pet = "LavaCrab", weight = 28 },
			{ pet = "LavaMole", weight = 11 },
			{ pet = "FireCactus", weight = 1 },
		},
	},
	{
		id = "MoonEgg",
		name = "Moon Egg",
		world = 5,
		price = 100000000,
		icon = "🥚",
		model = "Egg_Moon",
		color = rgb(196, 190, 220),
		pets = {
			{ pet = "MoonBunny", weight = 55 },
			{ pet = "AstroMole", weight = 28 },
			{ pet = "StarSeal", weight = 12 },
			{ pet = "CosmicTurtle", weight = 4.5 },
			{ pet = "GalaxyBlob", weight = 0.5 },
		},
	},
}

Config.Rebirth = { baseCost = 150000, growth = 4, currencyBonus = 0.5, resourceBonus = 0.25, keepUpgrades = { "Sandals" } }

---------------------------------------------------------------------------
-- passes e produtos (id 0 = escondido até criar no Creator Hub; nunca inventar id)
---------------------------------------------------------------------------

Config.Passes = {
	VIP = { id = 0 },
	DoubleCurrency = { id = 0 },
	DoubleResource = { id = 0, name = "2x Sand", desc = "Dig double sand forever" },
	AutoAction = { id = 0, name = "Auto Dig", desc = "Digs your hole for you" },
	BigBackpack = { id = 0, name = "2x Bucket", desc = "Double bucket space" },
	ExtraPets = { id = 0 },
	TripleHatch = { id = 0 },
	-- ferramenta lendária: preço fixo, resultado certo (+50% de força e brilho dourado)
	LegendaryTool = {
		id = 0,
		order = 8,
		icon = "✨",
		name = "Legendary Tool",
		desc = "+50% dig power forever and a golden glow",
		effects = {},
	},
}
Config.Products = {
	Starter = {
		id = 0,
		rewards = {
			{ kind = "boost", boost = "x2Currency", seconds = 1800 },
			{ kind = "boost", boost = "x2Resource", seconds = 1800 },
			{ kind = "boost", boost = "infinite", seconds = 600 },
		},
	},
	Boost2x = { id = 0 },
	Potion = { id = 0, name = "2x Sand 15 min" },
	InfiniteBucket = { id = 0, kind = "boost", boost = "infinite", seconds = 900, icon = "♾️", name = "Infinite Bucket 15 min", order = 3 },
	AutoDig15 = { id = 0, kind = "boost", boost = "auto", seconds = 900, icon = "🤖", name = "Auto Dig 15 min", order = 4 },
	KingCrab = { id = 0, kind = "pet", pet = "KingCrab", icon = "👑", name = "King Crab", order = 5 },
	SkipRebirth = { id = 0 },
	MutationReroll = { id = 0 },
}

Config.Boosts = {
	x2Resource = { name = "2x Sand", icon = "🧪", resourceMult = 2 },
	infinite = { name = "Infinite Bucket", icon = "♾️", infiniteBackpack = true },
	auto = { name = "Auto Dig", icon = "🤖", auto = true },
}

---------------------------------------------------------------------------
-- missões e tutorial (kinds do jogo: "dig" bloco quebrado, "depth" metro novo,
-- "treasure" tesouro achado, "hole" voltou pro buraco, "refill" areia nova)
---------------------------------------------------------------------------

Config.Quests = {
	Story = {
		{ kind = "dig", goal = 10, text = "Dig {n} blocks!", reward = { seconds = 20, min = 20 } },
		{ kind = "sell", goal = 1, text = "Sell your sand at the kiosk!", reward = { seconds = 20, min = 30 } },
		{ kind = "upgrade", upgrade = "Tool", level = 2, text = "Buy the {name} in the SHOP!", reward = { seconds = 30, min = 40 } },
		{ kind = "depth", goal = 6, text = "Dig {n} meters down!", reward = { seconds = 30, min = 50 } },
		{ kind = "upgrade", upgrade = "Bucket", level = 2, text = "Buy a bigger bucket!", reward = { seconds = 40, min = 60 } },
		{ kind = "treasure", goal = 1, text = "Find a buried treasure!", reward = { seconds = 45, min = 80 } },
		{ kind = "hatch", goal = 1, text = "Hatch a Beach Egg!", reward = { seconds = 45, min = 100 } },
		{ kind = "upgrade", upgrade = "Tool", level = 3, text = "Upgrade to the {name}!", reward = { seconds = 60, min = 150 } },
		{ kind = "depth", goal = 17, text = "Reach the Clay layer ({n} m)!", reward = { seconds = 60, min = 200 } },
		{ kind = "level", goal = 4, text = "Reach level {n}!", reward = { seconds = 60, min = 250 } },
		{ kind = "upgrade", upgrade = "Detector", level = 2, text = "Buy a {name}!", reward = { seconds = 60, min = 300 } },
		{ kind = "world", world = 2, text = "Unlock the {name}!", reward = { seconds = 90, min = 800 } },
		{ kind = "upgrade", upgrade = "Tool", level = 5, text = "Get the {name}!", reward = { seconds = 90, min = 2000 } },
		{ kind = "treasure", goal = 8, text = "Find {n} treasures!", reward = { seconds = 120, min = 3000 } },
		{ kind = "rebirthCount", goal = 1, text = "Rebirth for the first time!", reward = { seconds = 120, min = 5000 } },
	},
	Repeat = {
		{ kind = "dig", text = "Dig {n} blocks!", goal = function(t: number)
			return math.min(40 + 10 * (t // 4), 200)
		end },
		{ kind = "sell", text = "Sell {n} times!", goal = function(t: number)
			return math.min(3 + (t // 6), 10)
		end },
		{ kind = "treasure", text = "Find {n} treasures!", goal = function(t: number)
			return math.min(2 + (t // 8), 6)
		end },
		{ kind = "earn", text = "Earn {n} coins!", goal = function(_t: number, info)
			return math.max(200, info.rate * 240)
		end },
		{ kind = "depth", text = "Dig {n} meters down!", goal = function(t: number)
			return math.min(15 + 5 * (t // 6), 40)
		end },
		{ kind = "hatch", text = "Hatch {n} eggs!", goal = function(t: number)
			return math.min(2 + (t // 10), 6)
		end },
	},
}

Config.Tutorial = {
	steps = {
		{
			title = "DIG!",
			text = "Follow the arrows to YOUR plot. Click the sand (or hold DIG) to dig.",
			target = "Dig",
			done = { kind = "dig", count = 5 },
		},
		{
			title = "GO DEEPER!",
			text = "Dig straight down! Deeper layers give more sand.",
			done = { kind = "depth", count = 4 },
		},
		{
			title = "SELL!",
			text = "Bucket full? Press SURFACE and sell your sand at the kiosk.",
			target = "Sell",
			done = { kind = "sell", count = 1 },
		},
		{
			title = "BACK TO YOUR HOLE!",
			text = "Press MY HOLE to jump right back where you stopped.",
			done = { kind = "hole", count = 1 },
		},
		{
			title = "UPGRADE!",
			text = "Open the SHOP and buy a better tool.",
			ui = "SHOP",
			done = { kind = "buy", count = 1 },
		},
		{
			title = "TREASURE!",
			text = "Shiny blocks hide buried treasure. Dig one up!",
			done = { kind = "treasure", count = 1 },
		},
		{
			title = "GET A PET!",
			text = "Pets multiply the sand you dig. Hatch the Beach Egg!",
			target = "Egg",
			done = { kind = "hatch", count = 1 },
		},
		{
			title = "NEW WORLDS!",
			text = "The portal takes you to the Desert. Deeper treasure, more coins!",
			target = "Portal",
			done = { kind = "arrive", count = 1 },
		},
	},
	reward = { { kind = "boost", boost = "x2Resource", seconds = 600 }, { kind = "boost", boost = "luck", seconds = 600 } },
	rewardText = "10 min of 2x SAND and LUCK!",
}

Config.Leaderboards = {
	boards = {
		{ key = "total", stat = "TotalResource", title = "🏖️ TOP DIGGERS" },
		{ key = "earned", stat = "TotalEarned", title = "💰 RICHEST", format = "currency" },
		{ key = "rebirths", stat = "Rebirths", title = "♻️ REBIRTHS" },
		{ key = "time", stat = "PlayTime", title = "⏱️ TIME PLAYED", format = "time" },
	},
}

Config.RecordTower = {
	stat = "TotalResource",
	label = "sand",
	icon = "🏖️",
	marks = {
		{ value = 100, icon = "🪣" },
		{ value = 1000, icon = "⛏️" },
		{ value = 10000, icon = "🦴" },
		{ value = 100000, icon = "💎" },
		{ value = 1000000, icon = "🌋" },
		{ value = 10000000, icon = "🌙" },
	},
}

Config.Limited = {
	{ id = "SandDragon", pet = "SandDragon", stock = 5000, currency = "coins", price = 2500000, needRebirths = 1 },
}

Config.Hud = { actionText = "DIG", actionIcon = "⛏️" }

---------------------------------------------------------------------------
-- traduções pt-BR (os textos da base já estão na base)
---------------------------------------------------------------------------

Config.Texts = {
	pt = {
		["Dig the Beach"] = "Cave a Praia",
		["Sand"] = "Areia",
		["Coins"] = "Moedas",
		["Bucket"] = "Balde",
		["DIG"] = "CAVAR",
		-- melhorias
		["Tool"] = "Ferramenta",
		["Dig power"] = "Força da escavação",
		["Bare Hands"] = "Mãos",
		["Beach Shovel"] = "Pazinha de Praia",
		["Shovel"] = "Pá",
		["Pickaxe"] = "Picareta",
		["Jackhammer"] = "Britadeira",
		["Drill"] = "Furadeira",
		["Excavator"] = "Escavadeira",
		["Golden Excavator"] = "Escavadeira de Ouro",
		["Ruby Excavator"] = "Escavadeira de Rubi",
		["Galaxy Excavator"] = "Escavadeira Galáctica",
		["Diamond Pickaxe"] = "Picareta de Diamante",
		["Turbo Drill"] = "Furadeira Turbo",
		["Crystal Excavator"] = "Escavadeira de Cristal",
		["Magma Excavator"] = "Escavadeira de Magma",
		["Cosmic Excavator"] = "Escavadeira Cósmica",
		["Carry more sand"] = "Carrega mais areia",
		["Small Pail"] = "Baldinho",
		["Pail"] = "Balde de Praia",
		["Big Bucket"] = "Baldão",
		["Sand Backpack"] = "Mochila de Areia",
		["Big Backpack"] = "Mochilão",
		["Explorer Pack"] = "Mochila de Explorador",
		["Titan Tank"] = "Tanque Titã",
		["Mega Tank"] = "Mega Tanque",
		["Giga Tank"] = "Giga Tanque",
		["Ultra Tank"] = "Ultra Tanque",
		["Cosmic Tank"] = "Tanque Cósmico",
		["Flip-Flops"] = "Chinelo",
		["Walk faster"] = "Anda mais rápido",
		["Metal Detector"] = "Detector de Metal",
		["More buried treasure"] = "Mais tesouro enterrado",
		-- mundos e camadas
		["Tropical Beach"] = "Praia Tropical",
		["Desert"] = "Deserto",
		["Ice Land"] = "Terra do Gelo",
		["Volcano"] = "Vulcão",
		["The Moon"] = "Lua",
		["Dry Sand"] = "Areia Seca",
		["Wet Sand"] = "Areia Molhada",
		["Clay"] = "Argila",
		["Stone"] = "Pedra",
		["Coral Rock"] = "Rocha de Coral",
		["Dune Sand"] = "Areia de Duna",
		["Red Sand"] = "Areia Vermelha",
		["Sandstone"] = "Arenito",
		["Ruin Stone"] = "Pedra das Ruínas",
		["Gold Vein"] = "Veio de Ouro",
		["Snow"] = "Neve",
		["Packed Snow"] = "Neve Compacta",
		["Blue Ice"] = "Gelo Azul",
		["Frozen Rock"] = "Rocha Congelada",
		["Deep Ice"] = "Gelo Profundo",
		["Ash"] = "Cinzas",
		["Basalt"] = "Basalto",
		["Magma Rock"] = "Rocha de Magma",
		["Obsidian"] = "Obsidiana",
		["Lava Core"] = "Núcleo de Lava",
		["Moon Dust"] = "Poeira Lunar",
		["Regolith"] = "Regolito",
		["Crater Rock"] = "Rocha de Cratera",
		["Moon Crystal"] = "Cristal Lunar",
		["Star Core"] = "Núcleo Estelar",
		["BEDROCK"] = "FUNDO",
		-- tesouros
		["Scallop Shell"] = "Concha Vieira",
		["Conch Shell"] = "Concha Búzio",
		["Wooden Chest"] = "Baú de Madeira",
		["Dino Bone"] = "Osso de Dino",
		["Ammonite"] = "Amonite",
		["Trilobite"] = "Trilobita",
		["Giant Pearl"] = "Pérola Gigante",
		["Silver Chest"] = "Baú de Prata",
		["Dino Skull"] = "Crânio de Dino",
		["Golden Chest"] = "Baú de Ouro",
		["Diamond"] = "Diamante",
		-- pets
		["Beach Crab"] = "Caranguejo da Praia",
		["Hermit Crab"] = "Ermitão",
		["Pill Bug"] = "Tatuzinho",
		["Snorkel Turtle"] = "Tartaruga de Snorkel",
		["Cactus Buddy"] = "Cactinho",
		["Sand Bug"] = "Tatuzinho da Areia",
		["Miner Mole"] = "Toupeira Mineira",
		["Golden Scarab"] = "Escaravelho de Ouro",
		["Beanie Seal"] = "Foca de Gorro",
		["Frost Crab"] = "Caranguejo Gelado",
		["Snow Mole"] = "Toupeira da Neve",
		["Polar Turtle"] = "Tartaruga Polar",
		["Magma Blob"] = "Bolinha de Magma",
		["Lava Crab"] = "Caranguejo de Lava",
		["Lava Mole"] = "Toupeira de Lava",
		["Fire Cactus"] = "Cacto de Fogo",
		["Moon Bunny"] = "Coelho Lunar",
		["Astro Mole"] = "Toupeira Astronauta",
		["Star Seal"] = "Foca Estelar",
		["Cosmic Turtle"] = "Tartaruga Cósmica",
		["Galaxy Blob"] = "Bolinha Galáctica",
		["Sand Dragon"] = "Dragão de Areia",
		["King Crab"] = "Caranguejo Rei",
		-- ovos
		["Beach Egg"] = "Ovo da Praia",
		["Desert Egg"] = "Ovo do Deserto",
		["Ice Egg"] = "Ovo do Gelo",
		["Volcano Egg"] = "Ovo do Vulcão",
		["Moon Egg"] = "Ovo da Lua",
		-- passes e produtos
		["2x Sand"] = "2x Areia",
		["Dig double sand forever"] = "Cava o dobro de areia pra sempre",
		["Auto Dig"] = "Cavar Auto",
		["Digs your hole for you"] = "Cava o seu buraco por você",
		["2x Bucket"] = "2x Balde",
		["Double bucket space"] = "Balde com o dobro de espaço",
		["Legendary Tool"] = "Ferramenta Lendária",
		["+50% dig power forever and a golden glow"] = "+50% de força pra sempre e brilho dourado",
		["2x Sand 15 min"] = "2x Areia 15 min",
		["Infinite Bucket"] = "Balde Infinito",
		["Infinite Bucket 15 min"] = "Balde Infinito 15 min",
		["Auto Dig 15 min"] = "Cavar Auto 15 min",
		-- interface da escavação
		["SURFACE"] = "SUBIR",
		["MY HOLE"] = "MEU BURACO",
		["NEW SAND"] = "AREIA NOVA",
		["New Sand"] = "Areia Nova",
		["Refill"] = "Encher",
		["YOUR PLOT"] = "SEU TERRENO",
		["FREE PLOT"] = "TERRENO LIVRE",
		["BUCKET FULL! GO SELL"] = "BALDE CHEIO! VAI VENDER",
		["Go to your plot to dig!"] = "Vá até o seu terreno pra cavar!",
		["This is not your plot!"] = "Esse terreno não é seu!",
		["You hit bedrock! Refill your plot or unlock a new world"] = "Chegou no fundo! Encha o terreno de novo ou libere um mundo novo",
		["Your plot is fresh again!"] = "Seu terreno está novinho de novo!",
		["Sell your sand at the kiosk!"] = "Venda sua areia no quiosque!",
		["Find a buried treasure!"] = "Ache um tesouro enterrado!",
		["Hatch a Beach Egg!"] = "Choque um Ovo da Praia!",
		["Buy a bigger bucket!"] = "Compre um balde maior!",
		["Rebirth for the first time!"] = "Renasça pela primeira vez!",
		["sand"] = "areia",
		-- tutorial
		["DIG!"] = "CAVE!",
		["Follow the arrows to YOUR plot. Click the sand (or hold DIG) to dig."] = "Siga as setas até o SEU terreno. Clique na areia (ou segure CAVAR) pra cavar.",
		["GO DEEPER!"] = "MAIS FUNDO!",
		["Dig straight down! Deeper layers give more sand."] = "Cave pra baixo! Camadas mais fundas dão mais areia.",
		["SELL!"] = "VENDA!",
		["Bucket full? Press SURFACE and sell your sand at the kiosk."] = "Balde cheio? Aperte SUBIR e venda a areia no quiosque.",
		["BACK TO YOUR HOLE!"] = "VOLTE PRO BURACO!",
		["Press MY HOLE to jump right back where you stopped."] = "Aperte MEU BURACO pra voltar onde você parou.",
		["UPGRADE!"] = "MELHORE!",
		["Open the SHOP and buy a better tool."] = "Abra a LOJA e compre uma ferramenta melhor.",
		["TREASURE!"] = "TESOURO!",
		["Shiny blocks hide buried treasure. Dig one up!"] = "Blocos brilhando escondem tesouro. Cave um!",
		["GET A PET!"] = "PEGUE UM PET!",
		["Pets multiply the sand you dig. Hatch the Beach Egg!"] = "Pets multiplicam a areia que você cava. Choque o Ovo da Praia!",
		["NEW WORLDS!"] = "MUNDOS NOVOS!",
		["The portal takes you to the Desert. Deeper treasure, more coins!"] = "O portal leva pro Deserto. Tesouro mais valioso, mais moedas!",
		["10 min of 2x SAND and LUCK!"] = "10 min de 2x AREIA e SORTE!",
	},
	patterns = {
		{ "^Dig (.+) blocks!$", "Cave {1} blocos!" },
		{ "^Dig (.+) meters down!$", "Cave {1} metros pra baixo!" },
		{ "^Find (.+) treasures!$", "Ache {1} tesouros!" },
		{ "^Reach the Clay layer %((.+) m%)!$", "Chegue na Argila ({1} m)!" },
		{ "^Upgrade to the (.+)!$", "Melhore pra {t1}!" },
		{ "^Get the (.+)!$", "Pegue a {t1}!" },
		{ "^Buy a (.+)!$", "Compre um {t1}!" },
		{ "^FOUND: (.+)!$", "ACHOU: {t1}!" },
		{ "^(.+) m deep$", "{1} m de fundo" },
		{ "^(.+) in (%d+) m$", "{t1} em {2} m" },
		{ "^(%d+)%% dug$", "{1}% cavado" },
		{ "^(.+)'s plot$", "Terreno de {1}" },
	},
}

return Config
