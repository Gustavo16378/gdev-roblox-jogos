--[[
	Offers: botões grandes de VIP e Pacote Inicial na grade (só com id real no Config) e a janela
	do Pacote Inicial. O pacote aparece depois de STARTER_MIN_PLAYTIME de jogo e fica
	STARTER_WINDOW de tempo de jogo (relógio no servidor). Abre sozinho no máximo 1x por sessão,
	só com a tela livre (nenhum painel). Textos neutros: nada de "compre agora" ou "última chance".
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Format = require(ReplicatedStorage.Shared.Base.Format)
local Lang = require(ReplicatedStorage.Shared.Base.Lang)
local Ui = require(script.Parent.Ui)
local State = require(script.Parent.State)
local Hud = require(script.Parent.Hud)
local Net = require(script.Parent.Net)
local Prices = require(script.Parent.Prices)
local Panels = require(script.Parent.Panels)

local Config = GameApi.config()

Lang.add({
	["STARTER"] = "INICIAL",
	["STARTER PACK"] = "PACOTE INICIAL",
	["View offer"] = "Ver oferta",
}, {
	{ "^Ends in (.+)$", "Acaba em {1}" },
})

local Offers = {}

local function rewardLines(rewards: { any }): string
	local lines = {}
	for _, r in rewards do
		if r.kind == "boost" then
			local b = Config.Boosts[r.boost]
			if b then
				table.insert(lines, b.icon .. " " .. b.name .. " " .. math.floor((r.seconds or 0) / 60) .. " min")
			end
		elseif r.kind == "pet" then
			local p = Config._petById[r.pet]
			if p then
				table.insert(lines, "🐾 " .. p.name)
			end
		elseif r.kind == "currency" then
			table.insert(lines, Config.Currency.icon .. " " .. (if r.amount then Format.short(r.amount) else ""))
		end
	end
	return table.concat(lines, "\n")
end

function Offers.create(gui: ScreenGui)
	local sessionStart = os.clock()
	-- VIP
	local vip = Config.Passes.VIP
	if vip and vip.id ~= 0 then
		local button, cell = Hud.bigButton("VIP", "👑", 30, Ui.colors.yellow, Config.Icons.VIP)
		Ui.shine(button)
		button.Activated:Connect(function()
			Panels.open("Shop", "VIP")
		end)
		State.changed:Connect(function(data)
			cell.Visible = not (data.Passes and data.Passes.VIP)
		end)
	end
	-- Pacote Inicial
	local starter = Config.Products.Starter
	if not starter or starter.id == 0 then
		return
	end
	local button, cell = Hud.bigButton("STARTER", "🎁", 31, Ui.colors.purple, Config.Icons.Starter)
	cell.Visible = false
	local window, body = Ui.panel(gui, "🎁 STARTER PACK", Ui.colors.purple, 520, 420)
	Ui.registerPanel(window)
	Ui.label({ Text = rewardLines(starter.rewards or {}), Size = UDim2.new(1, 0, 0, 180), ZIndex = 23, Parent = body, Font = Ui.TITLE_FONT })
	local timer = Ui.label({ Position = UDim2.fromOffset(0, 190), Size = UDim2.new(1, 0, 0, 30), ZIndex = 23, Parent = body, Stroke = 2 })
	local buy = Ui.button({
		Text = "...",
		Color = Ui.colors.green,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -6),
		Size = UDim2.fromOffset(240, 70),
		ZIndex = 25,
		Parent = body,
	})
	buy.Activated:Connect(function()
		local result = Net.buy("product", "Starter")
		if result and result.msg then
			Hud.notify(result.msg, "bad")
		end
	end)
	button.Activated:Connect(function()
		Ui.togglePanel(window)
	end)
	local autoShown = false
	task.spawn(function()
		while true do
			local data = State.data
			local now = workspace:GetServerTimeNow()
			local active = data ~= nil and not data.StarterBought and (data.StarterEnds or 0) > now
			cell.Visible = active
			if active then
				local left = data.StarterEnds - now
				Ui.setText(button, Format.clock(math.min(left, 359999)))
				timer.Text = "Ends in " .. Format.clock(left)
				Ui.setText(buy, Prices.text(Prices.product("Starter")))
				if
					not autoShown
					and data.PlayTime >= Config.Offers.OFFER_MIN_PLAYTIME
					and os.clock() - sessionStart > Config.Offers.OFFER_SESSION_DELAY
					and not Ui.anyPanelOpen()
				then
					autoShown = true
					Ui.togglePanel(window)
				end
			elseif window.Visible then
				window.Visible = false
			end
			task.wait(1)
		end
	end)
end

return Offers
