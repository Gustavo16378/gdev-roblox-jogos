--[[
	Config do jogo-modelo: "Rock Collector" / "Coletor de Pedras".
	É o molde que os jogos novos copiam: tudo que é do jogo fica aqui (números, nomes, textos)
	e o resto vem da base (base/shared/GameApi.luau, GameApi.DEFAULTS). Mexa só no que é seu.

	Loop: clica nas pedras do mapa (+pedras na mochila) -> vende no balcão (moedas) -> compra
	picareta, mochila e tênis -> libera o Deserto no portal -> renasce pra ganhar multiplicador.
]]

local GameApi = require(script.Parent.Base.GameApi)

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Config = {}

Config.Slug = "_modelo"
Config.Name = { en = "Rock Collector", pt = "Coletor de Pedras" }
-- nome do DataStore: único por jogo, nunca trocar depois de publicar (zera o progresso de todos)
Config.SAVE_KEY = "GdevModelo_v1"

Config.Currency = { id = "Coins", name = "Coins", icon = "🪙", color = rgb(255, 205, 60) }
Config.Resource = { id = "Rocks", name = "Rocks", icon = "🪨", color = rgb(170, 175, 190), value = 1 }
Config.Backpack = { name = "Backpack", icon = "🎒", baseCapacity = 15 }

Config.Upgrades = {
	{
		id = "Pickaxe",
		name = "Pickaxe",
		icon = "⛏️",
		kind = "gain",
		desc = "More rocks per hit",
		levels = GameApi.levels(8, 40, 3, 1, 1.8, {
			"Bare Hands",
			"Stick",
			"Stone Pick",
			"Iron Pick",
			"Gold Pick",
			"Diamond Pick",
			"Laser Pick",
			"Cosmic Pick",
		}),
	},
	{
		id = "Bag",
		name = "Backpack",
		icon = "🎒",
		kind = "capacity",
		desc = "Carry more rocks",
		levels = GameApi.levels(8, 60, 3, 15, 2),
	},
	{
		id = "Shoes",
		name = "Shoes",
		icon = "👟",
		kind = "speed",
		desc = "Walk faster",
		levels = {
			{ price = 0, value = 16 },
			{ price = 150, value = 19 },
			{ price = 900, value = 22 },
			{ price = 5000, value = 26 },
		},
	},
}

Config.Worlds = {
	{ id = "Meadow", name = "Meadow", icon = "🌳", color = rgb(110, 200, 110), price = 0, rebirths = 0, valueMult = 1 },
	{ id = "Desert", name = "Desert", icon = "🏜️", color = rgb(240, 190, 110), price = 2500, rebirths = 0, valueMult = 3 },
}

Config.Pets = {
	{ id = "PebblePup", name = "Pebble Pup", rarity = "Common", bonus = 0.05, color = rgb(160, 160, 170), accent = rgb(255, 255, 255) },
	{ id = "CrystalCat", name = "Crystal Cat", rarity = "Rare", bonus = 0.15, color = rgb(120, 200, 255), accent = rgb(255, 255, 255) },
	{ id = "LavaLlama", name = "Lava Llama", rarity = "Legendary", bonus = 0.5, color = rgb(255, 110, 50), accent = rgb(255, 220, 80) },
}

Config.Eggs = {
	{
		id = "RockEgg",
		name = "Rock Egg",
		world = 1,
		price = 150,
		color = rgb(180, 180, 190),
		pets = {
			{ pet = "PebblePup", weight = 75 },
			{ pet = "CrystalCat", weight = 23 },
			{ pet = "LavaLlama", weight = 2 },
		},
	},
}

Config.Rebirth = { baseCost = 8000, growth = 3, currencyBonus = 0.5, resourceBonus = 0.25 }

-- passes e produtos: os nomes e efeitos vêm do GameApi.DEFAULTS; aqui só os ids (0 = escondido)
Config.Passes = {
	VIP = { id = 0 },
	AutoAction = { id = 0, name = "Auto Mine", desc = "Mines the closest rock for you" },
}
Config.Products = {
	Starter = { id = 0 },
	Boost2x = { id = 0 },
}

Config.Quests = {
	Story = {
		{ kind = "action", goal = 10, text = "Hit rocks {n} times!", reward = { seconds = 20, min = 20 } },
		{ kind = "sell", goal = 1, text = "Sell your rocks at the counter!", reward = { seconds = 20, min = 30 } },
		{ kind = "upgrade", upgrade = "Pickaxe", level = 2, text = "Buy the {name} in the SHOP!", reward = { seconds = 30, min = 50 } },
		{ kind = "hatch", goal = 1, text = "Hatch an egg!", reward = { seconds = 45, min = 80 } },
		{ kind = "upgrade", upgrade = "Bag", level = 2, text = "Buy a bigger backpack!", reward = { seconds = 45, min = 100 } },
		{ kind = "level", goal = 3, text = "Reach level {n}!", reward = { seconds = 60, min = 150 } },
		{ kind = "world", world = 2, text = "Unlock the {name}!", reward = { seconds = 90, min = 400 } },
		{ kind = "rebirthCount", goal = 1, text = "Rebirth for the first time!", reward = { seconds = 120, min = 800 } },
	},
}

Config.Tutorial = {
	steps = {
		{
			title = "HIT THE ROCKS!",
			text = "Click the rocks to fill your backpack.",
			target = "Rocks",
			done = { kind = "action", count = 5 },
		},
		{
			title = "SELL!",
			text = "Follow the arrows to the counter and sell your rocks.",
			target = "Sell",
			done = { kind = "sell", count = 1 },
		},
		{
			title = "UPGRADE!",
			text = "Open the SHOP and buy a better pickaxe.",
			ui = "SHOP",
			done = { kind = "buy", count = 1 },
		},
		{
			title = "GET A PET!",
			text = "Pets multiply everything you collect. Hatch the Rock Egg!",
			target = "Egg",
			done = { kind = "hatch", count = 1 },
		},
	},
}

Config.RecordTower = {
	stat = "TotalResource",
	label = "rocks",
	marks = {
		{ value = 100, icon = "🪨" },
		{ value = 1000, icon = "⛏️" },
		{ value = 10000, icon = "💎" },
		{ value = 100000, icon = "🌋" },
		{ value = 1000000, icon = "👑" },
	},
}

Config.Limited = {
	{ id = "XmasLlama", pet = "LavaLlama", name = "Snow Llama", stock = 5000, currency = "coins", price = 250000, needRebirths = 1 },
}

Config.Hud = { actionText = "MINE", actionIcon = "⛏️" }

-- traduções pt-BR dos textos do jogo (os da base já estão na base)
Config.Texts = {
	pt = {
		["Rock Collector"] = "Coletor de Pedras",
		["Rocks"] = "Pedras",
		["Coins"] = "Moedas",
		["Backpack"] = "Mochila",
		["Pickaxe"] = "Picareta",
		["Shoes"] = "Tênis",
		["Bare Hands"] = "Mãos",
		["Stick"] = "Graveto",
		["Stone Pick"] = "Picareta de Pedra",
		["Iron Pick"] = "Picareta de Ferro",
		["Gold Pick"] = "Picareta de Ouro",
		["Diamond Pick"] = "Picareta de Diamante",
		["Laser Pick"] = "Picareta Laser",
		["Cosmic Pick"] = "Picareta Cósmica",
		["More rocks per hit"] = "Mais pedras por golpe",
		["Carry more rocks"] = "Carrega mais pedras",
		["Walk faster"] = "Anda mais rápido",
		["Meadow"] = "Campo",
		["Desert"] = "Deserto",
		["Pebble Pup"] = "Cãozinho de Pedra",
		["Crystal Cat"] = "Gato de Cristal",
		["Lava Llama"] = "Lhama de Lava",
		["Snow Llama"] = "Lhama de Neve",
		["Rock"] = "Pedra",
		["MINE"] = "MINERAR",
		["Auto Mine"] = "Minerar Auto",
		["Mines the closest rock for you"] = "Minera a pedra mais perto pra você",
		["HIT THE ROCKS!"] = "BATA NAS PEDRAS!",
		["Click the rocks to fill your backpack."] = "Clique nas pedras pra encher a mochila.",
		["SELL!"] = "VENDA!",
		["Follow the arrows to the counter and sell your rocks."] = "Siga as setas até o balcão e venda suas pedras.",
		["UPGRADE!"] = "MELHORE!",
		["Open the SHOP and buy a better pickaxe."] = "Abra a LOJA e compre uma picareta melhor.",
		["GET A PET!"] = "PEGUE UM PET!",
		["Pets multiply everything you collect. Hatch the Rock Egg!"] = "Pets multiplicam tudo que você coleta. Choque o Ovo de Pedra!",
		["Sell your rocks at the counter!"] = "Venda suas pedras no balcão!",
		["Hatch an egg!"] = "Choque um ovo!",
		["Buy a bigger backpack!"] = "Compre uma mochila maior!",
		["Rebirth for the first time!"] = "Renasça pela primeira vez!",
		["rocks"] = "pedras",
	},
	patterns = {
		{ "^Hit rocks (.+) times!$", "Bata nas pedras {1} vezes!" },
	},
}

return Config
