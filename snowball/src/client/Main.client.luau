--!nonstrict
-- Snowball Smash Simulator: client entry point.
local Players = game:GetService("Players")
local player = Players.LocalPlayer

local UI = require(script.Parent.UI)
local Balls = require(script.Parent.Balls)
local Effects = require(script.Parent.Effects)
local Audio = require(script.Parent.Audio)

Audio.init()
Effects.init()
Balls.init()
UI.init()

local _ = player
