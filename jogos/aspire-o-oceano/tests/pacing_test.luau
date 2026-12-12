--!nocheck
--!nolint UnknownGlobal
-- Simulação de ritmo do Aspire o Oceano (lógica pura, com o Config e as Rules de verdade).
-- Um jogador "bom, mas humano" (85% de eficiência no segurar) faz viagens: aspira até encher o
-- tanque (ou a piscina esvaziar), pega o que aparece no fundo, anda até a bomba, vende e compra
-- (mundo novo > melhoria mais barata > ovo de vez em quando; renasce quando o próximo mundo pede).
-- Imprime a linha do tempo e confere as metas: meta nova a cada 1-2 min na primeira hora,
-- mundo 2 em ~10 min e mundo 5 em algumas horas.
local GameApi, Rules, Water = MODULES.GameApi, MODULES.Rules, MODULES.Water
local cfg = GameApi.resolve(MODULES.Config)
local W = cfg.Water

local EFFICIENCY = 0.85
local ACTION_TIME = cfg.HOLD_INTERVAL / EFFICIENCY
local WALK_DIST = 70 -- ida e volta da borda da água até a bomba (studs)
local SELL_OVERHEAD = 1.5
local PICK_TIME = 1.2 -- clicar numa coisa do fundo
local LIMIT = 8 * 3600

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
local gd = {}
local mods = Rules.mods(cfg, {}, {}, 0, nil)
local t = 0
local rate = 0 -- moedas/s (média, como o EarnRate da base)
local seed = 12345
local function rnd()
	seed = (seed * 48271) % 2147483647
	return seed / 2147483647
end

local events = {} -- { t, text, meta }
local function log(text: string, meta: boolean?)
	table.insert(events, { t = t, text = text, meta = meta ~= false })
end
local function clock(s: number): string
	s = math.floor(s)
	if s >= 3600 then
		return string.format("%dh%02d", s // 3600, (s % 3600) // 60)
	end
	return string.format("%d:%02d", s // 60, s % 60)
end
local function short(n: number): string
	local units = { "", "K", "M", "B", "T", "Qa" }
	local i = 1
	while n >= 1000 and i < #units do
		n /= 1000
		i += 1
	end
	return string.format(if n < 10 and i > 1 then "%.1f%s" else "%d%s", n, units[i])
end

local function reward(seconds: number, min: number?): number
	return math.max(min or 0, Rules.rewardAmount(cfg, data, seconds, rate, mods))
end

local worldReached = { [1] = 0 }
local drains = 0
local chests = 0
local lootCount = 0

-- pega o que aparece no fundo com a fração f
local function collect(f: number)
	local b = Water.state(gd, data.World)
	for _, s in Water.spots(cfg, data.World) do
		local key = tostring(s.index)
		if not b.g[key] and Water.exposed(s, f) then
			b.g[key] = true
			local def = Water.loot(cfg, s.kind)
			data.Currency += reward(def.seconds)
			t += PICK_TIME
			lootCount += 1
			if s.kind == "Chest" then
				chests += 1
				if def.pet and rnd() < def.pet then
					local egg = Rules.bestEgg(cfg, data)
					local id = Rules.rollEgg(cfg, egg, 0, rnd())
					table.insert(data.Pets, { id = id, u = data.NextUid, e = 0 })
					data.NextUid += 1
					data.Equipped = Rules.bestPets(cfg, data, 3)
				end
			end
		end
	end
end

-- uma viagem: aspira, pega o fundo, vende
local lastLps = 0 -- litros por segundo da última viagem (pra afinar o volume das bacias)
local function trip()
	local b = Water.state(gd, data.World)
	local volume = Water.volume(cfg, data.World, b.c)
	local gain = Rules.gainAmount(cfg, data, Rules.baseGain(cfg, data), mods)
	local cap = Rules.capacity(cfg, data, mods)
	local start = t
	while data.Resource < cap do
		local remaining = volume - b.d
		if remaining <= 0 then
			break
		end
		local amount = math.min(gain, cap - data.Resource, remaining)
		-- muitas ações iguais de uma vez (rápido)
		local n = math.max(1, math.floor(math.min(cap - data.Resource, remaining) / gain))
		if n > 1 then
			amount = gain * n
		end
		data.Resource += amount
		b.d += amount
		t += ACTION_TIME * n
		collect(Water.fraction(b.d, volume))
	end
	if b.d >= volume then
		-- esvaziou: prêmio, pega o resto e enche de novo
		collect(1)
		drains += 1
		data.Currency += reward(W.DRAIN_REWARD.seconds, W.DRAIN_REWARD.min)
		log(`esvaziou {cfg.Worlds[data.World].name} (#{b.c + 1}, {short(volume)} L)`)
		t += W.REFILL_AFTER_ALL
		b.d = 0
		b.c += 1
		b.g = {}
	end
	-- vende
	local speed = Rules.upgradeValue(cfg, data, "Flippers") or 16
	t += WALK_DIST / speed + SELL_OVERHEAD
	local earned = Rules.sellValue(cfg, data, math.floor(data.Resource), mods)
	data.Resource = 0
	data.Currency += earned
	local dt = math.max(1, t - start)
	lastLps = cap / dt
	rate += (earned / dt - rate) * math.min(1, dt / cfg.Rewards.horizon)
end

local function buy(): boolean
	-- mundo novo
	local nextWorld = Rules.highestWorld(cfg, data) + 1
	if cfg.Worlds[nextWorld] and Rules.canUnlockWorld(cfg, data, nextWorld) then
		data.Currency -= cfg.Worlds[nextWorld].price
		data.Worlds[tostring(nextWorld)] = true
		data.World = nextWorld
		worldReached[nextWorld] = t
		log(`>>> MUNDO {nextWorld} {cfg.Worlds[nextWorld].name} (chegou aspirando {short(lastLps)} L/s)`)
		return true
	end
	-- melhoria mais barata (bico, tanque, nadadeira)
	local best, bestN, bestPrice = nil, 0, math.huge
	for _, up in cfg.Upgrades do
		local nextDef, n = Rules.nextLevel(cfg, data, up.id)
		if nextDef and nextDef.price < bestPrice then
			best, bestN, bestPrice = up, n, nextDef.price
		end
	end
	if best and bestPrice <= data.Currency then
		data.Currency -= bestPrice
		data.Upgrades[best.id] = bestN
		log(`{best.id} {bestN} ({short(bestPrice)})`)
		return true
	end
	-- ovo do melhor mundo: quando sobra 4x o preço e tem menos de 8 pets
	local egg = Rules.bestEgg(cfg, data)
	if egg and #data.Pets < 8 and data.Currency >= egg.price * 4 then
		data.Currency -= egg.price
		local id = Rules.rollEgg(cfg, egg, 0, rnd())
		table.insert(data.Pets, { id = id, u = data.NextUid, e = 0 })
		data.NextUid += 1
		data.Equipped = Rules.bestPets(cfg, data, 3)
		log(`ovo {egg.id} -> {id} (pets x{string.format("%.2f", Rules.petsMult(cfg, data))})`)
		return true
	end
	return false
end

local lastBuy = 0
while t < LIMIT and not worldReached[#cfg.Worlds] do
	trip()
	while buy() do
		lastBuy = t
	end
	-- renasce: o próximo mundo pede rebirth (e dá pra pagar) ou travou faz 8 min
	local nextWorld = Rules.highestWorld(cfg, data) + 1
	local cost = Rules.rebirthCost(cfg, data.Rebirths)
	local def = cfg.Worlds[nextWorld]
	local needs = def and data.Rebirths < (def.rebirths or 0)
	if data.Currency >= cost and (needs or t - lastBuy > 480) then
		data.Rebirths += 1
		data.Currency = 0
		data.Resource = 0
		data.Upgrades = {}
		log(`*** REBIRTH {data.Rebirths} (custou {short(cost)})`)
		lastBuy = t
	end
end

-- linha do tempo (resumida depois da primeira hora)
print("---- ritmo do Aspire o Oceano (simulação) ----")
local gaps, maxGap, lastMeta, metas1h = {}, 0, 0, 0
for _, e in events do
	if e.t <= 3600 then
		local gap = e.t - lastMeta
		if e.meta then
			maxGap = math.max(maxGap, gap)
			table.insert(gaps, gap)
			metas1h += 1
			lastMeta = e.t
		end
	end
	if e.t <= 1800 or string.find(e.text, "MUNDO") or string.find(e.text, "REBIRTH") then
		print(string.format("%7s  %s", clock(e.t), e.text))
	end
end
local avg = 0
for _, g in gaps do
	avg += g
end
avg /= math.max(1, #gaps)
print(string.format("primeira hora: %d metas, intervalo médio %.0f s, maior %.0f s", metas1h, avg, maxGap))
for i, w in cfg.Worlds do
	print(string.format("mundo %d %-14s %s", i, w.name, if worldReached[i] then clock(worldReached[i]) else "não chegou"))
end
print(string.format("no fim: %s rebirths, %d esvaziadas, %d baús, %d coisas do fundo, pets x%.2f", data.Rebirths, drains, chests, lootCount, Rules.petsMult(cfg, data)))

-- só conta compra, mundo, esvaziada e rebirth: missão, presente, nível e as coisas do fundo
-- (uma a cada ~20 s) caem no meio desses intervalos no jogo de verdade
T.ok(maxGap <= 200, "meta grande a cada <= 3 min na primeira hora (maior intervalo " .. math.floor(maxGap) .. " s)")
T.ok(avg <= 90, "intervalo médio <= 1.5 min na primeira hora")
T.ok(worldReached[2] ~= nil and worldReached[2] >= 6 * 60 and worldReached[2] <= 15 * 60, "mundo 2 em ~10 min")
T.ok(worldReached[3] ~= nil and worldReached[3] <= 60 * 60, "mundo 3 na primeira hora")
T.ok(worldReached[5] ~= nil and worldReached[5] >= 2 * 3600 and worldReached[5] <= 5 * 3600, "mundo 5 em algumas horas")
T.done("aspire-o-oceano pacing")
