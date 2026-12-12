-- Ritmo do Cave a Praia: simula um jogador sem passes nem boosts cavando o próprio terreno
-- (escolhe a linha que rende mais moeda por segundo, vende com o balde cheio, compra o que
-- der, choca ovos, libera mundos e renasce quando o próximo mundo pede).
-- Confere: meta nova a cada 1-2 min na primeira hora, mundo 2 em ~10 min e o 5 em algumas horas.
-- Rode com PACE_LOG=1 no começo do arquivo pra ver a linha do tempo inteira.
local GameApi, Rules, DigRules = MODULES.GameApi, MODULES.Rules, MODULES.DigRules
local cfg = GameApi.resolve(MODULES.Config)
local D = cfg.Dig

local LOG = false
local SELL_TRIP = 7 -- s: botão SUBIR, vender no quiosque, botão MEU BURACO
local AIM = 0.15 -- s a mais por bloco (mirar, andar até o próximo)
local AREA_EFF = 6 -- escavadeira 3x3: blocos por golpe em média (bordas e buraco)
local LIMIT = 8 * 3600
local EGGS_PER_WORLD = 6

local rowBlocks = D.WIDTH * D.WIDTH
local depthMax = DigRules.depthMax(cfg)

local seed = 12345
local function rand(): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end

local data = {
	Currency = 0,
	Resource = 0,
	Upgrades = {},
	Pets = {},
	Equipped = {},
	Worlds = {},
	Rebirths = 0,
	World = 1,
	NextUid = 1,
}
local mods = Rules.mods(cfg, {}, {}, 0, nil)

local t = 0
local events = {} -- { t, text }
local function event(text: string)
	table.insert(events, { t = t, text = text })
	if LOG then
		print(string.format("%7.1f min  %s", t / 60, text))
	end
end

-- terreno: blocos que sobram em cada linha e até onde o poço já desceu
local remaining = {}
local shaft = 0
local function refill()
	for j = 1, depthMax do
		remaining[j] = rowBlocks
	end
	shaft = 0
end
refill()

local hatched = {}

local function unitCoins(): number
	return Rules.unitValue(cfg, data) * Rules.currencyMultiplier(cfg, data, mods)
end

-- segundos por bloco na linha j e moedas por bloco (areia vendida + tesouro médio)
local function rowStats(j: number): (number, number)
	local power = DigRules.power(cfg, data, false)
	local hits = DigRules.hits(DigRules.blockHp(cfg, data.World, j), power)
	local per = (hits / DigRules.rate(cfg, data) + AIM) / (if DigRules.area(cfg, data) > 1 then AREA_EFF else 1)
	local sand = DigRules.blockSand(cfg, j) * Rules.resourceMultiplier(cfg, data, mods)
	local coins = (sand + DigRules.expectedTreasureSand(cfg, data, j)) * unitCoins()
	return per, coins
end

local function bestRow(): number?
	local best, bestRate = nil, -1
	for j = 1, depthMax do
		if remaining[j] > 0 then
			local per, coins = rowStats(j)
			-- descer até lá custa o poço (um bloco por linha, que também rende)
			local reach = 0
			for r = shaft + 1, j - 1 do
				reach += rowStats(r)
			end
			local rate = coins / per / (1 + reach / (per * remaining[j]))
			if rate > bestRate then
				best, bestRate = j, rate
			end
		end
	end
	return best
end

local function sell()
	if data.Resource <= 0 then
		return
	end
	local speed = Rules.upgradeValue(cfg, data, "Sandals") or 16
	t += SELL_TRIP * 16 / speed
	data.Currency += Rules.sellValue(cfg, data, data.Resource, mods)
	data.Resource = 0
end

local function equipBest()
	data.Equipped = Rules.bestPets(cfg, data, Rules.equipMax(cfg, mods))
end

local function cheapestUpgrade(): (any, number?, number)
	local best, bestN, bestPrice = nil, nil, math.huge
	for _, up in cfg.Upgrades do
		local nextDef, n = Rules.nextLevel(cfg, data, up.id)
		if nextDef and nextDef.price < bestPrice then
			best, bestN, bestPrice = up, n, nextDef.price
		end
	end
	return best, bestN, bestPrice
end

local function buyStuff()
	while true do
		local nextWorld = Rules.highestWorld(cfg, data) + 1
		local w = cfg.Worlds[nextWorld]
		-- renasce quando o próximo mundo pede rebirth
		if w and (data.Rebirths or 0) < (w.rebirths or 0) and data.Currency >= Rules.rebirthCost(cfg, data.Rebirths) then
			data.Currency = 0
			data.Resource = 0
			local kept = {}
			for _, id in cfg.Rebirth.keepUpgrades do
				kept[id] = data.Upgrades[id]
			end
			data.Upgrades = kept
			data.Rebirths += 1
			refill()
			event("REBIRTH " .. data.Rebirths)
			continue
		end
		if w and Rules.canUnlockWorld(cfg, data, nextWorld) then
			data.Currency -= w.price
			data.Worlds[tostring(nextWorld)] = true
			data.World = nextWorld
			refill()
			event("MUNDO " .. nextWorld .. " " .. w.name)
			continue
		end
		local up, n, price = cheapestUpgrade()
		local egg = Rules.bestEgg(cfg, data)
		local eggOk = egg and (hatched[egg.id] or 0) < EGGS_PER_WORLD and egg.price <= data.Currency
			and (egg.price <= price * 0.6 or up == nil)
		if eggOk then
			data.Currency -= egg.price
			hatched[egg.id] = (hatched[egg.id] or 0) + 1
			local id = Rules.rollEgg(cfg, egg, 0, rand())
			table.insert(data.Pets, { id = id, u = data.NextUid, e = 0 })
			data.NextUid += 1
			equipBest()
			event("ovo " .. egg.id .. " -> " .. id)
			continue
		end
		if up and price <= data.Currency then
			data.Currency -= price
			data.Upgrades[up.id] = n
			event(up.id .. " " .. (up.levels[n].name or tostring(n)))
			continue
		end
		break
	end
end

local worldAt = {}
local rebirthAt = {}
local blocks = 0
while t < LIMIT do
	local j = bestRow()
	if not j then
		refill()
		t += 3
		continue
	end
	-- desce o poço até a linha escolhida
	local target = j
	if shaft < j - 1 then
		target = shaft + 1
	end
	local per = rowStats(target)
	local n = math.min(if DigRules.area(cfg, data) > 1 then AREA_EFF else 1, remaining[target])
	t += per * n
	remaining[target] -= n
	if target > shaft then
		shaft = target
	end
	blocks += n
	local sand = n * DigRules.blockSand(cfg, target) * Rules.resourceMultiplier(cfg, data, mods)
	local cap = Rules.capacity(cfg, data, mods)
	data.Resource = math.min(cap, data.Resource + sand)
	data.Currency += math.floor(n * DigRules.expectedTreasureSand(cfg, data, target) * unitCoins())
	if data.Resource >= cap then
		sell()
		local before = data.World
		local rb = data.Rebirths
		buyStuff()
		if data.World ~= before and not worldAt[data.World] then
			worldAt[data.World] = t
		end
		if data.Rebirths ~= rb then
			rebirthAt[data.Rebirths] = t
		end
	end
	if worldAt[#cfg.Worlds] then
		break
	end
end

-- relatório
local function mins(x: number?): string
	return if x then string.format("%.1f min", x / 60) else "não chegou"
end
print("== ritmo do Cave a Praia (sem passes, sem boosts, sem prêmios de missão) ==")
for i = 2, #cfg.Worlds do
	print(string.format("  mundo %d %-15s %s", i, cfg.Worlds[i].name, mins(worldAt[i])))
end
for r = 1, 10 do
	if rebirthAt[r] then
		print(string.format("  rebirth %d             %s", r, mins(rebirthAt[r])))
	end
end
local maxGap, sumGap, nGap, last = 0, 0, 0, 0
local firstHour = 0
for _, e in events do
	if e.t <= 3600 then
		local gap = e.t - last
		maxGap = math.max(maxGap, gap)
		if gap > 120 then
			print(string.format("  intervalo grande: %.0f s antes de %s (%.1f min)", gap, e.text, e.t / 60))
		end
		sumGap += gap
		nGap += 1
		last = e.t
		firstHour += 1
	end
end
print(string.format("  1ª hora: %d metas, intervalo médio %.0f s, maior %.0f s", firstHour, sumGap / math.max(1, nGap), maxGap))
print(string.format("  blocos cavados até o fim: %d, tempo simulado %s", blocks, mins(t)))
-- primeiros minutos (o que o jogador sente logo de cara)
local shown = 0
for _, e in events do
	if shown < 14 then
		print(string.format("    %5.1f min  %s", e.t / 60, e.text))
		shown += 1
	end
end

T.ok(worldAt[2] ~= nil and worldAt[2] >= 5 * 60 and worldAt[2] <= 15 * 60, "mundo 2 em ~10 min (" .. mins(worldAt[2]) .. ")")
T.ok(worldAt[5] ~= nil and worldAt[5] >= 90 * 60 and worldAt[5] <= 6 * 3600, "mundo 5 em algumas horas (" .. mins(worldAt[5]) .. ")")
T.ok(maxGap <= 150, "1ª hora sem buraco de mais de 2,5 min entre metas (" .. math.floor(maxGap) .. " s)")
T.ok(firstHour >= 30, "1ª hora com 30+ metas (" .. firstHour .. ")")
T.done("ritmo cave-a-praia")
