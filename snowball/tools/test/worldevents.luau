-- World events: the hourly schedule every server shares, luck odds, and the harder-later snowmen.
-- Run from the game folder: lune run tools/test/worldevents.luau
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
	if not cond then
		error("FAIL: " .. msg)
	end
	print("ok  " .. msg)
end
local W = Config.World

-- Config is sound.
local function gcd(a, b)
	while b ~= 0 do
		a, b = b, a % b
	end
	return a
end
check(gcd(W.Step, #W.Rotation) == 1, "Step shares no factor with the rotation: every event comes round")
check(W.Duration < W.Cycle, "events end before the next one starts")
for _, id in W.Rotation do
	check(Config.WorldEvents[id] ~= nil, id .. " is a defined event")
end
for id, e in Config.WorldEvents do
	check(type(e.Name) == "string" and type(e.Desc) == "string" and typeof(e.Color) == "Color3", id .. " has a name, description and colour")
	for _, key in { "Snow", "Coins", "Smash", "Luck", "LivingRate", "LivingReward" } do
		check(e[key] == nil or (e[key] > 1 and e[key] <= 3), id .. "." .. key .. " is a sane boost (1-3x)")
	end
	check(e.Melt == nil or (e.Melt > 0 and e.Melt <= 0.05), id .. " melts at most 5% a second")
	check(not string.find(e.Name .. e.Desc, "[\240-\244]"), id .. " text has no emoji")
end

-- The schedule: one event in the first 15 minutes of every hour, none after, never twice in a row.
local base = 1800000000 - (1800000000 % 3600) -- some exact UTC hour
local seen = {}
local last = nil
for h = 0, 47 do
	local t = base + h * 3600
	local id, s, f = Formulas.worldEventAt(t)
	check(id ~= nil and s == t and f == t + W.Duration, "hour " .. h .. ": an event starts on the hour")
	check(Formulas.worldEventAt(t + W.Duration - 1) == id, "hour " .. h .. ": still running a second before the end")
	check(Formulas.worldEventAt(t + W.Duration) == nil, "hour " .. h .. ": over after " .. W.Duration .. "s")
	local nid, nat = Formulas.nextWorldEvent(t + 5)
	check(nat == t + 3600 and nid == Formulas.worldEventAt(t + 3600), "hour " .. h .. ": next event is announced correctly")
	check(id ~= last, "hour " .. h .. ": not the same event twice in a row")
	last = id
	seen[id] = true
end
for _, id in W.Rotation do
	check(seen[id], id .. " runs at least once in two days")
end

-- Luck: in every egg, Buddies that are Rare or up and rarer than the egg's lowest rarity get
-- Luck x their weight; the rest stay put. Every egg has some of each, so luck always matters.
for _, egg in Config.Eggs do
	local w1, s1, pool = Formulas.hatchWeights(1, egg.Id)
	check(s1 == egg.Total, egg.Name .. ": normal odds total " .. egg.Total)
	local w2, s2 = Formulas.hatchWeights(2, egg.Id)
	local stay, boosted = 0, 0
	for i, row in pool do
		if Formulas.lucky(row, egg.Id) then
			boosted += 1
			check(row.Rarity ~= "Common" and row.Rarity ~= "Uncommon", row.Name .. ": Common and Uncommon never get luck")
		else
			stay += w1[i] / s1
		end
	end
	check(boosted > 0 and stay > 0, egg.Name .. ": luck boosts some Buddies and leaves others")
	local factor = 2 / (stay + 2 * (1 - stay))
	for i, row in pool do
		local p1, p2 = w1[i] / s1, w2[i] / s2
		if Formulas.lucky(row, egg.Id) then
			check(math.abs(p2 - p1 * factor) < 1e-12 and p2 > p1, row.Name .. " is more likely during 2x Luck")
		else
			check(p2 < p1, row.Name .. " is a little less likely during 2x Luck")
		end
	end
end
-- The original Basic egg keeps its old luck rule: Rare and up get it.
for _, row in Formulas.eggPool("Basic") do
	check(Formulas.lucky(row, "Basic") == (row.Rarity ~= "Common" and row.Rarity ~= "Uncommon"), row.Name .. " keeps the Basic luck rule")
end

-- Snowmen: harder in later regions and during an Uprising, never faster than MinEvery, same wind-up.
local k = Config.Living.Kinds["Big Snowman"]
local z1, z20 = Formulas.livingEvery(k, 1), Formulas.livingEvery(k, 20)
check(z20 < z1, "zone 20 snowmen attack more often than zone 1 (" .. z1 .. "s vs " .. z20 .. "s)")
check(Formulas.livingEvery(k, 20, 2) >= Config.Living.MinEvery, "an Uprising never goes under MinEvery")
check(Formulas.livingEvery(k, 1, 2) < z1, "an Uprising speeds attacks up")
for name, kind in Config.Living.Kinds do
	check(Formulas.livingLossShare(kind, 20) <= 0.125, name .. ": a hit in zone 20 takes at most 12.5% of carried snow")
end
check(Formulas.livingLoss(k, 1000, 20) > Formulas.livingLoss(k, 1000, 1), "later regions hit a little harder")
-- The server module: /event names, admin start/stop, and the schedule taking back over.
do
	local attrs, published = {}, {}
	local clock = base + 20 * 60 -- 20 minutes past an hour: nothing scheduled
	local rs = { Shared = { Config = Config, Formulas = Formulas } }
	function rs:SetAttribute(k, v) attrs[k] = v end
	local ms = { PublishAsync = function(_, topic, data) table.insert(published, { topic, data }) end, SubscribeAsync = function() end }
	local wenv = setmetatable({
		game = { GetService = function(_, name) return if name == "MessagingService" then ms else rs end },
		require = function(m) return m end,
		os = { time = function() return clock end },
		task = { spawn = function(f, ...) f(...) end, wait = function() end, delay = function() end },
		warn = function() end, pcall = pcall, type = type,
	}, { __index = env })
	local WE = luau.load(fs.readFile("src/server/WorldEvent.luau"), { debugName = "WorldEvent", environment = wenv })()
	check(WE.find("lava") == "LavaSnow" and WE.find("rainbow") == "RainbowSnow" and WE.find("uprising") == "Uprising", "/event finds events by short name")
	check(WE.find("2x luck") == "LuckyGlobes" and WE.find("3xluck") == "MegaLuck" and WE.find("luck") == "LuckyGlobes", "/event luck names pick the right one")
	check(WE.find("pizza") == nil and WE.find("") == nil, "unknown names are rejected")
	check(WE.start("pizza", 60) == false, "can't start an unknown event")

	WE.start("LavaSnow", 600, true)
	check(attrs.WorldEvent == "LavaSnow" and attrs.WorldEventEnd == clock + 600, "/event lava 10 runs Lava Snow for 10 minutes")
	check(WE.mult("Snow") == 2.5 and WE.mult("Coins") == 1 and WE.mods().Melt, "Lava Snow: 2.5x snow, melting, normal coins")
	check(#published == 1 and published[1][2].id == "LavaSnow", "global sends it to every server")
	WE.start("", 0)
	check(attrs.WorldEvent == "" and WE.mult("Snow") == 1, "/event stop ends it")
	clock += 3600 -- the next hour: the schedule is back
	WE.start("LuckyGlobes", 30)
	check(WE.mult("Luck") == 2, "2x Luck event doubles luck")
	clock += 45
	local sched = Formulas.worldEventAt(clock)
	WE.start("Uprising", 0) -- clamps to 10s
	clock += 11
	check(WE.state(clock) == (sched or ""), "after an admin event ends, the hourly schedule takes over")
end
print("world events: all passed")
