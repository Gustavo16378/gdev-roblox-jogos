--[[
	Mining: a mecânica do jogo-modelo (o que cada jogo novo troca pela dele).
	Ação: bater numa pedra perto (clique na pedra ou botão MINERAR) -> pedras na mochila.
	O resto (mochila, venda, loja, pets, mundos, rebirth, missões...) é da base.
]]

local CollectionService = game:GetService("CollectionService")

local Mining = {}

local REACH = 16 -- studs: até onde a picareta alcança

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- pedra mais perto dentro do alcance (no mundo do jogador)
local function closestRock(player: Player, world: number): BasePart?
	local root = rootOf(player)
	if not root then
		return nil
	end
	local best, bestD = nil, REACH
	for _, rock in CollectionService:GetTagged("ModeloRock") do
		if rock:IsA("BasePart") and rock:GetAttribute("World") == world then
			local d = (rock.Position - root.Position).Magnitude - rock.Size.Magnitude / 2
			if d < bestD then
				best, bestD = rock, d
			end
		end
	end
	return best
end

function Mining.hooks(Core)
	local function hit(player: Player, data, rock: BasePart?): number?
		if not rock then
			return nil
		end
		if Core.isFull(player) then
			Core.fx(player, "full")
			return nil
		end
		-- avisa todo mundo pra pedra "pular" (efeito no cliente)
		Core.remote("RemoteEvent", "RockHit"):FireAllClients(rock)
		return Core.actionGain(player)
	end

	return {
		-- remote do efeito da pedra existe antes de qualquer cliente pedir
		onPlayerReady = function(_player: Player, _data)
			Core.remote("RemoteEvent", "RockHit")
		end,
		-- estado próprio do jogo (data.Game): aqui só um contador de exemplo
		defaultData = function()
			return { RocksHit = 0 }
		end,
		-- o cliente manda { rock = peça } (clique) ou nada (botão MINERAR: pega a mais perto)
		onAction = function(player: Player, data, payload)
			local rock = nil
			if type(payload) == "table" and typeof(payload.rock) == "Instance" then
				local candidate = payload.rock
				local root = rootOf(player)
				if candidate:IsA("BasePart") and CollectionService:HasTag(candidate, "ModeloRock") and root
					and (candidate.Position - root.Position).Magnitude - candidate.Size.Magnitude / 2 <= REACH then
					rock = candidate
				end
			end
			rock = rock or closestRock(player, data.World)
			local gain = hit(player, data, rock)
			if gain then
				data.Game.RocksHit += 1
			end
			return gain
		end,
		-- ganho por golpe: o valor da picareta (melhoria kind "gain"). Igual ao padrão; fica de exemplo.
		getResourceGain = function(_player: Player, data, _ctx)
			return Core.Rules.baseGain(Core.config, data)
		end,
		-- auto (passe AutoAction ou boost "auto"): bate na pedra mais perto
		autoTick = function(player: Player, data)
			local gain = hit(player, data, closestRock(player, data.World))
			if gain then
				Core.emit(player, "action", 1, { auto = true })
				Core.giveResource(player, gain)
			end
		end,
		onSell = function(player: Player, _data, sold: number, earned: number)
			if sold >= 100 then
				Core.notify(player, "Big sale! +" .. earned, "good")
			end
		end,
		extraState = function(_player: Player, data)
			return { RocksHit = data.Game.RocksHit }
		end,
	}
end

return Mining
