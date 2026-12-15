-- Unit test for src/server/Quests.luau: progress, completion, claims, day rollover.
-- Run from the game folder: lune run tools/test/quests.luau
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")

local function load(path, env)
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local env = { Color3 = roblox.Color3, Enum = roblox.Enum, math = math, string = string, table = table, tostring = tostring, setmetatable = setmetatable, assert = assert, ipairs = ipairs, pairs = pairs, type = type }
local Config = load("src/shared/Config.luau", env)

local clock = 86400 * 20000 -- an even UTC day
local fakeOs = { time = function() return clock end }
local fakeGame = { GetService = function() return { Shared = { Config = true } } end }
local qenv = setmetatable({ require = function() return Config end, game = fakeGame, os = fakeOs }, { __index = env })
local Quests = load("src/server/Quests.luau", qenv)

local data = { Quests = { Day = -1, Progress = {}, Claimed = {} } }
local function check(cond, msg)
	if not cond then error("FAIL: " .. msg) end
	print("ok  " .. msg)
end

local snap = Quests.snapshot(data)
check(#snap.List == 3, "three quests")
check(snap.List[1].Goal == 120 and snap.List[2].Goal == 8, "even-day goals")
check(not Quests.add(data, "Roll", 119.5), "roll not done at 119.5")
check(Quests.snapshot(data).List[1].Progress == 119, "progress shown rounded down")
check(Quests.add(data, "Roll", 3), "roll completes")
check(Quests.snapshot(data).List[1].Progress == 120, "progress clamped at goal")
check(not Quests.add(data, "Roll", 50), "no second completion")
local ok, msg = Quests.claim(data, "Smash")
check(not ok and msg == "Not finished yet", "incomplete claim rejected")
check(not (Quests.claim(data, "Nope")), "unknown quest rejected")
check(Quests.claim(data, "Roll"), "claim works")
check(not (Quests.claim(data, "Roll")), "double claim rejected")
for _ = 1, 8 do Quests.add(data, "Smash", 1) end
clock += 86400 -- midnight passes before the claim
check(not (Quests.claim(data, "Smash")), "stale claim after midnight fails")
snap = Quests.snapshot(data)
check(snap.List[1].Goal == 160 and not snap.List[1].Claimed and snap.List[1].Progress == 0, "odd day resets with new goals")
print("quests: all passed")
