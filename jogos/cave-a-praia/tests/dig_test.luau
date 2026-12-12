-- DigRules: camadas, chaves dos blocos, dureza, ferramenta e tesouros (com o Config do jogo).
local GameApi, DigRules = MODULES.GameApi, MODULES.DigRules
local cfg = GameApi.resolve(MODULES.Config)
local D = cfg.Dig

-- camadas a cada LAYER_DEPTH metros
T.eq(DigRules.layerIndex(cfg, 1), 1, "linha 1 = camada 1")
T.eq(DigRules.layerIndex(cfg, D.LAYER_DEPTH), 1, "última linha da camada 1")
T.eq(DigRules.layerIndex(cfg, D.LAYER_DEPTH + 1), 2, "primeira da camada 2")
T.eq(DigRules.layerIndex(cfg, 999), #D.Layers, "fundo trava na última camada")
T.eq(DigRules.depthMax(cfg), D.LAYER_DEPTH * #D.Layers, "fundo do terreno")

-- chave <-> coordenadas, pra todo bloco do terreno
local seen = {}
local ok = true
for j = 1, DigRules.depthMax(cfg) do
	for k = 1, D.WIDTH do
		for i = 1, D.WIDTH do
			local key = DigRules.key(cfg, i, j, k)
			local a, b, c = DigRules.unkey(cfg, key)
			if a ~= i or b ~= j or c ~= k or seen[key] then
				ok = false
			end
			seen[key] = true
		end
	end
end
T.ok(ok, "chave única e reversível pra todos os blocos")
T.ok(DigRules.inside(cfg, 1, 1, 1) and not DigRules.inside(cfg, 0, 1, 1), "dentro do terreno")
T.ok(not DigRules.inside(cfg, 1, DigRules.depthMax(cfg) + 1, 1), "abaixo do fundo não é bloco")

-- cada camada é mais dura e rende mais; cada mundo é mais duro
for li = 2, #D.Layers do
	T.ok(D.Layers[li].hp > D.Layers[li - 1].hp, "camada " .. li .. " mais dura")
	T.ok(D.Layers[li].sand > D.Layers[li - 1].sand, "camada " .. li .. " rende mais")
end
for w = 2, #cfg.Worlds do
	T.ok(D.Worlds[w].hpMult > D.Worlds[w - 1].hpMult, "mundo " .. w .. " mais duro")
	T.eq(#D.Worlds[w].layers, #D.Layers, "mundo " .. w .. " com as 5 camadas")
end
T.eq(DigRules.blockHp(cfg, 1, 1), 1, "areia seca com a mão: 1 golpe")
T.eq(DigRules.hits(10, 4), 3, "golpes arredondam pra cima")

-- ferramenta: todo nível com modelo, ritmo e força crescente
local tool = cfg._upgradeById.Tool
for i, lv in tool.levels do
	T.ok(type(lv.model) == "string" and lv.rate and lv.rate > 0, "nível " .. i .. " da ferramenta com modelo e ritmo")
	if i > 1 then
		T.ok(lv.value > tool.levels[i - 1].value, "força cresce no nível " .. i)
	end
end
local data = { Upgrades = {} }
T.eq(DigRules.power(cfg, data, false), 1, "mão = 1")
T.eq(DigRules.power(cfg, data, true), D.LEGENDARY_POWER, "lendária = +50%")
data.Upgrades.Tool = #tool.levels
T.eq(DigRules.area(cfg, data), 3, "escavadeira cava 3x3")

-- tesouros: toda camada tem algum, o sorteio respeita a camada e o detector aumenta a chance
for li = 1, #D.Layers do
	local j = (li - 1) * D.LAYER_DEPTH + 1
	local list = DigRules.treasuresFor(cfg, j)
	T.ok(#list > 0, "camada " .. li .. " tem tesouro")
	for _, r in { 0, 0.3, 0.6, 0.999 } do
		local t = DigRules.rollTreasure(cfg, j, r)
		T.ok(t.minLayer <= li and li <= (t.maxLayer or 99), "tesouro da camada certa")
	end
end
T.eq(DigRules.rollTreasure(cfg, 1, 0).id, "Scallop", "r = 0 pega o primeiro")
local plain = DigRules.treasureChance(cfg, { Upgrades = {} }, 1)
local better = DigRules.treasureChance(cfg, { Upgrades = { Detector = 3 } }, 1)
T.ok(better > plain, "detector aumenta a chance")
T.ok(DigRules.expectedTreasureSand(cfg, { Upgrades = {} }, 40) > DigRules.expectedTreasureSand(cfg, { Upgrades = {} }, 1), "mais fundo, tesouro melhor")
for _, t in D.Treasures do
	T.ok(type(t.model) == "string" and t.mult > 0 and t.weight > 0, "tesouro " .. t.id .. " completo")
end

-- todo pet tem modelo do kit e todo ovo tem o modelo dele
for _, pet in cfg.Pets do
	T.ok(type(pet.model) == "string" and string.sub(pet.model, 1, 4) == "Pet_", "pet " .. pet.id .. " com modelo")
end
for _, egg in cfg.Eggs do
	T.ok(type(egg.model) == "string", "ovo " .. egg.id .. " com modelo")
end

T.done("dig cave-a-praia")
