--[[
	Format: números e tempos do jeito que aparecem na tela (lógica pura, sem serviços do Roblox).
	Os jogos usam o ícone/símbolo da moeda e do recurso do próprio Config (Format.amount).
]]

local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

-- 1234 -> "1.23K", 2500000 -> "2.5M"
function Format.short(n: number): string
	if n ~= n then
		return "0"
	end
	local negative = n < 0
	n = math.abs(n)
	local i = 1
	while n >= 1000 and i < #SUFFIXES do
		n /= 1000
		i += 1
	end
	local text
	if i == 1 then
		text = tostring(math.floor(n))
	elseif n >= 100 then
		text = string.format("%d", math.floor(n))
	elseif n >= 10 then
		text = string.format("%.1f", math.floor(n * 10) / 10)
	else
		text = string.format("%.2f", math.floor(n * 100) / 100)
	end
	if string.find(text, ".", 1, true) then
		text = string.gsub(text, "0+$", "")
		text = string.gsub(text, "%.$", "")
	end
	return (negative and "-" or "") .. text .. SUFFIXES[i]
end

function Format.cash(n: number): string
	return "$" .. Format.short(n)
end

function Format.meters(n: number): string
	return Format.short(n) .. " m"
end

-- "1.2K 🪙" / "🪙 1.2K": número curto com o ícone da moeda ou do recurso (vazio = só o número)
function Format.amount(n: number, icon: string?, before: boolean?): string
	local text = Format.short(n)
	if not icon or icon == "" then
		return text
	end
	return if before then icon .. " " .. text else text .. " " .. icon
end

-- "+368" (sempre com sinal)
function Format.gain(n: number): string
	return (if n < 0 then "" else "+") .. Format.short(n)
end

-- x1.25 / x2 (sem zeros sobrando)
function Format.mult(x: number): string
	local s = string.format("%.2f", x)
	s = string.gsub(s, "0+$", "")
	s = string.gsub(s, "%.$", "")
	return "x" .. s
end

-- 0.0523 -> "5.23%", 0.5 -> "50%", 0.00004 -> "0.004%" (chance de ovo: mostra até as raras)
function Format.percent(p: number): string
	local v = p * 100
	local text
	if v >= 10 or v == 0 then
		text = string.format("%.1f", v)
	elseif v >= 0.1 then
		text = string.format("%.2f", v)
	else
		text = string.format("%.3g", v)
	end
	if string.find(text, ".", 1, true) and not string.find(text, "e", 1, true) then
		text = string.gsub(text, "0+$", "")
		text = string.gsub(text, "%.$", "")
	end
	return text .. "%"
end

-- 75 -> "1:15", 3725 -> "1:02:05"
function Format.clock(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	if s >= 3600 then
		return string.format("%d:%02d:%02d", s // 3600, (s % 3600) // 60, s % 60)
	end
	return string.format("%d:%02d", s // 60, s % 60)
end

-- 59 -> "0m", 4000 -> "1h 6m", 200000 -> "2d 7h"
function Format.duration(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	if s >= 86400 then
		return string.format("%dd %dh", s // 86400, (s % 86400) // 3600)
	elseif s >= 3600 then
		return string.format("%dh %dm", s // 3600, (s % 3600) // 60)
	end
	return string.format("%dm", s // 60)
end

-- 27612 -> "27,600" (3 algarismos significativos, vírgula de milhar): o "1 em N" das mutações e ovos
function Format.oneIn(n: number): string
	n = math.max(1, n)
	if n >= 1000 then
		local digits = math.floor(math.log10(n)) + 1
		local unit = 10 ^ (digits - 3)
		n = math.floor(n / unit + 0.5) * unit
	else
		n = math.floor(n + 0.5)
	end
	local s = tostring(math.floor(n))
	local out = string.reverse((string.gsub(string.reverse(s), "(%d%d%d)", "%1,")))
	if string.sub(out, 1, 1) == "," then
		out = string.sub(out, 2)
	end
	return out
end

return Format
