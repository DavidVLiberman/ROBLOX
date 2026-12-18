-- From snowball/: lune run tools/test/buddies.luau
-- Run production handlers against per-test, memory-only players and deterministic rolls.
local fs, luau, roblox = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local function load(path, env)
	return luau.load(fs.readFile("src/" .. path .. ".luau"), {
		debugName = path, environment = env, injectGlobals = true,
	})()
end
local Config = load("shared/Config", { Color3 = roblox.Color3, Enum = roblox.Enum })
local function resolve(mod) return assert(mod, "missing dependency") end
local Shared = { Config = Config }
Shared.Formulas = load("shared/Formulas", { script = { Parent = Shared }, require = resolve })
local Formulas = Shared.Formulas

local function fixture(rolls, saved, extra)
	local p = { attrs = {}, writes = 0, DisplayName = "Tester", announced = {} }
	function p:SetAttribute(k, v)
		if k == "BuddyTiers" or k == "BuddyLevels" or k == "BuddyMutations" then self.attrs[k] = v return end -- visuals, not a team write
		assert(k == "EquippedBuddies")
		self.attrs[k] = v
		self.writes += 1
	end
	function p:GetAttribute(k) return self.attrs[k] end
	local d = { Smashed = 0, Rebirths = 0, BestSell = 1, Snow = 0, Coins = 0,
		Levels = { Capacity = 0, Power = 0, Speed = 0 }, Tutorial = 4,
		Zones = { ["1"] = true }, Buddies = saved or { Owned = {}, Equipped = {}, Hatched = 0 } }
	for k, v in extra or {} do d[k] = v end
	local server = {
		Remotes = { Action = {}, Effect = { FireAllClients = function() end },
			Notify = { FireAllClients = function(_, text, kind) table.insert(p.announced, { text = text, kind = kind }) end } },
		Data = { get = function(who) if who == p then return d end end },
		Event = { active = function() return false end, add = function() end },
		WorldEvent = { mult = function() return 1 end, mods = function() return {} end },
		Quests = { add = function() return false end }, Codes = {},
		Badges = { award = function() end, onLeave = function() end },
	}
	local rng = { calls = 0, ranges = {} }
	function rng:NextInteger(lo, hi)
		assert(lo == 1 and (hi == 100 or rng.anyRange), "draw must use 1..100 for the Basic egg")
		self.calls += 1
		table.insert(self.ranges, hi)
		return assert(rolls[self.calls], "unexpected draw")
	end
	local env = {
		require = resolve, script = { Parent = server }, workspace = {},
		game = { GetService = function(_, name)
			assert(name == "ReplicatedStorage")
			return { Shared = { Config = Config, Formulas = Formulas, Format = {} } }
		end },
		Random = { new = function() return rng end },
		Instance = { new = function(class) assert(class == "Folder") return {} end },
		os = { clock = function() return 100 end, time = function() return 123456 end },
		warn = function(_, action, err) error(tostring(action) .. " " .. tostring(err)) end,
	}
	server.Buddies = load("server/Buddies", env)
	server.Buddies.mutationRoll = function() return 0.999 end -- no mutations here (tools/test/mutations.luau)
	server.Gameplay = load("server/Gameplay", env)
	local shop = load("server/Shop", env)
	shop.init()
	server.Buddies.onPlayer(p, d)
	shop.onPlayer(p)
	local function fire(action, arg) return server.Remotes.Action.OnServerInvoke(p, action, arg) end
	return p, d, fire, server.Buddies, rng, server.Gameplay
end
do
	local p, d, _, B, _, g = fixture({}, { Owned = { Pip = 1, Tuck = 1 }, Equipped = { "Pip", "Tuck" }, Hatched = 2 })
	local hum = {}
	p.Character = { FindFirstChild = function() end, FindFirstChildOfClass = function() return hum end }
	p.attrs.Pass_Speed = true
	d.Levels.Speed = Config.Upgrades.Speed.Max
	local boosted = Formulas.walkSpeed(d.Levels.Speed, true) + B.bonus(d, "Speed")
	assert(boosted > Formulas.walkSpeed(d.Levels.Speed, true))
	for _, phase in { { "duel", true, 0 }, { "duel", false, Config.Combat.WalkSpeed }, { "event", false, Config.Combat.WalkSpeed }, { "practice", false, Config.Combat.WalkSpeed }, { nil, false, boosted } } do
		p.attrs.Fight, p.attrs.FightFrozen = phase[1], phase[2]
		g.applyWalkSpeed(p)
		assert(hum.WalkSpeed == phase[3], "wrong arena speed")
	end
	print("PASS  fights ignore pet, upgrade and pass speed, preserves countdown and restores boosts")
end
local function team(p, d, expected)
	assert(table.concat(d.Buddies.Equipped, ",") == expected, "wrong equipped team")
	assert(p.attrs.EquippedBuddies == expected, "wrong published team")
end

do
	-- No more free globe every 10 smashes: one free Basic egg on join, then eggs cost coins.
	local p, d, fire, B, rng = fixture({1, 46})
	assert(d.Buddies.FreeEgg == true and d.Buddies.Eggs.Basic == 1 and B.snapshot(d).Ready == 1)
	d.Smashed = 999
	assert(B.snapshot(d).Ready == 1, "smashing no longer earns globes")
	assert(not fire("hatch", "Flake") and rng.calls == 0, "a Buddy id is not an egg")
	local ok, ids = fire("hatch", { Egg = "Basic", Count = 1 })
	assert(ok and ids[1] == "Pip" and d.Buddies.Hatched == 1 and d.Buddies.Eggs.Basic == nil)
	assert(not fire("hatch") and rng.calls == 1, "no free egg and no coins")
	d.Coins = Config.Eggs[1].Price
	assert(fire("hatch") and d.Coins == 0 and d.Buddies.Hatched == 2)
	assert(not fire("hatch") and rng.calls == 2)
	team(p, d, "Pip,Tuck")
	d.Coins = Formulas.rebirthCost(0)
	assert(fire("rebirth") and d.Rebirths == 1)
	assert(not fire("hatch") and rng.calls == 2)
	team(p, d, "Pip,Tuck")
	-- Rejoin: the free egg is never given twice and the team is kept.
	local other, profile, rejoin, fresh = fixture({}, d.Buddies, { Smashed = d.Smashed })
	assert(fresh.snapshot(profile).Ready == 0 and not rejoin("hatch"))
	team(other, profile, "Pip,Tuck")
	print("PASS  one free egg on join, no smash globes, paid hatch, client choice ignored, rebirth and rejoin")
end

do
	-- An old save with 43 smashes had earned 5 globes and opened none: 5 Basic eggs + the free one.
	local p, d, fire, B = fixture({45, 1, 46, 74, 100, 1}, nil, { Smashed = 43 })
	assert(B.snapshot(d).Ready == 6 and d.Buddies.GlobesConverted == true)
	assert(fire("hatch") and fire("hatch"))
	team(p, d, "Pip")
	assert(d.Buddies.Owned.Pip == 2 and B.bonus(d, "Snow") == 2)
	assert(fire("hatch") and fire("hatch") and fire("hatch"))
	team(p, d, "Pip,Tuck,Bramble")
	assert(d.Buddies.Owned.Flake == 1 and B.snapshot(d).Ready == 1)
	local count = p.writes
	assert(not fire("equipBuddy", "Flake") and not fire("equipBuddy", "Tuck"))
	assert(p.writes == count)
	assert(fire("unequipBuddy", "Pip") and not fire("unequipBuddy", "Pip"))
	assert(fire("equipBuddy", "Flake"))
	team(p, d, "Tuck,Bramble,Flake")
	print("PASS  legacy progress, duplicate, fourth slot, repeated equip/remove, swap")
end

do
	local p, d, fire, B = fixture({}, {
		Owned = { Pip = 2, Tuck = 0, Bramble = 1, Flake = 1, Sleet = 1, Unknown = 9 },
		Equipped = { 42, "Unknown", "Pip", "Pip", "Tuck", "Lumi", "Bramble", "Flake", "Sleet" },
		Hatched = 5,
	})
	team(p, d, "Pip,Bramble,Flake")
	assert(B.snapshot(d).Ready == 1 and fire("unequipBuddy", "Pip"))
	for _, id in { "Unknown", "Tuck", "Lumi", false, 7, {} } do
		assert(not fire("equipBuddy", id), "invalid or unowned ID accepted")
	end
	team(p, d, "Bramble,Flake")
	assert(B.bonus(d, "Coins") == 5 and B.bonus(d, "Snow") == 5)
	print("PASS  invalid saved slots, unknown IDs, zero ownership, malformed input")
end

do
	local expected = { Pip = 45, Tuck = 28, Bramble = 15, Sleet = 8, Lumi = 3, Flake = 1 }
	local total, rolls = 0, {}
	for _, row in Formulas.eggPool("Basic") do
		assert(row.Chance == expected[row.Id])
		total += row.Chance
	end
	assert(#Formulas.eggPool("Basic") == 6 and total >= 100)
	for n = 1, 100 do rolls[n] = n end
	local p, d, _, B, rng = fixture(rolls)
	d.Buddies.Eggs.Basic = 100
	for roll = 1, 100 do
		local ok, ids = B.hatch(p, d, "Basic", 1)
		assert(ok and expected[ids[1]], "invalid roll " .. roll)
		expected[ids[1]] -= 1
	end
	for id, missing in expected do assert(missing == 0, "odds mismatch " .. id) end
	assert(not B.hatch(p, d, "Basic", 1) and rng.calls == 100 and d.Buddies.Hatched == 100)
	print("PASS  all 100 Basic egg rolls match 45/28/15/8/3/1 odds")
end

do
	assert(Config.BuddySlots == 3)
	local p, d, fire, B, _, gameplay = fixture({89, 97, 100})
	d.Buddies.Eggs.Basic = 3
	assert(fire("hatch") and fire("hatch") and fire("hatch"))
	team(p, d, "Sleet,Lumi,Flake")
	local s = B.snapshot(d)
	assert(s.Snow == 8 and s.Coins == 8)
	local base = Formulas.rollRate(0, 1, 0, false, false, false)
	assert(math.abs(gameplay.rate(p, d, 1) - base * 1.08) < 1e-9)
	assert(Formulas.sellValue(100, false, false, s.Coins) == 108)
	assert(Formulas.sellValue(37, true, true, s.Coins) == 99)
	p.attrs.Pass_DoubleCoins, p.attrs.Pass_VIP = true, true
	d.Snow = 37
	assert(gameplay.sell(p) and d.Coins == 99 and d.Snow == 0)
	-- The team total is capped: three Secret-egg Buddies can't pass BuddyBonusCap.
	d.Buddies.Owned = { Wintermoon = 1, Yulelight = 1, Frostcrown = 1 }
	d.Buddies.Equipped = { "Wintermoon", "Yulelight", "Frostcrown" }
	s = B.snapshot(d)
	assert(s.Snow == Config.BuddyBonusCap and s.Coins == Config.BuddyBonusCap)
	assert(s.Battle <= Config.BuddyBattleCap and s.Speed <= Config.BuddySpeedCap)
	print("PASS  +8% snow and coins applied once, team cap, VIP and double coins round down")
end
do
	local p, d, fire, B = fixture({})
	assert(not fire("bestTeam", "Snow"))
	d.Buddies.Owned = { Pip = 2, Tuck = 1, Sleet = 1, Bramble = 1 }
	assert(not fire("bestTeam", {}) and not fire("bestTeam", "Fake"))
	assert(fire("bestTeam", "Coins"))
	local s = B.snapshot(d)
	assert(s.Coins == 6 and s.Snow == 6)
	d.Buddies.Owned = { Pip = 2, Tuck = 1, Bramble = 1, Lumi = 1 }
	assert(fire("bestTeam", "Snow"))
	s = B.snapshot(d)
	assert(s.Snow == 6 and s.Coins == 6)
	print("PASS  best team only considers owned species and capped totals")
end
do
	-- Crafting: duplicates become Golden then Rainbow; only Battle and Speed scale, within caps.
	local p, d, fire, B, _, gameplay = fixture({})
	local golden, rainbow = Config.BuddyTiers[2], Config.BuddyTiers[3]
	d.Buddies.Owned = { Flake = 1 + golden.Cost - 1 }
	assert(not fire("craftBuddy", "Flake"), "one duplicate short must fail")
	assert(not fire("craftBuddy", "Nope") and not fire("craftBuddy", {}) and not fire("craftBuddy", "Pip"))
	d.Buddies.Owned.Flake += 1
	local ok, name = fire("craftBuddy", "Flake")
	assert(ok and name == "Golden" and d.Buddies.Tier.Flake == 2 and d.Buddies.Owned.Flake == 1, "golden craft")
	assert(p.attrs.BuddyTiers == "Flake=2", "tier published for the follower visuals")
	assert(fire("equipBuddy", "Flake"))
	local flake
	for _, b in Config.Buddies do if b.Id == "Flake" then flake = b end end
	local s = B.snapshot(d)
	assert(s.Snow == flake.Snow and s.Coins == flake.Coins, "tiers never touch the economy")
	assert(math.abs(s.Battle - flake.Battle * golden.Mult) < 1e-9 and math.abs(s.Speed - flake.Speed * golden.Mult) < 1e-9)
	d.Buddies.Owned.Flake += rainbow.Cost
	assert(fire("craftBuddy", "Flake") and d.Buddies.Tier.Flake == 3 and d.Buddies.Owned.Flake == 1)
	d.Buddies.Owned.Flake += 50
	assert(not fire("craftBuddy", "Flake"), "no tier past Rainbow")
	-- Three top-tier legends still respect the caps.
	d.Buddies.Owned = { Flake = 1, Lumi = 1, Sleet = 1 }
	d.Buddies.Tier = { Flake = 3, Lumi = 3, Sleet = 3 }
	d.Buddies.Equipped = { "Flake", "Lumi", "Sleet" }
	s = B.snapshot(d)
	assert(s.Battle <= Config.BuddyBattleCap and s.Speed <= Config.BuddySpeedCap, "battle/speed caps")
	assert(gameplay.battlePower(d) > 0)
	-- A corrupted save can't produce a tier outside the table.
	local p2, d2 = fixture({}, { Owned = { Pip = 1 }, Equipped = { "Pip" }, Hatched = 1, Tier = { Pip = 99, Fake = 2 } })
	assert(B.snapshot(d2).Speed >= 0)
	assert(d2.Buddies.Tier.Fake == nil, "unknown species dropped from tiers")
	print("PASS  golden/rainbow crafting, cost, top tier, caps, economy untouched, bad saves")
end
do
	local p, d, fire, B, _, g = fixture({}, {
		Owned = { Pip = 5, Sleet = 1, Tuck = 1, Flake = 1 }, Equipped = { "Pip", "Tuck" }, Hatched = 8,
		XP = { Pip = 4, Tuck = -5, Flake = 0/0, Fake = 9 },
	})
	local xp = d.Buddies.XP
	assert(xp.Fake == nil and xp.Flake == nil and xp.Tuck == 0)
	assert(p.attrs.BuddyLevels == "Pip=1,Tuck=1")
	assert(B.train(p,d,1) == "Pip Lv 2")
	assert(xp.Tuck == 1 and xp.Sleet == nil)
	assert(p.attrs.BuddyLevels == "Pip=2,Tuck=1")
	assert(B.snapshot(d).Speed == 2.1 and B.snapshot(d).Battle == 12)
	assert(not fire("train", 100000))
	assert(fire("craftBuddy", "Pip") and xp.Pip == 5)
	assert(B.snapshot(d).Battle == 14.5)
	local p2,d2,fire2 = fixture({},d.Buddies)
	assert(p2.attrs.BuddyLevels == "Pip=2,Tuck=1")
	assert(fire2("bestTeam","Battle"))
	team(p2,d2,"Pip,Sleet,Flake")
	B.train(p2,d2,500)
	assert(xp.Pip == Config.BuddyXP[#Config.BuddyXP] and xp.Tuck == 1)
	assert(B.train(p2,d2,1) == nil and Formulas.buddyLevel(xp.Pip) == 10)
	local s = B.snapshot(d2)
	assert(s.Speed == Config.BuddySpeedCap and s.Battle == Config.BuddyBattleCap)
	assert(s.Snow == 8 and s.Coins == 6)
	print("PASS  equipped-only XP, thresholds, migration, crafting, best battle and stat caps")
end
do
	local p, d, _, B, _, g = fixture({}, { Owned = { Pip = 1 }, Equipped = { "Pip" }, Hatched = 1 })
	d.Snow = 20
	local power = g.battlePower(d)
	d.Levels.Capacity = 10
	assert(g.battlePower(d) == power, "capacity alone cannot raise power")
	d.Levels.Capacity = 0
	assert(g.sell(p))
	assert(d.Buddies.XP.Pip == 2 and g.battlePower(d) < power)
	local small, sd, _, _, _, sg = fixture({}, { Owned = { Pip = 1 }, Equipped = { "Pip" }, Hatched = 1 })
	sd.Snow = 19
	assert(sg.sell(small) and not sd.Buddies.XP.Pip)
	print("PASS  carried snow sets power, only qualifying sales earn XP")
end
print("buddies: all passed")
