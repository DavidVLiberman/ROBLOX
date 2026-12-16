-- Checks the holiday event table: ordered, non-overlapping windows on the intended UTC dates.
-- Run from the game folder: lune run tools/test/events.luau
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local function load(path, env)
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local env = { Color3 = roblox.Color3, Enum = roblox.Enum, math = math, string = string, table = table, tostring = tostring, setmetatable = setmetatable }
local Config = load("src/shared/Config.luau", env)
local fenv = setmetatable({ require = function() return Config end, script = { Parent = { Config = true } } }, { __index = env })
local Formulas = load("src/shared/Formulas.luau", fenv)
local function check(cond, msg)
	if not cond then error("FAIL: " .. msg) end
end
local last = 0
for _, e in Config.Events do
	check(e.Start < e.End and e.Start >= last, e.Id .. " window is ordered and doesn't overlap")
	check(e.SnowMult > 1 and e.SnowMult <= 3, e.Id .. " multiplier is sane")
	last = e.End
end
local DateTime = require("@lune/datetime")
local utc = function(y, mo, d, h)
	return DateTime.fromUniversalTime({ year = y, month = mo, day = d, hour = h, minute = 0, second = 0, millisecond = 0 }).unixTimestamp
end
check(Formulas.eventAt(utc(2026, 12, 23, 23)) == nil, "nothing on Dec 23")
check(Formulas.eventAt(utc(2026, 12, 24, 0)).Id == "Christmas", "Christmas starts Dec 24 00:00 UTC")
check(Formulas.eventAt(utc(2026, 12, 26, 23)).Id == "Christmas", "Christmas runs through Dec 26")
check(Formulas.eventAt(utc(2026, 12, 27, 0)) == nil, "Christmas ends Dec 27")
check(Formulas.upcomingEvent(utc(2026, 12, 22, 1)).Id == "Christmas", "teaser 47 h before Christmas")
check(Formulas.upcomingEvent(utc(2026, 12, 21, 23)) == nil, "no teaser 49 h before")
check(Formulas.eventAt(utc(2026, 12, 31, 18)).Id == "NewYear", "New Year starts Dec 31 18:00 UTC")
check(Formulas.eventAt(utc(2027, 1, 2, 0)) == nil, "New Year ends Jan 2")
print("events: all passed")
