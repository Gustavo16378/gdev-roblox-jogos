--[[
	Mutations: variantes raras que podem vir junto com o pet que sai do ovo.
	Duas camadas independentes, as duas podem vir juntas e os multiplicadores multiplicam:
	  - TIPO (campo `m` no pet salvo): Lucky, Frozen, Electric, Cosmic e a de evento (Christmas)
	  - TAMANHO (campo `sz`): Big, Huge, Giant (o pet fica maior quando segue o jogador)
	Nomes não colidem com os tiers de evolução (Golden, Rainbow), que ficam no campo `e`.
	Save antigo não tem `m`/`sz`: vale como sem mutação. Id desconhecido também (nada quebra
	se uma mutação for tirada daqui depois).

	chance = chance base por pet chocado (antes da sorte). A sorte do jogador multiplica cada chance
	por 1 + sorte * LUCK_BOOST. Mais rara = multiplicador maior. O "1 em N" que aparece na tela
	sai da chance (Format.oneIn).

	O jogo pode trocar qualquer tabela daqui em Config.Mutations (TYPES, SIZES, SEASONAL, HEADERS,
	LUCK_BOOST...): o GameApi chama Mutations.configure. SEASONAL = false desliga o evento.
	Lógica pura (sem serviços): servidor, cliente e testes usam igual.
]]

local Format = require(script.Parent.Format)

local Mutations = {}

-- sorte multiplica a chance de cada mutação por (1 + sorte * LUCK_BOOST).
-- Sorte ~1.5 (bota boa + PERFECT) = chances x1.2; com os passes de sorte (~5) = x1.75
Mutations.LUCK_BOOST = 0.15
-- teto da soma das chances de uma camada (nunca mais da metade dos pets com mutação)
Mutations.MAX_LAYER_CHANCE = 0.5
-- teto do tamanho do modelo (evolução x tamanho), pro Rainbow Giant não engolir a tela
Mutations.MAX_SCALE = 2.2
-- textura das faísquinhas (vazio = sem partícula, só luz e brilho)
Mutations.SPARK_TEXTURE = ""

export type Def = {
	id: string,
	name: string,
	icon: string,
	chance: number,
	mult: number,
	color: Color3,
	tint: number?, -- quanto puxa a cor do pet pra cor da mutação (0 a 1)
	scale: number?, -- só tamanho
	thumbZoom: number?, -- só tamanho: fotinha 3D mais perto
	seasonal: boolean?,
}

-- TIPO, do mais comum pro mais raro. ~1 em 25 pets ganha alguma (4%).
-- Lucky 1/30 x1.15 · Frozen 1/120 x1.4 · Electric 1/500 x1.8 · Cosmic 1/4000 x3
Mutations.TYPES = {
	{
		id = "Lucky",
		name = "Lucky",
		icon = "🍀",
		chance = 1 / 30,
		mult = 1.15,
		color = Color3.fromRGB(80, 230, 110),
		tint = 0.25,
	},
	{
		id = "Frozen",
		name = "Frozen",
		icon = "❄️",
		chance = 1 / 120,
		mult = 1.4,
		color = Color3.fromRGB(140, 220, 255),
		tint = 0.45,
	},
	{
		id = "Electric",
		name = "Electric",
		icon = "⚡",
		chance = 1 / 500,
		mult = 1.8,
		color = Color3.fromRGB(255, 230, 60),
		tint = 0.3,
	},
	{
		id = "Cosmic",
		name = "Cosmic",
		icon = "🌌",
		chance = 1 / 4000,
		mult = 3,
		color = Color3.fromRGB(170, 90, 255),
		tint = 0.4,
	},
} :: { Def }

-- TAMANHO, do mais comum pro mais raro. Big 1/20 x1.1 · Huge 1/100 x1.3 · Giant 1/1500 x2
Mutations.SIZES = {
	{
		id = "Big",
		name = "Big",
		icon = "🔼",
		chance = 1 / 20,
		mult = 1.1,
		scale = 1.15,
		thumbZoom = 1.04,
		color = Color3.fromRGB(90, 190, 255),
	},
	{
		id = "Huge",
		name = "Huge",
		icon = "⏫",
		chance = 1 / 100,
		mult = 1.3,
		scale = 1.35,
		thumbZoom = 1.08,
		color = Color3.fromRGB(255, 160, 60),
	},
	{
		id = "Giant",
		name = "Giant",
		icon = "🗻",
		chance = 1 / 1500,
		mult = 2,
		scale = 1.7,
		thumbZoom = 1.12,
		color = Color3.fromRGB(255, 80, 120),
	},
} :: { Def }

--[[
	Mutação de evento (camada de TIPO). Só rola quando:
	  - a data está entre from e to (UTC), com chance `chance`; ou
	  - o evento de clima ativo (ReplicatedStorage EventId) está em eventIds, com `eventChance`
	    (o jogo liga um evento com Core.setEvent; o de Natal usa o id "Christmas").
	SEASONAL = false (no Config.Mutations) desliga. Depois de `to` ela para de cair sozinha,
	quem já tem continua tendo.
]]
Mutations.SEASONAL = {
	id = "Christmas",
	name = "Christmas",
	icon = "🎄",
	chance = 1 / 25, -- 4% dos pets no período de Natal
	eventChance = 0.35, -- 35% durante um evento de Natal (como na referência)
	eventIds = { "Christmas" },
	from = { year = 2026, month = 12, day = 1 },
	to = { year = 2027, month = 1, day = 6 }, -- vale até o fim do dia 6/1
	mult = 2,
	color = Color3.fromRGB(255, 255, 255),
	tint = 0.2,
	seasonal = true,
} :: any

-- (o produto pago "New mutation" fica em Config.Products.MutationReroll, com random = true:
-- é sorteio pago, então some pra quem tem ArePaidRandomItemsRestricted)

-- texto em cima do "1 in N" (o maior from que N alcança)
Mutations.HEADERS = {
	{ from = 0, text = "Lucky!" },
	{ from = 300, text = "Amazing luck!" },
	{ from = 3000, text = "Insane luck!" },
}
-- a partir desse "1 in N" o cartão faz festa grande (confete, tremida, fecha mais devagar)
Mutations.BIG_MOMENT = 3000

---------------------------------------------------------------------------
-- consultas
---------------------------------------------------------------------------

local typeById: { [string]: Def } = {}
local sizeById: { [string]: Def } = {}
local function index()
	table.clear(typeById)
	table.clear(sizeById)
	for _, d in Mutations.TYPES do
		typeById[d.id] = d
	end
	for _, d in Mutations.SIZES do
		sizeById[d.id] = d
	end
end
index()

-- troca as tabelas pelas do jogo (Config.Mutations). Campo que o jogo não mandou fica o padrão.
function Mutations.configure(overrides: { [string]: any }?)
	if type(overrides) ~= "table" then
		return
	end
	for key, value in overrides do
		if key == "SEASONAL" and value == false then
			(Mutations :: any).SEASONAL = nil
		else
			(Mutations :: any)[key] = value
		end
	end
	index()
end

function Mutations.typeDef(id: any): Def?
	if type(id) ~= "string" then
		return nil
	end
	local s = Mutations.SEASONAL
	if s and s.id == id then
		return s
	end
	return typeById[id]
end

function Mutations.sizeDef(id: any): Def?
	return if type(id) == "string" then sizeById[id] else nil
end

-- multiplicador de renda das duas camadas juntas (sem mutação = 1)
function Mutations.mult(m: any, sz: any): number
	local t, s = Mutations.typeDef(m), Mutations.sizeDef(sz)
	return (if t then t.mult else 1) * (if s then s.mult else 1)
end

-- escala extra do modelo pelo tamanho, respeitando o teto junto com a escala da evolução
function Mutations.scale(sz: any, evoScale: number?): number
	local s = Mutations.sizeDef(sz)
	if not s then
		return 1
	end
	return math.max(1, math.min(s.scale or 1, Mutations.MAX_SCALE / (evoScale or 1)))
end

-- sufixo das chaves dos pets que seguem: "<pet>:<tier>" + "#m/sz" (nada quando não tem mutação)
function Mutations.keySuffix(m: any, sz: any): string
	local t, s = Mutations.typeDef(m), Mutations.sizeDef(sz)
	if not t and not s then
		return ""
	end
	return "#" .. (if t then t.id else "") .. "/" .. (if s then s.id else "")
end

-- separa "Fish:1#Frozen/Huge" em ("Fish:1", "Frozen", "Huge")
function Mutations.splitKey(key: string): (string, string?, string?)
	local base, extra = string.match(key, "^([^#]*)#(.*)$")
	if not base then
		return key, nil, nil
	end
	local m, sz = string.match(extra :: string, "^([^/]*)/?(.*)$")
	return base :: string, if m and m ~= "" then m else nil, if sz and sz ~= "" then sz else nil
end

-- "🎄 Christmas ⏫ Huge " pra ir na frente do nome
function Mutations.prefix(m: any, sz: any): string
	local t, s = Mutations.typeDef(m), Mutations.sizeDef(sz)
	local out = ""
	if s then
		out ..= s.icon .. " " .. s.name .. " "
	end
	if t then
		out ..= t.icon .. " " .. t.name .. " "
	end
	return out
end

-- a melhor das duas (maior multiplicador); usada na evolução pra herdar a mutação
function Mutations.best(a: any, b: any, def: (any) -> Def?): any
	local da, db = def(a), def(b)
	if not da then
		return if db then b else nil
	end
	if not db then
		return a
	end
	return if db.mult > da.mult then b else a
end

---------------------------------------------------------------------------
-- chances e sorteio
---------------------------------------------------------------------------

local function utc(t: { year: number, month: number, day: number }, endOfDay: boolean): number
	-- os.time com tabela usa o fuso local; no servidor do Roblox é UTC. Folga de 1 dia no fim.
	return os.time({ year = t.year, month = t.month, day = t.day, hour = if endOfDay then 23 else 0, min = if endOfDay then 59 else 0, sec = 0 })
end

-- chance da mutação de evento agora (0 = desligada). eventId = evento ativo (ReplicatedStorage EventId)
function Mutations.seasonalChance(eventId: any, now: number?): number
	local s = Mutations.SEASONAL
	if not s then
		return 0
	end
	if type(eventId) == "string" and eventId ~= "" and table.find(s.eventIds or {}, eventId) then
		return s.eventChance or s.chance
	end
	local t = now or os.time()
	if t >= utc(s.from, false) and t <= utc(s.to, true) then
		return s.chance
	end
	return 0
end

type Option = { def: Def, chance: number }

local function capLayer(list: { Option })
	local total = 0
	for _, o in list do
		total += o.chance
	end
	if total > Mutations.MAX_LAYER_CHANCE then
		for _, o in list do
			o.chance *= Mutations.MAX_LAYER_CHANCE / total
		end
	end
	return list
end

-- chance de cada TIPO agora com essa sorte (a de evento entra quando ativa, sem bônus de sorte)
function Mutations.typeChances(luck: number, eventId: any, now: number?): { Option }
	local boost = 1 + math.max(0, luck) * Mutations.LUCK_BOOST
	local list = {}
	local seasonal = Mutations.seasonalChance(eventId, now)
	if seasonal > 0 then
		table.insert(list, { def = Mutations.SEASONAL, chance = seasonal })
	end
	for _, d in Mutations.TYPES do
		table.insert(list, { def = d, chance = d.chance * boost })
	end
	return capLayer(list)
end

function Mutations.sizeChances(luck: number): { Option }
	local boost = 1 + math.max(0, luck) * Mutations.LUCK_BOOST
	local list = {}
	for _, d in Mutations.SIZES do
		table.insert(list, { def = d, chance = d.chance * boost })
	end
	return capLayer(list)
end

-- sorteia uma camada: devolve a mutação (ou nil) e a chance dela (ou 1 - soma, se nenhuma)
local function rollLayer(list: { Option }, rng: Random): (Def?, number)
	local pick = rng:NextNumber()
	local acc = 0
	for _, o in list do
		acc += o.chance
		if pick < acc then
			return o.def, o.chance
		end
	end
	return nil, 1 - acc
end

-- Sorteio completo: (tipo, tamanho, chance do tipo, chance do tamanho).
-- Sem mutação na camada, a chance devolvida é a de "não vir nada" (entra na conta do "1 in N").
function Mutations.roll(luck: number, rng: Random, eventId: any): (string?, string?, number, number)
	local t, pt = rollLayer(Mutations.typeChances(luck, eventId), rng)
	local s, ps = rollLayer(Mutations.sizeChances(luck), rng)
	return if t then t.id else nil, if s then s.id else nil, pt, ps
end

-- chance de um tipo/tamanho específico (pra recalcular o "1 in N" depois de rerrolar)
function Mutations.chanceOf(list: { Option }, id: any): number
	local none = 1
	for _, o in list do
		none -= o.chance
		if o.def.id == id then
			return o.chance
		end
	end
	return none
end

-- Rerrolar (produto pago): só tipos normais com multiplicador maior que o atual, peso = chance com sorte.
-- Devolve as opções com a % de cada (soma 100). Vazio = já tem o melhor.
function Mutations.rerollOptions(current: any, luck: number): { { def: Def, percent: number } }
	local cur = Mutations.typeDef(current)
	local curMult = if cur then cur.mult else 1
	local options, total = {}, 0
	for _, o in Mutations.typeChances(luck, nil, 0) do
		if not o.def.seasonal and o.def.mult > curMult then
			table.insert(options, o)
			total += o.chance
		end
	end
	local out = {}
	for _, o in options do
		table.insert(out, { def = o.def, percent = o.chance / total * 100 })
	end
	return out
end

function Mutations.rollReroll(current: any, luck: number, rng: Random): string?
	local options = Mutations.rerollOptions(current, luck)
	if #options == 0 then
		return nil
	end
	local pick = rng:NextNumber() * 100
	for _, o in options do
		pick -= o.percent
		if pick <= 0 then
			return o.def.id
		end
	end
	return options[#options].def.id
end

-- 27612 -> "27,600" (mesma conta do Format.oneIn)
function Mutations.formatOneIn(n: number): string
	return Format.oneIn(n)
end

function Mutations.header(n: number): string
	local text = Mutations.HEADERS[1].text
	for _, h in Mutations.HEADERS do
		if n >= h.from then
			text = h.text
		end
	end
	return text
end

-- "x1.15" / "x2" (sem zeros sobrando)
function Mutations.multText(mult: number): string
	local s = string.format("%.2f", mult)
	s = string.gsub(s, "0+$", "")
	s = string.gsub(s, "%.$", "")
	return "x" .. s
end

---------------------------------------------------------------------------
-- visual 3D: só cor, luz e partículas que o jogo já usa (nada de arte nova)
---------------------------------------------------------------------------

local SKIP_TINT = { Eye = true, Pupil = true, Shine = true, Mouth = true }

-- chamada pelo PetModel.build depois de montar o pet (a escala do tamanho já entrou em s)
function Mutations.applyFx(model: Model, body: BasePart?, m: any, sz: any, s: number)
	local t = Mutations.typeDef(m)
	local size = Mutations.sizeDef(sz)
	if size then
		model:SetAttribute("MutationSize", size.id)
	end
	if not t then
		return
	end
	model:SetAttribute("Mutation", t.id)
	local tint = t.tint or 0
	if tint > 0 then
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and not SKIP_TINT[d.Name] then
				d.Color = d.Color:Lerp(t.color, tint)
			end
		end
	end
	if not body then
		return
	end
	-- luz na cor da mutação só se o pet ainda não tem (raridade/evolução mandam na luz)
	if not body:FindFirstChildOfClass("PointLight") then
		local light = Instance.new("PointLight")
		light.Color = t.color
		light.Range = 7 * s
		light.Brightness = 0.8
		light.Parent = body
	end
	-- faíscas com a textura do jogo (Mutations.SPARK_TEXTURE), na cor da mutação
	local texture = Mutations.SPARK_TEXTURE
	if texture ~= "" then
		local fx = Instance.new("ParticleEmitter")
		fx.Name = "MutationFx"
		fx.Texture = texture
		fx.Color = ColorSequence.new(t.color, Color3.new(1, 1, 1))
		fx.LightEmission = 0.8
		fx.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5 * s), NumberSequenceKeypoint.new(1, 0) })
		fx.Transparency = NumberSequence.new(0.1, 1)
		fx.Lifetime = NumberRange.new(0.8, 1.4)
		fx.Speed = NumberRange.new(0.5, 1.5)
		fx.SpreadAngle = Vector2.new(180, 180)
		fx.Rate = if t.mult >= 2 then 10 else 5
		-- neve caindo no de Natal, o resto sobe de leve
		fx.Acceleration = if t.seasonal then Vector3.new(0, -3, 0) else Vector3.new(0, 1.5, 0)
		fx.Parent = body
	end
	if t.mult >= 2 and not body:FindFirstChildOfClass("Sparkles") then
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = t.color
		sparkles.Parent = body
	end
end

return Mutations
