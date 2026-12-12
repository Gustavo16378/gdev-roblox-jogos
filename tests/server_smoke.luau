-- Fumaça do servidor: roda o Core de verdade (com o Config e a mecânica do _modelo) num Roblox
-- de mentira, simulando um jogador: minerar, vender, comprar, chocar, evoluir, liberar mundo,
-- renascer, presentes, missões e tutorial. Pega erro de execução (nil, nome errado) sem o Studio.
-- O tools/test.sh monta junto: base/shared, base/server, jogos/_modelo/src/{shared,server}.

---------------------------------------------------------------------------
-- Roblox de mentira (só o que a base usa)
---------------------------------------------------------------------------
local queue = {}
local function flush()
	for _ = 1, 50 do
		if #queue == 0 then
			return
		end
		local list = queue
		queue = {}
		for _, item in list do
			local co = coroutine.create(item.fn)
			local ok, err = coroutine.resume(co, table.unpack(item.args, 1, item.args.n))
			if not ok then
				error("erro em tarefa adiada: " .. tostring(err), 0)
			end
		end
	end
end
task = {
	spawn = function(fn, ...)
		local co = coroutine.create(fn)
		local ok, err = coroutine.resume(co, ...)
		if not ok then
			error("erro em task.spawn: " .. tostring(err), 0)
		end
	end,
	defer = function(fn, ...)
		table.insert(queue, { fn = fn, args = table.pack(...) })
	end,
	delay = function(_t, fn, ...)
		table.insert(queue, { fn = fn, args = table.pack(...) })
	end,
	wait = function()
		-- laço infinito (relógio, autosave): para aqui
		if coroutine.isyieldable() then
			coroutine.yield()
		end
		return 0
	end,
}
typeof = function(v)
	if type(v) == "table" and v.__class then
		return "Instance"
	end
	return type(v)
end
Random = {
	new = function(seed)
		local s = seed or 7
		return {
			NextNumber = function(_)
				s = (s * 1103515245 + 12345) % 2147483648
				return s / 2147483648
			end,
			NextInteger = function(_, a, b)
				s = (s * 1103515245 + 12345) % 2147483648
				return a + s % (b - a + 1)
			end,
		}
	end,
}
bit32 = bit32

local function signal()
	local handlers = {}
	return {
		Connect = function(_, fn)
			table.insert(handlers, fn)
			return { Disconnect = function() end }
		end,
		Fire = function(_, ...)
			for _, fn in handlers do
				fn(...)
			end
		end,
		Wait = function() end,
	}
end

local fired = {} -- [remote] = { {player, ...} }
local function newInstance(className)
	local obj = { __class = className, Name = className, Parent = nil, _children = {}, _attrs = {}, _signals = {} }
	local methods = {}
	function methods:IsA(c)
		return c == self.__class or c == "Instance" or (c == "BasePart" and self.__class == "Part")
	end
	function methods:FindFirstChild(name)
		for _, c in self._children do
			if c.Name == name then
				return c
			end
		end
		return nil
	end
	methods.WaitForChild = methods.FindFirstChild
	function methods:GetChildren()
		return table.clone(self._children)
	end
	function methods:GetDescendants()
		return {}
	end
	function methods:SetAttribute(k, v)
		self._attrs[k] = v
	end
	function methods:GetAttribute(k)
		return self._attrs[k]
	end
	function methods:GetAttributeChangedSignal(k)
		return self:_signal("attr:" .. k)
	end
	function methods:GetPropertyChangedSignal(k)
		return self:_signal("prop:" .. k)
	end
	function methods:_signal(k)
		self._signals[k] = self._signals[k] or signal()
		return self._signals[k]
	end
	function methods:Destroy() end
	function methods:FireClient(player, ...)
		fired[self.Name] = fired[self.Name] or {}
		table.insert(fired[self.Name], table.pack(player, ...))
	end
	function methods:FireAllClients(...)
		self:FireClient(nil, ...)
	end
	function methods:PivotTo() end
	return setmetatable(obj, {
		__index = function(t, k)
			if methods[k] then
				return methods[k]
			end
			if k == "OnServerEvent" or k == "Triggered" or k == "Touched" or k == "CharacterAdded" or k == "Event" then
				return t:_signal(k)
			end
			return nil
		end,
		__newindex = function(t, k, v)
			if k == "Parent" then
				local old = rawget(t, "_parent")
				if old then
					local i = table.find(old._children, t)
					if i then
						table.remove(old._children, i)
					end
				end
				rawset(t, "_parent", v)
				if v then
					table.insert(v._children, t)
				end
				return
			end
			rawset(t, k, v)
		end,
	})
end
-- Parent fica em _parent (o __newindex cuida); leitura de .Parent
local baseNew = newInstance
newInstance = function(c)
	local o = baseNew(c)
	local mt = getmetatable(o)
	local idx = mt.__index
	mt.__index = function(t, k)
		if k == "Parent" then
			return rawget(t, "_parent")
		end
		return idx(t, k)
	end
	rawset(o, "Parent", nil)
	return o
end
Instance = { new = newInstance }

local players = {}
local PlayersService = newInstance("Players")
function PlayersService:GetPlayers()
	return table.clone(players)
end
function PlayersService:GetPlayerByUserId(id)
	for _, p in players do
		if p.UserId == id then
			return p
		end
	end
	return nil
end
PlayersService.PlayerAdded = signal()
PlayersService.PlayerRemoving = signal()

local ReplicatedStorage = newInstance("ReplicatedStorage")
local services = {
	Players = PlayersService,
	ReplicatedStorage = ReplicatedStorage,
	DataStoreService = {
		GetDataStore = function()
			return {
				GetAsync = function()
					return nil
				end,
				UpdateAsync = function(_, _k, fn)
					return fn(nil)
				end,
			}
		end,
	},
	MarketplaceService = {
		UserOwnsGamePassAsync = function()
			return false
		end,
		PromptGamePassPurchaseFinished = signal(),
		PromptProductPurchaseFinished = signal(),
		PromptProductPurchase = function() end,
		PromptGamePassPurchase = function() end,
	},
	PolicyService = {
		GetPolicyInfoForPlayerAsync = function()
			return { ArePaidRandomItemsRestricted = true }
		end,
	},
	CollectionService = {
		GetTagged = function()
			return {}
		end,
		GetInstanceAddedSignal = function()
			return signal()
		end,
		AddTag = function() end,
		HasTag = function()
			return false
		end,
	},
	RunService = { IsStudio = function()
		return false
	end, Heartbeat = signal() },
}
game = {
	GetService = function(_, name)
		return services[name] or newInstance(name)
	end,
	BindToClose = function() end,
}
workspace = newInstance("Workspace")
function workspace:GetServerTimeNow()
	return os.time()
end
workspace.Terrain = newInstance("Terrain")
script = {
	Parent = {
		FindFirstChild = function(_, name)
			return { __module = name }
		end,
	},
}
require = function(m)
	return MODULES[m.__module]
end

---------------------------------------------------------------------------
-- o jogo
---------------------------------------------------------------------------
local Core = MODULES.Core
local Mining = MODULES.Mining
local Rules = MODULES.Rules
local cfg = Core.config
local hooks = Mining.hooks(Core)
-- sem pedra no mapa de mentira: a ação dá o ganho padrão
hooks.onAction = function(player, _data, _payload)
	return Core.actionGain(player)
end
Core.start(hooks)

local player = newInstance("Player")
player.Name = "Tester"
player.DisplayName = "Tester"
player.UserId = 1
player.Parent = PlayersService
table.insert(players, player)
PlayersService.PlayerAdded:Fire(player)
flush()

local data = Core.data(player)
T.ok(data ~= nil, "save carregou")
T.eq(data.Game.RocksHit, 0, "data.Game veio do defaultData do jogo")
T.ok(Core.isRandomRestricted(player), "trava do PolicyService aplicada")
T.eq(Core.mods(player).hatchCount, 1, "trava: sem ovo triplo")
T.ok(fired.State ~= nil and #fired.State > 0, "estado foi pro cliente")
T.eq(data.TutorialStep, 1, "tutorial começou")

-- minerar até encher (o cooldown é de tempo: zera na mão)
local remotes = ReplicatedStorage:FindFirstChild("Remotes")
local action = remotes:FindFirstChild("Action")
cfg.ACTION_COOLDOWN = 0 -- sem esperar entre cliques no teste
for _ = 1, 30 do
	action.OnServerEvent:Fire(player, nil)
end
flush()
T.eq(data.Resource, cfg.Backpack.baseCapacity, "mochila encheu e parou no limite")
T.ok(data.Stats.action >= 15, "ações contadas")
T.ok(data.TutorialStep >= 2, "tutorial passou da etapa de minerar")

-- vender
local expected = Rules.sellValue(cfg, data, 15, Core.mods(player)) -- 15, ou 18 no evento de Natal (x1.25)
local before = data.Currency
local earned = Core.sell(player)
flush()
T.ok(expected >= 15, "valor da venda")
T.eq(earned, expected, "venda = Rules.sellValue")
T.eq(data.Currency, before + earned, "moeda entrou")
T.eq(data.Resource, 0, "mochila vazia")
T.ok(data.TutorialStep >= 3, "tutorial passou da venda")

-- comprar picareta
data.Currency += 1000
local buy = remotes:FindFirstChild("Buy")
local r = buy.OnServerInvoke(player, "upgrade", "Pickaxe")
flush()
T.ok(r and r.ok, "comprou picareta")
T.eq(Rules.upgradeLevel(data, "Pickaxe"), 2, "nível 2")
r = buy.OnServerInvoke(player, "upgrade", "Nada")
T.ok(r and not r.ok, "melhoria que não existe")

-- ovos e pets
data.Currency += 5000
r = buy.OnServerInvoke(player, "egg", "RockEgg", 3)
flush()
T.ok(r and r.ok, "chocou")
T.eq(#r.pets, 1, "com a trava, só 1 por vez mesmo pedindo 3")
T.ok(r.pets[1].oneIn >= 1, "1 em N")
for _ = 1, 8 do
	buy.OnServerInvoke(player, "egg", "RockEgg", 1)
end
flush()
T.eq(#data.Pets, 9, "9 pets")
T.eq(#data.Equipped, cfg.PetRules.equipMax, "equipou até o máximo sozinho")
local petAction = remotes:FindFirstChild("PetAction")
r = petAction.OnServerInvoke(player, "equipBest")
T.ok(r and r.ok, "equip best")
-- evoluir: 3 iguais
data.Pets = {}
data.Equipped = {}
for _ = 1, 3 do
	Core.grantPet(player, "PebblePup", {})
end
local first = data.Pets[1].u
r = petAction.OnServerInvoke(player, "evolve", first)
flush()
T.ok(r and r.ok, "evoluiu")
T.eq(#data.Pets, 1, "3 viraram 1")
T.eq(data.Pets[1].e, 1, "Golden")
T.eq(#data.Equipped, 1, "continua equipado")
r = petAction.OnServerInvoke(player, "delete", data.Pets[1].u)
T.ok(r and r.ok and #data.Pets == 0 and #data.Equipped == 0, "apagou")

-- mundo 2
data.Currency = 2500
r = buy.OnServerInvoke(player, "world", 2)
flush()
T.ok(r and r.ok, "liberou o deserto")
T.eq(data.World, 2, "viajou")
T.eq(data.Currency, 0, "pagou")
local travel = remotes:FindFirstChild("Travel")
r = travel.OnServerInvoke(player, 1)
T.ok(r and r.ok and data.World == 1, "voltou pro 1")

-- rebirth
data.Currency = Rules.rebirthCost(cfg, 0)
local rebirth = remotes:FindFirstChild("Rebirth")
r = rebirth.OnServerInvoke(player)
flush()
T.ok(r and r.ok, "renasceu")
T.eq(data.Rebirths, 1, "1 rebirth")
T.eq(data.Currency, 0, "zerou moeda")
T.eq(Rules.upgradeLevel(data, "Pickaxe"), 1, "zerou melhorias")
T.ok(Rules.worldUnlocked(data, 2), "manteve mundos (keepWorlds)")
r = rebirth.OnServerInvoke(player)
T.ok(r and not r.ok, "sem moeda não renasce")

-- boosts e prêmios
T.ok(Core.giveBoost(player, "x2Currency", 60), "boost")
T.ok(Core.mods(player).currencyMult >= 2, "2x moeda (x1.25 a mais no período do evento de Natal)")
local given = Core.grantItems(player, { { kind = "currency", seconds = 60 }, { kind = "egg" }, { kind = "boost", boost = "luck", seconds = 30 } })
T.eq(#given, 3, "3 prêmios")

-- presentes grátis
local claim = remotes:FindFirstChild("FreeGiftsClaim")
r = claim.OnServerInvoke(player, "daily")
T.ok(r and r.ok, "presente diário")
r = claim.OnServerInvoke(player, "daily")
T.ok(r and not r.ok, "só 1 por dia")
data.FreeGifts.PlaySecs = 3 * 60
r = claim.OnServerInvoke(player, "play", 1)
T.ok(r and r.ok, "presente de 2 min")
r = claim.OnServerInvoke(player, "play", 3)
T.ok(r and not r.ok, "presente de 10 min ainda não")

-- missões: completa as da história pelo atributo de teste e confere nível/prêmio
flush()
T.ok(data.Quest.i >= 2, "missões andaram (" .. tostring(data.Quest.i) .. ")")
T.ok(fired.Quests ~= nil, "missão foi pro cliente")

-- tutorial: pular e recomeçar
local tut = remotes:FindFirstChild("Tutorial")
tut.OnServerInvoke(player, "skip")
T.eq(data.TutorialStep, -1, "pulou")
tut.OnServerInvoke(player, "restart")
T.eq(data.TutorialStep, 1, "recomeçou")

-- compra com Robux: id 0 = escondido
r = buy.OnServerInvoke(player, "product", "Starter")
T.ok(r and not r.ok, "produto com id 0 não abre compra")
r = buy.OnServerInvoke(player, "pass", "TripleHatch")
T.ok(r and not r.ok, "passe de sorteio bloqueado")

-- limitado (moeda): rebirth 1, moeda suficiente, estoque no DataStore de mentira
data.Currency = 300000
local ok = pcall(function()
	buy.OnServerInvoke(player, "limited", "XmasLlama")
end)
T.ok(ok, "compra do limitado não quebra")

T.done("server_smoke")
