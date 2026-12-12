--[[
	PetsPanel: inventário de pets.
	Grade de cartões (mais forte primeiro); clica num pet pra ver as ações embaixo:
	EQUIP/UNEQUIP, EVOLVE (junta 3 iguais no tier seguinte: Golden, Rainbow) e DELETE (confirma).
	Em cima: equipados x/máx e "EQUIP BEST". O bônus de cada pet aparece em % (com evolução e mutação).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Rules = require(ReplicatedStorage.Shared.Base.Rules)
local Format = require(ReplicatedStorage.Shared.Base.Format)
local Lang = require(ReplicatedStorage.Shared.Base.Lang)
local Mutations = require(ReplicatedStorage.Shared.Base.Mutations)
local Ui = require(script.Parent.Ui)
local State = require(script.Parent.State)
local Hud = require(script.Parent.Hud)
local Net = require(script.Parent.Net)
local Panels = require(script.Parent.Panels)

local Config = GameApi.config()

Lang.add({
	["EQUIP BEST"] = "EQUIPAR MELHORES",
	["EQUIP"] = "EQUIPAR",
	["UNEQUIP"] = "TIRAR",
	["EVOLVE"] = "EVOLUIR",
	["DELETE"] = "APAGAR",
	["Tap a pet"] = "Toque num pet",
	["No pets yet: hatch an egg!"] = "Nenhum pet ainda: choque um ovo!",
	["DELETE THIS PET?"] = "APAGAR ESSE PET?",
}, {
	{ "^EQUIPPED (%d+)/(%d+)$", "EQUIPADOS {1}/{2}" },
	{ "^Max (%d+) pets equipped$", "No máximo {1} pets equipados" },
	{ "^Evolved into (.+)!$", "Evoluiu para {t1}!" },
	{ "^You need (%d+) of the same pet to evolve$", "Você precisa de {1} pets iguais pra evoluir" },
	{ "^PETS x(.+)$", "PETS x{1}" },
})

local PetsPanel = {}

function PetsPanel.create(gui: ScreenGui, openButton: TextButton)
	local window, body = Ui.panel(gui, "🐾 PETS", Ui.colors.pink, 720, 560)
	Ui.registerPanel(window)
	local top = Ui.frame({ Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1, ZIndex = 22, Parent = body })
	local equippedLabel = Ui.label({ Font = Ui.TITLE_FONT, Size = UDim2.new(0.5, 0, 1, -6), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23, Parent = top })
	local best = Ui.button({
		Text = "EQUIP BEST",
		Color = Ui.colors.green,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(220, 44),
		ZIndex = 24,
		Parent = top,
	})
	local gridHolder = Ui.frame({ Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 1, -146), BackgroundTransparency = 1, ZIndex = 21, Parent = body })
	local grid = Ui.scroll(gridHolder, 22)
	local listLayout = grid:FindFirstChildOfClass("UIListLayout")
	if listLayout then
		listLayout:Destroy()
	end
	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellSize = UDim2.fromOffset(120, 140)
	gridLayout.CellPadding = UDim2.fromOffset(10, 10)
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.Parent = grid
	local empty = Ui.label({ Text = "No pets yet: hatch an egg!", Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 60), ZIndex = 23, Parent = gridHolder, Visible = false })

	-- barra de ações embaixo
	local bar = Ui.frame({ Position = UDim2.new(0, 0, 1, -80), Size = UDim2.new(1, 0, 0, 78), BackgroundTransparency = 1, ZIndex = 22, Parent = body })
	local info = Ui.label({ Text = "Tap a pet", Size = UDim2.new(0.42, 0, 1, -10), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23, Parent = bar, Stroke = 2 })
	local actions = Ui.frame({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.58, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 22, Parent = bar })
	local al = Instance.new("UIListLayout")
	al.FillDirection = Enum.FillDirection.Horizontal
	al.HorizontalAlignment = Enum.HorizontalAlignment.Right
	al.Padding = UDim.new(0, 8)
	al.Parent = actions
	local equipB = Ui.button({ Text = "EQUIP", Color = Ui.colors.green, Size = UDim2.fromOffset(130, 60), ZIndex = 24, Parent = actions, LayoutOrder = 1 })
	local evolveB = Ui.button({ Text = "EVOLVE", Color = Ui.colors.yellow, Size = UDim2.fromOffset(130, 60), ZIndex = 24, Parent = actions, LayoutOrder = 2 })
	local deleteB = Ui.button({ Text = "DELETE", Color = Ui.colors.red, Size = UDim2.fromOffset(130, 60), ZIndex = 24, Parent = actions, LayoutOrder = 3 })

	local selected: number? = nil
	local confirmDelete = false
	local refresh: () -> ()

	local function act(action: string, uid: number?)
		local result = Net.invoke("PetAction", action, uid)
		if result and result.msg then
			Hud.notify(result.msg, if result.ok then "good" else "bad")
		end
		if result and result.uid then
			selected = result.uid
		end
	end

	best.Activated:Connect(function()
		act("equipBest")
	end)
	equipB.Activated:Connect(function()
		local data = State.data
		if selected and data then
			act(if Rules.isEquipped(data, selected) then "unequip" else "equip", selected)
		end
	end)
	evolveB.Activated:Connect(function()
		if selected then
			act("evolve", selected)
		end
	end)
	deleteB.Activated:Connect(function()
		if not selected then
			return
		end
		if not confirmDelete then
			confirmDelete = true
			Ui.setText(deleteB, "SURE?")
			task.delay(3, function()
				confirmDelete = false
				Ui.setText(deleteB, "DELETE")
			end)
			return
		end
		confirmDelete = false
		Ui.setText(deleteB, "DELETE")
		act("delete", selected)
		selected = nil
	end)

	refresh = function()
		local data = State.data
		if not data or not window.Visible then
			return
		end
		equippedLabel.Text = "EQUIPPED " .. #data.Equipped .. "/" .. (data.EquipMax or Config.PetRules.equipMax)
			.. "   PETS " .. Format.mult(data.PetsMult or 1)
		for _, c in grid:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local list = {}
		for _, entry in data.Pets do
			if Config._petById[entry.id] then
				table.insert(list, entry)
			end
		end
		table.sort(list, function(a, b)
			local ea, eb = Rules.isEquipped(data, a.u), Rules.isEquipped(data, b.u)
			if ea ~= eb then
				return ea
			end
			local pa, pb = Rules.petPower(Config, a), Rules.petPower(Config, b)
			if pa ~= pb then
				return pa > pb
			end
			return a.u < b.u
		end)
		empty.Visible = #list == 0
		local counts = Rules.countSame(data)
		for i, entry in list do
			local def = Config._petById[entry.id]
			local rarity = Rules.rarityDef(Config, def.rarity)
			local tier = Rules.tierDef(Config, entry.e)
			local card = Instance.new("TextButton")
			card.Text = ""
			card.AutoButtonColor = false
			card.LayoutOrder = i
			card.BackgroundColor3 = Color3.new(1, 1, 1)
			card.ZIndex = 23
			card.Parent = grid
			Ui.corner(card, 14)
			local stroke = Ui.stroke(card, if entry.u == selected then 5 else 3, if entry.u == selected then Ui.colors.yellow else nil)
			stroke.Name = "Outline"
			Ui.gradient(card, Ui.shade(rarity.color, 0.05), Ui.shade(rarity.color, -0.25))
			Ui.icon(def.icon or "🐾", { Position = UDim2.fromOffset(20, 12), Size = UDim2.fromOffset(80, 70), ZIndex = 24, Parent = card })
			Ui.label({
				Text = "+" .. math.floor(Rules.petPower(Config, entry) * 100 + 0.5) .. "%",
				Font = Ui.TITLE_FONT,
				Position = UDim2.fromOffset(4, 86),
				Size = UDim2.new(1, -8, 0, 26),
				ZIndex = 24,
				Parent = card,
			})
			Ui.label({
				Text = (if tier then tier.icon .. " " else "") .. Mutations.prefix(entry.m, entry.sz) .. def.name,
				Position = UDim2.fromOffset(4, 112),
				Size = UDim2.new(1, -8, 0, 22),
				ZIndex = 24,
				Parent = card,
				Stroke = 2,
			})
			if Rules.isEquipped(data, entry.u) then
				Ui.label({ Text = "✅", Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(26, 26), ZIndex = 25, Parent = card, Stroke = 0 })
			end
			if Rules.canEvolve(Config, data, entry) then
				Ui.label({ Text = "⬆️", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(26, 26), ZIndex = 25, Parent = card, Stroke = 0 })
			end
			card.Activated:Connect(function()
				selected = entry.u
				confirmDelete = false
				refresh()
			end)
		end
		-- ações do selecionado
		local sel = selected and Rules.findPet(data, selected)
		actions.Visible = sel ~= nil
		if sel then
			local same = counts[Rules.petKey(sel)] or 0
			info.Text = Rules.petName(Config, sel) .. "\n+" .. math.floor(Rules.petPower(Config, sel) * 100 + 0.5) .. "%  ·  "
				.. same .. "/" .. Config.PetRules.evolveNeeded
			Ui.setText(equipB, if Rules.isEquipped(data, sel.u) then "UNEQUIP" else "EQUIP")
			evolveB.Visible = (sel.e or 0) < #Config.PetRules.tiers
			Ui.setColor(evolveB, if Rules.canEvolve(Config, data, sel) then Ui.colors.yellow else Ui.colors.gray)
		else
			selected = nil
			info.Text = "Tap a pet"
		end
	end

	local scheduled = false
	State.changed:Connect(function()
		if scheduled then
			return
		end
		scheduled = true
		task.delay(0.2, function()
			scheduled = false
			refresh()
		end)
	end)
	window:GetPropertyChangedSignal("Visible"):Connect(refresh)
	local function open()
		if not window.Visible then
			Ui.togglePanel(window)
		end
	end
	Panels.register("Pets", open)
	openButton.Activated:Connect(function()
		Ui.togglePanel(window)
	end)
end

return PetsPanel
