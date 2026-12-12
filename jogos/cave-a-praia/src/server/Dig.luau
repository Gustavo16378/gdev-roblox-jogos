--[[
	Dig: a mecânica do Cave a Praia no servidor.

	Cada jogador ganha um terreno (slot 1..8, o mesmo número em todos os mundos) de
	WIDTH x WIDTH colunas e 40 metros de fundo. Só os blocos encostados no ar existem como
	peça (os de cima e os das bordas do buraco): quebrou um, nascem os vizinhos. Assim o buraco
	aparece de verdade, camada por camada, com poucas peças no servidor.

	Golpe (Net.action): { block = peça } (clique/toque num bloco) ou { down = true } (botão CAVAR,
	auto: o bloco embaixo do jogador). Cada golpe tira a força da ferramenta da vida do bloco;
	quebrou -> areia no balde (Core.giveResource, com a pílula), às vezes um tesouro (moeda na hora).
	Missões/tutorial: "dig" (bloco quebrado), "depth" (metro novo), "treasure", "hole", "refill".

	Remotes do jogo: DigFx (RE s->c: "hit" | "break" | "treasure", efeitos pra todo mundo ver)
	e DigTeleport (RF c->s: "surface" | "hole" | "refill").
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Rules = require(ReplicatedStorage.Shared.Base.Rules)
local Format = require(ReplicatedStorage.Shared.Base.Format)
local DigRules = require(ReplicatedStorage.Shared.DigRules)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Map = require(script.Parent.Map)
local Gear = require(script.Parent.Gear)

local Config = GameApi.config()
local D = Config.Dig
local B = D.BLOCK
local W = D.WIDTH
local DEPTH = DigRules.depthMax(Config)
local HALF = W * B / 2

local Dig = {}

Dig.BLOCK_TAG = "CapBlock"
Dig.PLOT_TAG = "CapPlot"
Dig.WARN_GAP = 3 -- s entre avisos repetidos

export type Plot = {
	owner: Player,
	world: number,
	slot: number,
	origin: Vector3, -- meio do buraco no nível do chão
	model: Model,
	blocks: Folder,
	dug: { [number]: boolean },
	hp: { [number]: number },
	parts: { [number]: BasePart },
	keyOf: { [BasePart]: number },
	treasure: { [number]: string | false },
	dugCount: number,
	maxDepth: number,
	rng: Random,
	lastStand: Vector3?,
	soldSince: boolean,
}

local core: any
local fxRemote: RemoteEvent
local plots: { [Player]: Plot } = {}
local slotOwner: { [number]: Player } = {}
local lastHit: { [Player]: number } = {}
local lastTp: { [Player]: number } = {}
local lastRefill: { [Player]: number } = {}
local warnedAt: { [Player]: { [string]: number } } = {}
local folder: Folder

local NEIGHBORS = {
	Vector3.new(1, 0, 0),
	Vector3.new(-1, 0, 0),
	Vector3.new(0, 1, 0),
	Vector3.new(0, -1, 0),
	Vector3.new(0, 0, 1),
	Vector3.new(0, 0, -1),
}

local function warnOnce(player: Player, text: string, kind: string?)
	local list = warnedAt[player] or {}
	warnedAt[player] = list
	local now = os.clock()
	if now - (list[text] or 0) >= Dig.WARN_GAP then
		list[text] = now
		core.notify(player, text, kind or "bad")
	end
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function legendary(player: Player): boolean
	return core.hasPass(player, "LegendaryTool")
end

---------------------------------------------------------------------------
-- geometria do terreno
---------------------------------------------------------------------------

local function blockPos(plot: Plot, i: number, j: number, k: number): Vector3
	return plot.origin + Vector3.new((i - 0.5) * B - HALF, -(j - 0.5) * B, (k - 0.5) * B - HALF)
end

-- coluna (i, k) de uma posição, ou nil fora do terreno
local function columnAt(plot: Plot, pos: Vector3): (number?, number?)
	local rel = pos - plot.origin
	local i = math.floor((rel.X + HALF) / B) + 1
	local k = math.floor((rel.Z + HALF) / B) + 1
	if i < 1 or i > W or k < 1 or k > W then
		return nil, nil
	end
	return i, k
end

local function inFootprint(plot: Plot, pos: Vector3): boolean
	local rel = pos - plot.origin
	return math.abs(rel.X) <= HALF and math.abs(rel.Z) <= HALF
end

---------------------------------------------------------------------------
-- blocos
---------------------------------------------------------------------------

local function shade(c: Color3, f: number): Color3
	return Color3.new(math.clamp(c.R * f, 0, 1), math.clamp(c.G * f, 0, 1), math.clamp(c.B * f, 0, 1))
end

local function baseColor(plot: Plot, i: number, j: number, k: number): Color3
	local look = DigRules.layerLook(Config, plot.world, j)
	-- xadrez bem leve: o buraco não fica chapado
	local f = if (i + j + k) % 2 == 0 then 1 else 0.93
	return shade(look.color, f)
end

local function addSparkle(part: BasePart)
	local glint = Instance.new("ParticleEmitter")
	glint.Name = "Glint"
	glint.Color = ColorSequence.new(Color3.fromRGB(255, 240, 150), Color3.new(1, 1, 1))
	glint.LightEmission = 1
	glint.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.45), NumberSequenceKeypoint.new(1, 0) })
	glint.Rate = 5
	glint.Lifetime = NumberRange.new(0.6, 1)
	glint.Speed = NumberRange.new(0.2, 0.8)
	glint.SpreadAngle = Vector2.new(180, 180)
	glint.Shape = Enum.ParticleEmitterShape.Box
	glint.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	glint.Parent = part
end

local function render(plot: Plot, key: number)
	if plot.parts[key] or plot.dug[key] then
		return
	end
	local i, j, k = DigRules.unkey(Config, key)
	local look = DigRules.layerLook(Config, plot.world, j)
	local p = Instance.new("Part")
	p.Name = "Block"
	p.Size = Vector3.one * B
	p.Position = blockPos(plot, i, j, k)
	p.Anchored = true
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Color = baseColor(plot, i, j, k)
	Kit.material(p, look.material, look.texture)
	if look.glow then
		p.Material = Enum.Material.Neon
		p.Color = shade(look.color, 0.85)
	end
	-- tesouro sorteado quando o bloco aparece (chance da camada x detector)
	if plot.treasure[key] == nil then
		local data = core.data(plot.owner)
		if data and plot.rng:NextNumber() < DigRules.treasureChance(Config, data, j) then
			plot.treasure[key] = DigRules.rollTreasure(Config, j, plot.rng:NextNumber()).id
		else
			plot.treasure[key] = false
		end
	end
	if plot.treasure[key] then
		addSparkle(p)
	end
	CollectionService:AddTag(p, Dig.BLOCK_TAG)
	plot.parts[key] = p
	plot.keyOf[p] = key
	p.Parent = plot.blocks
end

local function unrender(plot: Plot, key: number)
	local p = plot.parts[key]
	if p then
		plot.keyOf[p] = nil
		plot.parts[key] = nil
		p:Destroy()
	end
end

local function updateSign(plot: Plot)
	local pct = math.floor(DigRules.dugFraction(Config, plot.dugCount) * 100)
	local sub = if plot.maxDepth >= DEPTH then "BEDROCK" else plot.maxDepth .. " m deep"
	if pct > 0 then
		sub = sub .. "  ·  " .. pct .. "% dug"
	end
	Map.setPlotSign(plot.world, plot.slot, plot.owner.DisplayName .. "'s plot", sub)
	plot.model:SetAttribute("Dug", plot.dugCount)
	plot.model:SetAttribute("MaxDepth", plot.maxDepth)
end

-- terreno novinho (só a linha de cima existe como peça)
local function fill(plot: Plot)
	plot.blocks:ClearAllChildren()
	plot.dug, plot.hp, plot.parts, plot.keyOf, plot.treasure = {}, {}, {}, {}, {}
	plot.dugCount, plot.maxDepth = 0, 0
	plot.lastStand = nil
	-- quem nunca achou tesouro: um baú e uma concha garantidos no meio (tutorial)
	local data = core.data(plot.owner)
	if data and (data.Game.Treasures or 0) == 0 then
		local mid = math.ceil(W / 2)
		plot.treasure[DigRules.key(Config, mid, 2, mid)] = "Scallop"
		plot.treasure[DigRules.key(Config, mid, 4, mid)] = "WoodChest"
	end
	for k = 1, W do
		for i = 1, W do
			render(plot, DigRules.key(Config, i, 1, k))
		end
	end
	updateSign(plot)
end

local function destroyPlot(player: Player)
	local plot = plots[player]
	if not plot then
		return
	end
	plots[player] = nil
	Map.setPlotOpen(plot.world, plot.slot, false)
	Map.setPlotSign(plot.world, plot.slot, "FREE PLOT", "")
	plot.model:Destroy()
end

local function freeSlot(): number?
	for s = 1, D.SLOTS do
		local owner = slotOwner[s]
		if not owner or not owner.Parent then
			return s
		end
	end
	return nil
end

-- monta (ou remonta) o terreno do jogador no mundo atual
local function buildPlot(player: Player, world: number)
	destroyPlot(player)
	local slot = nil
	for s, owner in slotOwner do
		if owner == player then
			slot = s
		end
	end
	slot = slot or freeSlot()
	if not slot then
		warn("[Dig] sem terreno livre pra", player.Name)
		return
	end
	slotOwner[slot] = player
	local model = Instance.new("Model")
	model.Name = tostring(player.UserId)
	model:SetAttribute("Owner", player.UserId)
	model:SetAttribute("World", world)
	model:SetAttribute("Slot", slot)
	local origin = Map.plotCenter(world, slot)
	model:SetAttribute("Origin", origin)
	local blocks = Instance.new("Folder")
	blocks.Name = "Blocks"
	blocks.Parent = model
	local plot: Plot = {
		owner = player,
		world = world,
		slot = slot,
		origin = origin,
		model = model,
		blocks = blocks,
		dug = {},
		hp = {},
		parts = {},
		keyOf = {},
		treasure = {},
		dugCount = 0,
		maxDepth = 0,
		rng = Random.new(),
		lastStand = nil,
		soldSince = false,
	}
	plots[player] = plot
	CollectionService:AddTag(model, Dig.PLOT_TAG)
	model.Parent = folder
	fill(plot)
	Map.setPlotOpen(world, slot, true)
end

-- quem estiver dentro do buraco sobe pro chão (antes de encher de novo)
local function liftOut(plot: Plot)
	for _, p in Players:GetPlayers() do
		local root = rootOf(p)
		if root and inFootprint(plot, root.Position) and root.Position.Y < plot.origin.Y + 2 then
			local c = p.Character :: Model
			c:PivotTo(CFrame.new(plot.origin + Vector3.new(0, 4, 0)) * root.CFrame.Rotation)
		end
	end
end

function Dig.refill(player: Player): any
	local plot = plots[player]
	if not plot then
		return { ok = false }
	end
	local now = os.clock()
	if now - (lastRefill[player] or 0) < D.REFILL_COOLDOWN then
		return { ok = false }
	end
	lastRefill[player] = now
	liftOut(plot)
	fill(plot)
	core.emit(player, "refill", 1)
	core.notify(player, "Your plot is fresh again!", "good")
	return { ok = true }
end

---------------------------------------------------------------------------
-- golpe
---------------------------------------------------------------------------

-- bloco embaixo do jogador (ou o mais perto ao alcance) pro botão CAVAR e o auto
local function targetDown(plot: Plot, root: BasePart): number?
	local i, k = columnAt(plot, root.Position)
	if i and k then
		for j = 1, DEPTH do
			local key = DigRules.key(Config, i, j, k)
			local top = plot.origin.Y - (j - 1) * B
			if not plot.dug[key] and top <= root.Position.Y then
				render(plot, key)
				return key
			end
		end
	end
	local reach = D.REACH
	local best, bestD = nil, math.huge
	for key, p in plot.parts do
		local d = (p.Position - root.Position).Magnitude
		-- prefere os de baixo: cavar pra baixo é o que rende
		local score = d + math.max(0, p.Position.Y - root.Position.Y) * 0.5
		if d <= reach and score < bestD then
			best, bestD = key, score
		end
	end
	return best
end

local function fx(kind: string, ...)
	fxRemote:FireAllClients(kind, ...)
end

-- golpe num bloco: dano em área (escavadeira) e o que quebrou. Devolve as chaves quebradas
local function strike(player: Player, data, plot: Plot, key: number): { number }
	local power = DigRules.power(Config, data, legendary(player))
	local area = DigRules.area(Config, data)
	local ci, cj, ck = DigRules.unkey(Config, key)
	local targets = { key }
	if area > 1 then
		local r = (area - 1) // 2
		for dk = -r, r do
			for di = -r, r do
				if (di ~= 0 or dk ~= 0) and DigRules.inside(Config, ci + di, cj, ck + dk) then
					local nk = DigRules.key(Config, ci + di, cj, ck + dk)
					if not plot.dug[nk] then
						table.insert(targets, nk)
					end
				end
			end
		end
	end
	local broken = {}
	for _, t in targets do
		local _, j = DigRules.unkey(Config, t)
		local maxHp = DigRules.blockHp(Config, plot.world, j)
		local hp = (plot.hp[t] or maxHp) - power
		if hp <= 0 then
			table.insert(broken, t)
		else
			plot.hp[t] = hp
			local p = plot.parts[t]
			if p then
				local ti, tj, tk = DigRules.unkey(Config, t)
				-- rachando: escurece conforme perde vida
				p.Color = shade(baseColor(plot, ti, tj, tk), 1 - 0.4 * (1 - hp / maxHp))
			end
		end
	end
	if #broken == 0 then
		local p = plot.parts[key]
		if p then
			local _, j = DigRules.unkey(Config, key)
			local hp = plot.hp[key] or 1
			fx("hit", player.UserId, p.Position, DigRules.layerLook(Config, plot.world, j).color, hp / DigRules.blockHp(Config, plot.world, j))
		end
	end
	return broken
end

local function giveTreasure(player: Player, data, plot: Plot, key: number, id: string, pos: Vector3)
	local t = DigRules.treasureById(Config, id)
	if not t then
		return
	end
	local _, j = DigRules.unkey(Config, key)
	local coins = Rules.sellValue(Config, data, DigRules.treasureSand(Config, j, t), core.mods(player))
	coins = math.max(1, coins)
	core.giveCurrency(player, coins, { position = pos, noPush = true })
	data.Game.Treasures = (data.Game.Treasures or 0) + 1
	data.Game.Found[t.id] = (data.Game.Found[t.id] or 0) + 1
	if t.boost then
		core.giveBoost(player, t.boost.boost, t.boost.seconds)
	end
	core.emit(player, "treasure", 1, { id = t.id })
	core.notify(player, "FOUND: " .. t.name .. "!  +" .. Format.amount(coins, Config.Currency.icon), "good")
	fx("treasure", player.UserId, t.id, pos, coins)
end

-- o golpe inteiro: confere, bate, quebra, dá areia e tesouro, avisa o cliente
local function dig(player: Player, data, plot: Plot, key: number)
	if core.isFull(player) then
		core.fx(player, "full")
		return
	end
	local root = rootOf(player)
	local broken = strike(player, data, plot, key)
	if #broken == 0 then
		return
	end
	local sand = 0
	local deepest = 0
	local first: Vector3? = nil
	local color = nil
	for _, b in broken do
		local i, j, k = DigRules.unkey(Config, b)
		local pos = blockPos(plot, i, j, k)
		first = first or pos
		sand += DigRules.blockSand(Config, j)
		deepest = math.max(deepest, j)
		local look = DigRules.layerLook(Config, plot.world, j)
		color = color or look.color
		local treasure = plot.treasure[b]
		plot.dug[b] = true
		plot.hp[b] = nil
		plot.dugCount += 1
		unrender(plot, b)
		if treasure then
			giveTreasure(player, data, plot, b, treasure, pos)
		end
		fx("break", player.UserId, pos, look.color, j)
	end
	-- tutorial: ninguém fica sem achar tesouro (depois de uns blocos, o próximo é garantido)
	if (data.Game.Treasures or 0) == 0 and plot.dugCount >= 14 and first then
		local _, j = DigRules.unkey(Config, broken[1])
		giveTreasure(player, data, plot, broken[1], DigRules.rollTreasure(Config, j, 0.6).id, first)
	end
	-- vizinhos que agora encostam no ar aparecem
	for _, b in broken do
		local i, j, k = DigRules.unkey(Config, b)
		for _, n in NEIGHBORS do
			local ni, nj, nk = i + n.X, j + n.Y, k + n.Z
			if DigRules.inside(Config, ni, nj, nk) then
				render(plot, DigRules.key(Config, ni, nj, nk))
			end
		end
	end
	core.emit(player, "action", 1)
	core.emit(player, "dig", #broken)
	if plot.soldSince then
		plot.soldSince = false
		core.emit(player, "hole", 1)
	end
	if deepest > plot.maxDepth then
		core.emit(player, "depth", deepest - plot.maxDepth)
		plot.maxDepth = deepest
		if deepest > (data.Game.BestDepth or 0) then
			data.Game.BestDepth = deepest
		end
		if deepest >= DEPTH then
			warnOnce(player, "You hit bedrock! Refill your plot or unlock a new world", "info")
		end
	end
	if root and inFootprint(plot, root.Position) then
		plot.lastStand = root.Position
	end
	core.giveResource(player, sand, { position = first })
	Gear.setSand(player, color, true)
	updateSign(plot)
end

---------------------------------------------------------------------------
-- teleporte (SUBIR / MEU BURACO) e areia nova
---------------------------------------------------------------------------

local function teleport(player: Player, mode: any): any
	local data = core.data(player)
	local plot = plots[player]
	local character = player.Character
	if not data or not character then
		return { ok = false }
	end
	if mode == "refill" then
		return Dig.refill(player)
	end
	local now = os.clock()
	if now - (lastTp[player] or 0) < D.TELEPORT_COOLDOWN then
		return { ok = false }
	end
	lastTp[player] = now
	if mode == "surface" then
		character:PivotTo(Map.sellCFrame(data.World))
		return { ok = true }
	elseif mode == "hole" and plot then
		local pos = plot.lastStand or (plot.origin + Vector3.new(0, 3, 0))
		local root = rootOf(player)
		local rot = if root then root.CFrame.Rotation else CFrame.new()
		character:PivotTo(CFrame.new(pos + Vector3.new(0, 1.5, 0)) * rot)
		core.emit(player, "hole", 1)
		plot.soldSince = false
		return { ok = true }
	end
	return { ok = false }
end

---------------------------------------------------------------------------
-- pets do kit: ReplicatedStorage.Assets.Pets.<id> (o PetModel da base usa quando existe)
---------------------------------------------------------------------------

function Dig.buildPetAssets()
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if not assets then
		return
	end
	local pets = assets:FindFirstChild("Pets")
	if not pets then
		pets = Instance.new("Folder")
		pets.Name = "Pets"
		pets.Parent = assets
	end
	for _, pet in Config.Pets do
		if not pets:FindFirstChild(pet.id) and Kit.has(pet.model) then
			local model = Kit.build(pet.model, { paint = pet.paint, height = 2.2, name = pet.id, noPlaceholder = true })
			if model then
				model.Parent = pets
			end
		end
	end
end

---------------------------------------------------------------------------
-- ganchos da base
---------------------------------------------------------------------------

function Dig.hooks(coreModule)
	core = coreModule
	folder = Instance.new("Folder")
	folder.Name = "CapPlots"
	folder.Parent = workspace

	local function refreshGear(player: Player, force: boolean?)
		local data = core.data(player)
		if data then
			Gear.equip(player, data, legendary(player), force)
		end
	end

	-- areia nova pela plaquinha do terreno (só o dono)
	for world, slots in Map.slots do
		for slot, s in slots do
			s.prompt.Triggered:Connect(function(player)
				local plot = plots[player]
				if plot and plot.world == world and plot.slot == slot then
					Dig.refill(player)
				else
					warnOnce(player, "This is not your plot!")
				end
			end)
		end
	end

	-- passe da ferramenta lendária comprado no meio do jogo: troca o brilho na hora
	core.onPush(function(player: Player)
		local data = core.data(player)
		local character = player.Character
		if data and character and character:FindFirstChild("CapTool") then
			Gear.equip(player, data, legendary(player), false)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		destroyPlot(player)
		for s, owner in slotOwner do
			if owner == player then
				slotOwner[s] = nil
			end
		end
		Gear.forget(player)
		lastHit[player] = nil
		lastTp[player] = nil
		lastRefill[player] = nil
		warnedAt[player] = nil
	end)

	return {
		defaultData = function()
			return { Treasures = 0, Found = {}, BestDepth = 0 }
		end,
		onPlayerReady = function(player: Player, data)
			fxRemote = core.remote("RemoteEvent", "DigFx") :: RemoteEvent
			buildPlot(player, data.World)
		end,
		onCharacter = function(player: Player, _character: Model, data)
			refreshGear(player, true)
			Gear.setSand(player, nil, data.Resource > 0)
		end,
		spawnCFrame = function(_player: Player, world: number)
			return Map.spawnCFrame(world)
		end,
		-- ritmo de golpes da ferramenta (com folga pro ping)
		canAct = function(player: Player, data)
			local now = os.clock()
			if now - (lastHit[player] or 0) < DigRules.interval(Config, data) * 0.8 then
				return false
			end
			lastHit[player] = now
			return true
		end,
		onAction = function(player: Player, data, payload)
			local plot = plots[player]
			local root = rootOf(player)
			if not plot or not root or type(payload) ~= "table" then
				return nil
			end
			local key = nil
			if typeof(payload.block) == "Instance" then
				local part = payload.block
				key = plot.keyOf[part]
				if not key then
					if part:IsA("BasePart") and CollectionService:HasTag(part, Dig.BLOCK_TAG) then
						warnOnce(player, "This is not your plot!")
					end
					return nil
				end
				local reach = if DigRules.area(Config, data) > 1 then D.REACH_AREA else D.REACH
				if (part.Position - root.Position).Magnitude > reach then
					return nil
				end
			elseif payload.down then
				key = targetDown(plot, root)
				if not key then
					warnOnce(player, "Go to your plot to dig!", "tip")
					return nil
				end
			end
			if key then
				dig(player, data, plot, key)
			end
			-- a base não dá recurso de novo: tudo já foi entregue aqui
			return nil
		end,
		autoTick = function(player: Player, data)
			local plot = plots[player]
			local root = rootOf(player)
			if plot and root and not core.isFull(player) then
				local key = targetDown(plot, root)
				if key then
					dig(player, data, plot, key)
				end
			end
		end,
		onSell = function(player: Player, _data, _sold: number, _earned: number)
			local plot = plots[player]
			if plot then
				plot.soldSince = true
			end
			Gear.setSand(player, nil, false)
		end,
		onUpgrade = function(player: Player, _data, id: string, _level: number)
			if id == "Tool" or id == "Bucket" then
				refreshGear(player, false)
			end
		end,
		onRebirth = function(player: Player, data)
			buildPlot(player, data.World)
			refreshGear(player, false)
			Gear.setSand(player, nil, false)
		end,
		onWorldChanged = function(player: Player, _data, world: number)
			buildPlot(player, world)
		end,
		extraState = function(player: Player, data)
			local plot = plots[player]
			return {
				Treasures = data.Game.Treasures or 0,
				BestDepth = data.Game.BestDepth or 0,
				HasHole = plot ~= nil and plot.lastStand ~= nil,
				Legendary = legendary(player),
			}
		end,
	}, teleport
end

-- liga o remote do teleporte (depois do Core.start criar a pasta Remotes)
function Dig.bindRemotes(teleportFn)
	local rf = core.remote("RemoteFunction", "DigTeleport") :: RemoteFunction
	rf.OnServerInvoke = teleportFn
	fxRemote = core.remote("RemoteEvent", "DigFx") :: RemoteEvent
end

return Dig
