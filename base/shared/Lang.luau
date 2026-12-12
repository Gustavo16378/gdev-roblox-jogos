--[[
	Lang: tradução pt-BR dos textos do jogo, feita na hora de mostrar.
	O código continua escrevendo em inglês; o Localize (cliente) passa cada texto da tela
	por Lang.translate quando o jogador está com o Roblox em português.

	Como achar a tradução de um texto, nesta ordem:
	1. frase inteira no dicionário (sem diferenciar maiúscula; se o original é TODO EM CAIXA ALTA,
	   a tradução sai em caixa alta também)
	2. padrões (frases com números/nomes no meio). {1} = trecho cru, {t1} = trecho traduzido
	3. quebra em linhas, em pedaços separados por 2+ espaços ou " · ", e tenta cada pedaço
	4. tira emoji/números do começo e do fim e tenta o miolo
	5. trechos soltos (FRAGMENTS) pros textos longos montados aos poucos
	Se nada bater, o texto fica em inglês.

	Na base fica só o motor e as frases gerais. Cada módulo da base registra as frases dele
	(Lang.add no topo do módulo) e o jogo manda as dele em Config.Texts = { pt = {...}, patterns = {...} }.
]]

local Lang = {}

-- frases fixas: inglês -> português (as da base; cada módulo da base registra as dele com Lang.add
-- e o jogo manda as dele em Config.Texts, que o GameApi registra)
local EXACT: { [string]: string } = {
	["SHOP"] = "LOJA",
	["PETS"] = "PETS",
	["WORLDS"] = "MUNDOS",
	["REBIRTH"] = "RENASCER",
	["REBIRTH!"] = "RENASCER!",
	["FREE!"] = "GRÁTIS!",
	["AUTO"] = "AUTO",
	["SELL"] = "VENDER",
	["OK"] = "OK",
	["YES"] = "SIM",
	["NO"] = "NÃO",
	["CLOSE"] = "FECHAR",
	["BUY"] = "COMPRAR",
	["OWNED"] = "VOCÊ TEM",
	["MAX"] = "MÁX",
	["LOCKED"] = "BLOQUEADO",
	["SOON"] = "EM BREVE",
	["NEW!"] = "NOVO!",
	["NEW RECORD!"] = "NOVO RECORDE!",
	["Not enough coins"] = "Moedas insuficientes",
	["Common"] = "Comum",
	["Uncommon"] = "Incomum",
	["Rare"] = "Raro",
	["Epic"] = "Épico",
	["Legendary"] = "Lendário",
	["Mythic"] = "Mítico",
	["Secret"] = "Secreto",
	["YOU"] = "VOCÊ",
	["Be the first!"] = "Seja o primeiro!",
	["Unavailable in your region"] = "Indisponível na sua região",
}

-- frases com partes que mudam. {1} = trecho cru, {t1} = trecho traduzido.
-- Use %- pra hífen, %. pra ponto, %+ pra mais, %% pra porcentagem, %( %) pra parênteses.
local PATTERNS: { { string } } = {
	{ "^in (%d+:%d+)$", "em {1}" },
	{ "^in (%d+:%d+:%d+)$", "em {1}" },
	{ "^Ends in (.+)$", "Acaba em {1}" },
	{ "^Bought (.+)!$", "Comprou: {t1}!" },
	{ "^(.+) equipped!?$", "Equipou: {t1}" },
	{ "^You already have (.+)$", "Você já tem {t1}" },
	{ "^(.+) Egg$", "Ovo {t1}" },
	{ "^Golden (.+)$", "{t1} de Ouro" },
	{ "^Rainbow (.+)$", "{t1} Arco-Íris" },
	{ "^Welcome to (.+)$", "Partiu {t1}" },
	{ "^Needs (%d+) rebirths?$", "Precisa de {1} renascimento(s)" },
	{ "^Level (%d+)$", "Nível {1}" },
}

-- trechos soltos pros textos montados aos poucos (aplicados em ordem, só quando nada acima bateu)
local FRAGMENTS: { { string } } = {
	{ " (owned)", " (você tem)" },
	{ " luck", " de sorte" },
}

-- índice sem diferenciar maiúscula
local LOWER: { [string]: string } = {}
for en, pt in EXACT do
	LOWER[string.lower(en)] = pt
end

-- string.upper não mexe nos acentos; esses a gente troca na mão
local ACCENTS = {
	{ "á", "Á" },
	{ "à", "À" },
	{ "â", "Â" },
	{ "ã", "Ã" },
	{ "é", "É" },
	{ "ê", "Ê" },
	{ "í", "Í" },
	{ "ó", "Ó" },
	{ "ô", "Ô" },
	{ "õ", "Õ" },
	{ "ú", "Ú" },
	{ "ç", "Ç" },
}

function Lang.upper(s: string): string
	local out = string.upper(s)
	for _, pair in ACCENTS do
		out = string.gsub(out, pair[1], pair[2])
	end
	return out
end

-- tem letra e nenhuma minúscula? (ex.: "NEXT EVENT")
local function isAllCaps(s: string): boolean
	return string.find(s, "%u") ~= nil and string.find(s, "%l") == nil
end

local translate: (string) -> string -- declarada abaixo

local function fill(template: string, caps: { string }): string
	return (
		string.gsub(template, "{(t?)(%d)}", function(t, n)
			local value = caps[tonumber(n) :: number] or ""
			if t == "t" then
				-- lista "A, B, C": traduz cada item
				if string.find(value, ", ") then
					local items = {}
					for item in string.gmatch(value, "([^,]+)") do
						table.insert(items, translate((string.gsub(item, "^%s+", ""))))
					end
					return table.concat(items, ", ")
				end
				return translate(value)
			end
			return value
		end)
	)
end

-- frase inteira: dicionário e padrões. Devolve nil se não achou.
local function whole(s: string): string?
	if s == "" then
		return nil
	end
	local hit = EXACT[s]
	if hit then
		return hit
	end
	local caps = isAllCaps(s)
	hit = LOWER[string.lower(s)]
	if hit then
		return if caps then Lang.upper(hit) else hit
	end
	for _, p in PATTERNS do
		local found = { string.match(s, p[1]) }
		if #found > 0 then
			return fill(p[2], found)
		end
	end
	if caps then
		-- texto em caixa alta: tenta os padrões em minúsculas e devolve em caixa alta
		local lower = string.lower(s)
		for _, p in PATTERNS do
			local found = { string.match(lower, string.lower(p[1])) }
			if #found > 0 then
				return Lang.upper(fill(p[2], found))
			end
		end
	end
	return nil
end

-- um pedaço: frase inteira, depois tirando emoji/números das pontas
local function piece(s: string): string?
	local hit = whole(s)
	if hit then
		return hit
	end
	local pre, rest = string.match(s, "^([^%a]*)(.-)$")
	local mid, suf = string.match(rest :: string, "^(.-)([^%a]*)$")
	pre, mid, suf = pre or "", mid or "", suf or ""
	if mid == "" then
		return nil
	end
	-- só o começo, só o fim, os dois
	if pre ~= "" then
		hit = whole(mid .. suf)
		if hit then
			return pre .. hit
		end
	end
	if suf ~= "" then
		hit = whole(pre .. mid)
		if hit then
			return hit .. suf
		end
		-- pontuação colada faz parte da frase ("FREE SPIN READY!")
		local punct, after = string.match(suf, "^([!%?%.]+)(.*)$")
		if punct then
			hit = whole(mid .. punct)
			if hit then
				return pre .. hit .. after
			end
		end
	end
	hit = whole(mid)
	if hit then
		return pre .. hit .. suf
	end
	return nil
end

-- separa por 2+ espaços e por " · ", mantendo os separadores
local function splitSegments(s: string): { string }
	local parts = {}
	local i = 1
	local len = #s
	while i <= len do
		local a, b = string.find(s, "%s%s+", i)
		local c, d = string.find(s, " · ", i, true)
		if c and (not a or c < a) then
			a, b = c, d
		end
		if not a then
			table.insert(parts, string.sub(s, i))
			break
		end
		table.insert(parts, string.sub(s, i, a - 1))
		table.insert(parts, string.sub(s, a, b)) -- separador
		i = b + 1
	end
	return parts
end

local function translateLine(line: string): string
	local hit = piece(line)
	if hit then
		return hit
	end
	local parts = splitSegments(line)
	if #parts > 1 then
		local changed = false
		for i = 1, #parts, 2 do
			local t = piece(parts[i])
			if t then
				parts[i] = t
				changed = true
			end
		end
		if changed then
			return table.concat(parts)
		end
	end
	-- último recurso: trechos soltos
	local out = line
	for _, f in FRAGMENTS do
		local a, b = string.find(out, f[1], 1, true)
		while a do
			out = string.sub(out, 1, a - 1) .. f[2] .. string.sub(out, b + 1)
			a, b = string.find(out, f[1], a + #f[2], true)
		end
	end
	return out
end

local cache: { [string]: string } = {}
local cacheSize = 0

translate = function(text: string): string
	if text == "" or not string.find(text, "%a") then
		return text
	end
	local cached = cache[text]
	if cached then
		return cached
	end
	local out
	if string.find(text, "\n", 1, true) then
		local lines = {}
		for line in string.gmatch(text .. "\n", "(.-)\n") do
			table.insert(lines, translateLine(line))
		end
		out = table.concat(lines, "\n")
	else
		out = translateLine(text)
	end
	if cacheSize > 4000 then
		table.clear(cache)
		cacheSize = 0
	end
	cache[text] = out
	cacheSize += 1
	return out
end

Lang.translate = translate

-- pros outros módulos (e o Config.Texts do jogo) registrarem as frases deles
function Lang.add(exact: { [string]: string }?, patterns: { { string } }?)
	for en, pt in exact or {} do
		EXACT[en] = pt
		LOWER[string.lower(en)] = pt
	end
	for _, p in patterns or {} do
		table.insert(PATTERNS, p)
	end
	table.clear(cache)
	cacheSize = 0
end

return Lang
