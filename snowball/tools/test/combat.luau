-- Snowball fight numbers: damage curve, Battle Power, duel/event timing and arena layout.
-- Run from the game folder: lune run tools/test/combat.luau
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
local C = Config.Combat

local function hitsToKO(a, d)
	return math.ceil(C.Shield / Formulas.hitDamage(a, d))
end
check(hitsToKO(1000, 1000) == math.ceil(C.Shield / C.BaseDamage), "equal power: shield / base damage hits")
check(hitsToKO(1e12, 1) >= 5, "a much stronger player still needs 5+ hits (no one-shots)")
check(hitsToKO(1, 1e12) <= 20, "a much weaker player can still win with 20 or fewer hits")
local last = 0
for _, ratio in { 0.1, 0.5, 1, 2, 4, 10 } do
	local dmg = Formulas.hitDamage(1000 * ratio, 1000)
	check(dmg >= last, "damage never drops as power rises (x" .. ratio .. ")")
	last = dmg
end
check(Formulas.hitDamage(0, 0) == C.BaseDamage, "zero power on both sides is a fair fight")

local empty, full = Formulas.battlePower(0, 0), Formulas.battlePower(Config.BaseCapacity, 0)
check(empty == Config.BaseCapacity and full == 70, "first full ball takes power from 40 to 70")
check(Formulas.hitDamage(full, empty) > C.BaseDamage, "actual snow raises damage")
check(Formulas.battlePower(5, 0) > Formulas.battlePower(0, 0), "bigger snowball = more Battle Power")
check(Formulas.battlePower(0, 2) > Formulas.battlePower(0, 0), "rebirths raise Battle Power")
check(Formulas.battlePower(3, 1, 40) > Formulas.battlePower(3, 1, 0), "Buddy battle % raises Battle Power")

-- Throws: a snowball must cross a whole duel ring before it melts, with a visible arc.
check(C.ProjectileSpeed * C.MaxFlight > Config.Arena.DuelRadius * 2, "snowballs reach across a duel ring")
check(C.ThrowCooldown >= 0.3 and C.ThrowCooldown <= 1, "throw cooldown is snappy but not spammy")

-- Duels and the event.
local D, E = Config.Duel, Config.FightEvent
check(D.WinsNeeded >= 2 and D.LoseReward > 0 and D.LoseReward < D.WinReward, "best of 3, losers paid less than winners but not zero")
check(D.RequestTimeout < D.RequestCooldown, "a request expires before the same player can be asked again")
check(E.JoinWindow + E.Duration + 30 < E.Every, "one Snowball Fight ends long before the next opens")
check(E.Every % 60 == 0 and 3600 % E.Every == 0, "event slots line up with the hour (:00, :20, :40)")
check(E.JoinReward > 0 and E.WinReward > E.JoinReward, "everyone who joins is paid; winners more")

-- Buddy tiers and caps.
local prevMult, prevCost = 0, -1
for i, t in Config.BuddyTiers do
	check(t.Mult > prevMult and t.Cost > prevCost, "tier " .. i .. " (" .. t.Name .. ") costs and gives more")
	prevMult, prevCost = t.Mult, t.Cost
end
for _, b in Config.Buddies do
	check(type(b.Battle) == "number" and type(b.Speed) == "number" and b.Battle > 0 and b.Speed > 0, b.Id .. " has battle and speed stats")
end
check(Config.BuddySpeedCap <= 10, "pets add at most +10 walk speed")

-- Arenas: far below the zones (Z < 0), rings don't overlap, event arena behind them.
local A = Config.Arena
check(A.Origin.Z + A.DuelRadius < -200, "arenas sit well outside the snow zones")
check(A.DuelSpacing > A.DuelRadius * 2 + 20, "duel rings have a gap between them")
check(A.Origin.Y > 150, "arenas float high above the map")
print("combat: all passed")
