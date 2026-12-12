"""Junta módulos (ReplicatedStorage.Shared + Base) e um arquivo de teste num .luau só, pra rodar
no luau CLI fora do Roblox. Troca require(script.Parent.X) / require(script.Parent.Parent.X) por
MODULES.X (carregado na primeira vez que alguém pede).

uso: python3 tools/luau_bundle.py <saida.luau> <teste.luau> <pasta de módulos>...
(pastas na ordem de prioridade: a primeira que tiver o módulo ganha)
"""
import pathlib
import re
import sys

PRELUDE = r'''
-- ===== shims do Roblox (só o que a lógica pura e os Configs usam) =====
local function ctor(kind)
	return function(...)
		return { __kind = kind, ... }
	end
end
Color3 = {
	fromRGB = function(r, g, b) return { r = r / 255, g = g / 255, b = b / 255, R = r / 255, G = g / 255, B = b / 255 } end,
	new = function(r, g, b) return { r = r or 0, g = g or 0, b = b or 0, R = r or 0, G = g or 0, B = b or 0 } end,
	fromHSV = function(h, s, v) return { h = h, s = s, v = v } end,
}
Vector3 = { new = function(x, y, z) return { X = x or 0, Y = y or 0, Z = z or 0 } end, zero = { X = 0, Y = 0, Z = 0 } }
Vector2 = { new = function(x, y) return { X = x or 0, Y = y or 0 } end }
CFrame = { new = ctor("CFrame"), Angles = ctor("CFrame") }
ColorSequence = { new = ctor("ColorSequence") }
ColorSequenceKeypoint = { new = ctor("ColorSequenceKeypoint") }
NumberSequence = { new = ctor("NumberSequence") }
NumberSequenceKeypoint = { new = ctor("NumberSequenceKeypoint") }
NumberRange = { new = ctor("NumberRange") }
UDim2 = { new = ctor("UDim2"), fromScale = ctor("UDim2"), fromOffset = ctor("UDim2") }
Enum = setmetatable({}, { __index = function(_, k)
	return setmetatable({}, { __index = function(_, j) return k .. "." .. j end })
end })
warn = function(...) print("WARN", ...) end

-- ===== mini framework de teste =====
T = { fails = 0, checks = 0 }
function T.eq(a, b, msg)
	T.checks += 1
	if a ~= b then
		T.fails += 1
		print("FAIL", msg or "", tostring(a), "~=", tostring(b))
	end
end
function T.ok(cond, msg)
	T.checks += 1
	if not cond then
		T.fails += 1
		print("FAIL", msg or "")
	end
end
function T.near(a, b, eps, msg)
	T.checks += 1
	if math.abs(a - b) > (eps or 1e-9) then
		T.fails += 1
		print("FAIL", msg or "", tostring(a), "~~", tostring(b))
	end
end
function T.done(name)
	if T.fails > 0 then
		error(string.format("%s: %d de %d verificações falharam", name or "teste", T.fails, T.checks), 0)
	end
	print(string.format("ok  %s (%d verificações)", name or "teste", T.checks))
end

local LOADERS = {}
MODULES = setmetatable({}, { __index = function(t, k)
	local f = LOADERS[k]
	if not f then
		error("módulo não encontrado no bundle: " .. tostring(k), 2)
	end
	local v = f()
	rawset(t, k, v)
	return v
end })
'''

REQ = re.compile(
    r"require\(\s*(?:script\.Parent(?:\.Parent|\.Base)?|ReplicatedStorage\.Shared(?:\.Base)?)\.(\w+)\s*\)(?:\s*::\s*any)?"
)


def main():
    out, test, *dirs = sys.argv[1:]
    modules = {}
    for d in dirs:
        for f in sorted(pathlib.Path(d).glob("*.luau")):
            if f.name.endswith("_test.luau"):
                continue
            modules.setdefault(f.stem, f)
    chunks = [PRELUDE]
    for name, path in modules.items():
        code = REQ.sub(lambda m: f"MODULES.{m.group(1)}", path.read_text(encoding="utf-8"))
        chunks.append(f"LOADERS[{name!r}] = function()\n{code}\nend\n")
    body = REQ.sub(lambda m: f"MODULES.{m.group(1)}", pathlib.Path(test).read_text(encoding="utf-8"))
    chunks.append("do\n" + body + "\nend\n")
    pathlib.Path(out).parent.mkdir(parents=True, exist_ok=True)
    pathlib.Path(out).write_text("\n".join(chunks), encoding="utf-8")


main()
