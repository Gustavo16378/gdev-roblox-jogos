--!nocheck
--!nolint UnknownGlobal
-- Textos do Aspire o Oceano em pt-BR: o que a mecânica monta na tela tem tradução.
local GameApi, Lang = MODULES.GameApi, MODULES.Lang
local cfg = GameApi.resolve(MODULES.Config)
Lang.add(cfg.Texts.pt, cfg.Texts.patterns)

local cases = {
	["VACUUM"] = "ASPIRAR",
	["Swim Club"] = "Clube",
	["BACKYARD POOL DRAINED!"] = "PISCINA DO QUINTAL VAZIA!",
	["42% DRAINED"] = "42% VAZIA",
	["Refilling in 12s"] = "Enche em 12s",
	["Refill #3"] = "Enchida 3",
	["Next: 🧰 Treasure Chest at 83%"] = "Próximo: 🧰 Baú do Tesouro em 83%",
	["Suck water 20 times!"] = "Aspire água 20 vezes!",
	["Buy the Big Straw in the SHOP!"] = "Compre o Canudão na LOJA!",
	["Unlock the Water Park!"] = "Libere o Parque Aquático!",
	["Grab 3 things from the bottom!"] = "Pegue 3 coisas do fundo!",
	["Bonus pet: Cool Fish!"] = "Pet bônus: Peixe Descolado!",
}
for en, pt in cases do
	T.eq(Lang.translate(en), pt, en)
end
-- todo nome que aparece na tela tem tradução
for _, list in { cfg.Upgrades, cfg.Worlds, cfg.Pets, cfg.Eggs } do
	for _, item in list do
		T.ok(Lang.translate(item.name) ~= item.name or item.name == "Pets", "sem tradução: " .. item.name)
		for _, level in item.levels or {} do
			if level.name then
				T.ok(Lang.translate(level.name) ~= level.name, "sem tradução: " .. level.name)
			end
		end
	end
end
for _, step in cfg.Tutorial.steps do
	T.ok(Lang.translate(step.title) ~= step.title, "tutorial sem tradução: " .. step.title)
	T.ok(Lang.translate(step.text) ~= step.text, "tutorial sem tradução: " .. step.text)
end
T.done("aspire-o-oceano texts")
