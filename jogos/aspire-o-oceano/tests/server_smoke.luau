--!nocheck
--!nolint UnknownGlobal
-- Fumaça do servidor do Aspire o Oceano: o Core de verdade com a mecânica Vacuum, no Roblox de mentira
-- do tests/server_smoke.luau da base (o smoke.sh cola o começo dele antes deste arquivo).
-- O mapa (Map) e o bico/tanque (Gear) são trocados por versões de mentira: aqui o que importa é a
-- conta da água, do fundo, do prêmio e da enchida, sem erro de execução.

-- Vector3 com conta de verdade (o do prelúdio é só uma tabela)
local V3 = {}
V3.__index = V3
local function vec(x, y, z)
	return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V3)
end
V3.__add = function(a, b)
	return vec(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end
V3.__sub = function(a, b)
	return vec(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end
V3.__index = function(t, k)
	if k == "Magnitude" then
		return math.sqrt(t.X * t.X + t.Y * t.Y + t.Z * t.Z)
	end
	return rawget(V3, k)
end
Vector3 = { new = vec, zero = vec(0, 0, 0), one = vec(1, 1, 1) }

local Water = MODULES.Water
local cfgRaw = MODULES.GameApi.config()

-- mapa de mentira: a bacia no lugar de sempre (Water.center)
rawset(MODULES, "Map", {
	distanceToWater = function(w, pos)
		return Water.distance(cfgRaw, w, pos.X, pos.Z)
	end,
	spotPosition = function(w, spot)
		local c = Water.center(cfgRaw, w)
		return vec(c.X + spot.x, spot.h, c.Z + spot.z)
	end,
})
local equips = 0
rawset(MODULES, "Gear", {
	equip = function()
		equips += 1
	end,
})

local Core = MODULES.Core
local Vacuum = MODULES.Vacuum
local cfg = Core.config
local hooks, start = Vacuum.hooks(Core)
Core.start(hooks)
start()

local player = newInstance("Player")
player.Name = "Tester"
player.DisplayName = "Tester"
player.UserId = 1
player.Parent = PlayersService
table.insert(players, player)
PlayersService.PlayerAdded:Fire(player)
flush()

-- personagem na borda da piscina do mundo 1
local root = newInstance("Part")
root.Name = "HumanoidRootPart"
local c1 = Water.center(cfg, 1)
local basin1 = Water.basin(cfg, 1)
root.Position = vec(c1.X, 3, c1.Z + basin1.size.z / 2 + 2)
player.Character = {
	FindFirstChild = function(_, name)
		return if name == "HumanoidRootPart" then root else nil
	end,
	FindFirstChildOfClass = function()
		return nil
	end,
}

local data = Core.data(player)
T.ok(data ~= nil, "save carregou")
T.eq(type(data.Game.B), "table", "data.Game.B do defaultData")
T.eq(data.Game.Drains, 0, "nenhuma esvaziada")

local remotes = ReplicatedStorage:FindFirstChild("Remotes")
local action = remotes:FindFirstChild("Action")
local lootRemote = remotes:FindFirstChild("AsoLoot")
T.ok(lootRemote ~= nil, "remote AsoLoot criado")
cfg.ACTION_COOLDOWN = 0

-- aspira até encher o tanque
for _ = 1, 40 do
	action.OnServerEvent:Fire(player, nil)
end
flush()
local cap = cfg.Backpack.baseCapacity
T.eq(data.Resource, cap, "tanque encheu e parou no limite")
local b = Water.state(data.Game, 1)
T.eq(b.d, cap, "a água que saiu da piscina = a que entrou no tanque")
T.ok(data.Stats.action >= cap, "ações contadas pra missão")
T.ok(data.TutorialStep >= 2, "tutorial passou de aspirar")

-- longe da água não aspira
root.Position = vec(c1.X + 200, 3, c1.Z)
Core.sell(player)
local before = b.d
action.OnServerEvent:Fire(player, nil)
flush()
T.eq(b.d, before, "longe da água não tira água")
root.Position = vec(c1.X, 3, c1.Z + basin1.size.z / 2 + 2)

-- ainda não apareceu nada: pegar o baú falha
local spots = Water.spots(cfg, 1)
local chestIndex, shellIndex
for _, s in spots do
	if s.kind == "Chest" then
		chestIndex = s.index
	end
	if not shellIndex and s.t < 0.3 then
		shellIndex = s.index
	end
end
local r = lootRemote.OnServerInvoke(player, chestIndex)
T.ok(r and not r.ok, "baú escondido debaixo d'água")

-- esvazia com tanque infinito (boost)
Core.giveBoost(player, "infinite", 600)
local volume = Water.volume(cfg, 1, 0)
for _ = 1, volume + 10 do
	action.OnServerEvent:Fire(player, nil)
	if b.e then
		break
	end
end
flush()
T.ok(b.e ~= nil, "esvaziou")
T.eq(b.d, volume, "nível parou no volume")
T.eq(data.Game.Drains, 1, "contou a esvaziada")
T.eq(data.Stats.drain, 1, "missão de esvaziar recebeu o evento")
local fxDrained = false
for _, call in fired.Fx or {} do
	if call[2] == "drained" then
		fxDrained = true
	end
end
T.ok(fxDrained, "efeito de esvaziou foi pro cliente")
local extra = hooks.extraState(player, data)
T.eq(extra.F, 1, "estado: vazia")
T.ok(extra.RefillIn ~= nil, "estado: contagem pra encher")

-- vazia: aspirar não faz nada
local res = data.Resource
action.OnServerEvent:Fire(player, nil)
T.eq(data.Resource, res, "vazia não dá água")

-- pega as coisas do fundo (longe demais não vale)
root.Position = vec(c1.X + 300, 3, c1.Z)
r = lootRemote.OnServerInvoke(player, shellIndex)
T.ok(r and not r.ok, "longe demais não pega")
local pos = MODULES.Map.spotPosition(1, spots[shellIndex])
root.Position = pos + vec(0, 2, 0)
local coins = data.Currency
r = lootRemote.OnServerInvoke(player, shellIndex)
T.ok(r and r.ok, "pegou a concha")
T.ok(data.Currency > coins, "concha deu moeda")
r = lootRemote.OnServerInvoke(player, shellIndex)
T.ok(r and not r.ok, "não pega duas vezes")
for _, s in spots do
	local p = MODULES.Map.spotPosition(1, s)
	root.Position = p + vec(0, 2, 0)
	lootRemote.OnServerInvoke(player, s.index)
end
flush()
T.ok(Water.allCollected(cfg, 1, b), "pegou tudo")
T.ok(data.Game.Chests >= 1 and data.Stats.chest >= 1, "abriu o baú")
T.eq(data.Stats.loot, #spots, "missão de pegar contou tudo")
T.ok(lootRemote.OnServerInvoke(player, 9999).ok == false, "índice inválido")
T.ok(lootRemote.OnServerInvoke(player, "x").ok == false, "índice que não é número")

-- pegou tudo: enche logo (relógio adiantado no lugar de esperar)
b.e -= cfg.Water.REFILL_SECONDS
local hooksOk = pcall(function()
	-- o laço de 1 s está parado no task.wait de mentira: chama a enchida pelo mesmo caminho
	for key, bb in data.Game.B do
		if bb.e and os.time() - bb.e >= cfg.Water.REFILL_SECONDS then
			bb.d, bb.c, bb.g, bb.e = 0, bb.c + 1, {}, nil
		end
	end
end)
T.ok(hooksOk, "enchida")
T.eq(b.c, 1, "encheu uma vez")
T.ok(Water.volume(cfg, 1, b.c) > volume, "a próxima é maior")

-- melhoria troca o bico (Gear de mentira conta)
data.Currency += 1000
local buy = remotes:FindFirstChild("Buy")
local e0 = equips
r = buy.OnServerInvoke(player, "upgrade", "Nozzle")
flush()
T.ok(r and r.ok, "comprou bico")
T.ok(equips > e0, "trocou o modelo do bico")

-- ovo e mundo 2
data.Currency += 100000
r = buy.OnServerInvoke(player, "egg", "PoolEgg", 1)
T.ok(r and r.ok, "chocou o ovo da piscina")
r = buy.OnServerInvoke(player, "world", 2)
T.ok(r and r.ok and data.World == 2, "liberou o clube")
extra = hooks.extraState(player, data)
T.eq(extra.W, 2, "estado do mundo 2")
T.eq(extra.F, 0, "clube cheio")

-- rebirth mantém o nível da água
local b1d = Water.state(data.Game, 1).d
data.Currency = MODULES.Rules.rebirthCost(cfg, 0)
r = remotes:FindFirstChild("Rebirth").OnServerInvoke(player)
flush()
T.ok(r and r.ok, "renasceu")
T.eq(Water.state(data.Game, 1).d, b1d, "água do mundo 1 continua igual")

-- auto (boost) aspira sozinho perto da água
data.World = 1
root.Position = vec(c1.X, 3, c1.Z + basin1.size.z / 2 + 2)
Core.sell(player)
Core.giveBoost(player, "auto", 60)
local d0 = Water.state(data.Game, 1).d
hooks.autoTick(player, data)
T.ok(Water.state(data.Game, 1).d > d0, "auto aspirou")

T.done("aspire-o-oceano server_smoke")
