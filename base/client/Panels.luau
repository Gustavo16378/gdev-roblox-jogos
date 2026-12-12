--[[
	Panels: registro dos painéis por nome, pra abrir de qualquer lugar (botão, placa do mapa,
	servidor com Core.openPanel, o próprio jogo). Panels.register("Shop", fn(tab)).
	Nomes da base: "Shop", "Pets", "Worlds", "Rebirth", "Gifts", "Quests", "Egg" (tab = id do ovo).
]]

local Panels = {}

local openers: { [string]: (string?) -> () } = {}

function Panels.register(name: string, open: (string?) -> ())
	openers[name] = open
end

function Panels.open(name: string, tab: string?): boolean
	local fn = openers[name]
	if fn then
		fn(tab)
		return true
	end
	return false
end

return Panels
