--[[
	Social (servidor): ganchos de convite e de anúncio com recompensa, DESLIGADOS por padrão.
	- Convite (Config.Social.invite): só no cliente (SocialService:PromptGameInvite). Sem prêmio por
	  convite (regra de incentivo do Roblox): aqui não tem nada.
	- Anúncio com recompensa (Config.Social.rewardedAds + adProductId): o Roblox entrega o prêmio
	  por um developer product (o adProductId); a entrega passa pelo ProcessReceipt central e dá
	  Config.Social.adReward. Intervalo mínimo: adCooldown (data.AdAt).
	  ATENÇÃO: os nomes da API do AdService (GetAdAvailabilityNowAsync, CreateAdRewardFromDevProductId,
	  ShowRewardedVideoAdAsync) foram escritos pela documentação de 2025: conferir no Studio antes
	  de ligar. Tudo em pcall: se a API mudar, o botão só não aparece.
	Remote Social (RF): ("adStatus") -> { enabled, ready, wait }, ("watchAd") -> { ok, msg }.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameApi = require(ReplicatedStorage.Shared.Base.GameApi)
local PlayerData = require(script.Parent.PlayerData)
local Monetization = require(script.Parent.Monetization)

local Config = GameApi.config()
local S = Config.Social

local Social = {}

local core: any
local busy: { [Player]: boolean } = {}

local function enabled(): boolean
	return S.rewardedAds == true and type(S.adProductId) == "number" and S.adProductId ~= 0
end

local function adService(): any
	local ok, service = pcall(function()
		return game:GetService("AdService")
	end)
	return if ok then service else nil
end

local function available(player: Player): boolean
	local service = adService()
	if not service then
		return false
	end
	local ok, result = pcall(function()
		return service:GetAdAvailabilityNowAsync(Enum.AdFormat.RewardedVideo)
	end)
	if not ok or result == nil then
		return false
	end
	-- o resultado traz AdAvailabilityResult (IsAvailable); aceita os dois jeitos
	local okField, isAvailable = pcall(function()
		return result.AdAvailabilityResult == Enum.AdAvailabilityResult.IsAvailable
	end)
	return (okField and isAvailable == true) or result == true
end

local function onRequest(player: Player, action: any): any
	local data = PlayerData.get(player)
	if not data or not enabled() then
		return { enabled = false }
	end
	local wait = math.max(0, (data.AdAt or 0) + S.adCooldown - os.time())
	if action == "adStatus" then
		return { enabled = true, ready = wait <= 0, wait = wait }
	elseif action == "watchAd" then
		if wait > 0 or busy[player] then
			return { ok = false, msg = "Come back later!" }
		end
		if not available(player) then
			return { ok = false, msg = "No ad available right now" }
		end
		busy[player] = true
		local service = adService()
		local ok, err = pcall(function()
			local reward = service:CreateAdRewardFromDevProductId(S.adProductId)
			service:ShowRewardedVideoAdAsync(player, reward)
		end)
		busy[player] = nil
		if not ok then
			warn("[Social] anúncio falhou:", err)
			return { ok = false, msg = "No ad available right now" }
		end
		data.AdAt = os.time()
		return { ok = true }
	end
	return { enabled = true }
end

function Social.start(coreModule)
	core = coreModule
	local remote = core.remote("RemoteFunction", "Social") :: RemoteFunction
	remote.OnServerInvoke = onRequest
	if enabled() then
		Monetization.register({ Ad = { productId = S.adProductId, kind = "adReward" } }, function(player)
			core.grantItems(player, { S.adReward })
			return true
		end)
	end
	Players.PlayerRemoving:Connect(function(p)
		busy[p] = nil
	end)
end

return Social
