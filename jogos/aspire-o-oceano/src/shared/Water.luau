--[[
	Water: as contas do corpo d'água de cada mundo, em lógica pura (servidor, cliente e testes).

	Cada mundo tem uma "bacia" (piscina, lago, oceano) com o fundo em degraus: o raso fica no sul
	(perto do spawn) e o fundo mais fundo no norte. O nível é POR JOGADOR: cada um esvazia a sua
	(o cliente desenha a água na altura dele) e o progresso fica salvo.

	Nível: f = litros aspirados / volume (0 = cheia, 1 = vazia). Altura da água = top - f x (top - deep).
	Cada degrau do fundo aparece quando a água passa abaixo dele; as coisas do fundo (conchas,
	peixes, ostras, baús) ficam nos degraus e só dá pra pegar depois que aparecem.
	Esvaziou: prêmio, um tempo pra pegar o tesouro e enche de novo (um pouco mais cheia a cada vez).

	cfg = Config resolvido (Config.Water.Worlds[w] = def da bacia).
]]

local Water = {}

Water.EPS = 1e-6

export type Strip = { z0: number, z1: number, h: number }
export type Spot = { index: number, kind: string, x: number, z: number, h: number, t: number }
export type Basin = {
	w: number,
	size: { x: number, z: number },
	top: number,
	deep: number,
	shallow: number,
	strips: { Strip },
}

local basinCache: { [any]: { [number]: Basin } } = {}
local spotCache: { [any]: { [number]: { Spot } } } = {}

function Water.def(cfg, w: number)
	local list = cfg.Water.Worlds
	return list[w] or list[#list]
end

-- geometria da bacia (coordenadas relativas ao centro da bacia; z negativo = norte = fundo)
function Water.basin(cfg, w: number): Basin
	basinCache[cfg] = basinCache[cfg] or {}
	local cached = basinCache[cfg][w]
	if cached then
		return cached
	end
	local def = Water.def(cfg, w)
	local sx, sz = def.size[1], def.size[2]
	local n = def.strips
	local strips = {}
	for i = 1, n do
		-- i = 1 é o raso (sul, z positivo), i = n é o fundo (norte)
		local z0 = sz / 2 - (i - 1) * sz / n
		local z1 = sz / 2 - i * sz / n
		local h = def.shallow + (def.deep - def.shallow) * (i - 1) / math.max(1, n - 1)
		table.insert(strips, { z0 = z0, z1 = z1, h = h })
	end
	local basin = {
		w = w,
		size = { x = sx, z = sz },
		top = def.top,
		deep = def.deep,
		shallow = def.shallow,
		strips = strips,
	}
	basinCache[cfg][w] = basin
	return basin
end

-- centro da bacia no mapa (o mundo w fica em x = (w - 1) x WORLD_GAP; borda rasa em z = BASIN_SOUTH)
function Water.center(cfg, w: number): Vector3
	local basin = Water.basin(cfg, w)
	return Vector3.new((w - 1) * cfg.Water.WORLD_GAP, 0, cfg.Water.BASIN_SOUTH - basin.size.z / 2)
end

-- distância horizontal de (x, z) até a água do mundo w (0 = em cima da água)
function Water.distance(cfg, w: number, x: number, z: number): number
	local basin = Water.basin(cfg, w)
	local c = Water.center(cfg, w)
	local dx = math.max(0, math.abs(x - c.X) - basin.size.x / 2)
	local dz = math.max(0, math.abs(z - c.Z) - basin.size.z / 2)
	return math.sqrt(dx * dx + dz * dz)
end

-- altura do fundo embaixo de um ponto (z no mapa); nil fora da bacia
function Water.floorAt(cfg, w: number, z: number): number?
	local basin = Water.basin(cfg, w)
	local rz = z - Water.center(cfg, w).Z
	for _, strip in basin.strips do
		if rz <= math.max(strip.z0, strip.z1) and rz >= math.min(strip.z0, strip.z1) then
			return strip.h
		end
	end
	return nil
end

-- volume da bacia na enchida número cycles (0 = primeira). Cresce um pouco a cada vez, com teto.
function Water.volume(cfg, w: number, cycles: number?): number
	local def = Water.def(cfg, w)
	local c = math.clamp(math.floor(cycles or 0), 0, cfg.Water.GROWTH_CAP)
	return math.floor(def.volume * cfg.Water.GROWTH ^ c)
end

-- fração esvaziada (0 = cheia, 1 = vazia)
function Water.fraction(drained: number, volume: number): number
	if volume <= 0 then
		return 1
	end
	return math.clamp(drained / volume, 0, 1)
end

-- altura da superfície da água (relativa ao chão do mapa) com a fração f
function Water.surface(basin: Basin, f: number): number
	return basin.top - math.clamp(f, 0, 1) * (basin.top - basin.deep)
end

-- fração em que um ponto do fundo na altura h aparece (a água fica abaixo dele)
function Water.revealAt(basin: Basin, h: number): number
	return math.clamp((basin.top - h) / (basin.top - basin.deep), 0, 1)
end

-- gerador determinístico (servidor e cliente geram os mesmos lugares sem combinar nada)
local function lcg(seed: number)
	local s = seed % 2147483647
	if s <= 0 then
		s += 2147483646
	end
	return function(): number
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end

-- o que fica em cada degrau: raso = conchas e estrelas, meio = búzio e peixe, fundo = ostra, último = baú
local function kindFor(cfg, i: number, n: number, k: number, r: number): string
	local tiers = cfg.Water.LootByDepth
	local depth = (i - 1) / math.max(1, n - 1) -- 0 raso .. 1 fundo
	local list = tiers[math.clamp(math.floor(depth * (#tiers - 1) + 0.5) + 1, 1, #tiers)]
	return list[math.clamp(math.floor(r * #list) + 1, 1, #list)] or list[1]
end

-- as coisas do fundo de um mundo (sempre as mesmas): { index, kind, x, z, h, t }
function Water.spots(cfg, w: number): { Spot }
	spotCache[cfg] = spotCache[cfg] or {}
	local cached = spotCache[cfg][w]
	if cached then
		return cached
	end
	local def = Water.def(cfg, w)
	local basin = Water.basin(cfg, w)
	local rnd = lcg(1000 + w * 7919)
	local list = {}
	local n = #basin.strips
	local margin = 3
	for i, strip in basin.strips do
		local count = def.lootPerStrip
		local extraChest = def.midChest and i == math.ceil(n / 2)
		for k = 1, count + (if i == n then 1 else 0) + (if extraChest then 1 else 0) do
			local kind
			if (i == n and k == count + 1) or (extraChest and k == count + 1) then
				kind = "Chest"
			else
				kind = kindFor(cfg, i, n, k, rnd())
			end
			-- espalha no x em faixas (não amontoa) e sorteia dentro da faixa
			local lanes = count + 2
			local lane = (k - 1 + i) % lanes
			local x0 = -basin.size.x / 2 + margin
			local laneW = (basin.size.x - 2 * margin) / lanes
			local x = x0 + laneW * (lane + 0.2 + 0.6 * rnd())
			if kind == "Chest" then
				x = (rnd() - 0.5) * basin.size.x * 0.4
			end
			local zLo, zHi = math.min(strip.z0, strip.z1) + 1.6, math.max(strip.z0, strip.z1) - 1.6
			local z = zLo + (zHi - zLo) * rnd()
			table.insert(list, {
				index = #list + 1,
				kind = kind,
				x = x,
				z = z,
				h = strip.h,
				t = Water.revealAt(basin, strip.h),
			})
		end
	end
	spotCache[cfg][w] = list
	return list
end

-- já dá pra pegar? (a água baixou até o degrau)
function Water.exposed(spot: Spot, f: number): boolean
	return f + Water.EPS >= spot.t
end

-- próxima coisa a aparecer (pra barra "próximo tesouro em X%"): fração ou nil
function Water.nextReveal(cfg, w: number, f: number): (number?, string?)
	local best, kind = nil, nil
	for _, s in Water.spots(cfg, w) do
		if s.t > f + Water.EPS and (not best or s.t < best) then
			best, kind = s.t, s.kind
		end
	end
	return best, kind
end

-- prêmio de cada coisa do fundo: segundos de ganho (Core.rewardCurrency) e chance de pet
function Water.loot(cfg, kind: string)
	return cfg.Water.Loot[kind] or { seconds = 3 }
end

-- estado salvo de uma bacia (data.Game.B[tostring(w)]): d = litros, c = enchidas, g = pegos, e = vazia desde
function Water.state(gd, w: number)
	gd.B = gd.B or {}
	local key = tostring(w)
	local b = gd.B[key]
	if type(b) ~= "table" then
		b = { d = 0, c = 0, g = {} }
		gd.B[key] = b
	end
	b.d = tonumber(b.d) or 0
	b.c = tonumber(b.c) or 0
	if type(b.g) ~= "table" then
		b.g = {}
	end
	return b
end

-- todas as coisas do fundo já pegas nessa enchida?
function Water.allCollected(cfg, w: number, b): boolean
	for _, s in Water.spots(cfg, w) do
		if not b.g[tostring(s.index)] then
			return false
		end
	end
	return true
end

return Water
