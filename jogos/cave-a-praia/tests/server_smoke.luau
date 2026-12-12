-- Fumaça do servidor do Cave a Praia: o Core da base + Map, Dig, Gear e Kit de verdade, num
-- Roblox de mentira com Vector3/CFrame que fazem conta. Simula um jogador cavando o buraco
-- (caindo conforme os blocos somem), achando tesouro, vendendo, comprando ferramenta,
-- usando SUBIR / MEU BURACO / AREIA NOVA, mudando de mundo, renascendo e saindo.
-- Roda com jogos/cave-a-praia/tests/smoke.sh (o tools/test.sh só monta src/shared dos jogos).

---------------------------------------------------------------------------
-- relógio de mentira (o ritmo de golpes usa os.clock)
---------------------------------------------------------------------------
local realOs = os
local fakeClock = 1000
os = setmetatable({
	clock = function()
		return fakeClock
	end,
}, { __index = realOs })
local function advance(s: number)
	fakeClock += s
end

---------------------------------------------------------------------------
-- Vector3, CFrame e Color3 que fazem conta
---------------------------------------------------------------------------
local V3 = {}
local function vec(x: number, y: number, z: number)
	return setmetatable({ X = x, Y = y, Z = z }, V3)
end
local V3m = {}
function V3m.Lerp(a, b, t)
	return vec(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t, a.Z + (b.Z - a.Z) * t)
end
function V3m.Dot(a, b)
	return a.X * b.X + a.Y * b.Y + a.Z * b.Z
end
function V3m.Cross(a, b)
	return vec(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X)
end
V3.__index = function(v, k)
	if k == "Magnitude" then
		return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
	elseif k == "Unit" then
		local m = math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
		return if m > 0 then vec(v.X / m, v.Y / m, v.Z / m) else vec(0, 0, 0)
	end
	return V3m[k]
end
V3.__add = function(a, b)
	return vec(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end
V3.__sub = function(a, b)
	return vec(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end
V3.__mul = function(a, b)
	if type(a) == "number" then
		return vec(b.X * a, b.Y * a, b.Z * a)
	elseif type(b) == "number" then
		return vec(a.X * b, a.Y * b, a.Z * b)
	end
	return vec(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V3.__div = function(a, b)
	if type(b) == "number" then
		return vec(a.X / b, a.Y / b, a.Z / b)
	end
	return vec(a.X / b.X, a.Y / b.Y, a.Z / b.Z)
end
V3.__unm = function(a)
	return vec(-a.X, -a.Y, -a.Z)
end
V3.__eq = function(a, b)
	return a.X == b.X and a.Y == b.Y and a.Z == b.Z
end
Vector3 = {
	new = function(x, y, z)
		return vec(x or 0, y or 0, z or 0)
	end,
	zero = vec(0, 0, 0),
	one = vec(1, 1, 1),
	xAxis = vec(1, 0, 0),
	yAxis = vec(0, 1, 0),
	zAxis = vec(0, 0, 1),
}
Vector2 = {
	new = function(x, y)
		return { X = x or 0, Y = y or 0 }
	end,
	zero = { X = 0, Y = 0 },
}

-- CFrame: posição p + matriz de rotação r (3x3, linhas)
local CF = {}
local function cf(p, r)
	return setmetatable({ p = p, r = r }, CF)
end
local ID = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
local function mulR(a, b)
	local o = {}
	for i = 0, 2 do
		for j = 0, 2 do
			o[i * 3 + j + 1] = a[i * 3 + 1] * b[j + 1] + a[i * 3 + 2] * b[3 + j + 1] + a[i * 3 + 3] * b[6 + j + 1]
		end
	end
	return o
end
local function rotV(r, v)
	return vec(r[1] * v.X + r[2] * v.Y + r[3] * v.Z, r[4] * v.X + r[5] * v.Y + r[6] * v.Z, r[7] * v.X + r[8] * v.Y + r[9] * v.Z)
end
local function transpose(r)
	return { r[1], r[4], r[7], r[2], r[5], r[8], r[3], r[6], r[9] }
end
local CFm = {}
function CFm.Inverse(a)
	local rt = transpose(a.r)
	return cf(-rotV(rt, a.p), rt)
end
function CFm.ToObjectSpace(a, b)
	return CFm.Inverse(a) * b
end
function CFm.PointToWorldSpace(a, v)
	return a.p + rotV(a.r, v)
end
function CFm.Lerp(a, b, t)
	return cf(a.p:Lerp(b.p, t), b.r)
end
CF.__index = function(c, k)
	if k == "Position" then
		return c.p
	elseif k == "X" then
		return c.p.X
	elseif k == "Y" then
		return c.p.Y
	elseif k == "Z" then
		return c.p.Z
	elseif k == "Rotation" then
		return cf(vec(0, 0, 0), c.r)
	elseif k == "LookVector" then
		return vec(-c.r[3], -c.r[6], -c.r[9])
	end
	return CFm[k]
end
CF.__mul = function(a, b)
	if getmetatable(b) == V3 then
		return a.p + rotV(a.r, b)
	end
	return cf(a.p + rotV(a.r, b.p), mulR(a.r, b.r))
end
CF.__add = function(a, v)
	return cf(a.p + v, a.r)
end
CF.__sub = function(a, v)
	return cf(a.p - v, a.r)
end
local function angles(rx, ry, rz)
	local cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
	local Rx = { 1, 0, 0, 0, cx, -sx, 0, sx, cx }
	local Ry = { cy, 0, sy, 0, 1, 0, -sy, 0, cy }
	local Rz = { cz, -sz, 0, sz, cz, 0, 0, 0, 1 }
	return cf(vec(0, 0, 0), mulR(mulR(Rx, Ry), Rz))
end
CFrame = {
	new = function(x, y, z)
		if x == nil then
			return cf(vec(0, 0, 0), ID)
		elseif getmetatable(x) == V3 then
			return cf(x, ID)
		end
		return cf(vec(x, y, z), ID)
	end,
	Angles = angles,
	fromEulerAnglesXYZ = angles,
	lookAt = function(at, target)
		local look = (target - at).Unit
		local right = look:Cross(vec(0, 1, 0)).Unit
		local up = right:Cross(look)
		-- colunas: right, up, -look
		return cf(at, { right.X, up.X, -look.X, right.Y, up.Y, -look.Y, right.Z, up.Z, -look.Z })
	end,
}
CFrame.identity = CFrame.new()

local C3 = {}
C3.__index = {
	Lerp = function(a, b, t)
		return setmetatable({ R = a.R + (b.R - a.R) * t, G = a.G + (b.G - a.G) * t, B = a.B + (b.B - a.B) * t }, C3)
	end,
}
Color3 = {
	new = function(r, g, b)
		return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, C3)
	end,
	fromRGB = function(r, g, b)
		return setmetatable({ R = r / 255, G = g / 255, B = b / 255 }, C3)
	end,
	fromHSV = function(h, s, v)
		return setmetatable({ R = v, G = v, B = v, h = h, s = s }, C3)
	end,
}

---------------------------------------------------------------------------
-- tarefas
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
			error("erro em task.spawn: " .. tostring(err) .. "\n" .. debug.traceback(co), 0)
		end
	end,
	defer = function(fn, ...)
		table.insert(queue, { fn = fn, args = table.pack(...) })
	end,
	delay = function(_t, fn, ...)
		table.insert(queue, { fn = fn, args = table.pack(...) })
	end,
	wait = function()
		if coroutine.isyieldable() then
			coroutine.yield()
		end
		return 0
	end,
}
Random = {
	new = function(seed)
		local s = seed or 7
		local function nxt()
			s = (s * 1103515245 + 12345) % 2147483648
			return s / 2147483648
		end
		return {
			NextNumber = function(_, a, b)
				local r = nxt()
				return if a then a + (b - a) * r else r
			end,
			NextInteger = function(_, a, b)
				return a + math.floor(nxt() * (b - a + 1))
			end,
		}
	end,
}

---------------------------------------------------------------------------
-- instâncias
---------------------------------------------------------------------------
local function signal()
	local handlers = {}
	return {
		Connect = function(_, fn)
			table.insert(handlers, fn)
			return { Disconnect = function() end, Connected = true }
		end,
		Once = function(_, fn)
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

local SUPER = {
	Part = { "BasePart", "PVInstance" },
	MeshPart = { "BasePart", "PVInstance" },
	WedgePart = { "BasePart", "PVInstance" },
	Model = { "PVInstance" },
	Weld = { "JointInstance" },
	Motor6D = { "JointInstance" },
	SpecialMesh = { "DataModelMesh" },
	TextLabel = { "GuiObject", "GuiBase2d" },
	TextButton = { "GuiObject", "GuiBase2d" },
	Frame = { "GuiObject", "GuiBase2d" },
	BillboardGui = { "LayerCollector", "GuiBase2d" },
	SurfaceGui = { "LayerCollector", "GuiBase2d" },
	Script = { "LuaSourceContainer" },
}
local EVENTS = {
	OnServerEvent = true,
	Triggered = true,
	Touched = true,
	CharacterAdded = true,
	Event = true,
	ChildAdded = true,
	ChildRemoved = true,
	AncestryChanged = true,
	Changed = true,
	Died = true,
	PromptTriggered = true,
	PlayerAdded = true,
	PlayerRemoving = true,
}

local fired = {} -- [nome do remote] = { {player, ...} }
local Instance_
local methods = {}
function methods:IsA(c)
	if c == self.__class or c == "Instance" then
		return true
	end
	for _, s in SUPER[self.__class] or {} do
		if s == c then
			return true
		end
	end
	return false
end
function methods:FindFirstChild(name, recursive)
	for _, c in self._children do
		if c.Name == name then
			return c
		end
	end
	if recursive then
		for _, c in self._children do
			local f = c:FindFirstChild(name, true)
			if f then
				return f
			end
		end
	end
	return nil
end
methods.WaitForChild = methods.FindFirstChild
function methods:FindFirstChildOfClass(cls)
	for _, c in self._children do
		if c.__class == cls then
			return c
		end
	end
	return nil
end
function methods:FindFirstChildWhichIsA(cls, recursive)
	for _, c in self._children do
		if c:IsA(cls) then
			return c
		end
	end
	if recursive then
		for _, c in self._children do
			local f = c:FindFirstChildWhichIsA(cls, true)
			if f then
				return f
			end
		end
	end
	return nil
end
function methods:GetChildren()
	return table.clone(self._children)
end
function methods:GetDescendants()
	local out = {}
	local function walk(o)
		for _, c in o._children do
			table.insert(out, c)
			walk(c)
		end
	end
	walk(self)
	return out
end
function methods:IsDescendantOf(other)
	local p = self.Parent
	while p do
		if p == other then
			return true
		end
		p = p.Parent
	end
	return false
end
function methods:ClearAllChildren()
	for _, c in table.clone(self._children) do
		c:Destroy()
	end
end
function methods:Destroy()
	self.Parent = nil
	rawset(self, "_destroyed", true)
	for _, c in table.clone(self._children) do
		c:Destroy()
	end
end
function methods:Clone()
	local o = Instance_.new(self.__class)
	for k, v in self._props do
		o._props[k] = v
	end
	for k, v in self._attrs do
		o._attrs[k] = v
	end
	o.Name = self.Name
	for _, c in self._children do
		c:Clone().Parent = o
	end
	return o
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
function methods:FireClient(player, ...)
	fired[self.Name] = fired[self.Name] or {}
	table.insert(fired[self.Name], table.pack(player, ...))
end
function methods:FireAllClients(...)
	self:FireClient(nil, ...)
end
local function parts(o)
	local out = {}
	if o:IsA("BasePart") then
		table.insert(out, o)
	end
	for _, d in o:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(out, d)
		end
	end
	return out
end
function methods:GetBoundingBox()
	local lo, hi = vec(math.huge, math.huge, math.huge), vec(-math.huge, -math.huge, -math.huge)
	for _, p in parts(self) do
		local c, h = p.CFrame.p, p.Size / 2
		lo = vec(math.min(lo.X, c.X - h.X), math.min(lo.Y, c.Y - h.Y), math.min(lo.Z, c.Z - h.Z))
		hi = vec(math.max(hi.X, c.X + h.X), math.max(hi.Y, c.Y + h.Y), math.max(hi.Z, c.Z + h.Z))
	end
	if lo.X == math.huge then
		return CFrame.new(), vec(0, 0, 0)
	end
	return CFrame.new((lo + hi) / 2), hi - lo
end
function methods:GetPivot()
	if self:IsA("BasePart") then
		return self.CFrame
	end
	return self.WorldPivot or CFrame.new()
end
function methods:PivotTo(target)
	if self:IsA("BasePart") then
		self.CFrame = target
		return
	end
	local delta = target * (self.WorldPivot or CFrame.new()):Inverse()
	for _, p in parts(self) do
		p.CFrame = delta * p.CFrame
	end
	self.WorldPivot = target
end
function methods:GetScale()
	return self._props.Scale or 1
end
function methods:ScaleTo(s)
	local ratio = s / (self._props.Scale or 1)
	local pivot = (self.WorldPivot or CFrame.new()).p
	for _, p in parts(self) do
		p.CFrame = cf(pivot + (p.CFrame.p - pivot) * ratio, p.CFrame.r)
		p.Size = p.Size * ratio
	end
	self._props.Scale = s
end
-- serviços que viram instância (Terrain, Workspace...)
function methods:FillBlock()
	self._props._fills = (self._props._fills or 0) + 1
end
methods.FillWedge = methods.FillBlock
function methods:SetMaterialColor() end
function methods:GetServerTimeNow()
	return os.time()
end
function methods:Emit() end
function methods:Play() end

local DEFAULTS = {
	Part = function()
		return { Size = vec(4, 1, 2), CFrame = CFrame.new(), Transparency = 0, Anchored = false, CanCollide = true }
	end,
	Humanoid = function()
		return { HipHeight = 2, WalkSpeed = 16 }
	end,
	Model = function()
		return { WorldPivot = CFrame.new() }
	end,
	Weld = function()
		return { C0 = CFrame.new(), C1 = CFrame.new() }
	end,
}
DEFAULTS.MeshPart = DEFAULTS.Part

local INST = {}
INST.__index = function(t, k)
	if k == "Parent" then
		return rawget(t, "_parent")
	elseif k == "Position" and t._props.CFrame then
		return t._props.CFrame.p
	end
	if methods[k] then
		return methods[k]
	end
	if EVENTS[k] then
		return t:_signal(k)
	end
	local v = t._props[k]
	if v ~= nil then
		return v
	end
	return t:FindFirstChild(k)
end
INST.__newindex = function(t, k, v)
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
			v:_signal("ChildAdded"):Fire(t)
		end
		return
	elseif k == "Position" then
		local old = t._props.CFrame or CFrame.new()
		t._props.CFrame = cf(v, old.r)
		return
	end
	t._props[k] = v
end
Instance_ = {
	new = function(className)
		local o = setmetatable({
			__class = className,
			_children = {},
			_attrs = {},
			_signals = {},
			_props = if DEFAULTS[className] then DEFAULTS[className]() else {},
		}, INST)
		o._props.Name = className
		return o
	end,
}
Instance = Instance_

typeof = function(v)
	local mt = getmetatable(v)
	if mt == V3 then
		return "Vector3"
	elseif mt == CF then
		return "CFrame"
	elseif mt == C3 then
		return "Color3"
	elseif mt == INST then
		return "Instance"
	end
	return type(v)
end

---------------------------------------------------------------------------
-- serviços
---------------------------------------------------------------------------
local tags = {} -- tag -> lista
local tagSignals = {}
local CollectionService = {
	AddTag = function(_, inst, tag)
		tags[tag] = tags[tag] or {}
		if not table.find(tags[tag], inst) then
			table.insert(tags[tag], inst)
			if tagSignals[tag] then
				tagSignals[tag]:Fire(inst)
			end
		end
	end,
	RemoveTag = function(_, inst, tag)
		local i = tags[tag] and table.find(tags[tag], inst)
		if i then
			table.remove(tags[tag], i)
		end
	end,
	HasTag = function(_, inst, tag)
		return tags[tag] ~= nil and table.find(tags[tag], inst) ~= nil
	end,
	GetTagged = function(_, tag)
		local out = {}
		for _, inst in tags[tag] or {} do
			if not rawget(inst, "_destroyed") then
				table.insert(out, inst)
			end
		end
		return out
	end,
	GetInstanceAddedSignal = function(_, tag)
		tagSignals[tag] = tagSignals[tag] or signal()
		return tagSignals[tag]
	end,
	GetInstanceRemovedSignal = function()
		return signal()
	end,
}

local players = {}
local PlayersService = Instance_.new("Players")
rawset(PlayersService, "GetPlayers", function()
	return table.clone(players)
end)
rawset(PlayersService, "GetPlayerByUserId", function(_, id)
	for _, p in players do
		if p.UserId == id then
			return p
		end
	end
	return nil
end)
rawset(PlayersService, "GetPlayerFromCharacter", function(_, c)
	for _, p in players do
		if p.Character == c then
			return p
		end
	end
	return nil
end)

local ReplicatedStorage = Instance_.new("ReplicatedStorage")
local services = {
	Players = PlayersService,
	ReplicatedStorage = ReplicatedStorage,
	CollectionService = CollectionService,
	DataStoreService = {
		GetDataStore = function()
			return {
				GetAsync = function()
					return nil
				end,
				SetAsync = function() end,
				UpdateAsync = function(_, _k, fn)
					return fn(nil)
				end,
			}
		end,
		GetOrderedDataStore = function()
			return {
				SetAsync = function() end,
				GetSortedAsync = function()
					return {
						GetCurrentPage = function()
							return {}
						end,
					}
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
			return { ArePaidRandomItemsRestricted = false }
		end,
	},
	RunService = {
		IsStudio = function()
			return false
		end,
		Heartbeat = signal(),
	},
}
local made = {}
game = {
	GetService = function(_, name)
		if services[name] then
			return services[name]
		end
		made[name] = made[name] or Instance_.new(name)
		return made[name]
	end,
	BindToClose = function() end,
}
workspace = Instance_.new("Workspace")
workspace.Terrain = Instance_.new("Terrain")
rawset(workspace, "Terrain", workspace.Terrain)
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
-- personagem de mentira (R15: tronco, mão direita) com "gravidade" no buraco
---------------------------------------------------------------------------
local function newCharacter(at)
	local c = Instance_.new("Model")
	c.Name = "Character"
	local root = Instance_.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = vec(2, 2, 1)
	root.CFrame = CFrame.new(at)
	root.Parent = c
	local torso = Instance_.new("Part")
	torso.Name = "UpperTorso"
	torso.Size = vec(2, 1.6, 1)
	torso.CFrame = CFrame.new(at + vec(0, 0.4, 0))
	torso.Parent = c
	local hand = Instance_.new("Part")
	hand.Name = "RightHand"
	hand.Size = vec(0.6, 0.6, 0.6)
	hand.CFrame = CFrame.new(at + vec(1.5, -1, 0))
	hand.Parent = c
	local humanoid = Instance_.new("Humanoid")
	humanoid.HipHeight = 2
	humanoid.Parent = c
	c.WorldPivot = root.CFrame
	return c
end

---------------------------------------------------------------------------
-- o jogo
---------------------------------------------------------------------------
local Core = MODULES.Core
local Map = MODULES.Map
local Dig = MODULES.Dig
local Rules = MODULES.Rules
local DigRules = MODULES.DigRules
local cfg = Core.config
local D = cfg.Dig
local B = D.BLOCK

Map.build()
T.eq(#CollectionService:GetTagged("GdevSpawn"), #cfg.Worlds, "um nascer por mundo")
T.eq(#CollectionService:GetTagged("GdevSell"), #cfg.Worlds, "um quiosque de vender por mundo")
T.eq(#CollectionService:GetTagged("GdevShop"), #cfg.Worlds, "uma loja por mundo")
T.eq(#CollectionService:GetTagged("GdevEgg"), #cfg.Eggs, "um ovo por mundo")
T.eq(#CollectionService:GetTagged("GdevPortal"), 2 * (#cfg.Worlds - 1), "portais de ida e volta")
for _, portal in CollectionService:GetTagged("GdevPortal") do
	local here = math.floor(portal.CFrame.p.X / Map.WORLD_GAP + 0.5) + 1
	T.ok(portal:GetAttribute("World") ~= here, "portal leva pra outro mundo (" .. portal.Name .. ")")
end
for _, target in CollectionService:GetTagged("GdevTarget") do
	local here = math.floor(target.CFrame.p.X / Map.WORLD_GAP + 0.5) + 1
	T.eq(target:GetAttribute("World"), here, "alvo do tutorial no mundo certo (" .. target.Name .. ")")
end
T.eq(#CollectionService:GetTagged("GdevBoard"), #cfg.Worlds * #cfg.Leaderboards.boards, "placares em todo mundo")
T.eq(#CollectionService:GetTagged("GdevLimited"), #cfg.Limited, "pedestal do limitado")
T.ok(workspace.Terrain._fills ~= nil and workspace.Terrain._fills > 10, "chão de Terrain")
local worldsFolder = workspace:FindFirstChild("Worlds")
local partCount = 0
for _, d in worldsFolder:GetDescendants() do
	if d:IsA("BasePart") then
		partCount += 1
	end
end
print("  peças no mapa (placeholders, sem o kit importado): " .. partCount)
T.ok(partCount < 6000, "mapa leve (" .. partCount .. " peças)")

Dig.buildPetAssets()
local hooks, teleport = Dig.hooks(Core)
Core.start(hooks)
Dig.bindRemotes(teleport)
local remotes = ReplicatedStorage:FindFirstChild("Remotes")
T.ok(remotes ~= nil, "remotes")

local player = Instance_.new("Player")
player.Name = "Tester"
player.DisplayName = "Tester"
player.UserId = 77
player.LocaleId = "pt-br"
player.Parent = PlayersService
table.insert(players, player)
local character = newCharacter(Map.spawnCFrame(1).p)
player.Character = character
PlayersService.PlayerAdded:Fire(player)
flush()

local data = Core.data(player)
-- o Core espera o personagem com task.wait (aqui não volta): chama o gancho na mão
hooks.onCharacter(player, character, data)
T.ok(data ~= nil, "save carregou")
T.eq(data.Game.Treasures, 0, "data.Game do jogo")
local plot = workspace:FindFirstChild("CapPlots"):FindFirstChild("77")
T.ok(plot ~= nil, "terreno do jogador montado")
local blocks = plot:FindFirstChild("Blocks")
T.eq(#blocks:GetChildren(), D.WIDTH * D.WIDTH, "só a linha de cima existe como peça")
T.ok(character:FindFirstChild("CapTool") ~= nil, "ferramenta na mão")
T.ok(character:FindFirstChild("CapBag") ~= nil, "balde nas costas")
T.eq(plot:GetAttribute("World"), 1, "terreno no mundo 1")

local origin = plot:GetAttribute("Origin")
local root = character:FindFirstChild("HumanoidRootPart")
-- em cima do meio do terreno
local function stand(pos)
	character:PivotTo(CFrame.new(pos))
end
stand(origin + vec(0, 3, 0))

-- "gravidade": desce até o primeiro bloco que sobrou na coluna
local function fall()
	local p = root.CFrame.p
	local rel = p - origin
	local half = D.WIDTH * B / 2
	local i = math.floor((rel.X + half) / B) + 1
	local k = math.floor((rel.Z + half) / B) + 1
	if i < 1 or i > D.WIDTH or k < 1 or k > D.WIDTH then
		return
	end
	local floorY = origin.Y - DigRules.depthMax(cfg) * B
	for _, b in blocks:GetChildren() do
		local bp = b.CFrame.p
		if math.abs(bp.X - (origin.X + (i - 0.5) * B - half)) < 0.1 and math.abs(bp.Z - (origin.Z + (k - 0.5) * B - half)) < 0.1 then
			local top = bp.Y + B / 2
			if top <= p.Y and top > floorY then
				floorY = top
			end
		end
	end
	stand(vec(p.X, floorY + 3, p.Z))
end

local action = remotes:FindFirstChild("Action")
local function dig(n, payload)
	for _ = 1, n do
		advance(1)
		action.OnServerEvent:Fire(player, payload or { down = true })
		fall()
	end
	flush()
end

-- cavar com o botão (bloco embaixo)
dig(1)
T.eq(#blocks:GetChildren(), D.WIDTH * D.WIDTH - 1 + 1, "quebrou 1, nasceu o de baixo (laterais da linha 1 já existiam)")
T.ok(data.Resource > 0, "areia no balde")
T.ok((data.Stats.dig or 0) >= 1, "missão/tutorial: dig")
T.ok(fired.DigFx ~= nil and #fired.DigFx > 0, "efeito pro cliente")
local depthBefore = root.CFrame.p.Y
dig(3)
T.ok(root.CFrame.p.Y < depthBefore, "o jogador desceu no buraco")
T.ok((data.Stats.depth or 0) >= 3, "missão: metros novos")

-- clique num bloco do terreno (no alcance)
local any = nil
for _, b in blocks:GetChildren() do
	if (b.CFrame.p - root.CFrame.p).Magnitude < D.REACH then
		any = b
	end
end
T.ok(any ~= nil, "tem bloco no alcance")
local digsBefore = data.Stats.dig or 0
dig(1, { block = any })
T.ok((data.Stats.dig or 0) > digsBefore, "clique no bloco cava")
-- bloco longe demais não vale
local far = Instance_.new("Part")
dig(1, { block = far })

-- ritmo: dois golpes no mesmo instante, só um vale
local before = data.Stats.dig or 0
action.OnServerEvent:Fire(player, { down = true })
action.OnServerEvent:Fire(player, { down = true })
flush()
T.ok((data.Stats.dig or 0) - before <= 1, "ritmo da ferramenta respeitado")

-- balde cheio: para de cavar
dig(40)
local cap = Core.capacity(player)
T.eq(data.Resource, cap, "balde encheu e parou no limite")
T.ok((data.Game.Treasures or 0) >= 1, "tesouro garantido do tutorial apareceu (" .. tostring(data.Game.Treasures) .. ")")
local stats = data.Stats.dig
dig(3)
T.eq(data.Stats.dig, stats, "balde cheio: não cava")

-- SUBIR (vai pro quiosque) e vender
local tp = remotes:FindFirstChild("DigTeleport")
advance(5)
local r = tp.OnServerInvoke(player, "surface")
T.ok(r and r.ok, "subiu")
T.ok(root.CFrame.p.Y > 0, "na superfície")
local earned = Core.sell(player)
flush()
T.ok(earned > 0 and data.Resource == 0, "vendeu (" .. earned .. ")")
-- MEU BURACO (volta onde parou) e o primeiro golpe conta "hole"
advance(5)
r = tp.OnServerInvoke(player, "hole")
T.ok(r and r.ok, "voltou pro buraco")
T.ok(root.CFrame.p.Y < 0, "dentro do buraco")
T.ok((data.Stats.hole or 0) >= 1, "missão/tutorial: hole")

-- comprar ferramenta troca o modelo na mão
data.Currency += 100000
local buy = remotes:FindFirstChild("Buy")
local oldTool = character:FindFirstChild("CapTool")
r = buy.OnServerInvoke(player, "upgrade", "Tool")
flush()
T.ok(r and r.ok, "comprou a pazinha")
T.ok(character:FindFirstChild("CapTool") ~= oldTool, "ferramenta trocou")
r = buy.OnServerInvoke(player, "upgrade", "Bucket")
T.ok(r and r.ok, "comprou balde maior")
-- escavadeira (3x3)
data.Upgrades.Tool = 9
dig(1)
local tool = character:FindFirstChild("CapTool")
T.ok(tool ~= nil and tool:FindFirstChild("CapToolWeld", true) ~= nil, "escavadeira montada")
local dugBefore = plot:GetAttribute("Dug")
dig(1)
T.ok(plot:GetAttribute("Dug") - dugBefore >= 2, "escavadeira cava mais de um bloco por golpe")

-- cavar até o fundo com força máxima (passa por todas as camadas)
data.Upgrades.Tool = #cfg._upgradeById.Tool.levels
data.Upgrades.Bucket = #cfg._upgradeById.Bucket.levels
Core.giveBoost(player, "infinite", 600)
for _ = 1, 80 do
	dig(1)
end
T.eq(plot:GetAttribute("MaxDepth"), DigRules.depthMax(cfg), "chegou no fundo (" .. tostring(plot:GetAttribute("MaxDepth")) .. ")")
T.ok(#blocks:GetChildren() < 900, "poucas peças mesmo com buraco fundo (" .. #blocks:GetChildren() .. ")")

-- AREIA NOVA
advance(10)
r = tp.OnServerInvoke(player, "refill")
T.ok(r and r.ok, "terreno encheu de novo")
T.eq(#blocks:GetChildren(), D.WIDTH * D.WIDTH, "linha de cima de novo")
T.ok(root.CFrame.p.Y > 0, "quem estava no buraco subiu")
T.eq(plot:GetAttribute("Dug"), 0, "zerou o cavado")

-- auto
data.Upgrades.Tool = 1
stand(origin + vec(0, 3, 0))
local dugAuto = plot:GetAttribute("Dug")
advance(1)
hooks.autoTick(player, data)
T.ok(plot:GetAttribute("Dug") > dugAuto, "auto cava embaixo do jogador")

-- outro mundo: terreno muda de lugar
data.Currency = 10 ^ 7
r = buy.OnServerInvoke(player, "world", 2)
flush()
T.ok(r and r.ok, "liberou o deserto")
plot = workspace:FindFirstChild("CapPlots"):FindFirstChild("77")
T.eq(plot:GetAttribute("World"), 2, "terreno foi pro deserto")
blocks = plot:FindFirstChild("Blocks")
T.eq(#blocks:GetChildren(), D.WIDTH * D.WIDTH, "terreno novo no deserto")

-- rebirth
data.Currency = Rules.rebirthCost(cfg, 0)
r = remotes:FindFirstChild("Rebirth").OnServerInvoke(player)
flush()
T.ok(r and r.ok, "renasceu")
T.eq(Rules.upgradeLevel(data, "Tool"), 1, "ferramenta voltou pra mão")
T.ok(character:FindFirstChild("CapTool") ~= nil, "luva na mão depois do rebirth")
plot = workspace:FindFirstChild("CapPlots"):FindFirstChild("77")
T.ok(plot ~= nil and #plot:FindFirstChild("Blocks"):GetChildren() == D.WIDTH * D.WIDTH, "terreno novinho depois do rebirth")

-- ovo, pets do kit e tutorial
data.Currency = 10 ^ 6
r = buy.OnServerInvoke(player, "egg", "BeachEgg", 1)
T.ok(r and r.ok, "chocou o ovo da praia")
T.ok(data.TutorialStep ~= 1, "tutorial andou (etapa " .. tostring(data.TutorialStep) .. ")")

-- placa do terreno e saída do jogador
local slot = plot:GetAttribute("Slot")
local s = Map.slots[2][slot]
T.ok(string.find(s.title.Text, "Tester") ~= nil, "placa com o nome do dono")
T.eq(s.cover.CanCollide, false, "tampa aberta com dono")
PlayersService.PlayerRemoving:Fire(player)
flush()
T.eq(s.cover.CanCollide, true, "tampa fechou quando saiu")
T.eq(workspace:FindFirstChild("CapPlots"):FindFirstChild("77"), nil, "terreno sumiu")

T.done("server_smoke cave-a-praia")
