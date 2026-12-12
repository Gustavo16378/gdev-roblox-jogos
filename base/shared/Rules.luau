--[[
	Rules: todas as contas do jogo, em lógica pura (sem serviços do Roblox).
	Servidor decide com elas, cliente mostra com elas e o tools/test.sh testa com elas.
	cfg = Config já resolvido (GameApi.resolve / GameApi.config()). data = save do jogador.

	Multiplicadores (tudo multiplica, nada soma entre fontes diferentes):
	  recurso por ação = ganho base x rebirth(recurso) x pets(se target inclui recurso) x passes x boosts
	  moedas por venda = unidades x valor do recurso x valueMult do mundo x rebirth(moeda)
	                     x pets(se target inclui moeda) x passes x boosts x evento
	Pets: bônus somam entre si (3 pets de +5% = x1.15), cada um já com evolução e mutação.
]]

local Mutations = require(script.Parent.Mutations)

local Rules = {}

export type Mods = {
	currencyMult: number,
	resourceMult: number,
	capacityMult: number,
	equipExtra: number,
	hatchCount: number,
	luck: number,
	auto: boolean,
	infinite: boolean,
	walkSpeed: number,
}

---------------------------------------------------------------------------
-- melhorias
---------------------------------------------------------------------------

function Rules.upgradeDef(cfg, id: string)
	return cfg._upgradeById[id]
end

function Rules.upgradeByKind(cfg, kind: string)
	for _, up in cfg.Upgrades do
		if up.kind == kind then
			return up
		end
	end
	return nil
end

-- nível atual (1 = inicial)
function Rules.upgradeLevel(data, id: string): number
	local levels = data.Upgrades or {}
	return math.max(1, math.floor(tonumber(levels[id]) or 1))
end

function Rules.upgradeValue(cfg, data, id: string): number?
	local def = cfg._upgradeById[id]
	if not def then
		return nil
	end
	local level = math.min(Rules.upgradeLevel(data, id), #def.levels)
	return def.levels[level].value
end

-- próximo nível (nil = no máximo) e o número dele
function Rules.nextLevel(cfg, data, id: string): (any, number)
	local def = cfg._upgradeById[id]
	if not def then
		return nil, 0
	end
	local n = Rules.upgradeLevel(data, id) + 1
	return def.levels[n], n
end

-- ganho base de uma ação (melhoria kind "gain"; sem ela = 1)
function Rules.baseGain(cfg, data): number
	local up = Rules.upgradeByKind(cfg, "gain")
	return if up then (Rules.upgradeValue(cfg, data, up.id) or 1) else 1
end

-- capacidade da mochila
function Rules.capacity(cfg, data, mods: Mods?): number
	local up = Rules.upgradeByKind(cfg, "capacity")
	local base = if up then (Rules.upgradeValue(cfg, data, up.id) or cfg.Backpack.baseCapacity)
		else cfg.Backpack.baseCapacity
	local mult = if mods then mods.capacityMult else 1
	return math.floor(base * mult)
end

---------------------------------------------------------------------------
-- rebirth
---------------------------------------------------------------------------

function Rules.rebirthCost(cfg, rebirths: number): number
	local r = cfg.Rebirth
	return math.floor(r.baseCost * r.growth ^ math.max(0, rebirths))
end

function Rules.rebirthCurrencyMult(cfg, rebirths: number): number
	return 1 + math.max(0, rebirths) * cfg.Rebirth.currencyBonus
end

function Rules.rebirthResourceMult(cfg, rebirths: number): number
	return 1 + math.max(0, rebirths) * cfg.Rebirth.resourceBonus
end

---------------------------------------------------------------------------
-- pets
---------------------------------------------------------------------------

function Rules.petDef(cfg, id: string?)
	return if id then cfg._petById[id] else nil
end

function Rules.rarityIndex(cfg, id: string?): number
	return if id then (cfg._rarityIndex[id] or 1) else 1
end

function Rules.rarityDef(cfg, id: string?)
	return cfg.Rarities[Rules.rarityIndex(cfg, id)]
end

-- tier de evolução (0 = normal)
function Rules.tierDef(cfg, e: number?)
	if not e or e <= 0 then
		return nil
	end
	return cfg.PetRules.tiers[e]
end

-- chave de "pet igual" pra evolução: mesmo pet e mesmo tier
function Rules.petKey(entry): string
	return tostring(entry.id) .. ":" .. tostring(entry.e or 0)
end

-- bônus de um pet do inventário (0.05 = +5%), com evolução e mutação
function Rules.petPower(cfg, entry): number
	local def = cfg._petById[entry.id]
	if not def then
		return 0
	end
	local tier = Rules.tierDef(cfg, entry.e)
	return def.bonus * (if tier then tier.mult else 1) * Mutations.mult(entry.m, entry.sz)
end

-- nome com tier: "Golden Pebble Pup"
function Rules.petName(cfg, entry): string
	local def = cfg._petById[entry.id]
	local name = if def then def.name else tostring(entry.id)
	local tier = Rules.tierDef(cfg, entry.e)
	return if tier then tier.name .. " " .. name else name
end

function Rules.findPet(data, uid: number): (any, number?)
	for i, entry in data.Pets do
		if entry.u == uid then
			return entry, i
		end
	end
	return nil, nil
end

function Rules.isEquipped(data, uid: number): boolean
	return table.find(data.Equipped, uid) ~= nil
end

-- multiplicador dos pets equipados: 1 + soma dos bônus
function Rules.petsMult(cfg, data): number
	local sum = 0
	for _, uid in data.Equipped do
		local entry = Rules.findPet(data, uid)
		if entry then
			sum += Rules.petPower(cfg, entry)
		end
	end
	return 1 + sum
end

function Rules.equipMax(cfg, mods: Mods?): number
	return cfg.PetRules.equipMax + (if mods then mods.equipExtra else 0)
end

-- os melhores pets do inventário (pro botão "Equip best")
function Rules.bestPets(cfg, data, count: number): { number }
	local list = table.clone(data.Pets)
	table.sort(list, function(a, b)
		local pa, pb = Rules.petPower(cfg, a), Rules.petPower(cfg, b)
		if pa ~= pb then
			return pa > pb
		end
		return a.u < b.u
	end)
	local out = {}
	for i = 1, math.min(count, #list) do
		table.insert(out, list[i].u)
	end
	return out
end

-- quantos iguais (mesmo pet e tier) o jogador tem, por chave
function Rules.countSame(data): { [string]: number }
	local counts = {}
	for _, entry in data.Pets do
		local key = Rules.petKey(entry)
		counts[key] = (counts[key] or 0) + 1
	end
	return counts
end

-- dá pra evoluir esse pet? (tem iguais suficientes e ainda tem tier acima)
function Rules.canEvolve(cfg, data, entry): boolean
	if (entry.e or 0) >= #cfg.PetRules.tiers then
		return false
	end
	return (Rules.countSame(data)[Rules.petKey(entry)] or 0) >= cfg.PetRules.evolveNeeded
end

---------------------------------------------------------------------------
-- passes, boosts e evento juntos
---------------------------------------------------------------------------

local function apply(m: Mods, effects: any)
	if type(effects) ~= "table" then
		return
	end
	if effects.currencyMult then
		m.currencyMult *= effects.currencyMult
	end
	if effects.resourceMult then
		m.resourceMult *= effects.resourceMult
	end
	if effects.capacityMult then
		m.capacityMult *= effects.capacityMult
	end
	if effects.equipExtra then
		m.equipExtra += effects.equipExtra
	end
	if effects.hatchCount then
		m.hatchCount = math.max(m.hatchCount, effects.hatchCount)
	end
	if effects.luck then
		m.luck += effects.luck
	end
	if effects.walkSpeed then
		m.walkSpeed += effects.walkSpeed
	end
	if effects.auto then
		m.auto = true
	end
	if effects.infiniteBackpack then
		m.infinite = true
	end
end

-- passes = { [nome] = true }, boosts = { [id] = fim (mesmo relógio de now) }, event = def ou nil
function Rules.mods(cfg, passes: { [string]: boolean }?, boosts: { [string]: number }?, now: number, event: any?): Mods
	local m: Mods = {
		currencyMult = 1,
		resourceMult = 1,
		capacityMult = 1,
		equipExtra = 0,
		hatchCount = 1,
		luck = 0,
		auto = false,
		infinite = false,
		walkSpeed = 0,
	}
	for name, owned in passes or {} do
		local pass = cfg.Passes[name]
		if owned and pass then
			apply(m, pass.effects)
		end
	end
	for id, ends in boosts or {} do
		local boost = cfg.Boosts[id]
		if boost and ends > now then
			apply(m, boost)
		end
	end
	if event then
		apply(m, event)
	end
	return m
end

---------------------------------------------------------------------------
-- multiplicadores e venda
---------------------------------------------------------------------------

local function petsFor(cfg, data, target: string): number
	local t = cfg.PetRules.target
	if t == target or t == "both" then
		return Rules.petsMult(cfg, data)
	end
	return 1
end

function Rules.resourceMultiplier(cfg, data, mods: Mods): number
	return Rules.rebirthResourceMult(cfg, data.Rebirths or 0) * petsFor(cfg, data, "resource") * mods.resourceMult
end

function Rules.currencyMultiplier(cfg, data, mods: Mods): number
	return Rules.rebirthCurrencyMult(cfg, data.Rebirths or 0) * petsFor(cfg, data, "currency") * mods.currencyMult
end

function Rules.worldDef(cfg, index: number?)
	return cfg.Worlds[index or 1] or cfg.Worlds[1]
end

-- quanto vale 1 unidade do recurso no mundo atual (antes dos multiplicadores de moeda)
function Rules.unitValue(cfg, data): number
	local world = Rules.worldDef(cfg, data.World)
	return cfg.Resource.value * (if world then world.valueMult else 1)
end

-- recurso ganho numa ação (base já calculada pelo jogo)
function Rules.gainAmount(cfg, data, base: number, mods: Mods): number
	return math.max(0, base * Rules.resourceMultiplier(cfg, data, mods))
end

-- quanto cabe ainda na mochila e quanto entra de fato
function Rules.fit(cfg, data, amount: number, mods: Mods): number
	if mods.infinite then
		return amount
	end
	local room = math.max(0, Rules.capacity(cfg, data, mods) - (data.Resource or 0))
	return math.min(amount, room)
end

function Rules.sellValue(cfg, data, amount: number, mods: Mods): number
	return math.floor(amount * Rules.unitValue(cfg, data) * Rules.currencyMultiplier(cfg, data, mods))
end

---------------------------------------------------------------------------
-- ovos
---------------------------------------------------------------------------

-- chance de cada pet do ovo com a sorte (soma 1). Ordem: a do Config.
-- Sorte pesa as raridades acima da primeira: peso x (1 + sorte * luckPerRarity * (raridade - 1))
function Rules.eggOdds(cfg, egg, luck: number?): { { pet: any, chance: number } }
	local l = math.max(0, luck or 0) * (cfg.PetRules.luckPerRarity or 1)
	local list, total = {}, 0
	for _, e in egg.pets do
		local def = cfg._petById[e.pet]
		if def then
			local step = Rules.rarityIndex(cfg, def.rarity) - 1
			local w = e.weight * (1 + l * step)
			table.insert(list, { pet = def, chance = w })
			total += w
		end
	end
	for _, o in list do
		o.chance /= total
	end
	return list
end

-- sorteio: r de 0 a 1 (Random:NextNumber())
function Rules.rollEgg(cfg, egg, luck: number?, r: number): string
	local odds = Rules.eggOdds(cfg, egg, luck)
	local acc = 0
	for _, o in odds do
		acc += o.chance
		if r < acc then
			return o.pet.id
		end
	end
	return odds[#odds].pet.id
end

-- o melhor ovo que o jogador pode abrir (mundo liberado): presente/ovo grátis
function Rules.bestEgg(cfg, data)
	local best = nil
	for _, egg in cfg.Eggs do
		if Rules.worldUnlocked(data, egg.world or 1) then
			if not best or egg.price > best.price then
				best = egg
			end
		end
	end
	return best
end

---------------------------------------------------------------------------
-- mundos
---------------------------------------------------------------------------

function Rules.worldUnlocked(data, index: number): boolean
	if index == 1 then
		return true
	end
	return data.Worlds ~= nil and data.Worlds[tostring(index)] == true
end

-- pode liberar o mundo agora? (ok, motivo: "owned" | "rebirths" | "previous" | "currency")
function Rules.canUnlockWorld(cfg, data, index: number): (boolean, string?)
	local world = cfg.Worlds[index]
	if not world then
		return false, "missing"
	end
	if Rules.worldUnlocked(data, index) then
		return false, "owned"
	end
	if not Rules.worldUnlocked(data, index - 1) then
		return false, "previous"
	end
	if (data.Rebirths or 0) < (world.rebirths or 0) then
		return false, "rebirths"
	end
	if (data.Currency or 0) < (world.price or 0) then
		return false, "currency"
	end
	return true, nil
end

function Rules.highestWorld(cfg, data): number
	local best = 1
	for i in cfg.Worlds do
		if Rules.worldUnlocked(data, i) then
			best = math.max(best, i)
		end
	end
	return best
end

---------------------------------------------------------------------------
-- torre de recorde
---------------------------------------------------------------------------

-- régua da torre: marks do Config (ou dezenas, se vazio), em ordem crescente
function Rules.towerMarks(cfg): { any }
	local marks = cfg.RecordTower.marks
	if marks and #marks > 0 then
		return marks
	end
	local out = {}
	for k = 1, 7 do
		table.insert(out, { value = 10 ^ k })
	end
	return out
end

-- 0 (chão) a 1 (topo): cada trecho entre duas marcas ocupa o mesmo pedaço, escala log dentro dele
function Rules.towerFrac(marks: { any }, v: number): number
	local n = #marks
	if n == 0 or v ~= v or v <= 0 then
		return 0
	end
	local lo = 0
	for i, mark in marks do
		local hi = mark.value
		if v < hi then
			local f
			if lo <= 0 then
				f = v / hi
			else
				f = math.log(v / lo) / math.log(hi / lo)
			end
			return math.clamp((i - 1 + f) / n, 0, 1)
		end
		lo = hi
	end
	return 1
end

---------------------------------------------------------------------------
-- nível e prêmios
---------------------------------------------------------------------------

function Rules.xpNeeded(cfg, level: number): number
	local q = cfg.Quests
	return math.max(1, math.floor(q.XP_BASE * level ^ q.XP_EXP))
end

-- prêmio "X segundos de ganho": ritmo médio do jogador ou o mínimo do mundo, o que for maior
function Rules.rewardAmount(cfg, data, seconds: number, rate: number, mods: Mods?): number
	local world = Rules.worldDef(cfg, data.World)
	local minimum = cfg.Rewards.minPerSecond
		* seconds
		* (if world then world.valueMult else 1)
		* Rules.rebirthCurrencyMult(cfg, data.Rebirths or 0)
		* (if mods then mods.currencyMult else 1)
	return math.floor(math.max(minimum, math.max(0, rate) * seconds))
end

-- média móvel do ritmo de ganho (moedas/s), atualizada 1x por segundo
function Rules.updateRate(cfg, rate: number, earnedThisSecond: number): number
	local h = math.max(1, cfg.Rewards.horizon)
	return rate + (earnedThisSecond - rate) / h
end

return Rules
