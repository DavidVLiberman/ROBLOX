--!nonstrict
-- Snowball Smash Simulator: client entry point.
local Players = game:GetService("Players")
local player = Players.LocalPlayer

-- Config can list zones the map hasn't built yet; zone lookups stop at the last built one.
require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Formulas")).setBuiltZones(workspace:WaitForChild("Map"))

local UI = require(script.Parent.UI)
local Balls = require(script.Parent.Balls)
local Effects = require(script.Parent.Effects)
local Audio = require(script.Parent.Audio)

Audio.init()
Effects.init()
Balls.init()
require(script.Parent.Living).init()
UI.init()
require(script.Parent.Awakening).init()
require(script.Parent.Alpine).init()

local _ = player
