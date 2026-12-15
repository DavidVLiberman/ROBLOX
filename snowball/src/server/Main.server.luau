--!nonstrict
-- Snowball Smash Simulator: server entry point.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")

local Data = require(script.Parent.Data)
local Remotes = require(script.Parent.Remotes)
local Event = require(script.Parent.Event)
local Gameplay = require(script.Parent.Gameplay)
local Shop = require(script.Parent.Shop)
local Monetization = require(script.Parent.Monetization)
local Leaderboard = require(script.Parent.Leaderboard)
local Social = require(script.Parent.Social)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Formulas = require(game:GetService("ReplicatedStorage").Shared.Formulas)
local Format = require(game:GetService("ReplicatedStorage").Shared.Format)

-- Winter lighting ----------------------------------------------------------
Lighting.ClockTime = 15.2
Lighting.Brightness = 2.6
Lighting.Ambient = Color3.fromRGB(120, 130, 155)
Lighting.OutdoorAmbient = Color3.fromRGB(150, 165, 195)
Lighting.EnvironmentDiffuseScale = 0.6
Lighting.EnvironmentSpecularScale = 0.6
Lighting.GlobalShadows = true
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atmosphere.Density = 0.32
atmosphere.Offset = 0.1
atmosphere.Color = Color3.fromRGB(215, 230, 255)
atmosphere.Decay = Color3.fromRGB(150, 175, 220)
atmosphere.Glare = 0.4
atmosphere.Haze = 1.6
atmosphere.Parent = Lighting
local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
bloom.Intensity = 0.6
bloom.Size = 28
bloom.Threshold = 1.6
bloom.Parent = Lighting
local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect")
cc.Saturation = 0.12
cc.Contrast = 0.06
cc.TintColor = Color3.fromRGB(245, 250, 255)
cc.Parent = Lighting

-- Systems ------------------------------------------------------------------
Event.onStart = function(duration: number)
	for _, player in Players:GetPlayers() do
		local data = Data.get(player)
		if data then
			local gift = math.floor(Formulas.capacity(data.Levels.Capacity) * Config.Snowman.GiftCapacityFraction)
			data.Coins += gift
			Gameplay.markDirty(player)
			Gameplay.notify(player, "⛄ THE GIANT SNOWMAN AWAKENS! x3 snow for " .. duration .. "s + " .. Format.short(gift) .. " 💰 gift!", "event")
		end
	end
end
Event.init()
Gameplay.init()
Shop.init()
Monetization.init()
Leaderboard.init()

local function onPlayerAdded(player: Player)
	local profile = Data.load(player)
	if profile == nil then
		if player.Parent then
			player:Kick("Snow servers are busy right now. Your progress is safe, please rejoin! ❄️")
		end
		return
	end
	if not player.Parent then
		Data.release(player)
		return
	end
	Gameplay.onPlayer(player)
	Shop.onPlayer(player)
	Monetization.onPlayer(player)
	Social.onPlayer(player)
	player:SetAttribute("Loaded", true)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayerAdded, p)
end

Players.PlayerRemoving:Connect(function(player)
	Gameplay.onLeave(player)
	Shop.onLeave(player)
	Social.onLeave(player)
	Data.release(player)
end)

local _ = Remotes
print("❄️ " .. Config.GameName .. " server ready")
