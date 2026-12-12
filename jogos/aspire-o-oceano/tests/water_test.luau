--!nocheck
--!nolint UnknownGlobal
-- Water: bacias, nível, coisas do fundo e enchidas (lógica pura do Aspire o Oceano).
local GameApi, Water = MODULES.GameApi, MODULES.Water
local cfg = GameApi.resolve(MODULES.Config)

T.eq(#cfg.Water.Worlds, #cfg.Worlds, "uma bacia por mundo")

for w in cfg.Worlds do
	local basin = Water.basin(cfg, w)
	T.ok(basin.top > basin.shallow and basin.shallow > basin.deep, "alturas em ordem no mundo " .. w)
	-- degraus descem do raso pro fundo e dá pra subir pulando (pulo do Roblox ~7 studs)
	for i = 2, #basin.strips do
		local dh = basin.strips[i - 1].h - basin.strips[i].h
		T.ok(dh > 0 and dh <= 4.5, "degrau " .. i .. " do mundo " .. w .. " pulável (" .. dh .. ")")
	end
	T.ok(basin.top - basin.strips[1].h <= 4.5, "da borda pro primeiro degrau dá pra pular no mundo " .. w)

	-- coisas do fundo: sempre as mesmas, dentro da bacia, baú no degrau mais fundo
	local spots = Water.spots(cfg, w)
	local again = Water.spots(cfg, w)
	T.eq(spots, again, "mesma lista (cache)")
	T.ok(#spots >= 8, "pelo menos 8 coisas no fundo do mundo " .. w)
	local chestDeep = false
	local seen = {}
	for _, s in spots do
		T.ok(math.abs(s.x) <= basin.size.x / 2 and math.abs(s.z) <= basin.size.z / 2, "dentro da bacia")
		T.ok(s.t > 0 and s.t <= 1, "aparece entre 0 e 100%")
		T.ok(cfg.Water.Loot[s.kind] ~= nil, "tipo conhecido " .. s.kind)
		T.ok(not seen[s.index], "índice único")
		seen[s.index] = true
		if s.kind == "Chest" and s.h == basin.deep then
			chestDeep = true
		end
		T.ok(not Water.exposed(s, 0), "nada aparece com a bacia cheia")
		T.ok(Water.exposed(s, 1), "tudo aparece com a bacia vazia")
	end
	T.ok(chestDeep, "baú no fundo do mundo " .. w)

	-- a superfície desce do topo até o fundo
	T.near(Water.surface(basin, 0), basin.top, 1e-9, "cheia")
	T.near(Water.surface(basin, 1), basin.deep, 1e-9, "vazia")
	T.ok(Water.surface(basin, 0.5) < basin.top and Water.surface(basin, 0.5) > basin.deep, "meio")

	-- a primeira coisa aparece cedo (a água baixando tem que dar prêmio logo)
	local first = Water.nextReveal(cfg, w, 0)
	T.ok(first ~= nil and first <= 0.2, "primeira coisa aparece até 20% no mundo " .. w)
end

-- volume cresce a cada enchida e para no teto
local v0, v1 = Water.volume(cfg, 1, 0), Water.volume(cfg, 1, 1)
T.ok(v1 > v0, "enchida seguinte maior")
T.eq(Water.volume(cfg, 1, 999), Water.volume(cfg, 1, cfg.Water.GROWTH_CAP), "teto de crescimento")
T.eq(Water.fraction(0, 100), 0, "fração cheia")
T.eq(Water.fraction(150, 100), 1, "fração não passa de 1")

-- estado salvo: cria e conserta o que vier estranho do DataStore
local gd = { B = { ["2"] = { d = "12", g = "x" } } }
local b1 = Water.state(gd, 1)
T.eq(b1.d, 0, "bacia nova começa cheia")
local b2 = Water.state(gd, 2)
T.eq(b2.d, 12, "número salvo como texto vira número")
T.eq(type(b2.g), "table", "lista de pegos consertada")
T.ok(not Water.allCollected(cfg, 1, b1), "nada pego ainda")
for _, s in Water.spots(cfg, 1) do
	b1.g[tostring(s.index)] = true
end
T.ok(Water.allCollected(cfg, 1, b1), "tudo pego")

T.done("aspire-o-oceano water")
