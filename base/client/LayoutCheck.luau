--[[
	LayoutCheck: procura coisa se sobrepondo na tela (teste no Studio, durante o Play).

	Na barra de comandos (no modo Client) ou num LocalScript:
	  game.Players.LocalPlayer:SetAttribute("LayoutCheck", true)    -- confere uma vez
	  game.Players.LocalPlayer:SetAttribute("LayoutCheck", "watch") -- confere a cada 1 s (só avisa o que é novo)
	  game.Players.LocalPlayer:SetAttribute("LayoutCheck", "list")  -- confere e lista todos os blocos
	  game.Players.LocalPlayer:SetAttribute("LayoutCheck", nil)     -- para o "watch"

	Bloco = um widget inteiro: cada filho do Canvas de cada ScreenGui (o BottomDock do Hud abre
	em um bloco por filho: botão de ação, barra de nível, balão) ou cada filho direto da
	ScreenGui. Retângulo = união de tudo que aparece dentro dele (Visible, pais visíveis, algum
	fundo/texto/imagem/contorno com transparência < 1, respeitando ClipsDescendants).
	Painel (atributo LayoutPanel: janelas do Ui.panel, cartão do ovo, janelas do tutorial)
	pode cobrir a HUD; só avisa se alguma coisa ficar POR CIMA dele.
	Também confere a reserva do placar de jogadores do Roblox (canto de cima da direita).
]]

local Players = game:GetService("Players")

local Ui = require(script.Parent.Ui)
local Layout = require(script.Parent.Layout)

local LayoutCheck = {}

local IGNORE = { TutorialRing = true, TutorialArrow = true } -- setinha do tutorial aponta pros botões de propósito
local EXPAND = { BottomDock = true } -- container: cada filho é um bloco
local MIN_AREA = 400 -- px²: menor que isso (confete, faísca) não conta
local TOL = 2 -- px de folga

type Rect = { x0: number, y0: number, x1: number, y1: number }
type Block = {
	obj: GuiObject?,
	gui: ScreenGui,
	rect: Rect,
	panel: boolean,
	allowOver: boolean,
	virtual: string?,
}

local function rectOf(obj: GuiBase2d): Rect
	local p, s = obj.AbsolutePosition, obj.AbsoluteSize
	return { x0 = p.X, y0 = p.Y, x1 = p.X + s.X, y1 = p.Y + s.Y }
end

local function intersect(a: Rect, b: Rect): Rect?
	local r = {
		x0 = math.max(a.x0, b.x0),
		y0 = math.max(a.y0, b.y0),
		x1 = math.min(a.x1, b.x1),
		y1 = math.min(a.y1, b.y1),
	}
	if r.x1 - r.x0 <= TOL or r.y1 - r.y0 <= TOL then
		return nil
	end
	return r
end

local function union(a: Rect?, b: Rect): Rect
	if not a then
		return { x0 = b.x0, y0 = b.y0, x1 = b.x1, y1 = b.y1 }
	end
	return {
		x0 = math.min(a.x0, b.x0),
		y0 = math.min(a.y0, b.y0),
		x1 = math.max(a.x1, b.x1),
		y1 = math.max(a.y1, b.y1),
	}
end

local function area(r: Rect): number
	return math.max(0, r.x1 - r.x0) * math.max(0, r.y1 - r.y0)
end

-- desenha alguma coisa nele mesmo (fundo, texto, imagem, contorno)?
local function paints(obj: GuiObject): boolean
	if obj.BackgroundTransparency < 1 then
		return true
	end
	if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
		local t = obj :: any
		if t.Text ~= "" and t.TextTransparency < 1 then
			return true
		end
	end
	if obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
		local i = obj :: any
		if i.Image ~= "" and i.ImageTransparency < 1 then
			return true
		end
	end
	if obj:IsA("ViewportFrame") then
		return (obj :: ViewportFrame).ImageTransparency < 1
	end
	for _, c in obj:GetChildren() do
		if
			c:IsA("UIStroke")
			and c.Enabled
			and c.Transparency < 1
			and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Border
		then
			return true
		end
	end
	return false
end

-- junta o retângulo de tudo que aparece dentro de obj
local function gather(obj: GuiObject, clipRect: Rect?, acc: { r: Rect? })
	if not obj.Visible then
		return
	end
	if obj:IsA("CanvasGroup") and (obj :: CanvasGroup).GroupTransparency >= 0.99 then
		return
	end
	local own = rectOf(obj)
	local r: Rect? = if clipRect then intersect(own, clipRect) else own
	if r and paints(obj) then
		acc.r = union(acc.r, r)
	end
	local childClip = clipRect
	if obj.ClipsDescendants or obj:IsA("ScrollingFrame") then
		if not r then
			return
		end
		childClip = r
	end
	for _, c in obj:GetChildren() do
		if c:IsA("GuiObject") then
			gather(c, childClip, acc)
		end
	end
end

local function screenRect(gui: ScreenGui): Rect
	return rectOf(gui)
end

local function collect(): { Block }
	local blocks: { Block } = {}
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return blocks
	end
	for _, inst in playerGui:GetChildren() do
		if not inst:IsA("ScreenGui") or not inst.Enabled then
			continue
		end
		local gui = inst :: ScreenGui
		local screen = screenRect(gui)
		local function consider(obj: Instance, depth: number)
			if not obj:IsA("GuiObject") or IGNORE[obj.Name] or not Layout.shown(obj) then
				return
			end
			local g = obj :: GuiObject
			if (g.Name == "Canvas" and g.Parent == gui) or EXPAND[g.Name] then
				for _, c in g:GetChildren() do
					consider(c, depth)
				end
				return
			end
			local acc: { r: Rect? } = {}
			gather(g, nil, acc)
			local r = acc.r
			if not r or area(r) < MIN_AREA then
				return
			end
			local panel = g:GetAttribute("LayoutPanel") == true
			-- quase a tela toda e não é painel: véu do voo (pula) ou container transparente (abre)
			if not panel and area(r) > 0.85 * area(screen) then
				if not paints(g) and depth < 2 then
					for _, c in g:GetChildren() do
						consider(c, depth + 1)
					end
				end
				return
			end
			table.insert(blocks, {
				obj = g,
				gui = gui,
				rect = r,
				panel = panel,
				allowOver = g:GetAttribute("LayoutAllowOver") == true,
				virtual = nil,
			})
		end
		for _, c in gui:GetChildren() do
			consider(c, 0)
		end
		-- reserva do placar de jogadores do Roblox (canto de cima da direita da tela do Hud)
		if gui.Name == "Hud" then
			table.insert(blocks, {
				obj = nil,
				gui = gui,
				rect = {
					x0 = screen.x1 - Layout.DOCK.playerListWidthPx,
					y0 = screen.y0,
					x1 = screen.x1,
					y1 = screen.y0 + Layout.DOCK.playerListPx,
				},
				panel = false,
				allowOver = false,
				virtual = "[Roblox] placar de jogadores (reserva)",
			})
		end
	end
	return blocks
end

-- caminho da gui até o objeto
local function chain(obj: Instance, gui: Instance): { Instance }
	local list = {}
	local node: Instance? = obj
	while node and node ~= gui do
		table.insert(list, 1, node)
		node = node.Parent
	end
	return list
end

-- a fica desenhado por cima de b?
local function drawnAbove(a: Block, b: Block): boolean
	if a.virtual then
		return true -- o Roblox desenha por cima de tudo
	end
	if b.virtual or not a.obj or not b.obj then
		return false
	end
	if a.gui ~= b.gui then
		return a.gui.DisplayOrder > b.gui.DisplayOrder
	end
	local ca, cb = chain(a.obj, a.gui), chain(b.obj, b.gui)
	local i = 1
	while ca[i] and cb[i] and ca[i] == cb[i] do
		i += 1
	end
	local x, y = ca[i], cb[i]
	if not x or not y then
		return x ~= nil
	end
	local zx, zy = (x :: GuiObject).ZIndex, (y :: GuiObject).ZIndex
	if zx ~= zy then
		return zx > zy
	end
	-- empate: quem vem depois na lista de filhos fica por cima
	local kids = (x.Parent :: Instance):GetChildren()
	return (table.find(kids, x) or 0) > (table.find(kids, y) or 0)
end

local function nameOf(b: Block): string
	if b.virtual then
		return b.virtual
	end
	local full = (b.obj :: GuiObject):GetFullName()
	return (string.gsub(full, "^.-PlayerGui%.", ""))
end

-- inteiro pro string.format("%d")
local function n(x: number): number
	return math.floor(x + 0.5)
end

local function fmt(r: Rect): string
	return string.format("[x=%d y=%d %dx%d]", n(r.x0), n(r.y0), n(r.x1 - r.x0), n(r.y1 - r.y0))
end

-- lista de problemas: { chave (sem números), texto }
local function analyze(blocks: { Block }): { { string } }
	local issues = {}
	for i = 1, #blocks do
		for j = i + 1, #blocks do
			local a, b = blocks[i], blocks[j]
			if a.virtual and b.virtual then
				continue
			end
			local hit = intersect(a.rect, b.rect)
			if not hit then
				continue
			end
			local note = ""
			if a.panel ~= b.panel then
				-- painel pode cobrir a HUD; problema é a HUD por cima dele
				local p = if a.panel then a else b
				local o = if a.panel then b else a
				if not drawnAbove(o, p) then
					continue
				end
				note = "  <- POR CIMA do painel"
			elseif a.panel and b.panel and (a.allowOver or b.allowOver) then
				continue
			end
			local key = "overlap|" .. nameOf(a) .. "|" .. nameOf(b)
			table.insert(issues, {
				key,
				string.format(
					"SOBREPOSTO %s %s  x  %s %s  (área %dx%d)%s",
					nameOf(a),
					fmt(a.rect),
					nameOf(b),
					fmt(b.rect),
					n(hit.x1 - hit.x0),
					n(hit.y1 - hit.y0),
					note
				),
			})
		end
	end
	for _, b in blocks do
		if b.virtual then
			continue
		end
		local s = screenRect(b.gui)
		local r = b.rect
		local out = {}
		if r.x0 < s.x0 - TOL then
			table.insert(out, "esquerda " .. n(s.x0 - r.x0))
		end
		if r.y0 < s.y0 - TOL then
			table.insert(out, "topo " .. n(s.y0 - r.y0))
		end
		if r.x1 > s.x1 + TOL then
			table.insert(out, "direita " .. n(r.x1 - s.x1))
		end
		if r.y1 > s.y1 + TOL then
			table.insert(out, "base " .. n(r.y1 - s.y1))
		end
		if #out > 0 then
			table.insert(issues, {
				"out|" .. nameOf(b),
				string.format(
					"FORA DA TELA %s %s  (passa %s px; tela %dx%d)",
					nameOf(b),
					fmt(r),
					table.concat(out, ", "),
					n(s.x1 - s.x0),
					n(s.y1 - s.y0)
				),
			})
		end
	end
	return issues
end

local function header(blocks: { Block }): string
	local hud = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local gui = hud and hud:FindFirstChild("Hud") :: ScreenGui?
	local px = if gui then gui.AbsoluteSize else Vector2.zero
	local units = Ui.unitSize(gui)
	local top, capacity = Layout.toastArea()
	return string.format(
		"[LayoutCheck] tela %dx%d px · escala %.2f · %dx%d un · %d blocos · foco=%s voo=%s cartão=%s · avisos em y=%d un (cabem %d)",
		n(px.X),
		n(px.Y),
		Ui.scale,
		n(units.X),
		n(units.Y),
		#blocks,
		tostring(Layout.focused()),
		tostring(Layout.inFlight()),
		tostring(Layout.cardShown()),
		n(top),
		capacity
	)
end

-- confere agora e imprime. list = imprime também todos os blocos
function LayoutCheck.run(list: boolean?): number
	local blocks = collect()
	local issues = analyze(blocks)
	print(header(blocks))
	if list then
		for _, b in blocks do
			print(
				string.format(
					"[LayoutCheck]   bloco %s %s%s",
					nameOf(b),
					fmt(b.rect),
					if b.panel then " (painel)" else ""
				)
			)
		end
	end
	if #issues == 0 then
		print("[LayoutCheck] OK: nada sobreposto nem fora da tela")
	else
		for _, issue in issues do
			warn("[LayoutCheck] " .. issue[2])
		end
	end
	return #issues
end

local watching = false
local function watch()
	if watching then
		return
	end
	watching = true
	local seen: { [string]: boolean } = {}
	print("[LayoutCheck] watch ligado: confere a cada 1 s e avisa só o que aparecer de novo")
	task.spawn(function()
		while Players.LocalPlayer:GetAttribute("LayoutCheck") == "watch" do
			local blocks = collect()
			local fresh = {}
			for _, issue in analyze(blocks) do
				if not seen[issue[1]] then
					seen[issue[1]] = true
					table.insert(fresh, issue[2])
				end
			end
			if #fresh > 0 then
				print(header(blocks))
				for _, text in fresh do
					warn("[LayoutCheck] " .. text)
				end
			end
			task.wait(1)
		end
		watching = false
		print("[LayoutCheck] watch desligado")
	end)
end

local function onAttribute()
	local player = Players.LocalPlayer
	local value = player:GetAttribute("LayoutCheck")
	if value == "watch" then
		watch()
	elseif value == true or value == "list" then
		LayoutCheck.run(value == "list")
		player:SetAttribute("LayoutCheck", false) -- pronto pra rodar de novo
	end
end

function LayoutCheck.start()
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal("LayoutCheck"):Connect(onAttribute)
	if player:GetAttribute("LayoutCheck") ~= nil then
		task.defer(onAttribute)
	end
end

return LayoutCheck
