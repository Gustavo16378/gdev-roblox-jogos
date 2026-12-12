--[[
	DigRules: as contas da escavação, em lógica pura (sem serviços do Roblox).
	O servidor decide com elas, o cliente mostra com elas e os testes (tests/) simulam com elas.
	cfg = Config resolvido (GameApi.resolve / GameApi.config()). data = save do jogador.

	Buraco: cada jogador tem um terreno de Dig.WIDTH x Dig.WIDTH colunas de blocos e
	Dig.LAYER_DEPTH x #Dig.Layers blocos de fundo. j = 1 é a linha de cima (1 bloco = 1 metro).
	Camada (1..5) = a cada LAYER_DEPTH metros: muda cor, dureza (hp) e areia por bloco.
	Ferramenta = melhoria "Tool" (kind "gain"): value = força por golpe, rate = golpes por
	segundo, area = 3 escava 3x3 de uma vez (escavadeiras).
]]

local DigRules = {}

---------------------------------------------------------------------------
-- buraco
---------------------------------------------------------------------------

function DigRules.depthMax(cfg): number
	return cfg.Dig.LAYER_DEPTH * #cfg.Dig.Layers
end

-- camada (1..#Layers) da linha j
function DigRules.layerIndex(cfg, j: number): number
	local n = #cfg.Dig.Layers
	return math.clamp(math.floor((math.max(1, j) - 1) / cfg.Dig.LAYER_DEPTH) + 1, 1, n)
end

-- aparência da camada no mundo (nome, cor, material, textura)
function DigRules.layerLook(cfg, world: number, j: number)
	local w = cfg.Dig.Worlds[world] or cfg.Dig.Worlds[1]
	return w.layers[DigRules.layerIndex(cfg, j)]
end

function DigRules.worldDig(cfg, world: number)
	return cfg.Dig.Worlds[world] or cfg.Dig.Worlds[1]
end

-- golpes de força 1 pra quebrar um bloco da linha j no mundo
function DigRules.blockHp(cfg, world: number, j: number): number
	local layer = cfg.Dig.Layers[DigRules.layerIndex(cfg, j)]
	return math.max(1, math.ceil(layer.hp * DigRules.worldDig(cfg, world).hpMult))
end

-- areia (antes dos multiplicadores) que um bloco da linha j dá
function DigRules.blockSand(cfg, j: number): number
	return cfg.Dig.Layers[DigRules.layerIndex(cfg, j)].sand
end

-- chave única de um bloco (i, k = coluna; j = linha de cima pra baixo)
function DigRules.key(cfg, i: number, j: number, k: number): number
	local w = cfg.Dig.WIDTH
	return i + (k - 1) * w + (j - 1) * w * w
end

function DigRules.unkey(cfg, key: number): (number, number, number)
	local w = cfg.Dig.WIDTH
	local n = key - 1
	local i = n % w + 1
	local k = (n // w) % w + 1
	local j = n // (w * w) + 1
	return i, j, k
end

function DigRules.inside(cfg, i: number, j: number, k: number): boolean
	local w = cfg.Dig.WIDTH
	return i >= 1 and i <= w and k >= 1 and k <= w and j >= 1 and j <= DigRules.depthMax(cfg)
end

-- quanto do terreno já foi escavado (0..1)
function DigRules.dugFraction(cfg, dug: number): number
	local total = cfg.Dig.WIDTH * cfg.Dig.WIDTH * DigRules.depthMax(cfg)
	return math.clamp(dug / total, 0, 1)
end

---------------------------------------------------------------------------
-- ferramenta
---------------------------------------------------------------------------

local function levelOf(data, id: string): number
	local levels = data.Upgrades or {}
	return math.max(1, math.floor(tonumber(levels[id]) or 1))
end

-- nível atual da ferramenta (a tabela do Config: price, value, name, model, rate, area)
function DigRules.tool(cfg, data)
	local up = cfg._upgradeById.Tool
	return up.levels[math.min(levelOf(data, "Tool"), #up.levels)]
end

-- força por golpe (legendary = passe da ferramenta lendária)
function DigRules.power(cfg, data, legendary: boolean?): number
	local t = DigRules.tool(cfg, data)
	return t.value * (if legendary then cfg.Dig.LEGENDARY_POWER else 1)
end

-- golpes por segundo e intervalo mínimo entre golpes (o servidor aceita um pouco mais rápido)
function DigRules.rate(cfg, data): number
	return DigRules.tool(cfg, data).rate or 3
end

function DigRules.interval(cfg, data): number
	return 1 / DigRules.rate(cfg, data)
end

function DigRules.area(cfg, data): number
	return DigRules.tool(cfg, data).area or 1
end

-- golpes pra quebrar um bloco com essa força
function DigRules.hits(hp: number, power: number): number
	return math.max(1, math.ceil(hp / math.max(power, 1e-9)))
end

---------------------------------------------------------------------------
-- tesouros
---------------------------------------------------------------------------

-- chance de um bloco da linha j ter tesouro (com o detector de metal)
function DigRules.treasureChance(cfg, data, j: number): number
	local base = cfg.Dig.TreasureChance[DigRules.layerIndex(cfg, j)] or 0
	local up = cfg._upgradeById.Detector
	local mult = 1
	if up then
		mult = up.levels[math.min(levelOf(data, "Detector"), #up.levels)].value
	end
	return math.min(0.5, base * mult)
end

-- tesouros possíveis na camada, com o peso de cada um
function DigRules.treasuresFor(cfg, j: number): { any }
	local li = DigRules.layerIndex(cfg, j)
	local list = {}
	for _, t in cfg.Dig.Treasures do
		if li >= t.minLayer and li <= (t.maxLayer or 99) then
			table.insert(list, t)
		end
	end
	return list
end

-- sorteia o tesouro (r de 0 a 1)
function DigRules.rollTreasure(cfg, j: number, r: number)
	local list = DigRules.treasuresFor(cfg, j)
	local total = 0
	for _, t in list do
		total += t.weight
	end
	local acc = 0
	for _, t in list do
		acc += t.weight / total
		if r < acc then
			return t
		end
	end
	return list[#list]
end

function DigRules.treasureById(cfg, id: string)
	for _, t in cfg.Dig.Treasures do
		if t.id == id then
			return t
		end
	end
	return nil
end

-- tesouro vale "mult" blocos da camada em areia, pago direto em moeda (não ocupa o balde)
function DigRules.treasureSand(cfg, j: number, t): number
	return DigRules.blockSand(cfg, j) * t.mult
end

-- média de areia em tesouro por bloco escavado na linha j (pra simulação)
function DigRules.expectedTreasureSand(cfg, data, j: number): number
	local list = DigRules.treasuresFor(cfg, j)
	local total, acc = 0, 0
	for _, t in list do
		total += t.weight
		acc += t.weight * t.mult
	end
	if total <= 0 then
		return 0
	end
	return DigRules.treasureChance(cfg, data, j) * DigRules.blockSand(cfg, j) * acc / total
end

return DigRules
