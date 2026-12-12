--[[
	Core: o coração da base no servidor (o "Gameplay" genérico).
	Toda conta de moeda, recurso e sorteio acontece aqui, nunca no cliente.

	O jogo chama Core.start(hooks) no src/server/init.server.luau (ganchos: ver GameApi.luau) e
	usa as funções abaixo na mecânica dele. A base liga sozinha: PlayerData, Monetization,
	FreeGifts, Quests, Tutorial, Portals, Leaderboards, LimitedStock e Social.

	Remotes (ReplicatedStorage.Remotes):
	  State (RE s->c)   foto dos dados pro cliente (Core.push)
	  Notify (RE s->c)  aviso na fila (texto, "good" | "bad" | "info" | "tip")
	  Fx (RE s->c)      efeitos: ("gain", n, pos?) ("earn", n) ("full") ("confetti") ("record", n)
	  Panel (RE s->c)   abre um painel (nome, aba)
	  Action (RE c->s)  ação principal (payload livre do jogo) -> hooks.onAction
	  Auto (RE c->s)    liga/desliga o auto (só vale com passe ou boost de auto)
	  Buy (RF)          ("upgrade", id) ("world", n) ("egg", id, quantos) ("pass", nome)
	                    ("product", nome) e os registrados em Core.buyHandlers
	  Sell (RF)         vende a mochila (botão de vender em qualquer lugar fica a cargo do jogo)
	  PetAction (RF)    ("equip"|"unequip"|"delete"|"evolve", uid) ("equipBest")
	  Travel (RF)       (mundo) viaja pra um mundo liberado
	  Rebirth (RF)      renasce pagando o custo
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Rules = require(ReplicatedStorage.Shared.Base.Rules)
local Format = require(ReplicatedStorage.Shared.Base.Format)
local Mutations = require(ReplicatedStorage.Shared.Base.Mutations)
local PlayerData = require(script.Parent.PlayerData)
local Monetization = require(script.Parent.Monetization)

local Config = GameApi.config()

local Core = {}
Core.config = Config
Core.Rules = Rules
Core.PlayerData = PlayerData
Core.Monetization = Monetization
Core.hooks = {} :: { [string]: any }
-- compras extras: Core.buyHandlers[kind] = function(player, data, a, b) -> resultado
Core.buyHandlers = {} :: { [string]: (Player, any, any, any) -> any }

local rng = Random.new()
local remotes: Folder
local lastAction: { [Player]: number } = {}
local earnedNow: { [Player]: number } = {} -- moedas ganhas neste segundo (média móvel)
local autoOn: { [Player]: boolean } = {}
local fullWarnAt: { [Player]: number } = {}
local sellAt: { [Player]: number } = {}
local currentEvent: any = nil
local emitListeners: { (Player, any, string, number, any?) -> () } = {}
local pushListeners: { (Player) -> () } = {}

---------------------------------------------------------------------------
-- utilidades
---------------------------------------------------------------------------

-- chama um gancho do jogo sem deixar um erro dele derrubar a base
local function hook(name: string, ...): (boolean, any)
	local fn = Core.hooks[name]
	if type(fn) ~= "function" then
		return false, nil
	end
	local ok, result = pcall(fn, ...)
	if not ok then
		warn(`[Core] erro no gancho {name}:`, result)
		return false, nil
	end
	return true, result
end

function Core.remote(className: string, name: string): Instance
	local existing = remotes:FindFirstChild(name)
	if existing then
		return existing
	end
	local r = Instance.new(className)
	r.Name = name
	r.Parent = remotes
	return r
end

function Core.data(player: Player): any
	return PlayerData.get(player)
end

function Core.notify(player: Player, text: string, kind: string?)
	(remotes:FindFirstChild("Notify") :: RemoteEvent):FireClient(player, text, kind or "info")
end

function Core.notifyAll(text: string, kind: string?)
	(remotes:FindFirstChild("Notify") :: RemoteEvent):FireAllClients(text, kind or "info")
end

-- efeito no cliente: ("gain", n, pos?) ("earn", n) ("full") ("confetti") ("record", n) ou do jogo
function Core.fx(player: Player, kind: string, ...)
	(remotes:FindFirstChild("Fx") :: RemoteEvent):FireClient(player, kind, ...)
end

function Core.openPanel(player: Player, name: string, tab: string?)
	(remotes:FindFirstChild("Panel") :: RemoteEvent):FireClient(player, name, tab)
end

-- avisa os módulos (missões, tutorial) que algo aconteceu: Core.emit(player, "sell", 1)
function Core.emit(player: Player, kind: string, amount: number?, extra: any?)
	local data = PlayerData.get(player)
	if not data then
		return
	end
	local stats = data.Stats
	stats[kind] = (stats[kind] or 0) + (amount or 1)
	for _, fn in emitListeners do
		local ok, err = pcall(fn, player, data, kind, amount or 1, extra)
		if not ok then
			warn("[Core] emit", kind, err)
		end
	end
end

function Core.onEmit(fn: (Player, any, string, number, any?) -> ())
	table.insert(emitListeners, fn)
end

-- chamado depois de cada Core.push (missões de estado conferem aqui)
function Core.onPush(fn: (Player) -> ())
	table.insert(pushListeners, fn)
end

function Core.isRandomRestricted(player: Player): boolean
	return Monetization.isRandomRestricted(player)
end

function Core.hasPass(player: Player, name: string): boolean
	return Monetization.has(player, name)
end

---------------------------------------------------------------------------
-- multiplicadores
---------------------------------------------------------------------------

function Core.mods(player: Player): Rules.Mods
	local data = PlayerData.get(player)
	local m = Rules.mods(Config, Monetization.list(player), data and data.Boosts or {}, os.time(), currentEvent)
	-- passe de sorteio (mais ovos por vez) não vale pra quem tem a trava de item aleatório pago
	if Monetization.isRandomRestricted(player) then
		m.hatchCount = 1
	end
	return m
end

function Core.resourceMultiplier(player: Player): number
	local data = PlayerData.get(player)
	return if data then Rules.resourceMultiplier(Config, data, Core.mods(player)) else 1
end

function Core.currencyMultiplier(player: Player): number
	local data = PlayerData.get(player)
	return if data then Rules.currencyMultiplier(Config, data, Core.mods(player)) else 1
end

function Core.luck(player: Player): number
	return Core.mods(player).luck
end

function Core.capacity(player: Player): number
	local data = PlayerData.get(player)
	if not data then
		return 0
	end
	local mods = Core.mods(player)
	return if mods.infinite then math.huge else Rules.capacity(Config, data, mods)
end

function Core.isFull(player: Player): boolean
	local data = PlayerData.get(player)
	return data ~= nil and data.Resource >= Core.capacity(player)
end

function Core.upgradeLevel(player: Player, id: string): number
	local data = PlayerData.get(player)
	return if data then Rules.upgradeLevel(data, id) else 1
end

function Core.upgradeValue(player: Player, id: string): number?
	local data = PlayerData.get(player)
	return if data then Rules.upgradeValue(Config, data, id) else nil
end

function Core.boostActive(player: Player, id: string): boolean
	local data = PlayerData.get(player)
	return data ~= nil and (data.Boosts[id] or 0) > os.time()
end

-- auto ligado: tem passe ou boost de auto E o jogador deixou ligado no botão
function Core.isAuto(player: Player): boolean
	return autoOn[player] == true and Core.mods(player).auto
end

---------------------------------------------------------------------------
-- estado pro cliente
---------------------------------------------------------------------------

local function followKeys(data): string
	local keys = {}
	for _, uid in data.Equipped do
		local entry = Rules.findPet(data, uid)
		if entry then
			table.insert(keys, entry.id .. ":" .. (entry.e or 0) .. Mutations.keySuffix(entry.m, entry.sz))
		end
	end
	return table.concat(keys, ",")
end

local function updateLeaderstats(player: Player, data)
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		return
	end
	local currency = stats:FindFirstChild(Config.Currency.name)
	if currency and currency:IsA("StringValue") then
		currency.Value = Format.short(data.Currency)
	end
	local rebirths = stats:FindFirstChild("Rebirths")
	if rebirths and rebirths:IsA("IntValue") then
		rebirths.Value = data.Rebirths
	end
end

local function applySpeed(player: Player, data)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local up = Rules.upgradeByKind(Config, "speed")
	local speed = if up then (Rules.upgradeValue(Config, data, up.id) or 16) else 16
	humanoid.WalkSpeed = speed + Core.mods(player).walkSpeed
end

-- manda pro cliente tudo que a interface precisa
function Core.push(player: Player)
	local data = PlayerData.get(player)
	if not data then
		return
	end
	updateLeaderstats(player, data)
	local mods = Core.mods(player)
	local t, s = workspace:GetServerTimeNow(), os.time()
	local boosts = {}
	for id, ends in data.Boosts do
		if ends > s then
			boosts[id] = t + (ends - s) -- no relógio do servidor (workspace:GetServerTimeNow)
		end
	end
	player:SetAttribute("Pets", followKeys(data))
	player:SetAttribute("World", data.World)
	player:SetAttribute("Record", data.Record)
	player:SetAttribute("VIP", if Monetization.has(player, "VIP") then true else nil)
	local _, extra = hook("extraState", player, data)
	local starterLeft = if data.StarterSeenAt > 0
		then math.max(0, Config.Offers.STARTER_WINDOW - (data.PlayTime - data.StarterSeenAt))
		else 0
	;(remotes:FindFirstChild("State") :: RemoteEvent):FireClient(player, {
		Currency = data.Currency,
		Resource = data.Resource,
		Capacity = if mods.infinite then -1 else Rules.capacity(Config, data, mods),
		TotalResource = data.TotalResource,
		TotalEarned = data.TotalEarned,
		Record = data.Record,
		Upgrades = data.Upgrades,
		Worlds = data.Worlds,
		World = data.World,
		Rebirths = data.Rebirths,
		Pets = data.Pets,
		Equipped = data.Equipped,
		Index = data.Index,
		EggsOpened = data.EggsOpened,
		LastPet = data.LastPet,
		Boosts = boosts,
		Passes = Monetization.list(player),
		RandomRestricted = Monetization.isRandomRestricted(player),
		Mods = mods,
		ResourceMult = Rules.resourceMultiplier(Config, data, mods),
		CurrencyMult = Rules.currencyMultiplier(Config, data, mods),
		PetsMult = Rules.petsMult(Config, data),
		EquipMax = Rules.equipMax(Config, mods),
		Level = data.Level,
		Xp = data.Xp,
		PlayTime = data.PlayTime,
		StarterBought = data.StarterBought,
		StarterEnds = if starterLeft > 0 then t + starterLeft else 0,
		Limited = data.Limited,
		Auto = autoOn[player] == true,
		Game = extra,
	})
	applySpeed(player, data)
	for _, fn in pushListeners do
		task.spawn(fn, player)
	end
end

---------------------------------------------------------------------------
-- recurso e moeda
---------------------------------------------------------------------------

export type GiveOpts = { position: Vector3?, raw: boolean?, silent: boolean?, noPush: boolean? }

-- dá recurso: aplica multiplicadores (a menos que raw), respeita a mochila, mostra a pílula.
-- Devolve quanto entrou de fato (0 = mochila cheia).
function Core.giveResource(player: Player, base: number, opts: GiveOpts?): number
	local data = PlayerData.get(player)
	if not data or base <= 0 then
		return 0
	end
	local mods = Core.mods(player)
	local amount = if opts and opts.raw then base else Rules.gainAmount(Config, data, base, mods)
	local fit = Rules.fit(Config, data, amount, mods)
	if fit > 0 then
		data.Resource += fit
		data.TotalResource += fit
		Core.emit(player, "gain", fit)
		if not (opts and opts.silent) then
			Core.fx(player, "gain", fit, opts and opts.position)
		end
	end
	if fit < amount then
		local now = os.clock()
		if now - (fullWarnAt[player] or 0) > 2.5 then
			fullWarnAt[player] = now
			Core.fx(player, "full")
		end
	end
	if not (opts and opts.noPush) then
		Core.push(player)
	end
	return fit
end

-- tira recurso da mochila (o jogo usa se o recurso tiver outro uso)
function Core.takeResource(player: Player, amount: number): boolean
	local data = PlayerData.get(player)
	if not data or data.Resource < amount then
		return false
	end
	data.Resource -= amount
	Core.push(player)
	return true
end

export type CurrencyOpts = { earned: boolean?, reward: boolean?, position: Vector3?, silent: boolean?, noPush: boolean? }

-- dá moeda. earned (padrão true) = ganha jogando: conta no ritmo, no placar e na missão "earn".
-- reward = prêmio (missão, presente): conta no placar mas não na missão "earn".
function Core.giveCurrency(player: Player, amount: number, opts: CurrencyOpts?): number
	local data = PlayerData.get(player)
	amount = math.floor(amount)
	if not data or amount <= 0 then
		return 0
	end
	data.Currency += amount
	data.TotalEarned += amount
	local earned = not opts or opts.earned ~= false
	if earned and not (opts and opts.reward) then
		earnedNow[player] = (earnedNow[player] or 0) + amount
		Core.emit(player, "earn", amount)
	end
	if not (opts and opts.silent) then
		Core.fx(player, "earn", amount, opts and opts.position)
	end
	if not (opts and opts.noPush) then
		Core.push(player)
	end
	return amount
end

function Core.spend(player: Player, amount: number): boolean
	local data = PlayerData.get(player)
	if not data or amount < 0 or data.Currency < amount then
		return false
	end
	data.Currency -= amount
	return true
end

-- prêmio de "X segundos de ganho" (ritmo médio do jogador, mínimo do mundo)
function Core.rewardCurrency(player: Player, seconds: number, minimum: number?): number
	local data = PlayerData.get(player)
	if not data then
		return 0
	end
	local amount = math.max(minimum or 0, Rules.rewardAmount(Config, data, seconds, data.EarnRate, Core.mods(player)))
	return Core.giveCurrency(player, amount, { reward = true })
end

function Core.setRecord(player: Player, value: number)
	local data = PlayerData.get(player)
	if not data or value <= data.Record then
		return
	end
	local old = data.Record
	data.Record = value
	if old > 0 then
		Core.fx(player, "record", value)
	end
	Core.emit(player, "record", value)
	Core.push(player)
end

-- vende a mochila. Devolve as moedas ganhas (0 = nada pra vender)
function Core.sell(player: Player, opts: { position: Vector3? }?): number
	local data = PlayerData.get(player)
	if not data then
		return 0
	end
	local amount = math.floor(data.Resource)
	if amount <= 0 then
		local now = os.clock()
		if now - (sellAt[player] or 0) > 2 then
			sellAt[player] = now
			Core.notify(player, "Nothing to sell! Collect first", "bad")
		end
		return 0
	end
	local earned = Rules.sellValue(Config, data, amount, Core.mods(player))
	data.Resource -= amount
	Core.giveCurrency(player, earned, { position = opts and opts.position, noPush = true })
	Core.emit(player, "sell", 1, { amount = amount, earned = earned })
	hook("onSell", player, data, amount, earned)
	Core.push(player)
	return earned
end

---------------------------------------------------------------------------
-- boosts, pets e prêmios
---------------------------------------------------------------------------

function Core.giveBoost(player: Player, id: string, seconds: number): boolean
	local data = PlayerData.get(player)
	if not data or not Config.Boosts[id] or seconds <= 0 then
		return false
	end
	local now = os.time()
	data.Boosts[id] = math.max(now, data.Boosts[id] or 0) + seconds
	Core.push(player)
	return true
end

-- coloca um pet no inventário. opts = { e, m, sz, roll = true (sorteia mutação) }. Devolve o pet salvo.
function Core.grantPet(player: Player, petId: string, opts: { [string]: any }?): any
	local data = PlayerData.get(player)
	if not data or not Config._petById[petId] then
		return nil
	end
	local o = opts or {}
	local entry = { id = petId, u = data.NextUid, e = o.e or 0, m = o.m, sz = o.sz }
	data.NextUid += 1
	if o.roll then
		local m, sz, pm, ps = Mutations.roll(Core.luck(player), rng, ReplicatedStorage:GetAttribute("EventId"))
		entry.m, entry.sz = m, sz
		entry.chance = pm * ps -- só pra mostrar o "1 em N" (não vai pro save: tirado abaixo)
	end
	table.insert(data.Pets, entry)
	data.Index[petId] = true
	data.LastPet = entry.u
	-- equipa sozinho se tem vaga
	if #data.Equipped < Rules.equipMax(Config, Core.mods(player)) then
		table.insert(data.Equipped, entry.u)
	end
	return entry
end

-- entrega uma lista de prêmios (presente, tutorial, pacote, anúncio). Devolve o que saiu pra mostrar.
-- itens: { kind = "currency", seconds | amount } { kind = "boost", boost, seconds } { kind = "egg" }
--        { kind = "pet", pet } { kind = "resource", amount }
function Core.grantItems(player: Player, items: { any }): { { kind: string, text: string, pets: any? } }
	local data = PlayerData.get(player)
	local given = {}
	if not data then
		return given
	end
	for _, item in items do
		local kind = item.kind
		if kind == "currency" then
			local amount = if item.amount
				then Core.giveCurrency(player, item.amount, { reward = true, noPush = true })
				else Core.rewardCurrency(player, item.seconds or 60, item.min)
			table.insert(given, { kind = kind, text = "+" .. Format.amount(amount, Config.Currency.icon) })
		elseif kind == "boost" then
			local def = Config.Boosts[item.boost]
			if def and Core.giveBoost(player, item.boost, item.seconds or 300) then
				table.insert(given, { kind = kind, text = `{def.icon} {def.name} {(item.seconds or 300) // 60} min` })
			end
		elseif kind == "egg" then
			local egg = Rules.bestEgg(Config, data)
			local result = egg and Core.hatch(player, egg.id, 1, true)
			if result and result.ok then
				table.insert(given, { kind = kind, text = "Free " .. egg.name, pets = result.pets })
			else
				local amount = Core.rewardCurrency(player, 300)
				table.insert(given, { kind = "currency", text = "+" .. Format.amount(amount, Config.Currency.icon) })
			end
		elseif kind == "pet" then
			local entry = Core.grantPet(player, item.pet, { roll = false })
			if entry then
				table.insert(given, { kind = kind, text = Rules.petName(Config, entry), pets = { entry } })
			end
		elseif kind == "resource" then
			local got = Core.giveResource(player, item.amount or 0, { raw = true, noPush = true })
			table.insert(given, { kind = kind, text = "+" .. Format.amount(got, Config.Resource.icon) })
		end
	end
	Core.push(player)
	return given
end

---------------------------------------------------------------------------
-- ovos
---------------------------------------------------------------------------

-- choca count ovos (free = presente: não cobra). Devolve { ok, pets = { {entry, oneIn} }, msg }
function Core.hatch(player: Player, eggId: string, count: number?, free: boolean?): any
	local data = PlayerData.get(player)
	local egg = Config._eggById[eggId]
	if not data or not egg then
		return { ok = false }
	end
	if not Rules.worldUnlocked(data, egg.world or 1) then
		return { ok = false, msg = "Unlock " .. Rules.worldDef(Config, egg.world).name .. " first" }
	end
	local mods = Core.mods(player)
	local n = if free then 1 else math.clamp(math.floor(tonumber(count) or 1), 1, mods.hatchCount)
	if #data.Pets + n > Config.PetRules.inventoryMax then
		return { ok = false, msg = "Your pet inventory is full! Delete some pets" }
	end
	local price = egg.price * n
	if not free and not Core.spend(player, price) then
		return { ok = false, msg = "Not enough " .. string.lower(Config.Currency.name) }
	end
	local pets = {}
	for _ = 1, n do
		local petId = Rules.rollEgg(Config, egg, mods.luck, rng:NextNumber())
		local def = Config._petById[petId]
		local chance = 0
		for _, o in Rules.eggOdds(Config, egg, mods.luck) do
			if o.pet.id == petId then
				chance = o.chance
			end
		end
		local isNew = not data.Index[petId]
		local entry = Core.grantPet(player, petId, { roll = true })
		local total = chance * (entry.chance or 1)
		entry.chance = nil
		local tdef, sdef = Mutations.typeDef(entry.m), Mutations.sizeDef(entry.sz)
		local mutChance = (if tdef then tdef.chance else 1) * (if sdef then sdef.chance else 1)
		table.insert(pets, {
			entry = entry,
			isNew = isNew,
			name = Rules.petName(Config, entry),
			rarity = def.rarity,
			chance = chance, -- chance do pet no ovo (com a sorte de agora)
			oneIn = if total > 0 then 1 / total else 1, -- pet + mutação juntos ("1 em N")
			mutationOneIn = if tdef or sdef then 1 / mutChance else nil,
		})
	end
	data.EggsOpened += n
	Core.emit(player, "hatch", n)
	hook("onHatch", player, data, pets)
	Core.push(player)
	return { ok = true, pets = pets }
end

---------------------------------------------------------------------------
-- mundos e rebirth
---------------------------------------------------------------------------

local function spawnCFrame(player: Player, world: number): CFrame?
	local ok, cf = hook("spawnCFrame", player, world)
	if ok and typeof(cf) == "CFrame" then
		return cf
	end
	local fallback = nil
	for _, part in CollectionService:GetTagged("GdevSpawn") do
		if part:IsA("BasePart") then
			local w = part:GetAttribute("World")
			if w == world then
				return part.CFrame + Vector3.new(0, part.Size.Y / 2 + 3.5, 0)
			elseif w == nil or w == 1 then
				fallback = part.CFrame + Vector3.new(0, part.Size.Y / 2 + 3.5, 0)
			end
		end
	end
	return fallback
end

local function moveToWorld(player: Player, world: number)
	local character = player.Character
	local cf = spawnCFrame(player, world)
	if character and cf then
		character:PivotTo(cf)
	end
end

function Core.travel(player: Player, world: any): any
	local data = PlayerData.get(player)
	world = tonumber(world)
	if not data or not world or not Config.Worlds[world] then
		return { ok = false }
	end
	if not Rules.worldUnlocked(data, world) then
		return { ok = false, msg = "This world is locked" }
	end
	data.World = world
	moveToWorld(player, world)
	Core.emit(player, "travel", 1, { world = world })
	hook("onWorldChanged", player, data, world)
	Core.notify(player, "Welcome to " .. Config.Worlds[world].name, "good")
	Core.push(player)
	return { ok = true }
end

-- libera o mundo pagando a moeda e já viaja
function Core.unlockWorld(player: Player, world: any): any
	local data = PlayerData.get(player)
	world = tonumber(world)
	if not data or not world then
		return { ok = false }
	end
	local ok, why = Rules.canUnlockWorld(Config, data, world)
	if not ok then
		if why == "owned" then
			return Core.travel(player, world)
		end
		local def = Config.Worlds[world]
		local msg = if why == "rebirths"
			then "Needs " .. (def.rebirths or 0) .. " rebirths"
			elseif why == "previous" then "Unlock the previous world first"
			elseif why == "currency" then "Not enough " .. string.lower(Config.Currency.name)
			else nil
		return { ok = false, msg = msg }
	end
	data.Currency -= Config.Worlds[world].price or 0
	data.Worlds[tostring(world)] = true
	Core.emit(player, "unlockWorld", 1, { world = world })
	Core.fx(player, "confetti")
	return Core.travel(player, world)
end

-- renasce. free = produto "pular rebirth" (não cobra)
function Core.rebirth(player: Player, free: boolean?): any
	local data = PlayerData.get(player)
	if not data then
		return { ok = false }
	end
	local cost = Rules.rebirthCost(Config, data.Rebirths)
	if not free and data.Currency < cost then
		return { ok = false, msg = "Not enough " .. string.lower(Config.Currency.name) }
	end
	local r = Config.Rebirth
	data.Currency = 0
	data.Resource = 0
	local kept = {}
	for _, id in r.keepUpgrades do
		kept[id] = data.Upgrades[id]
	end
	data.Upgrades = kept
	if not r.keepWorlds then
		data.Worlds = {}
		data.World = 1
	end
	data.Rebirths += 1
	hook("onRebirth", player, data)
	Core.emit(player, "rebirth", 1)
	Core.fx(player, "confetti")
	Core.notify(player, `REBIRTH {data.Rebirths}! {Format.mult(Rules.rebirthCurrencyMult(Config, data.Rebirths))} {Config.Currency.name}`, "good")
	moveToWorld(player, data.World)
	Core.push(player)
	task.spawn(PlayerData.save, player)
	return { ok = true }
end

---------------------------------------------------------------------------
-- remotes do cliente
---------------------------------------------------------------------------

local function buyUpgrade(player: Player, data, id: any): any
	local def = type(id) == "string" and Config._upgradeById[id]
	if not def then
		return { ok = false }
	end
	local nextDef, n = Rules.nextLevel(Config, data, id)
	if not nextDef then
		return { ok = false, msg = "MAX" }
	end
	if not Core.spend(player, nextDef.price) then
		return { ok = false, msg = "Not enough " .. string.lower(Config.Currency.name) }
	end
	data.Upgrades[id] = n
	Core.emit(player, "buy", 1, { upgrade = id, level = n })
	hook("onUpgrade", player, data, id, n)
	Core.notify(player, "Bought " .. (nextDef.name or def.name) .. "!", "good")
	Core.push(player)
	return { ok = true, level = n }
end

local function onBuy(player: Player, kind: any, a: any, b: any): any
	local data = PlayerData.get(player)
	if not data or type(kind) ~= "string" then
		return { ok = false }
	end
	if kind == "upgrade" then
		return buyUpgrade(player, data, a)
	elseif kind == "world" then
		return Core.unlockWorld(player, a)
	elseif kind == "egg" then
		if type(a) ~= "string" then
			return { ok = false }
		end
		return Core.hatch(player, a, tonumber(b) or 1, false)
	elseif kind == "pass" or kind == "product" then
		if type(a) ~= "string" then
			return { ok = false }
		end
		local ok, msg = Monetization.prompt(player, kind, a)
		return { ok = ok, msg = msg }
	end
	local handler = Core.buyHandlers[kind]
	if handler then
		return handler(player, data, a, b)
	end
	return { ok = false }
end

local function evolve(player: Player, data, uid: number): any
	local entry = Rules.findPet(data, uid)
	if not entry or not Rules.canEvolve(Config, data, entry) then
		return { ok = false, msg = `You need {Config.PetRules.evolveNeeded} of the same pet to evolve` }
	end
	local key = Rules.petKey(entry)
	-- usa esse e os outros iguais (os não equipados primeiro); herda a melhor mutação
	local same = {}
	for _, other in data.Pets do
		if other.u ~= uid and Rules.petKey(other) == key then
			table.insert(same, other)
		end
	end
	table.sort(same, function(x, y)
		local ex, ey = Rules.isEquipped(data, x.u), Rules.isEquipped(data, y.u)
		if ex ~= ey then
			return not ex
		end
		return Rules.petPower(Config, x) < Rules.petPower(Config, y)
	end)
	local used = { entry }
	for i = 1, Config.PetRules.evolveNeeded - 1 do
		table.insert(used, same[i])
	end
	local m, sz = nil, nil
	local wasEquipped = false
	for _, p in used do
		m = Mutations.best(m, p.m, Mutations.typeDef)
		sz = Mutations.best(sz, p.sz, Mutations.sizeDef)
		if Rules.isEquipped(data, p.u) then
			wasEquipped = true
		end
		local _, i = Rules.findPet(data, p.u)
		if i then
			table.remove(data.Pets, i)
		end
		local ei = table.find(data.Equipped, p.u)
		if ei then
			table.remove(data.Equipped, ei)
		end
	end
	local newEntry = { id = entry.id, u = data.NextUid, e = (entry.e or 0) + 1, m = m, sz = sz }
	data.NextUid += 1
	table.insert(data.Pets, newEntry)
	if wasEquipped then
		table.insert(data.Equipped, newEntry.u)
	end
	Core.emit(player, "evolve", 1)
	Core.fx(player, "confetti")
	Core.notify(player, "Evolved into " .. Rules.petName(Config, newEntry) .. "!", "good")
	Core.push(player)
	return { ok = true, uid = newEntry.u }
end

local function onPetAction(player: Player, action: any, uid: any): any
	local data = PlayerData.get(player)
	if not data or type(action) ~= "string" then
		return { ok = false }
	end
	local max = Rules.equipMax(Config, Core.mods(player))
	if action == "equipBest" then
		data.Equipped = Rules.bestPets(Config, data, max)
		Core.push(player)
		return { ok = true }
	elseif action == "unequipAll" then
		data.Equipped = {}
		Core.push(player)
		return { ok = true }
	end
	uid = tonumber(uid)
	local entry = uid and Rules.findPet(data, uid)
	if not entry or not Config._petById[entry.id] then
		return { ok = false }
	end
	if action == "equip" then
		if Rules.isEquipped(data, uid) then
			return { ok = true }
		end
		if #data.Equipped >= max then
			return { ok = false, msg = `Max {max} pets equipped` }
		end
		table.insert(data.Equipped, uid)
	elseif action == "unequip" then
		local i = table.find(data.Equipped, uid)
		if i then
			table.remove(data.Equipped, i)
		end
	elseif action == "delete" then
		local i = table.find(data.Equipped, uid)
		if i then
			table.remove(data.Equipped, i)
		end
		local _, pi = Rules.findPet(data, uid)
		if pi then
			table.remove(data.Pets, pi)
		end
	elseif action == "evolve" then
		return evolve(player, data, uid)
	else
		return { ok = false }
	end
	Core.push(player)
	return { ok = true }
end

local function onAction(player: Player, payload: any)
	local data = PlayerData.get(player)
	if not data then
		return
	end
	local now = os.clock()
	local hasCanAct, allowed = hook("canAct", player, data)
	if hasCanAct then
		if not allowed then
			return
		end
	elseif now - (lastAction[player] or 0) < Config.ACTION_COOLDOWN then
		return
	end
	lastAction[player] = now
	local base
	if type(Core.hooks.onAction) == "function" then
		local _, result = hook("onAction", player, data, payload)
		base = result
	else
		local ok, gain = hook("getResourceGain", player, data, { payload = payload })
		base = if ok and type(gain) == "number" then gain else Rules.baseGain(Config, data)
	end
	-- só conta como ação (missão, tutorial, XP) quando rendeu algo: apertar longe do alvo não vale
	if type(base) == "number" and base > 0 then
		Core.emit(player, "action", 1)
		Core.giveResource(player, base)
	end
end

-- ganho padrão de uma ação (o jogo pode usar no onAction)
function Core.actionGain(player: Player, ctx: any?): number
	local data = PlayerData.get(player)
	if not data then
		return 0
	end
	local ok, gain = hook("getResourceGain", player, data, ctx or {})
	return if ok and type(gain) == "number" then gain else Rules.baseGain(Config, data)
end

---------------------------------------------------------------------------
-- produtos pagos
---------------------------------------------------------------------------

local function deliver(player: Player, product, name: string): boolean
	local data = PlayerData.get(player)
	if not data then
		return false
	end
	local kind = product.kind
	if kind == "starter" then
		if data.StarterBought then
			-- comprou de novo (fora do jogo): entrega os boosts mesmo assim, só não marca de novo
			Core.grantItems(player, product.rewards or {})
			return true
		end
		data.StarterBought = true
		Core.grantItems(player, product.rewards or {})
		Core.fx(player, "confetti")
		Core.notify(player, "Thanks! " .. (product.name or "Starter Pack") .. " delivered!", "good")
		task.spawn(PlayerData.save, player)
		return true
	elseif kind == "boost" then
		return Core.giveBoost(player, product.boost, product.seconds or 900)
	elseif kind == "pet" then
		local entry = Core.grantPet(player, product.pet, { roll = false })
		if entry then
			Core.notify(player, Rules.petName(Config, entry) .. " is yours!", "good")
			Core.push(player)
			task.spawn(PlayerData.save, player)
		end
		return entry ~= nil
	elseif kind == "skipRebirth" then
		return Core.rebirth(player, true).ok == true
	elseif kind == "mutationReroll" then
		local entry = Rules.findPet(data, data.LastPet or 0)
		if not entry then
			Core.notify(player, "No recent pet to reroll", "bad")
			return true -- pago: não trava a fila do Roblox (o pet sumiu); avisa e segue
		end
		local newM = Mutations.rollReroll(entry.m, Core.luck(player), rng)
		if newM then
			entry.m = newM
			Core.notify(player, "New mutation: " .. (Mutations.typeDef(newM) :: any).name .. "!", "good")
		end
		Core.push(player)
		return true
	elseif kind == "adReward" then
		Core.grantItems(player, { Config.Social.adReward })
		return true
	elseif kind == "custom" then
		local ok, result = hook("grantProduct", player, data, product, name)
		return ok and result == true
	end
	return false
end

---------------------------------------------------------------------------
-- eventos por data
---------------------------------------------------------------------------

local function utc(t: { year: number, month: number, day: number }, endOfDay: boolean): number
	return os.time({
		year = t.year,
		month = t.month,
		day = t.day,
		hour = if endOfDay then 23 else 0,
		min = if endOfDay then 59 else 0,
		sec = 0,
	})
end

-- liga/desliga um evento na mão (id de Config.Events ou nil)
function Core.setEvent(id: string?)
	local def = nil
	for _, e in Config.Events do
		if e.id == id then
			def = e
		end
	end
	currentEvent = def
	ReplicatedStorage:SetAttribute("EventId", if def then def.id else "")
	ReplicatedStorage:SetAttribute("EventName", if def then (def.icon or "") .. " " .. def.name else "")
	for _, p in Players:GetPlayers() do
		Core.push(p)
	end
end

local function checkEvents()
	local now = os.time()
	local active = nil
	for _, e in Config.Events do
		if e.from and e.to and now >= utc(e.from, false) and now <= utc(e.to, true) then
			active = e.id
		end
	end
	local current = if currentEvent then currentEvent.id else nil
	if active ~= current then
		Core.setEvent(active)
	end
end

---------------------------------------------------------------------------
-- mapa: pontos de venda, barracas, ovos (tags do CollectionService)
---------------------------------------------------------------------------

local function prompt(part: Instance, action: string, object: string, attrs: { [string]: any }): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.ObjectText = object
	p.HoldDuration = 0
	p.MaxActivationDistance = 12
	p.RequiresLineOfSight = false
	for k, v in attrs do
		p:SetAttribute(k, v)
	end
	p.Parent = part
	return p
end

local function watchTag(tag: string, fn: (Instance) -> ())
	for _, inst in CollectionService:GetTagged(tag) do
		task.spawn(fn, inst)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(fn)
end

local function setupMap()
	watchTag("GdevSell", function(part)
		if not part:IsA("BasePart") then
			return
		end
		local p = prompt(part, "Sell", Config.Resource.name, {})
		p.Triggered:Connect(function(player)
			Core.sell(player, { position = part.Position })
		end)
		-- encostar também vende (1x por segundo)
		part.Touched:Connect(function(hit)
			local player = Players:GetPlayerFromCharacter(hit.Parent)
			if player and os.clock() - (sellAt[player] or 0) > 1 then
				local data = PlayerData.get(player)
				if data and data.Resource >= 1 then
					sellAt[player] = os.clock()
					Core.sell(player, { position = part.Position })
				end
			end
		end)
	end)
	watchTag("GdevShop", function(part)
		if part:IsA("BasePart") or part:IsA("Attachment") then
			prompt(part, "Open", "Shop", { Panel = "Shop", Tab = part:GetAttribute("Tab") or "Upgrades" })
		end
	end)
	watchTag("GdevEgg", function(part)
		local egg = Config._eggById[part:GetAttribute("Egg") or ""]
		if egg and (part:IsA("BasePart") or part:IsA("Attachment")) then
			prompt(part, "Open", egg.name, { Panel = "Egg", Egg = egg.id })
		end
	end)
end

---------------------------------------------------------------------------
-- ciclo do jogador
---------------------------------------------------------------------------

local function setupPlayer(player: Player)
	local data = PlayerData.load(player)
	if not player.Parent then
		PlayerData.release(player)
		return
	end
	Monetization.loadPlayer(player)

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local currency = Instance.new("StringValue")
	currency.Name = Config.Currency.name
	currency.Parent = stats
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Parent = stats
	stats.Parent = player

	hook("onPlayerReady", player, data)

	local function onCharacter(character: Model)
		character:WaitForChild("HumanoidRootPart", 5)
		task.wait(0.1)
		if character.Parent and player.Parent then
			moveToWorld(player, data.World)
			applySpeed(player, data)
			hook("onCharacter", player, character, data)
		end
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	Core.push(player)
end

local function cleanupPlayer(player: Player)
	PlayerData.release(player)
	Monetization.removePlayer(player)
	lastAction[player] = nil
	earnedNow[player] = nil
	autoOn[player] = nil
	fullWarnAt[player] = nil
	sellAt[player] = nil
end

-- 1x por segundo: tempo de jogo, ritmo de ganho, Starter Pack, boost que acabou
local function startClock()
	task.spawn(function()
		local beat = 0
		while true do
			task.wait(1)
			beat += 1
			local now = os.time()
			for player, session in PlayerData.all() do
				local data = session.data
				data.PlayTime += 1
				data.EarnRate = Rules.updateRate(Config, data.EarnRate, earnedNow[player] or 0)
				earnedNow[player] = 0
				local changed = false
				if
					data.StarterSeenAt == 0
					and not data.StarterBought
					and Config.Products.Starter
					and Config.Products.Starter.id ~= 0
					and data.PlayTime >= Config.Offers.STARTER_MIN_PLAYTIME
				then
					data.StarterSeenAt = data.PlayTime
					changed = true
				end
				for id, ends in data.Boosts do
					if ends <= now then
						data.Boosts[id] = nil
						changed = true
					end
				end
				if changed then
					Core.push(player)
				end
			end
			if beat % 60 == 0 then
				checkEvents()
			end
		end
	end)
end

local function startAuto()
	task.spawn(function()
		while true do
			task.wait(Config.AUTO_SECONDS)
			for player in PlayerData.all() do
				if Core.isAuto(player) then
					local data = PlayerData.get(player)
					local ok = hook("autoTick", player, data)
					if not ok and type(Core.hooks.autoTick) ~= "function" and not Core.isFull(player) then
						Core.emit(player, "action", 1, { auto = true })
						Core.giveResource(player, Core.actionGain(player, { auto = true }))
					end
				end
			end
		end
	end)
end

local function startAutosave()
	task.spawn(function()
		while true do
			task.wait(Config.AUTOSAVE_SECONDS)
			for player in PlayerData.all() do
				task.spawn(PlayerData.save, player)
			end
		end
	end)
end

---------------------------------------------------------------------------

local started = false

function Core.start(hooks: { [string]: any }?)
	if started then
		return
	end
	started = true
	Core.hooks = hooks or {}
	for name in Core.hooks do
		if not table.find(GameApi.HOOKS, name) and name ~= "grantProduct" then
			warn(`[Core] gancho desconhecido "{name}" (confira o nome em GameApi.HOOKS)`)
		end
	end
	for _, e in GameApi.validate(Config) do
		warn("[Config] " .. e)
	end
	if type(Core.hooks.defaultData) == "function" then
		PlayerData.gameDefault = Core.hooks.defaultData
	end

	remotes = Instance.new("Folder")
	remotes.Name = "Remotes"
	remotes.Parent = ReplicatedStorage
	Core.remote("RemoteEvent", "State")
	Core.remote("RemoteEvent", "Notify")
	Core.remote("RemoteEvent", "Fx")
	Core.remote("RemoteEvent", "Panel")
	local action = Core.remote("RemoteEvent", "Action") :: RemoteEvent
	local auto = Core.remote("RemoteEvent", "Auto") :: RemoteEvent
	local ready = Core.remote("RemoteEvent", "Ready") :: RemoteEvent
	local buy = Core.remote("RemoteFunction", "Buy") :: RemoteFunction
	local sell = Core.remote("RemoteFunction", "Sell") :: RemoteFunction
	local petAction = Core.remote("RemoteFunction", "PetAction") :: RemoteFunction
	local travel = Core.remote("RemoteFunction", "Travel") :: RemoteFunction
	local rebirth = Core.remote("RemoteFunction", "Rebirth") :: RemoteFunction

	action.OnServerEvent:Connect(onAction)
	auto.OnServerEvent:Connect(function(player, on)
		autoOn[player] = on == true
		Core.push(player)
	end)
	-- o cliente avisa quando a interface nasceu: manda o estado de novo (pode ter chegado antes)
	ready.OnServerEvent:Connect(Core.push)
	buy.OnServerInvoke = onBuy
	sell.OnServerInvoke = function(player)
		return { ok = true, earned = Core.sell(player) }
	end
	petAction.OnServerInvoke = onPetAction
	travel.OnServerInvoke = Core.travel
	rebirth.OnServerInvoke = function(player)
		return Core.rebirth(player, false)
	end

	Monetization.init(Core.push, deliver)

	-- sistemas da base (cada um recebe o Core)
	local systems = { "FreeGifts", "Quests", "Tutorial", "Portals", "Leaderboards", "LimitedStock", "Social" }
	for _, name in systems do
		local module = script.Parent:FindFirstChild(name)
		if module then
			local ok, err = pcall(function()
				(require(module) :: any).start(Core)
			end)
			if not ok then
				warn(`[Core] {name} não ligou:`, err)
			end
		end
	end

	setupMap()
	checkEvents()

	Players.PlayerAdded:Connect(setupPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(setupPlayer, player)
	end
	Players.PlayerRemoving:Connect(cleanupPlayer)

	game:BindToClose(function()
		local pending = 0
		for player in PlayerData.all() do
			pending += 1
			task.spawn(function()
				PlayerData.save(player)
				pending -= 1
			end)
		end
		local t0 = os.clock()
		while pending > 0 and os.clock() - t0 < 25 do
			task.wait(0.2)
		end
	end)

	startClock()
	startAuto()
	startAutosave()
end

return Core
