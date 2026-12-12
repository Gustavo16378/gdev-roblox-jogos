--[[
	WaterView: o "satisfatório" do Aspire o Oceano, só na tela de cada jogador.
	- Água de cada mundo baixando suave até o nível do jogador (State.data.Game.F) e subindo
	  de volta quando enche de novo. A bacia é a mesma pra todos; o nível é de cada um.
	- Coisas do fundo (conchas, estrelas, peixes, ostras, baús) aparecem quando a água passa do
	  degrau delas: pulam pra fora com brilho; peixe se debate; pega encostando ou clicando.
	- Boias e vitórias-régias descem com a água; roda da bomba gira; vitrines giram.
	- Água do tanque nas costas do jogador enche e esvazia com a mochila.
	Peças do servidor (água, boias) só mudam aqui no cliente; as coisas do fundo são criadas aqui.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Water = require(ReplicatedStorage.Shared.Water)
local Kit = require(ReplicatedStorage.Shared.Kit)

local Config = GameApi.config()

local WaterView = {}

WaterView.LOOT_HEIGHT = { Chest = 2.2, Seashell = 1, Starfish = 1, Conch = 1.2, BottomFish = 1.2, PearlClam = 1.2 }
WaterView.TOUCH_RANGE = 6

type Loot = { spot: any, model: Model?, shown: boolean, pending: boolean, base: CFrame?, t0: number }

local player = Players.LocalPlayer
local folder: Folder
local target: { [number]: number } = {} -- fração que o servidor mandou, por mundo
local shown: { [number]: number } = {} -- fração desenhada (anda atrás do target)
local got: { [number]: { [number]: boolean } } = {}
local loots: { [number]: { [number]: Loot } } = {}
local waters: { [number]: { body: BasePart?, top: BasePart? } } = {}
local currentWorld = 1
local pumpBoost: { [number]: number } = {}
local revealed: (spot: any, pos: Vector3) -> () = function() end
local quiet: { [number]: boolean } = {} -- primeiro quadro num mundo: mostra sem animar nem tocar som

WaterView.onReveal = nil :: ((any, Vector3) -> ())?

function WaterView.level(w: number): number
	return shown[w] or 0
end

function WaterView.surface(w: number): number
	return Water.surface(Water.basin(Config, w), shown[w] or 0)
end

local function spotPos(w: number, spot): Vector3
	local c = Water.center(Config, w)
	return Vector3.new(c.X + spot.x, spot.h, c.Z + spot.z)
end

-- pinta e desliga colisão de tudo do modelo (as coisas do fundo são só visuais)
local function lootModel(w: number, spot): Model?
	local model = Kit.build(spot.kind, { height = WaterView.LOOT_HEIGHT[spot.kind] or 1.2 })
	if not model then
		return nil
	end
	model.Name = "Loot_" .. spot.index
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = true -- clicável
			d:SetAttribute("LootIndex", spot.index)
			d:SetAttribute("LootWorld", w)
		end
	end
	local yaw = (spot.index * 2.399) % (math.pi * 2)
	local base = CFrame.new(spotPos(w, spot)) * CFrame.Angles(0, yaw, 0)
	if spot.kind == "BottomFish" then
		base *= CFrame.Angles(0, 0, math.pi / 2) * CFrame.new(0, 0.5, 0) -- peixe deitado de lado
	end
	model:PivotTo(base)
	model:SetAttribute("Base", base)
	return model
end

local function ensureLoots(w: number)
	if loots[w] then
		return
	end
	local list = {}
	for _, s in Water.spots(Config, w) do
		list[s.index] = { spot = s, model = nil, shown = false, pending = false, base = nil, t0 = 0 }
	end
	loots[w] = list
end

local function setShown(w: number, l: Loot, on: boolean, animate: boolean)
	if on == l.shown then
		return
	end
	l.shown = on
	if on then
		if not l.model then
			l.model = lootModel(w, l.spot)
			if l.model then
				l.base = l.model:GetPivot()
			end
		end
		local model = l.model
		if not model then
			return
		end
		l.t0 = os.clock()
		model.Parent = folder
		if animate then
			-- pula pra fora do fundo
			local s = Instance.new("NumberValue")
			s.Value = 0.25
			local base = l.base :: CFrame
			local full = model:GetAttribute("FullScale") or model:GetScale()
			model:SetAttribute("FullScale", full)
			s.Changed:Connect(function(v)
				if model.Parent then
					model:ScaleTo(full * math.max(0.05, v))
					model:PivotTo(base * CFrame.new(0, (1 - v) * 1.5, 0))
				end
			end)
			local tween = TweenService:Create(s, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Value = 1 })
			tween:Play()
			tween.Completed:Connect(function()
				s:Destroy()
			end)
			revealed(l.spot, spotPos(w, l.spot))
		end
	elseif l.model then
		l.model.Parent = nil
	end
end

-- água e boias de um mundo na altura da fração f
local function drawWater(w: number, f: number)
	local basin = Water.basin(Config, w)
	local top = Water.surface(basin, f)
	local parts = waters[w]
	if parts then
		local bottom = basin.deep - 0.05
		local empty = f >= 0.999
		local body = parts.body
		if body and body.Parent then
			local h = math.max(0.05, top - bottom)
			body.Size = Vector3.new(body.Size.X, h, body.Size.Z)
			body.CFrame = CFrame.new(body.Position.X, bottom + h / 2, body.Position.Z)
			body.LocalTransparencyModifier = if empty then 1 else 0
		end
		local sheet = parts.top
		if sheet and sheet.Parent then
			sheet.CFrame = CFrame.new(sheet.Position.X, top - 0.06, sheet.Position.Z)
			sheet.LocalTransparencyModifier = if empty then 1 else 0
		end
	end
	local t = os.clock()
	for _, model in CollectionService:GetTagged("AsoFloat") do
		if model:IsA("Model") and model:GetAttribute("World") == w then
			local x, z = model:GetAttribute("X") :: number, model:GetAttribute("Z") :: number
			local floor = Water.floorAt(Config, w, z) or basin.deep
			local y = math.max(top - 0.35, floor)
			local bob = if top - 0.35 > floor then math.sin(t * 1.6 + x) * 0.15 else 0
			local yaw = math.sin(t * 0.3 + z) * 0.4
			model:PivotTo(CFrame.new(x, y + bob, z) * CFrame.Angles(0, yaw, 0))
		end
	end
end

local function watchWater(inst: Instance, key: string)
	local w = inst:GetAttribute("World")
	if type(w) ~= "number" or not inst:IsA("BasePart") then
		return
	end
	waters[w] = waters[w] or {}
	;(waters[w] :: any)[key] = inst
	drawWater(w, shown[w] or 0)
end

-- tanque nas costas: cópia da água do tanque, escalada pela mochila (o original some só pra mim)
local tankFx: { model: Model?, copy: BasePart?, ref: BasePart?, offset: CFrame?, axis: number, sign: number, size: Vector3? } = {
	axis = 2,
	sign = 1,
}
local fill = 0

local function setupTank(model: Model)
	if tankFx.copy then
		tankFx.copy:Destroy()
	end
	tankFx.model = model
	tankFx.copy = nil
	local water = model:FindFirstChild("Water")
	local ref = model:FindFirstChild("Glass") or model:FindFirstChild("Metal") or model:FindFirstChild("Strap")
	if not water or not water:IsA("BasePart") or not ref or not ref:IsA("BasePart") then
		return
	end
	water.LocalTransparencyModifier = 1
	local copy = water:Clone()
	for _, c in copy:GetChildren() do
		c:Destroy()
	end
	copy.Anchored = true
	copy.CanCollide = false
	copy.CanQuery = false
	copy.CanTouch = false
	copy.Massless = true
	copy.Name = "TankWater"
	copy.Parent = folder
	-- qual eixo da peça aponta pra cima (o importador gira as peças)
	local cf = water.CFrame
	local dots = { cf.RightVector.Y, cf.UpVector.Y, -cf.LookVector.Y }
	local best = 1
	for i = 2, 3 do
		if math.abs(dots[i]) > math.abs(dots[best]) then
			best = i
		end
	end
	tankFx.axis = best
	tankFx.sign = if dots[best] >= 0 then 1 else -1
	tankFx.size = water.Size
	tankFx.ref = ref
	tankFx.offset = ref.CFrame:ToObjectSpace(cf)
	tankFx.copy = copy
end

local function drawTank(dt: number)
	local character = player.Character
	local model = character and character:FindFirstChild("AsoTank")
	if model ~= tankFx.model then
		if model and model:IsA("Model") then
			setupTank(model)
		else
			tankFx.model = nil
			if tankFx.copy then
				tankFx.copy:Destroy()
				tankFx.copy = nil
			end
		end
	end
	local copy, ref, size, offset = tankFx.copy, tankFx.ref, tankFx.size, tankFx.offset
	if not copy or not ref or not size or not offset or not ref.Parent then
		return
	end
	local data = WaterView.data
	local goal = 0
	if data then
		goal = if data.Capacity and data.Capacity > 0 then math.clamp(data.Resource / data.Capacity, 0, 1)
			elseif data.Capacity == -1 then 0.5 + 0.1 * math.sin(os.clock() * 3)
			else 0
	end
	fill += (goal - fill) * math.clamp(dt * 8, 0, 1)
	local f = math.max(0.02, fill)
	local s = { size.X, size.Y, size.Z }
	local full = s[tankFx.axis]
	s[tankFx.axis] = full * f
	copy.Size = Vector3.new(s[1], s[2], s[3])
	-- desce o centro pra base continuar no lugar
	local shift = -(1 - f) * full / 2 * tankFx.sign
	local move = if tankFx.axis == 1 then Vector3.new(shift, 0, 0)
		elseif tankFx.axis == 2 then Vector3.new(0, shift, 0)
		else Vector3.new(0, 0, -shift)
	copy.CFrame = ref.CFrame * offset * CFrame.new(move)
	copy.LocalTransparencyModifier = if fill < 0.03 then 1 else 0
end

WaterView.data = nil :: any

-- pede pra pegar uma coisa do fundo (encostou ou clicou)
local lootRemote: RemoteFunction? = nil
function WaterView.pick(w: number, index: number): any
	ensureLoots(w)
	local l = loots[w][index]
	if not l or not l.shown or l.pending or (got[w] and got[w][index]) then
		return nil
	end
	l.pending = true
	if not lootRemote then
		lootRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("AsoLoot", 10) :: RemoteFunction?
	end
	local ok, result = pcall(function()
		return (lootRemote :: RemoteFunction):InvokeServer(index)
	end)
	l.pending = false
	if ok and result and result.ok then
		got[w] = got[w] or {}
		got[w][index] = true
		local pos = if l.model then l.model:GetPivot().Position else spotPos(w, l.spot)
		setShown(w, l, false, false)
		return { kind = result.kind, amount = result.amount, pet = result.pet, position = pos }
	end
	return nil
end

-- índice da coisa do fundo pela peça clicada (nil se não é uma)
function WaterView.lootFromPart(part: Instance?): (number?, number?)
	if not part then
		return nil, nil
	end
	local index, w = part:GetAttribute("LootIndex"), part:GetAttribute("LootWorld")
	if type(index) == "number" and type(w) == "number" then
		return w, index
	end
	return nil, nil
end

function WaterView.pumpSpin(w: number)
	pumpBoost[w] = os.clock() + 2.5
end

function WaterView.start(state, onReveal: (any, Vector3) -> (), onPicked: (any) -> ())
	revealed = onReveal
	folder = Instance.new("Folder")
	folder.Name = "AsoLocal"
	folder.Parent = workspace

	for _, inst in CollectionService:GetTagged("AsoWater") do
		watchWater(inst, "body")
	end
	CollectionService:GetInstanceAddedSignal("AsoWater"):Connect(function(inst)
		watchWater(inst, "body")
	end)
	for _, inst in CollectionService:GetTagged("AsoWaterTop") do
		watchWater(inst, "top")
	end
	CollectionService:GetInstanceAddedSignal("AsoWaterTop"):Connect(function(inst)
		watchWater(inst, "top")
	end)

	local function onState(data)
		WaterView.data = data
		local g = data and data.Game
		if type(g) ~= "table" or type(g.W) ~= "number" then
			return
		end
		local w = g.W
		local refilled = target[w] ~= nil and (g.F or 0) < (target[w] or 0) - 0.5
		target[w] = g.F or 0
		if shown[w] == nil or w ~= currentWorld then
			shown[w] = shown[w] or target[w] -- entrou agora: desenha no nível salvo sem animar
			quiet[w] = true
		end
		local set = {}
		for _, i in g.Got or {} do
			set[i] = true
		end
		got[w] = set
		if refilled then
			-- encheu de novo: tudo volta pro fundo (some até a água baixar outra vez)
			ensureLoots(w)
			for _, l in loots[w] do
				setShown(w, l, false, false)
			end
		end
		currentWorld = w
	end
	state.changed:Connect(onState)
	if state.data then
		onState(state.data)
	end

	-- quadro a quadro: nível descendo, coisas aparecendo, boias, bomba, vitrines e tanque
	local lastTouch = 0
	RunService.RenderStepped:Connect(function(dt)
		for w, goal in target do
			local cur = shown[w] or goal
			local speed = if goal < cur then 1.2 else 5 -- encher é mais lento (dá pra ver subir)
			cur += (goal - cur) * math.clamp(dt * speed, 0, 1)
			if math.abs(goal - cur) < 1e-4 then
				cur = goal
			end
			shown[w] = cur
			drawWater(w, cur)
			ensureLoots(w)
			local gw = got[w] or {}
			for index, l in loots[w] do
				local on = w == currentWorld and Water.exposed(l.spot, cur) and not gw[index]
				setShown(w, l, on, not quiet[w])
				-- peixe se debatendo, pérola pulsando, o resto balança de leve
				if l.shown and l.model and l.base and os.clock() - l.t0 > 0.5 then
					local t = os.clock() + index
					local wob = if l.spot.kind == "BottomFish" then CFrame.Angles(0, math.sin(t * 9) * 0.35, 0) * CFrame.new(0, math.abs(math.sin(t * 4.5)) * 0.4, 0)
						elseif l.spot.kind == "Chest" then CFrame.new(0, math.abs(math.sin(t * 2)) * 0.15, 0)
						else CFrame.Angles(0, t * 0.8, 0)
					l.model:PivotTo(l.base * wob)
				end
			end
		end
		table.clear(quiet)
		local t = os.clock()
		for _, wheel in CollectionService:GetTagged("AsoPumpWheel") do
			if wheel:IsA("BasePart") then
				local w = wheel:GetAttribute("World") :: number
				local fast = (pumpBoost[w] or 0) > t
				wheel.CFrame *= CFrame.Angles(dt * (if fast then 9 else 1), 0, 0)
			end
		end
		for _, model in CollectionService:GetTagged("AsoSpin") do
			if model:IsA("Model") then
				model:PivotTo(model:GetPivot() * CFrame.Angles(0, dt * 0.8, 0))
			end
		end
		drawTank(dt)
		-- encostou numa coisa do fundo: pega
		if t - lastTouch > 0.15 then
			lastTouch = t
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") and loots[currentWorld] then
				for index, l in loots[currentWorld] do
					if l.shown and not l.pending and l.model then
						local d = (l.model:GetPivot().Position - root.Position).Magnitude
						if d < WaterView.TOUCH_RANGE then
							task.spawn(function()
								local r = WaterView.pick(currentWorld, index)
								if r then
									onPicked(r)
								end
							end)
						end
					end
				end
			end
		end
	end)
end

return WaterView
