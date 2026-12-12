--[[
	SocialUi: botão de convidar amigos (Config.Social.invite) e de anúncio com recompensa
	(Config.Social.rewardedAds). Os dois DESLIGADOS por padrão; o servidor (Server/Social) confere
	tudo de novo. Convite não dá prêmio (regra de incentivo do Roblox).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local Format = require(ReplicatedStorage.Shared.Base.Format)
local Lang = require(ReplicatedStorage.Shared.Base.Lang)
local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local Net = require(script.Parent.Net)

local Config = GameApi.config()

Lang.add({
	["INVITE"] = "CONVIDAR",
	["FREE BOOST"] = "BOOST GRÁTIS",
	["No ad available right now"] = "Nenhum anúncio agora",
	["Come back later!"] = "Volte mais tarde!",
})

local SocialUi = {}

function SocialUi.create(_gui: ScreenGui)
	local player = Players.LocalPlayer
	if Config.Social.invite then
		local button = Hud.bigButton("INVITE", "💌", 40, Ui.colors.blue, Config.Icons.Invite)
		button.Activated:Connect(function()
			local ok, can = pcall(function()
				return SocialService:CanSendGameInviteAsync(player)
			end)
			if ok and can then
				pcall(function()
					SocialService:PromptGameInvite(player)
				end)
			end
		end)
	end
	if Config.Social.rewardedAds then
		local status = Net.invoke("Social", "adStatus")
		if not status or not status.enabled then
			return
		end
		local button, cell = Hud.bigButton("FREE BOOST", "📺", 41, Ui.colors.green, Config.Icons.Ad)
		button.Activated:Connect(function()
			local result = Net.invoke("Social", "watchAd")
			if result and result.msg then
				Hud.notify(result.msg, if result.ok then "good" else "bad")
			end
		end)
		task.spawn(function()
			while cell.Parent do
				local s = Net.invoke("Social", "adStatus")
				if s and s.enabled then
					cell.Visible = true
					Ui.setText(button, if s.ready then "FREE BOOST" else Format.clock(s.wait))
				else
					cell.Visible = false
				end
				task.wait(5)
			end
		end)
	end
end

return SocialUi
