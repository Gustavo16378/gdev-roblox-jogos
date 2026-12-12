-- Rules: multiplicadores, mochila, rebirth, chances de ovo e evolução (com o Config do _modelo).
local GameApi, Rules, Mutations = MODULES.GameApi, MODULES.Rules, MODULES.Mutations
local cfg = GameApi.resolve(MODULES.Config)

local function newData()
	return {
		Currency = 0,
		Resource = 0,
		Upgrades = {},
		Pets = {},
		Equipped = {},
		Worlds = {},
		Rebirths = 0,
		World = 1,
	}
end
local noMods = Rules.mods(cfg, {}, {}, 0, nil)

-- melhorias
do
	local d = newData()
	T.eq(Rules.upgradeLevel(d, "Pickaxe"), 1, "nível inicial")
	T.eq(Rules.baseGain(cfg, d), 1, "ganho base")
	T.eq(Rules.capacity(cfg, d, noMods), 15, "mochila inicial")
	d.Upgrades.Pickaxe = 2
	T.eq(Rules.baseGain(cfg, d), 2, "picareta nível 2")
	local nextDef, n = Rules.nextLevel(cfg, d, "Pickaxe")
	T.eq(n, 3, "próximo nível")
	T.eq(nextDef.price, 120, "preço nível 3 (40 x 3)")
	d.Upgrades.Pickaxe = 8
	T.eq(Rules.nextLevel(cfg, d, "Pickaxe"), nil, "máximo")
	d.Upgrades.Pickaxe = 99
	T.eq(Rules.upgradeValue(cfg, d, "Pickaxe"), cfg._upgradeById.Pickaxe.levels[8].value, "nível acima do máx trava no último")
	-- níveis gerados sempre crescem
	local levels = GameApi.levels(10, 25, 2.6, 1, 1.05)
	for i = 2, #levels do
		T.ok(levels[i].value > levels[i - 1].value, "valor cresce " .. i)
		T.ok(levels[i].price >= levels[i - 1].price, "preço cresce " .. i)
	end
	T.eq(levels[1].price, 0, "nível 1 grátis")
end

-- passes, boosts e mochila
do
	local d = newData()
	local mods = Rules.mods(cfg, { VIP = true, BigBackpack = true }, { x2Currency = 100, luck = 5 }, 50, nil)
	T.near(mods.currencyMult, 3, 1e-9, "VIP 1.5 x boost 2")
	T.eq(mods.capacityMult, 2, "mochila 2x")
	T.eq(mods.luck, 0, "boost de sorte vencido não conta")
	T.eq(Rules.capacity(cfg, d, mods), 30, "mochila com passe")
	d.Resource = 25
	T.eq(Rules.fit(cfg, d, 10, mods), 5, "cabe só o que sobra")
	local inf = Rules.mods(cfg, {}, { infinite = 999 }, 0, nil)
	T.eq(Rules.fit(cfg, d, 1000, inf), 1000, "mochila infinita")
	local event = Rules.mods(cfg, {}, {}, 0, { currencyMult = 1.25 })
	T.eq(event.currencyMult, 1.25, "evento")
end

-- rebirth
do
	T.eq(Rules.rebirthCost(cfg, 0), 8000, "1º rebirth")
	T.eq(Rules.rebirthCost(cfg, 2), 72000, "3º rebirth (x3 x3)")
	T.eq(Rules.rebirthCurrencyMult(cfg, 0), 1, "sem rebirth")
	T.eq(Rules.rebirthCurrencyMult(cfg, 3), 2.5, "3 rebirths = +150%")
	T.eq(Rules.rebirthResourceMult(cfg, 4), 2, "4 rebirths = +100% recurso")
end

-- pets, evolução e multiplicadores
do
	local d = newData()
	d.Pets = {
		{ id = "PebblePup", u = 1, e = 0 },
		{ id = "CrystalCat", u = 2, e = 0 },
		{ id = "PebblePup", u = 3, e = 1 },
		{ id = "PebblePup", u = 4, e = 0 },
		{ id = "PebblePup", u = 5, e = 0 },
	}
	T.near(Rules.petsMult(cfg, d), 1, 1e-9, "nenhum equipado")
	d.Equipped = { 1, 2 }
	T.near(Rules.petsMult(cfg, d), 1.2, 1e-9, "+5% +15%")
	d.Equipped = { 3 }
	T.near(Rules.petsMult(cfg, d), 1.2, 1e-9, "Golden = bonus x4")
	T.eq(Rules.petName(cfg, d.Pets[3]), "Golden Pebble Pup", "nome com tier")
	T.ok(Rules.canEvolve(cfg, d, d.Pets[1]), "3 iguais evoluem")
	T.ok(not Rules.canEvolve(cfg, d, d.Pets[2]), "1 só não evolui")
	T.ok(not Rules.canEvolve(cfg, d, { id = "PebblePup", u = 9, e = #cfg.PetRules.tiers }), "tier máximo não evolui")
	local best = Rules.bestPets(cfg, d, 2)
	T.eq(best[1], 3, "melhor: o Golden")
	T.eq(best[2], 2, "segundo: o Cat")
	-- mutação multiplica o pet
	local frozen = { id = "PebblePup", u = 10, e = 0, m = "Frozen" }
	T.near(Rules.petPower(cfg, frozen), 0.05 * 1.4, 1e-9, "Frozen x1.4")
	-- target resource: pets multiplicam recurso, não moeda
	d.Equipped = { 1, 2 }
	d.Rebirths = 2
	local mods = Rules.mods(cfg, { DoubleResource = true }, {}, 0, nil)
	T.near(Rules.resourceMultiplier(cfg, d, mods), 1.5 * 1.2 * 2, 1e-9, "recurso: rebirth x pets x passe")
	T.near(Rules.currencyMultiplier(cfg, d, mods), 2, 1e-9, "moeda: só rebirth")
	T.near(Rules.gainAmount(cfg, d, 10, mods), 36, 1e-9, "ganho de uma ação (10 x 3.6)")
end

-- venda
do
	local d = newData()
	T.eq(Rules.sellValue(cfg, d, 10, noMods), 10, "mundo 1")
	d.World = 2
	T.eq(Rules.sellValue(cfg, d, 10, noMods), 30, "deserto x3")
	d.Rebirths = 1
	T.eq(Rules.sellValue(cfg, d, 10, Rules.mods(cfg, { VIP = true }, {}, 0, nil)), 67, "x3 x1.5 x1.5 = 67.5 -> 67")
end

-- ovos: chances somam 1, sorte puxa pras raras, sorteio respeita os limites
do
	local egg = cfg._eggById.RockEgg
	local odds = Rules.eggOdds(cfg, egg, 0)
	local sum = 0
	for _, o in odds do
		sum += o.chance
	end
	T.near(sum, 1, 1e-9, "soma 1")
	T.near(odds[1].chance, 0.75, 1e-9, "comum 75%")
	T.near(odds[3].chance, 0.02, 1e-9, "lendário 2%")
	local lucky = Rules.eggOdds(cfg, egg, 1)
	T.ok(lucky[3].chance > odds[3].chance, "sorte aumenta o lendário")
	T.ok(lucky[1].chance < odds[1].chance, "sorte diminui o comum")
	sum = 0
	for _, o in lucky do
		sum += o.chance
	end
	T.near(sum, 1, 1e-9, "soma 1 com sorte")
	T.eq(Rules.rollEgg(cfg, egg, 0, 0), "PebblePup", "r=0")
	T.eq(Rules.rollEgg(cfg, egg, 0, 0.7499), "PebblePup", "r<0.75")
	T.eq(Rules.rollEgg(cfg, egg, 0, 0.75), "CrystalCat", "r=0.75")
	T.eq(Rules.rollEgg(cfg, egg, 0, 0.9999), "LavaLlama", "r~1")
	-- simulação: 20 mil ovos batem com as chances
	local rng = Random and Random.new and Random.new(7)
	local seed = 12345
	local function nextNumber()
		if rng and rng.NextNumber then
			return rng:NextNumber()
		end
		seed = (seed * 1103515245 + 12345) % 2147483648
		return seed / 2147483648
	end
	local counts = {}
	for _ = 1, 20000 do
		local id = Rules.rollEgg(cfg, egg, 0, nextNumber())
		counts[id] = (counts[id] or 0) + 1
	end
	T.near(counts.PebblePup / 20000, 0.75, 0.02, "simulação comum")
	T.near((counts.LavaLlama or 0) / 20000, 0.02, 0.006, "simulação lendário")
end

-- mundos
do
	local d = newData()
	T.ok(Rules.worldUnlocked(d, 1), "mundo 1 sempre")
	local ok, why = Rules.canUnlockWorld(cfg, d, 2)
	T.ok(not ok and why == "currency", "sem moeda")
	d.Currency = 2500
	ok = Rules.canUnlockWorld(cfg, d, 2)
	T.ok(ok, "com moeda")
	d.Worlds["2"] = true
	ok, why = Rules.canUnlockWorld(cfg, d, 2)
	T.ok(not ok and why == "owned", "já tem")
	T.eq(Rules.highestWorld(cfg, d), 2, "mais alto")
	T.eq(Rules.bestEgg(cfg, d).id, "RockEgg", "melhor ovo")
end

-- prêmio em segundos e ritmo
do
	local d = newData()
	T.eq(Rules.rewardAmount(cfg, d, 60, 0, noMods), 120, "mínimo: 2/s x 60")
	T.eq(Rules.rewardAmount(cfg, d, 60, 10, noMods), 600, "ritmo 10/s")
	local rate = 0
	for _ = 1, 600 do
		rate = Rules.updateRate(cfg, rate, 5)
	end
	T.near(rate, 5, 0.2, "média móvel converge")
	T.eq(Rules.xpNeeded(cfg, 1), 20, "xp nível 1")
	T.ok(Rules.xpNeeded(cfg, 10) > Rules.xpNeeded(cfg, 9), "xp cresce")
end

-- mutações: chances, teto e "1 em N"
do
	local types = Mutations.typeChances(0, nil, 0)
	local total = 0
	for _, o in types do
		total += o.chance
	end
	T.ok(total <= Mutations.MAX_LAYER_CHANCE + 1e-9, "teto da camada")
	T.near(Mutations.mult("Frozen", "Huge"), 1.4 * 1.3, 1e-9, "camadas multiplicam")
	T.eq(Mutations.mult(nil, nil), 1, "sem mutação")
	T.eq(Mutations.mult("Inventada", nil), 1, "id desconhecido")
	T.eq(Mutations.formatOneIn(4000), "4,000", "1 em 4000")
	T.eq(Mutations.header(5000), "Insane luck!", "cabeçalho")
	local opts = Mutations.rerollOptions("Electric", 0)
	T.eq(#opts, 1, "rerrolar só melhora")
	T.eq(opts[1].def.id, "Cosmic", "só sobra o Cosmic")
	local christmas = Mutations.seasonalChance(nil, os.time({ year = 2026, month = 12, day = 25, hour = 12 }))
	T.ok(christmas > 0, "Natal ativo em 25/12")
	T.eq(Mutations.seasonalChance(nil, os.time({ year = 2027, month = 3, day = 1, hour = 12 })), 0, "fora do Natal")
end

-- torre de recorde
do
	local marks = { { value = 100 }, { value = 1000 }, { value = 10000 } }
	T.eq(Rules.towerFrac(marks, 0), 0, "chão")
	T.near(Rules.towerFrac(marks, 50), 1 / 6, 1e-9, "metade do 1º trecho (linear)")
	T.near(Rules.towerFrac(marks, 100), 1 / 3, 1e-9, "1ª marca")
	T.near(Rules.towerFrac(marks, math.sqrt(100 * 1000)), 0.5, 1e-9, "log no meio do 2º trecho")
	T.eq(Rules.towerFrac(marks, 1e9), 1, "acima do topo")
	T.eq(#Rules.towerMarks(cfg), 5, "marcas do _modelo")
end

T.done("rules")
