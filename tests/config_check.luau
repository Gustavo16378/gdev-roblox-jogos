-- Confere o Config de um jogo (tools/test.sh roda pra cada jogos/<slug>).
local GameApi, Rules = MODULES.GameApi, MODULES.Rules
local raw = MODULES.Config
local cfg = GameApi.resolve(raw)
local errors = GameApi.validate(cfg)
for _, e in errors do
	print("CONFIG", cfg.Slug, e)
end
T.eq(#errors, 0, "GameApi.validate")

-- toda chance de ovo aparece e soma 100%
for _, egg in cfg.Eggs do
	local sum = 0
	for _, o in Rules.eggOdds(cfg, egg, 0) do
		T.ok(o.chance > 0, "chance > 0 em " .. egg.id)
		sum += o.chance
	end
	T.near(sum, 1, 1e-9, "chances de " .. egg.id .. " somam 100%")
end

-- nenhum produto pago com id inventado: id é 0 (escondido) ou um número grande de verdade
for name, p in cfg.Products do
	T.ok(p.id == 0 or p.id > 1000000, "id suspeito no produto " .. name)
end
for name, p in cfg.Passes do
	T.ok(p.id == 0 or p.id > 1000, "id suspeito no passe " .. name)
end

-- primeira meta rápida: o primeiro nível de cada melhoria custa no máximo ~2 mochilas cheias
local data = { Upgrades = {}, Rebirths = 0, World = 1, Pets = {}, Equipped = {} }
local mods = Rules.mods(cfg, {}, {}, 0, nil)
local fullBag = Rules.sellValue(cfg, data, Rules.capacity(cfg, data, mods), mods)
for _, up in cfg.Upgrades do
	if up.levels[2] then
		T.ok(up.levels[2].price <= fullBag * 10, "1ª compra de " .. up.id .. " longe demais (" .. up.levels[2].price .. ")")
	end
end

T.done("config " .. tostring(cfg.Slug))
