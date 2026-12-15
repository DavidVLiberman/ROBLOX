-- Bakes lighting and workspace settings into SnowballSmash.rbxl after `rojo build`.
-- Run: lune run tools/postbuild.luau
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local Instance, Color3, Enum = roblox.Instance, roblox.Color3, roblox.Enum

local game = roblox.deserializePlace(fs.readFile("SnowballSmash.rbxl"))
-- Roblox's published Part snow maps, tiled more finely on the rolling ball.
-- This variant leaves the terrain and the other six skins untouched.
local powder = Instance.new("MaterialVariant")
powder.Name = "PackedPowder"
powder.BaseMaterial = Enum.Material.Snow
powder.ColorMap = "rbxassetid://9920620284"
powder.NormalMap = "rbxassetid://9439632006"
powder.RoughnessMap = "rbxassetid://9439632145"
powder.StudsPerTile = 4
powder.Parent = game:GetService("MaterialService")

local L = game:GetService("Lighting")
-- Realistic + quality priority is the current equivalent of legacy Future.
L.Technology = Enum.Technology.Future
L.LightingStyle = Enum.LightingStyle.Realistic
L.PrioritizeLightingQuality = true
L.GlobalShadows = true
L.ClockTime = 16.1
L.Brightness = 2.35
L.Ambient = Color3.fromRGB(98, 105, 145)
L.OutdoorAmbient = Color3.fromRGB(142, 154, 188)
L.ColorShift_Top = Color3.fromRGB(255, 210, 161)
L.EnvironmentDiffuseScale = 0.55
L.EnvironmentSpecularScale = 0.45
L.ExposureCompensation = -0.12
L.ShadowSoftness = 0.42
local function ensure(class, name)
	local x = L:FindFirstChild(name)
	if not x then
		x = Instance.new(class)
		x.Name = name
		x.Parent = L
	end
	return x
end
local sky = ensure("Sky", "Sky")
sky.SunAngularSize = 16
sky.MoonAngularSize = 18
sky.StarCount = 4500
local atm = ensure("Atmosphere", "Atmosphere")
atm.Density = 0.31
atm.Offset = 0.14
atm.Color = Color3.fromRGB(255, 224, 202)
atm.Decay = Color3.fromRGB(137, 177, 248)
atm.Glare = 0.22
atm.Haze = 1.85
local bloom = ensure("BloomEffect", "Bloom")
bloom.Intensity = 0.22
bloom.Size = 22
bloom.Threshold = 1.7
local cc = ensure("ColorCorrectionEffect", "ColorCorrection")
cc.Saturation = 0.12
cc.Contrast = 0.07
cc.TintColor = Color3.fromRGB(255, 248, 240)

local ws = game:GetService("Workspace")
ws.StreamingEnabled = false -- small map; everything stays loaded so scripts never wait on parts

fs.writeFile("SnowballSmash.rbxl", roblox.serializePlace(game))
print("postbuild: lighting + workspace settings baked")
