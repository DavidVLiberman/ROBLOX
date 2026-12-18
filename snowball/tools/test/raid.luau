-- Boss raids: health, hitting with a full-enough ball, rewards, the schedule, and escaping.
-- Run from the game folder: lune run tools/test/raid.luau
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local function load(path, env)
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local env = { Color3 = roblox.Color3, Enum = roblox.Enum, math = math, string = string, table = table, tostring = tostring, tonumber = tonumber, setmetatable = setmetatable, pcall = pcall, type = type }
local Config = load("src/shared/Config.luau", env)
local fenv = setmetatable({ require = function() return Config end, script = { Parent = { Config = true } } }, { __index = env })
local Formulas = load("src/shared/Formulas.luau", fenv)
local function check(cond, msg)
	if not cond then
		error("FAIL: " .. msg)
	end
	print("ok  " .. msg)
end
local R = Config.Raid
local V = roblox.Vector3

check(Config.Living.Kinds["Raid Boss"] ~= nil, "clients can animate the Raid Boss (it's a living kind)")
check(R.Offset % 3600 >= Config.World.Duration and (R.Offset + R.Every) % 3600 >= Config.World.Duration, "raids land between world events")
check(R.Duration < R.Every, "a raid ends before the next one")
check(R.MinFill > 0 and R.MinFill < 0.5 and R.SnowCost <= 0.5, "hitting needs a fair ball and costs half of it at most")
check(R.Throw.WindUp >= 0.8 and Config.Living.Kinds["Raid Boss"].WindUp >= 0.8, "its attacks are telegraphed")

-- A small world: players with characters, data and passes.
local clock, now = 1000, 0
local people, saved, notes, effects = {}, {}, {}, {}
local function person(name, x, z, snow)
	local attrs = {}
	local p = { Name = name, DisplayName = name, Parent = true }
	function p:GetAttribute(k) return attrs[k] end
	function p:SetAttribute(k, v) attrs[k] = v end
	p.hrp = { Position = V.new(x, 3, z) }
	saved[p] = { Snow = snow, Coins = 0, Rebirths = 0, Levels = { Capacity = 0 }, Zones = { ["1"] = true, ["2"] = true }, BoostEnds = 0 }
	table.insert(people, p)
	return p
end
local cap = 1000
local Gameplay = {
	character = function(p) return {}, p.hrp, { Health = 100 } end,
	capacity = function() return cap end,
	hasPass = function() return false end,
	hasBall = function() return true end,
	refreshBall = function() end, markDirty = function() end,
	notify = function(p, t) table.insert(notes, { p, t }) end,
	addBoost = function(d, m) d.BoostEnds = (d.BoostEnds or 0) + m * 60 end,
	spawnCFrame = function(zone) return roblox.CFrame.new(0, 4, 20 + 240 * (zone - 1)) end,
}
local strikes = 0
local Living = { strike = function() strikes += 1 end, forget = function() end }
local parent = {
	Data = { get = function(p) return saved[p] end }, Gameplay = Gameplay,
	Buddies = { bonus = function() return 0 end }, Badges = { award = function() end },
	Remotes = { Effect = { FireAllClients = function(_, kind) table.insert(effects, kind) end }, Knockback = { FireClient = function() end } },
	Living = Living, WorldEvent = { mult = function() return 1 end },
}
local rs = roblox.Instance.new("Folder")
local shared = { Config = Config, Formulas = Formulas, Format = { short = tostring } }
local ws = roblox.Instance.new("Folder")
local renv = setmetatable({
	game = { GetService = function(_, name)
		if name == "Players" then
			return { GetPlayers = function() return people end, PlayerRemoving = { Connect = function() end } }
		end
		return setmetatable({ Shared = shared }, { __index = function(_, k) return function(_, ...) return rs[k](rs, ...) end end })
	end },
	script = { Parent = parent },
	require = function(m) return m end,
	workspace = ws,
	Instance = roblox.Instance, UDim2 = roblox.UDim2, UDim = roblox.UDim, Vector3 = V, CFrame = roblox.CFrame, RaycastParams = {},
	os = { time = function() return now end, clock = function() return clock end },
	task = { delay = function(_, f) f() end, spawn = function() end, wait = function() end },
	warn = function() end, math = math, Color3 = roblox.Color3, Enum = roblox.Enum, string = string, table = table,
}, { __index = env })
local Raid = load("src/server/Raid.luau", renv)

-- Health and where it lands.
local a = person("A", 0, 300, 500) -- zone 2
local b = person("B", 5, 320, 100) -- zone 2, ball only 10% full
local c = person("C", 0, 30, 0) -- zone 1
check(Raid.pickZone() == 2, "it lands where most players are (zone 2)")
check(Raid.spawn(), "a raid starts")
check(not Raid.spawn(), "only one at a time")
check(rs:GetAttribute("RaidZone") == 2 and rs:GetAttribute("RaidMax") == math.max(R.MinHits, R.HitsPerPlayer * 3), "health is " .. R.HitsPerPlayer .. " hits per player (min " .. R.MinHits .. ")")
local bossPos = V.new(0, 1, 20 + 240 + R.Distance)

-- Hitting: stand at the boss with a ball MinFill full.
local step
do
	-- Raid.init's loop calls step; grab it by running init with a task.spawn that captures it.
	renv.task.spawn = function(f) step = f end
	Raid.init()
end
-- Each step() runs exactly one pass of Raid's loop: the first wait returns, the second stops it.
local waits = 0
renv.task.wait = function()
	waits += 1
	if waits % 2 == 0 then
		error("stop")
	end
end
local function oneStep(loop)
	return function()
		waits = 0
		pcall(loop)
	end
end
step = oneStep(step)
a.hrp.Position = bossPos + V.new(3, 2, 0)
b.hrp.Position = bossPos + V.new(-3, 2, 0)
-- init reset lastSlot; the boss is still up from Raid.spawn above
step()
check(saved[a].Snow == 250, "a hit throws half your carried snow at it")
check(saved[b].Snow == 100, "a ball under " .. R.MinFill * 100 .. "% doesn't count (and costs nothing)")
check(rs:GetAttribute("RaidHP") == rs:GetAttribute("RaidMax") - 1, "one hit = 1 health")
step()
check(saved[a].Snow == 250, "hits have a cooldown")
clock += R.HitCooldown + 0.01
saved[b].Snow = 400
step()
check(saved[b].Snow == 200 and rs:GetAttribute("RaidHP") == rs:GetAttribute("RaidMax") - 3, "both players can keep hitting it")

-- Beat it: everyone who hit gets coins at their own sell value plus a boost; top hitter more.
for _ = 1, 40 do
	clock += R.HitCooldown + 0.01
	saved[a].Snow, saved[b].Snow = 500, 500
	step()
	if not Raid.active() then
		break
	end
end
check(not Raid.active(), "enough hits defeat it")
check(strikes > 0, "it fought back while players hit it (through Living.strike)")
check(saved[a].Coins > 0 and saved[b].Coins > 0, "everyone who hit it is paid")
check(saved[c].Coins == 0, "players who didn't hit it get nothing")
check(saved[a].BoostEnds == R.BoostMinutes * 60 and saved[b].BoostEnds == R.BoostMinutes * 60, "helpers get a " .. R.BoostMinutes .. " min snow boost")
check(table.find(effects, "raidDown") ~= nil, "clients see it fall")
local data = { Snow = 0, Coins = 0, Rebirths = 0, Levels = {} }
local one = Raid.reward(a, data, 1, false)
check(Raid.reward(a, data, 10, false) == Formulas.sellValue(cap * R.HitValue * 10, false, false, 0, 0), "reward = HitValue balls per hit at your sell value")
check(Raid.reward(a, data, 99, false) == Raid.reward(a, data, R.MaxPaidHits, false), "only " .. R.MaxPaidHits .. " hits are paid (no farming)")
check(Raid.reward(a, data, 4, true) > Raid.reward(a, data, 4, false), "the top hitter gets a bonus")
check(one > 0, "even one hit pays")

-- The schedule: lands at :20 and :50, not in between; escapes after Duration.
now = 3600 * 500 + R.Offset - 60 -- a minute before :20
renv.task.spawn = function(f) step = f end
Raid.init()
step = oneStep(step)
step()
check(not Raid.active(), "nothing before :20")
now += 61
step()
check(Raid.active(), "a Raid Boss lands at :20")
now += R.Duration + 1
step()
check(not Raid.active(), "it escapes after " .. R.Duration .. "s")
now += 60
step()
check(not Raid.active(), "and doesn't come back until the next slot")
now = 3600 * 500 + R.Offset + R.Every + 5
step()
check(Raid.active(), "the next one lands at :50")
print("raid: all passed")
