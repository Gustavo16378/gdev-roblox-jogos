--[[
	Vacuum: a mecânica do Aspire o Oceano no servidor.

	Ação (segurar o clique / botão ASPIRAR perto da água): os litros do bico (x multiplicadores)
	saem da bacia do mundo e entram no tanque. O nível é por jogador e fica salvo em data.Game.B:
	  B["w"] = { d = litros já aspirados, c = quantas vezes encheu de novo, g = { [índice] = true }
	             (coisas do fundo já pegas nessa enchida), e = os.time() de quando esvaziou }
	Conforme a água baixa, as coisas do fundo aparecem (o cliente desenha; aqui só confere):
	pegar dá moeda (segundos do ritmo de ganho) e o baú pode dar um pet do ovo do mundo.
	Esvaziou: prêmio + confete, um tempo pra pegar o tesouro e enche de novo (um pouco maior).

	Vacuum.hooks(Core) -> (ganchos pro Core.start, start() pra chamar depois dele).
	Remotes do jogo: AsoLoot (RF: índice da coisa do fundo -> { ok, kind, amount }).
	Efeitos (Core.fx): "drained" (w, moedas), "refill" (w), "loot" (w, índice, kind), "pump" (w).
	Missões/tutorial: emite "action", "loot", "chest" e "drain".
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Water = require(ReplicatedStorage.Shared.Water)
local Map = require(script.Parent.Map)
local Gear = require(script.Parent.Gear)

local Vacuum = {}

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

function Vacuum.hooks(Core)
	local Config = Core.config
	local Rules = Core.Rules
	local W = Config.Water
	local tipAt: { [Player]: number } = {}
	local pushAt: { [Player]: number } = {}
	local pushPending: { [Player]: boolean } = {}

	-- push com freio (segurar o clique manda ~7 ações por segundo)
	local function pushSoon(player: Player)
		local now = os.clock()
		if now - (pushAt[player] or 0) >= 0.25 then
			pushAt[player] = now
			Core.push(player)
		elseif not pushPending[player] then
			pushPending[player] = true
			task.delay(0.25, function()
				pushPending[player] = nil
				if player.Parent then
					pushAt[player] = os.clock()
					Core.push(player)
				end
			end)
		end
	end

	local function tip(player: Player, text: string, kind: string?)
		local now = os.clock()
		if now - (tipAt[player] or 0) > 3 then
			tipAt[player] = now
			Core.notify(player, text, kind or "tip")
		end
	end

	local function eggOf(w: number)
		for _, egg in Config.Eggs do
			if (egg.world or 1) == w then
				return egg
			end
		end
		return nil
	end

	local function drained(player: Player, data, w: number, b)
		b.e = os.time()
		data.Game.Drains = (data.Game.Drains or 0) + 1
		local def = Config.Worlds[w]
		local amount = Core.rewardCurrency(player, W.DRAIN_REWARD.seconds, W.DRAIN_REWARD.min * (def.valueMult or 1))
		Core.emit(player, "drain", 1, { world = w })
		Core.fx(player, "confetti")
		Core.fx(player, "drained", w, amount)
	end

	local function refill(player: Player, w: number, b)
		b.d = 0
		b.c += 1
		b.g = {}
		b.e = nil
		Core.fx(player, "refill", w)
		Core.push(player)
	end

	-- uma aspirada (clique, segurar ou auto). Devolve os litros que entraram.
	local function suck(player: Player, data, auto: boolean?): number
		local w = data.World
		local b = Water.state(data.Game, w)
		if b.e then
			if not auto then
				tip(player, "Grab the treasure before it refills!")
			end
			return 0
		end
		local root = rootOf(player)
		if not root or Map.distanceToWater(w, root.Position) > W.REACH then
			if not auto then
				tip(player, "Get closer to the water!")
			end
			return 0
		end
		if Core.isFull(player) then
			Core.fx(player, "full")
			return 0
		end
		local volume = Water.volume(Config, w, b.c)
		local remaining = math.max(0, volume - b.d)
		local amount = Rules.gainAmount(Config, data, Core.actionGain(player), Core.mods(player))
		amount = math.min(amount, remaining)
		local fit = Core.giveResource(player, amount, { raw = true, noPush = true })
		if fit <= 0 then
			return 0
		end
		b.d += fit
		Core.emit(player, "action", 1, if auto then { auto = true } else nil)
		if b.d >= volume - 1e-6 then
			b.d = volume
			drained(player, data, w, b)
		end
		pushSoon(player)
		return fit
	end

	-- pegar uma coisa do fundo (o cliente pede pelo índice)
	local function loot(player: Player, index: any): any
		local data = Core.data(player)
		index = tonumber(index)
		if not data or not index then
			return { ok = false }
		end
		local w = data.World
		local spot = Water.spots(Config, w)[index]
		if not spot then
			return { ok = false }
		end
		local b = Water.state(data.Game, w)
		local key = tostring(index)
		if b.g[key] then
			return { ok = false }
		end
		local f = Water.fraction(b.d, Water.volume(Config, w, b.c))
		if not Water.exposed(spot, f) then
			return { ok = false }
		end
		local root = rootOf(player)
		local pos = Map.spotPosition(w, spot)
		if not root or not pos or (root.Position - pos).Magnitude > W.PICK_RANGE then
			return { ok = false, msg = "far" }
		end
		b.g[key] = true
		local def = Water.loot(Config, spot.kind)
		local amount = Core.rewardCurrency(player, def.seconds, nil)
		data.Game.Loot = (data.Game.Loot or 0) + 1
		Core.emit(player, "loot", 1, { kind = spot.kind })
		Core.fx(player, "loot", w, index, spot.kind)
		local pet = nil
		if spot.kind == "Chest" then
			data.Game.Chests = (data.Game.Chests or 0) + 1
			Core.emit(player, "chest", 1)
			-- pet bônus de graça (jogando): sorteio do ovo do mundo, sem cobrar
			local egg = eggOf(w) or Rules.bestEgg(Config, data)
			if egg and def.pet and math.random() < def.pet then
				local result = Core.hatch(player, egg.id, 1, true)
				if result and result.ok and result.pets[1] then
					pet = result.pets[1].name
					Core.notify(player, "Bonus pet: " .. pet .. "!", "good")
				end
			end
		end
		-- vazia e pegou tudo: enche logo
		if b.e and Water.allCollected(Config, w, b) then
			b.e = math.min(b.e, os.time() - W.REFILL_SECONDS + W.REFILL_AFTER_ALL)
		end
		Core.push(player)
		return { ok = true, kind = spot.kind, amount = amount, pet = pet }
	end

	-- enche de novo as bacias vazias (1x por segundo)
	local function startRefills()
		task.spawn(function()
			while true do
				task.wait(1)
				local now = os.time()
				for _, player in Players:GetPlayers() do
					local data = Core.data(player)
					if data and data.Game and data.Game.B then
						for key, b in data.Game.B do
							local w = tonumber(key)
							if w and type(b) == "table" and b.e and now - b.e >= W.REFILL_SECONDS then
								refill(player, w, Water.state(data.Game, w))
							end
						end
					end
				end
			end
		end)
	end

	local hooks = {
		defaultData = function()
			return { B = {}, Loot = 0, Chests = 0, Drains = 0 }
		end,
		onPlayerReady = function(_player: Player, data)
			data.Game.B = data.Game.B or {}
		end,
		onCharacter = function(player: Player, _character: Model, data)
			task.defer(Gear.equip, player, data)
		end,
		onAction = function(player: Player, data, _payload)
			suck(player, data, false)
			return nil -- a base não dá recurso de novo: o suck já deu (com o limite da bacia)
		end,
		autoTick = function(player: Player, data)
			suck(player, data, true)
		end,
		onUpgrade = function(player: Player, data, _id: string, _level: number)
			Gear.equip(player, data)
		end,
		onRebirth = function(player: Player, data)
			-- o nível da água de cada mundo continua (é o progresso do mapa); bico e tanque voltam
			task.defer(Gear.equip, player, data)
		end,
		onSell = function(player: Player, data, _sold: number, _earned: number)
			Core.fx(player, "pump", data.World)
		end,
		extraState = function(_player: Player, data)
			local w = data.World
			local b = Water.state(data.Game, w)
			local volume = Water.volume(Config, w, b.c)
			local got = {}
			for key in b.g do
				table.insert(got, tonumber(key))
			end
			return {
				W = w,
				F = Water.fraction(b.d, volume),
				D = b.d,
				V = volume,
				C = b.c,
				Got = got,
				RefillIn = if b.e then math.max(0, b.e + W.REFILL_SECONDS - os.time()) else nil,
				Loot = data.Game.Loot or 0,
				Chests = data.Game.Chests or 0,
				Drains = data.Game.Drains or 0,
			}
		end,
	}

	-- liga o remote e o relógio das enchidas (depois do Core.start: a pasta Remotes já existe)
	local function start()
		local remote = Core.remote("RemoteFunction", "AsoLoot") :: RemoteFunction
		remote.OnServerInvoke = loot
		startRefills()
		Players.PlayerRemoving:Connect(function(p)
			tipAt[p] = nil
			pushAt[p] = nil
			pushPending[p] = nil
		end)
	end

	return hooks, start
end

return Vacuum
