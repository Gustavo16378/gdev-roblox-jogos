--[[
	Localize: troca os textos da tela pra português quando o jogador joga em pt.
	Fica de olho em todo TextLabel/TextButton (HUD, placas do mapa, cards em 3D), nos
	ProximityPrompts (o "E" do mapa) e no ToolTip das ferramentas. O jogo continua
	escrevendo em inglês; aqui a gente guarda o original e mostra a tradução.

	Idioma: segue o idioma do Roblox do jogador (LocaleId "pt-br"/"pt").
	Pra forçar (teste no Studio): Players.<nome>:SetAttribute("Lang", "pt") ou "en".
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lang = require(ReplicatedStorage.Shared.Base.Lang)

local Localize = {}

local player = Players.LocalPlayer
local enabled = false

-- objeto -> texto original (inglês) e o que a gente escreveu por último, por propriedade
local PROPS = { "Text", "ActionText", "ObjectText", "ToolTip" }
local source: { [string]: { [Instance]: string } } = {}
local written: { [string]: { [Instance]: string } } = {}
for _, prop in PROPS do
	source[prop] = setmetatable({}, { __mode = "k" }) :: any
	written[prop] = setmetatable({}, { __mode = "k" }) :: any
end
local tracked: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function wantsPt(): boolean
	local forced = player:GetAttribute("Lang")
	if forced == "pt" then
		return true
	elseif forced == "en" then
		return false
	end
	local id = string.lower(player.LocaleId or "")
	return string.sub(id, 1, 2) == "pt"
end

function Localize.isPt(): boolean
	return enabled
end

-- escreve a versão certa (traduzida ou original) de uma propriedade
local function refresh(obj: Instance, prop: string)
	local current = (obj :: any)[prop]
	if type(current) ~= "string" then
		return
	end
	if written[prop][obj] ~= current then
		-- o jogo escreveu um texto novo: esse é o original
		source[prop][obj] = current
	end
	local original = source[prop][obj] or current
	local shown = if enabled then Lang.translate(original) else original
	written[prop][obj] = shown
	if current ~= shown then
		(obj :: any)[prop] = shown
	end
end

local function watch(obj: Instance, props: { string })
	if tracked[obj] then
		return
	end
	tracked[obj] = true
	for _, prop in props do
		refresh(obj, prop)
		obj:GetPropertyChangedSignal(prop):Connect(function()
			refresh(obj, prop)
		end)
	end
end

local function consider(obj: Instance)
	if obj:IsA("TextLabel") or obj:IsA("TextButton") then
		watch(obj, { "Text" })
	elseif obj:IsA("ProximityPrompt") then
		watch(obj, { "ActionText", "ObjectText" })
	elseif obj:IsA("Tool") then
		watch(obj, { "ToolTip" })
	end
end

local function hook(root: Instance)
	for _, d in root:GetDescendants() do
		consider(d)
	end
	root.DescendantAdded:Connect(consider)
end

-- reaplica tudo (quando o idioma muda no meio do jogo)
local function reapplyAll()
	for obj in tracked do
		if obj.Parent then
			for _, prop in PROPS do
				if source[prop][obj] then
					refresh(obj, prop)
				end
			end
		end
	end
end

function Localize.start()
	enabled = wantsPt()
	hook(player:WaitForChild("PlayerGui"))
	hook(workspace)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		hook(backpack)
	end
	player.ChildAdded:Connect(function(child)
		if child:IsA("Backpack") then
			hook(child)
		end
	end)
	local function onChange()
		local now = wantsPt()
		if now ~= enabled then
			enabled = now
			reapplyAll()
		end
	end
	player:GetAttributeChangedSignal("Lang"):Connect(onChange)
	player:GetPropertyChangedSignal("LocaleId"):Connect(onChange)
end

return Localize
