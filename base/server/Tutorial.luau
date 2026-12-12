--[[
	Tutorial (servidor): etapa salva no save e avanço pelas ações de verdade (Core.emit).
	As etapas vêm do Config do jogo (Config.Tutorial.steps):
	  { title, text, target? = alvo do mapa (setas no chão), ui? = botão da grade que pisca,
	    done = { kind, count } }
	kind de done: qualquer kind do Core.emit ("action", "sell", "buy", "hatch"...) ou "arrive"
	(chegou perto do alvo: o cliente avisa e o servidor confere a distância).

	Save: data.TutorialStep (0 = nunca começou, 1..N = etapa, -1 = terminou ou pulou),
	data.TutorialProgress (quanto da etapa atual), data.TutorialRewarded (prêmio só uma vez,
	só pra quem termina; quem pula não ganha).

	Remotes: TutorialState (RE s->c: { step, progress, count, rewarded }), Tutorial (RF c->s:
	"skip", "restart", "arrive").
	Alvos do mapa: tag GdevTarget (Target = nome) e as tags da base: Sell = GdevSell,
	Shop = GdevShop, Egg = GdevEgg, Portal = GdevPortal. Atributo World = n limita ao mundo n.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local PlayerData = require(script.Parent.PlayerData)

local Config = GameApi.config()
local T = Config.Tutorial
local DONE = -1

local Tutorial = {}

Tutorial.TAGS = { Sell = "GdevSell", Shop = "GdevShop", Egg = "GdevEgg", Portal = "GdevPortal" }

local core: any
local stateRemote: RemoteEvent

local function push(player: Player)
	local data = PlayerData.get(player)
	if not data then
		return
	end
	local step = T.steps[data.TutorialStep]
	stateRemote:FireClient(player, {
		step = data.TutorialStep,
		progress = data.TutorialProgress or 0,
		count = if step then (step.done.count or 1) else 0,
		rewarded = data.TutorialRewarded == true,
	})
end

local function finish(player: Player, data)
	data.TutorialStep = DONE
	data.TutorialProgress = 0
	local items = nil
	if not data.TutorialRewarded then
		data.TutorialRewarded = true
		items = core.grantItems(player, T.reward or {})
		core.fx(player, "confetti")
		task.spawn(PlayerData.save, player)
	end
	stateRemote:FireClient(player, { step = DONE, progress = 0, count = 0, finished = true, items = items })
	core.emit(player, "tutorialDone", 1)
end

local function advance(player: Player, data)
	data.TutorialStep += 1
	data.TutorialProgress = 0
	if data.TutorialStep > #T.steps then
		finish(player, data)
	else
		push(player)
	end
end

local function onEmit(player: Player, data, kind: string, amount: number, _extra: any?)
	local step = T.steps[data.TutorialStep]
	if not step or step.done.kind ~= kind then
		return
	end
	data.TutorialProgress = (data.TutorialProgress or 0) + amount
	if data.TutorialProgress >= (step.done.count or 1) then
		advance(player, data)
	else
		push(player)
	end
end

-- algum alvo com esse nome perto do jogador?
local function near(player: Player, name: string): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	local list = {}
	local tag = Tutorial.TAGS[name]
	if tag then
		for _, inst in CollectionService:GetTagged(tag) do
			table.insert(list, inst)
		end
	end
	for _, inst in CollectionService:GetTagged("GdevTarget") do
		if inst:GetAttribute("Target") == name then
			table.insert(list, inst)
		end
	end
	for _, inst in list do
		local pos = if inst:IsA("BasePart") then inst.Position
			elseif inst:IsA("Model") then inst:GetPivot().Position
			elseif inst:IsA("Attachment") then inst.WorldPosition
			else nil
		if pos then
			local flat = Vector3.new(pos.X - root.Position.X, 0, pos.Z - root.Position.Z)
			if flat.Magnitude <= T.ARRIVE_DIST * 2 then
				return true
			end
		end
	end
	return false
end

local function onRequest(player: Player, action: any): any
	local data = PlayerData.get(player)
	if not data or not T.enabled or #T.steps == 0 then
		return { ok = false }
	end
	if action == "skip" then
		data.TutorialStep = DONE
		data.TutorialProgress = 0
		push(player)
	elseif action == "restart" then
		data.TutorialStep = 1
		data.TutorialProgress = 0
		push(player)
	elseif action == "arrive" then
		local step = T.steps[data.TutorialStep]
		if step and step.done.kind == "arrive" and step.target and near(player, step.target) then
			advance(player, data)
		end
	elseif action == "state" then
		push(player)
	end
	return { ok = true }
end

function Tutorial.start(coreModule)
	core = coreModule
	stateRemote = core.remote("RemoteEvent", "TutorialState")
	local request = core.remote("RemoteFunction", "Tutorial") :: RemoteFunction
	request.OnServerInvoke = onRequest
	if not T.enabled or #T.steps == 0 then
		return
	end
	core.onEmit(onEmit)
	-- jogador novo começa no passo 1 (quem já jogou e nunca viu: começa também, dá pra pular)
	core.onPush(function(player: Player)
		local data = PlayerData.get(player)
		if data and data.TutorialStep == 0 then
			data.TutorialStep = 1
			data.TutorialProgress = 0
			push(player)
		end
	end)
end

return Tutorial
