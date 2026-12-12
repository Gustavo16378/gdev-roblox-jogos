--[[
	App: monta a interface inteira da base no cliente. O jogo chama no init.client.luau:

		local App = require(script.Base.App)
		local app = App.start({
			flight = function() return false end, -- opcional: "voo" do jogo (some a faixa de dica)
		})
		-- depois cria a parte dele: app.Hud.actionButton(), efeitos, etc.

	Devolve { gui, Hud, Ui, State, Net, Effects, Panels, Layout, RecordTower, autoButton }.
	Grade da direita (ordem): Presente (-20), Loja (1), Pets (2), Mundos (3), Rebirth (4),
	VIP (30), Pacote Inicial (31), Convite (40), Anúncio (41). O jogo pode pôr os dele com
	Hud.bigButton(texto, emoji, ordem, cor, imagem).
]]

local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Format = require(ReplicatedStorage.Shared.Base.Format)
local Lang = require(ReplicatedStorage.Shared.Base.Lang)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Layout = require(script.Parent.Layout)
local Hud = require(script.Parent.Hud)
local Net = require(script.Parent.Net)
local Effects = require(script.Parent.Effects)
local Panels = require(script.Parent.Panels)
local Localize = require(script.Parent.Localize)
local Tutorial = require(script.Parent.Tutorial)
local EggUi = require(script.Parent.EggUi)

local Config = GameApi.config()

Lang.add({
	["Welcome to"] = "Bem-vindo a",
}, {
	{ "^Free (.+)$", "{t1} grátis" },
})

local App = {}

function App.start(opts: { [string]: any }?)
	local o = opts or {}
	State.start()
	-- português pra quem joga com o Roblox em pt (liga antes da interface nascer)
	Localize.start()
	-- <layout> dono do lugar de cada coisa na tela: o que esconde com painel aberto e no "voo"
	Layout.start({
		reveal = EggUi.isRevealOpen,
		flight = o.flight or function()
			return false
		end,
		modal = Tutorial.isWindowOpen,
	})
	require(script.Parent.LayoutCheck).start() -- LocalPlayer:SetAttribute("LayoutCheck", true) no Play

	local gui = Hud.create()
	local icons = Config.Icons
	require(script.Parent.FreeGiftsUi).create(gui)
	require(script.Parent.Shop).create(gui, Hud.bigButton("SHOP", "🛒", 1, Ui.colors.green, icons.Shop))
	require(script.Parent.PetsPanel).create(gui, Hud.bigButton("PETS", "🐾", 2, Ui.colors.pink, icons.Pets))
	local WorldsPanel = require(script.Parent.WorldsPanel)
	WorldsPanel.createWorlds(gui, Hud.bigButton("WORLDS", "🌍", 3, Ui.colors.cyan, icons.Worlds))
	WorldsPanel.createRebirth(gui, Hud.bigButton("REBIRTH", "♻️", 4, Ui.colors.orange, icons.Rebirth))
	EggUi.create(gui)
	require(script.Parent.QuestUi).create(gui)
	require(script.Parent.Offers).create(gui)
	require(script.Parent.SocialUi).create(gui)
	Tutorial.create(gui)
	local RecordTower = require(script.Parent.RecordTower)
	RecordTower.create()
	require(script.Parent.RankBoards).start()
	require(script.Parent.Followers).start()
	require(script.Parent.PortalsUi).start()

	-- botão AUTO (só aparece com passe ou boost de auto)
	local auto = Hud.sideBottomButton(-1, "Auto", "AUTO", "🤖", Ui.colors.purple)
	auto.Visible = false
	auto.Activated:Connect(function()
		local data = State.data
		Net.fire("Auto", not (data and data.Auto))
	end)
	State.changed:Connect(function(data)
		local can = data.Mods and data.Mods.auto
		auto.Visible = can == true
		Ui.setText(auto, if data.Auto then "AUTO ON" else "AUTO OFF")
		Ui.setColor(auto, if data.Auto then Ui.colors.green else Ui.colors.purple)
	end)

	-- efeitos que o servidor pede (Core.fx)
	Net.on("Fx", function(kind: string, a: any, b: any)
		if kind == "gain" then
			Effects.pill(gui, Format.gain(a) .. " " .. Config.Resource.icon, Config.Resource.color, Hud.resourceTarget, b)
		elseif kind == "earn" then
			Effects.pill(gui, Format.gain(a) .. " " .. Config.Currency.icon, Ui.colors.yellow, Hud.currencyTarget, b)
		elseif kind == "full" then
			Hud.notify("BACKPACK FULL! GO SELL", "bad")
		elseif kind == "confetti" then
			Effects.confetti(gui, 60)
		elseif kind == "record" then
			Hud.notify("🏆 NEW RECORD! " .. Format.short(a), "good")
			Effects.confetti(gui, 50)
		end
	end)
	-- servidor abre painel (Core.openPanel)
	Net.on("Panel", function(name: string, tab: string?)
		Panels.open(name, tab)
	end)
	-- barracas e ovos do mapa abrem o painel certo (atributos Panel, Tab, Egg no ProximityPrompt)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local panel = prompt:GetAttribute("Panel")
		if panel == "Shop" then
			Panels.open("Shop", prompt:GetAttribute("Tab"))
		elseif panel == "Egg" then
			Panels.open("Egg", prompt:GetAttribute("Egg"))
		elseif type(panel) == "string" then
			Panels.open(panel, prompt:GetAttribute("Tab"))
		end
	end)
	-- interface pronta: pede o estado de novo (pode ter chegado antes de tudo ligar)
	Net.fire("Ready")

	return {
		gui = gui,
		Hud = Hud,
		Ui = Ui,
		State = State,
		Net = Net,
		Effects = Effects,
		Panels = Panels,
		Layout = Layout,
		RecordTower = RecordTower,
		autoButton = auto,
	}
end

return App
