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
L.Technology = Enum.Technology.ShadowMap -- crisp sun shadows, much cheaper than Future
L.GlobalShadows = true
L.ClockTime = 15.2
L.Brightness = 2.6
L.Ambient = Color3.fromRGB(120, 130, 155)
L.OutdoorAmbient = Color3.fromRGB(150, 165, 195)
L.EnvironmentDiffuseScale = 0.6
L.EnvironmentSpecularScale = 0.6
L.ShadowSoftness = 0.3
local function ensure(class, name)
	local x = L:FindFirstChild(name)
	if not x then
		x = Instance.new(class)
		x.Name = name
		x.Parent = L
	end
	return x
end
local atm = ensure("Atmosphere", "Atmosphere")
atm.Density = 0.32
atm.Offset = 0.1
atm.Color = Color3.fromRGB(215, 230, 255)
atm.Decay = Color3.fromRGB(150, 175, 220)
atm.Glare = 0.4
atm.Haze = 1.6
local bloom = ensure("BloomEffect", "Bloom")
bloom.Intensity = 0.6
bloom.Size = 28
bloom.Threshold = 1.6
local cc = ensure("ColorCorrectionEffect", "ColorCorrection")
cc.Saturation = 0.12
cc.Contrast = 0.06
cc.TintColor = Color3.fromRGB(245, 250, 255)

local ws = game:GetService("Workspace")
ws.StreamingEnabled = false -- small map; everything stays loaded so scripts never wait on parts

fs.writeFile("SnowballSmash.rbxl", roblox.serializePlace(game))
print("postbuild: lighting + workspace settings baked")
