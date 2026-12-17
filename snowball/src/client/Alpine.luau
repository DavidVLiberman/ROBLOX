--!nonstrict
-- Per-player weather. Only crossing a zone boundary or changing weather starts a tween.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Config = require(ReplicatedStorage.Shared.Config)
local Effects = require(script.Parent.Effects)

local Alpine = {}
local rgb = Color3.fromRGB
local transition = TweenInfo.new(1.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

-- Sky color, distant haze and sun direction do most of the work. Keep snow near white.
local moods = {
	[0] = { hour = 16.1, sky = rgb(255,224,202), tint = rgb(255,248,240), haze = 1.85, cover = 0.32 }, -- warm village
	{ hour = 14.3, sky = rgb(210,239,255), tint = rgb(255,254,250), haze = 1.1, cover = 0.24 }, -- meadow
	{ hour = 16.7, sky = rgb(209,249,229), tint = rgb(242,255,243), haze = 2.1, cover = 0.48 }, -- evergreens
	{ hour = 12.6, sky = rgb(174,227,255), tint = rgb(233,250,255), haze = 1.25, cover = 0.16 }, -- ice rink
	{ hour = 17.3, sky = rgb(241,183,228), tint = rgb(251,237,255), haze = 1.95, cover = 0.35 }, -- alpenglow
	{ hour = 18.5, sky = rgb(141,160,255), tint = rgb(229,235,255), haze = 1.35, cover = 0.12 }, -- aurora
}
-- Zones past the hand-tuned five take their mood from Config.Zones[i].Palette.
do
	local white = Color3.new(1, 1, 1)
	for i = #moods + 1, #Config.Zones do
		local p = Config.Zones[i].Palette
		if p then
			moods[i] = { hour = p.Hour or 15, sky = p.Sky, tint = white:Lerp(p.Fog, 0.5), haze = p.Haze or 1.6, cover = p.Cover or 0.3 }
		end
	end
end
local storm = { hour = 17, sky = rgb(171,218,255), tint = rgb(218,239,255), haze = 2.65, cover = 0.76 }

local function layer(parent, className)
	local effect = parent:FindFirstChildOfClass(className) or Instance.new(className)
	effect.Parent = parent
	return effect
end

local function blend(object, goals)
	TweenService:Create(object, transition, goals):Play()
end

function Alpine.init()
	local atmosphere = layer(Lighting, "Atmosphere")
	local grade = layer(Lighting, "ColorCorrectionEffect")
	local bloom = layer(Lighting, "BloomEffect")
	local clouds = layer(workspace.Terrain, "Clouds")
	clouds.Density = 0.26
	local previous, previousWorld, reduced
	task.spawn(function()
		while true do
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local blizzard = workspace:GetServerTimeNow() < (ReplicatedStorage:GetAttribute("BlizzardEnd") or 0)
			local mood = if blizzard then storm else moods[root and Formulas.zoneAt(root.Position.Z) or 0] or moods[0]
			local low = Effects.quality < 1
			if low ~= reduced then
				reduced = low
				clouds.Enabled = not low
				bloom.Enabled = not low
				Lighting.GlobalShadows = not low
			end
			-- World events (Lava Snow, 2x Luck...) tint the whole screen while they run.
			local world = Config.WorldEvents[ReplicatedStorage:GetAttribute("WorldEvent") or ""]
			local worldTint = world and world.Tint
			if mood ~= previous or worldTint ~= previousWorld then
				previous, previousWorld = mood, worldTint
				blend(Lighting, { ClockTime = mood.hour, Brightness = if mood.hour > 18 then 2.9 else 2.35 })
				blend(atmosphere, { Color = mood.sky, Haze = mood.haze, Density = if blizzard then 0.39 else 0.31 })
				blend(grade, { TintColor = if worldTint then Color3.new(mood.tint.R * worldTint.R, mood.tint.G * worldTint.G, mood.tint.B * worldTint.B) else mood.tint })
				blend(clouds, { Cover = mood.cover, Color = mood.sky })
			end
			task.wait(0.3)
		end
	end)
end

return Alpine
