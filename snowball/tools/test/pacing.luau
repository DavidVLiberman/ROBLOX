-- Progression pacing: simulates sensible players against Config and checks the grind targets
-- (docs/research-grind-pacing.md, tightened by the owner's "much grindier" request).
-- Routes: a free player who only rolls, a free active smasher, a player with every pass and three
-- friends in the server, and the same players against the economy the game launched with (the one
-- where a friend hit 30M in under 30 minutes) for comparison.
-- Coin milestones count coins EARNED (lifetime, across rebirths), which is never less than the
-- balance a player sees, so "30M takes at least 2 hours" can't be dodged by not spending.
-- Run from snowball/: lune run tools/test/pacing.luau [-v]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")

local function load(path, env)
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local env = { Color3 = roblox.Color3, Enum = roblox.Enum, math = math, string = string, table = table, tostring = tostring,
	tonumber = tonumber, setmetatable = setmetatable, ipairs = ipairs, pairs = pairs, type = type, next = next, bit32 = bit32 }
local function formulasFor(config)
	local fenv = setmetatable({ require = function() return config end, script = { Parent = { Config = true } } }, { __index = env })
	return load("src/shared/Formulas.luau", fenv)
end
local Config = load("src/shared/Config.luau", env)
local Format = load("src/shared/Format.luau", env)
local VERBOSE = table.find(process.args, "-v") ~= nil

-- The economy as it launched (commit 985f13d): 5 zones, upgrades to level 60 with no zone cap,
-- rebirth 30M x6 that reset zones 3+, rebirth multiplier on snow only, uncapped smashes.
local function launchConfig()
	local old = load("src/shared/Config.luau", env)
	old.Upgrades.Capacity.Max, old.Upgrades.Power.Max = 60, 60
	old.Upgrades.Capacity.Steeper, old.Upgrades.Power.Steeper = nil, nil
	old.UpgradeCap = nil
	old.SmashCap = math.huge
	local zones = {}
	for i, row in { { 1, 0 }, { 5, 500 }, { 25, 8000 }, { 120, 120000 }, { 600, 2500000 } } do
		zones[i] = table.clone(Config.Zones[i])
		zones[i].Mult, zones[i].Cost, zones[i].Rebirths = row[1], row[2], nil
	end
	old.Zones = zones
	local costs = {}
	for n = 1, 30 do
		costs[n] = 30e6 * 6 ^ (n - 1)
	end
	old.Rebirth = { Costs = costs, Growth = 6, MultPerRebirth = 0.5 }
	old.Launch = true
	return old
end

local SELL_TRIP = 12 -- seconds walking to a sell pad and back
local SMASH_EVERY = 8 -- an active smasher rolls over a prop about this often
local SAVE_SELLS = 4 -- save up for a zone or rebirth once it is this many sells away...
local SAVE_UPGRADES = 10 -- ...or costs no more than this many of the cheapest upgrade
local EGG_GOAL = 12 -- a pet player hatches this many of each egg (4 x3 hatches), newest egg first...
local EGG_SELLS = 2 -- ...whenever one costs no more than this many sells
local MILESTONES = {
	{ 1e6, "1M" }, { 30e6, "30M" }, { 1e9, "1B" }, { 1e12, "1T" }, { 1e15, "1Qa" }, { 1e18, "1Qi" }, { 1e21, "1Sx" },
}

local function simulate(config, profile)
	local F = formulasFor(config)
	F.builtZones = math.min(profile.built or #config.Zones, #config.Zones)
	local passes = profile.passes
	local friend = 1 + (profile.friends or 0) * config.Friends.BoostPerFriend
	local trip = if passes then 2 else SELL_TRIP -- Auto Sell (and VIP sells anywhere)
	local d = { Coins = 0, Earned = 0, Levels = { Capacity = 0, Power = 0, Speed = 0 }, Zone = 1, Zones = { ["1"] = true }, Rebirths = 0, Sold = false,
		Hatches = {}, Snow = 0, CoinBonus = 0, EggSpent = 0 }
	-- Pets (docs/research-eggs.md): a pet player buys eggs with coins (newest unlocked egg, EGG_GOAL
	-- of each) and equips the best 3 Buddies they'd own with median luck: a Buddy counts as owned
	-- once the chance of having hatched at least one is 50% or more. Starts with the free egg.
	-- Mutations (profile.mutations, best first: { Chance, Mult }) use the same median-luck rule per
	-- species: a Buddy counts as mutated once the chance that one of its hatches rolled the
	-- mutation is 50% or more.
	local function retire()
		local owned = {}
		for _, egg in config.Eggs or {} do
			local n = d.Hatches[egg.Id] or 0
			for _, row in F.eggPool(egg.Id) do
				local p = row.Chance / egg.Total
				if n > 0 and 1 - (1 - p) ^ n >= 0.5 then
					local mult = 1
					for _, m in profile.mutations or {} do
						if 1 - (1 - p * m.Chance) ^ n >= 0.5 then
							mult = m.Mult
							break
						end
					end
					table.insert(owned, { Snow = row.Snow * mult, Coins = row.Coins * mult })
				end
			end
		end
		table.sort(owned, function(a, b) return a.Snow + a.Coins > b.Snow + b.Coins end)
		local snow, coins = 0, 0
		for i = 1, math.min(config.BuddySlots, #owned) do
			snow += owned[i].Snow
			coins += owned[i].Coins
		end
		d.Snow, d.CoinBonus = math.min(snow, config.BuddyBonusCap), math.min(coins, config.BuddyBonusCap)
	end
	if profile.pets then
		d.Hatches.Basic = 1
		retire()
	end
	local function eggWanted()
		if not profile.pets then return nil end
		for i = #config.Eggs, 1, -1 do
			local egg = config.Eggs[i]
			if F.eggUnlocked(egg, d.Zones) then
				return if (d.Hatches[egg.Id] or 0) < EGG_GOAL then egg else nil
			end
		end
		return nil
	end
	local t, events, order, levelsAt = 0, {}, {}, {}
	local function mark(name, at)
		if not events[name] then
			events[name] = at or t
			table.insert(order, name)
			levelsAt[name] = ("cap %d pow %d, %s/s"):format(d.Levels.Capacity, d.Levels.Power, Format.short(d.Income or 0))
		end
	end
	-- Coins per sell and seconds per sell at these levels (rolling, plus props for a smasher).
	local function income(capLevel, powLevel)
		local cap = F.capacity(capLevel)
		local rate = F.rollRate(powLevel, d.Zone, d.Rebirths, passes, false, false) * friend * (1 + d.Snow / 100)
		if not d.Sold then
			rate *= config.FirstFillBoost
		end
		if profile.smash then
			-- The biggest prop you can reliably smash mid-fill (half a ball), every SMASH_EVERY seconds.
			local best = 0
			for _, tier in config.Zones[d.Zone].PropTiers or {} do
				if tier.Req <= cap * 0.5 and tier.Req > best then
					best = tier.Req
				end
			end
			local snow = best * config.PropRewardFraction * F.rebirthMult(d.Rebirths) * (if passes then 2 else 1) * friend
			rate += math.min(snow, cap * config.SmashCap) / SMASH_EVERY
		end
		local cycle = math.max(cap / rate, 1) + trip
		return F.sellValue(cap, passes, passes, d.CoinBonus, if config.Launch then 0 else d.Rebirths), cycle
	end
	-- A sensible player buys whichever of Bigger Ball / Roll Power raises income most per coin,
	-- and Fast Boots whenever they're cheap next to that.
	local function upgradeChoice()
		local L = d.Levels
		local sell, cycle = income(L.Capacity, L.Power)
		local now = sell / cycle
		local best, bestScore, bestCost = nil, -1, math.huge
		for _, k in { "Capacity", "Power" } do
			if L[k] < F.upgradeMax(k, d.Zones) then
				local s2, c2 = income(L.Capacity + (if k == "Capacity" then 1 else 0), L.Power + (if k == "Power" then 1 else 0))
				local cost = F.upgradeCost(k, L[k])
				local score = math.log(math.max(s2 / c2 / now, 1.000001)) / cost
				if score > bestScore then
					best, bestScore, bestCost = k, score, cost
				end
			end
		end
		if L.Speed < config.Upgrades.Speed.Max and F.upgradeCost("Speed", L.Speed) * 10 <= bestCost then
			return "Speed"
		end
		return best
	end
	local limit = (profile.hours or 24) * 3600
	while t < limit and (not profile.stop or not events[profile.stop]) do
		local sell, cycle = income(d.Levels.Capacity, d.Levels.Power)
		d.Income = sell / cycle

		-- Next zone if it's open, a rebirth when the next zone needs one (or there is none), and
		-- the best upgrade meanwhile. Save for the zone/rebirth once it's near.
		local nz = d.Zone + 1
		local zoneNext = config.Zones[nz] ~= nil and F.zoneBlocked(nz, d.Rebirths) == nil
		local rebirthCost = F.rebirthCost(d.Rebirths)
		local k = upgradeChoice()
		local near = SAVE_SELLS * sell
		if k then
			near = math.max(near, SAVE_UPGRADES * F.upgradeCost(k, d.Levels[k]))
		end
		local goal, goalCost = "rebirth", rebirthCost
		if zoneNext then
			goal, goalCost = "zone", config.Zones[nz].Cost
		end
		local action, price
		local egg = eggWanted()
		if d.Coins >= goalCost or goalCost <= near or not k then
			action, price = goal, goalCost
		elseif egg and egg.Price <= EGG_SELLS * sell then
			action, price = "egg", egg.Price
		else
			action, price = k, F.upgradeCost(k, d.Levels[k])
		end

		-- Sell until it's affordable.
		if d.Coins < price then
			local n = math.max(1, math.ceil((price - d.Coins) / sell))
			for _, m in MILESTONES do
				if d.Earned < m[1] and d.Earned + n * sell >= m[1] then
					mark(m[2], t + math.ceil((m[1] - d.Earned) / sell) * cycle)
				end
			end
			t += n * cycle
			d.Coins += n * sell
			d.Earned += n * sell
			if not d.Sold then
				d.Sold = true
				mark("first sell", cycle)
			end
		end
		d.Coins -= price
		-- Longest stretch with nothing to buy before the first rebirth (a wall feels like a bug).
		if d.Rebirths == 0 then
			d.MaxGap = math.max(d.MaxGap or 0, t - (d.LastBuy or 0))
		end
		d.LastBuy = t
		if profile.trace and d.Rebirths == 0 then
			print(("  trace %6.1f min  %-9s %s  (cap %d pow %d, %s/s)"):format(t / 60, action, Format.short(price), d.Levels.Capacity, d.Levels.Power, Format.short(d.Income)))
		end
		if action == "rebirth" then
			d.Rebirths += 1
			mark("rebirth " .. d.Rebirths)
			d.Coins, d.Levels.Capacity, d.Levels.Power = 0, 0, 0
			if config.Launch then -- the launch rebirth reset zones 3+ and Fast Boots
				d.Zone, d.Zones, d.Levels.Speed = 2, { ["1"] = true, ["2"] = true }, 0
			end
		elseif action == "egg" then
			d.Hatches[egg.Id] = (d.Hatches[egg.Id] or 0) + 1
			d.EggSpent += price
			retire()
			if d.Hatches[egg.Id] == 1 then mark("first " .. egg.Id .. " egg") end
		elseif action == "zone" then
			d.Zone = nz
			d.Zones[tostring(nz)] = true
			mark("zone " .. nz)
		else
			d.Levels[action] += 1
		end
	end
	d.t = t
	d.levelsAt = levelsAt
	return events, order, d
end

local function hours(s)
	return if s then string.format("%7.2f h", s / 3600) else "    never"
end

local function report(title, config, events, order, d)
	print(("\n== %s (%.0f h simulated) =="):format(title, d.t / 3600))
	for _, name in order do
		local label = name
		local z = tonumber(name:match("^zone (%d+)$"))
		if z then
			local zone = config.Zones[z]
			label = ("zone %d %s (%s, x%s)"):format(z, zone.Name, Format.short(zone.Cost), Format.short(zone.Mult))
		elseif name:match("^rebirth") then
			label = name .. " (" .. Format.short(formulasFor(config).rebirthCost(tonumber(name:match("%d+")) - 1)) .. ")"
		end
		print(("  %s  %-44s %s"):format(hours(events[name]), label, if VERBOSE then d.levelsAt[name] else ""))
	end
	print(("  end: %s earned, rebirths %d, zone %d, levels cap %d / power %d / speed %d"):format(Format.short(d.Earned),
		d.Rebirths, d.Zone, d.Levels.Capacity, d.Levels.Power, d.Levels.Speed))
end

local H = 3600
local failures = {}
local function check(cond, message)
	if not cond then
		table.insert(failures, message)
	end
end
local function within(events, who, name, lo, hi)
	local at = events[name]
	if at == nil then
		check(false, who .. ": " .. name .. " never happens")
		return
	end
	check(at >= lo * H and at <= hi * H, ("%s: %s at %.2f h, wanted %.2f to %.2f h"):format(who, name, at / H, lo, hi))
end

-- 1. The economy as launched, for comparison.
local launch = launchConfig()
local oldFree = simulate(launch, { hours = 3, stop = "rebirth 3" })
local oldSmash = simulate(launch, { hours = 3, smash = true, stop = "rebirth 3" })
local oldWhale = simulate(launch, { hours = 3, passes = true, friends = 3, smash = true, stop = "rebirth 3" })

-- 2. The new economy, to Heart of Winter.
local last = "zone " .. #Config.Zones
-- Every route buys eggs and uses Buddies (the game since eggs, docs/research-eggs.md); the
-- "no pets" route is the free player who never buys an egg, for comparison.
-- Mutations (docs/research-eggs.md section 4). A player who hatches whenever they like meets each
-- mutation at its time-averaged chance: event mutations only roll while their event runs (each world
-- event is 15 minutes of a 6-hour rotation; blizzards are taken as 10% of play time). The event
-- hatcher saves every egg for Lava Snow: Molten 20% and Aurora 1% on every hatch.
local BLIZZARD_SHARE = 0.1
local function casualMutations(config)
	local W = config.World
	local out = {}
	for i = #config.Mutations, 1, -1 do
		local m = config.Mutations[i]
		local share = if m.When == "Always" then 1 elseif m.When == "Blizzard" then BLIZZARD_SHARE else 0
		for _, id in W.Rotation do
			if id == m.When then share += W.Duration / W.Cycle / #W.Rotation end
		end
		table.insert(out, { Chance = m.Chance * share, Mult = m.Mult })
	end
	return out
end
local function eventMutations(config, eventId)
	local out = {}
	for _, o in formulasFor(config).mutationOdds({ [eventId] = true }, 1) do
		table.insert(out, { Chance = o.Chance, Mult = formulasFor(config).mutation(o.Id).Mult })
	end
	return out
end
local casual = casualMutations(Config)
local free, freeOrder, freeEnd = simulate(Config, { hours = 2000, pets = true, mutations = casual, stop = last, trace = table.find(process.args, "--trace") ~= nil })
local smash, smashOrder, smashEnd = simulate(Config, { hours = 2000, pets = true, mutations = casual, smash = true, stop = last })
local whale, whaleOrder, whaleEnd = simulate(Config, { hours = 2000, pets = true, mutations = casual, passes = true, friends = 3, smash = true, stop = last })
local planner, plannerOrder, plannerEnd = simulate(Config, { hours = 2000, pets = true, mutations = eventMutations(Config, "LavaSnow"), stop = last })
local noMutations = simulate(Config, { hours = 2000, pets = true, stop = last })
local bare, bareOrder, bareEnd = simulate(Config, { hours = 2000, stop = last })
-- Before the map agent builds zones 6+, only zones 1-5 exist: rebirth 1 must still be reachable.
local five, fiveOrder, fiveEnd = simulate(Config, { hours = 24, built = 5, stop = "rebirth 1" })

if table.find(process.args, "--json") then
	local parts = {}
	for name, at in free do
		table.insert(parts, ('"%s": %.1f'):format(name, at))
	end
	for name, at in { whale30 = whale["30M"], whaleR1 = whale["rebirth 1"], whaleZ20 = whale[last], oldWhale30 = oldWhale["30M"],
		oldWhaleR1 = oldWhale["rebirth 1"], fiveR1 = five["rebirth 1"], gapEarly = freeEnd.MaxGap, smash30 = smash["30M"], smashR1 = smash["rebirth 1"], smashZ20 = smash[last] } do
		table.insert(parts, ('"%s": %.1f'):format(name, at))
	end
	print("{" .. table.concat(parts, ", ") .. "}")
	process.exit(0)
end

report("free player, rolling only", Config, free, freeOrder, freeEnd)
report("free player who smashes props", Config, smash, smashOrder, smashEnd)
report("every pass + 3 friends, smashing", Config, whale, whaleOrder, whaleEnd)
report("only zones 1-5 built", Config, five, fiveOrder, fiveEnd)
report("free player who never buys an egg", Config, bare, bareOrder, bareEnd)
report("free player who hatches every egg in Lava Snow (Molten)", Config, planner, plannerOrder, plannerEnd)
print(("  event hatcher's team at zone 20: Snow +%s%%, Coins +%s%%"):format(plannerEnd.Snow, plannerEnd.CoinBonus))
print(("  pets at zone 20: Snow +%d%%, Coins +%d%%, %s coins spent on eggs"):format(freeEnd.Snow, freeEnd.CoinBonus, Format.short(freeEnd.EggSpent)))

print("\n                            launch     new economy")
for _, row in {
	{ "1M (free)", oldFree["1M"], free["1M"] },
	{ "30M (free)", oldFree["30M"], free["30M"] },
	{ "30M (smashing)", oldSmash["30M"], smash["30M"] },
	{ "30M (all passes)", oldWhale["30M"], whale["30M"] },
	{ "rebirth 1 (free)", oldFree["rebirth 1"], free["rebirth 1"] },
	{ "rebirth 1 (smashing)", oldSmash["rebirth 1"], smash["rebirth 1"] },
	{ "rebirth 1 (all passes)", oldWhale["rebirth 1"], whale["rebirth 1"] },
	{ "1T (free)", nil, free["1T"] },
	{ "1Qi (free)", nil, free["1Qi"] },
	{ last .. " (free)", nil, free[last] },
	{ last .. " (smashing)", nil, smash[last] },
	{ last .. " (all passes)", nil, whale[last] },
	{ last .. " (no mutations)", nil, noMutations[last] },
	{ "1T (event hatcher)", nil, planner["1T"] },
	{ "1Qi (event hatcher)", nil, planner["1Qi"] },
	{ last .. " (event hatcher)", nil, planner[last] },
	{ "longest wait to buy (R0)", nil, freeEnd.MaxGap },
} do
	print(("  %-24s %s   %s"):format(row[1], hours(row[2]), hours(row[3])))
end

-- Targets, in hours of active play (no purchases unless stated).
-- The first ~10 minutes stay as fast as at launch (retention); the grind starts after that.
check(free["first sell"] < 30, "first sale took 30 seconds or longer")
within(free, "free", "zone 2", 4 / 60, 8 / 60)
within(free, "free", "zone 3", 8 / 60, 16 / 60)
within(free, "free", "1M", 0.3, 0.9)
-- Zones 4 and 5 used to cost 5.2M and 16M: a 69-minute wall right after a 7-minute zone 3, and a
-- playtester quit there. They now cost 300K and 1.5M, so each step takes a bit longer than the last
-- (z3 7 min, z4 ~17, z5 ~15, rebirth 1 ~67) and rebirth 1 comes at about 2 hours, not 3.3.
-- Zones 6-20 and the late game (1T, 1Qi, zone 20) did not change.
within(free, "free", "30M", 1.0, 2.0)
within(free, "free", "rebirth 1", 1.5, 2.5)
-- Eggs made Buddies much stronger (docs/research-eggs.md section 3). The owner wants a longer
-- grind, so the economy was re-tuned until a player who buys eggs is no faster than the player
-- before eggs (no pets: 1T 24.0 h, 1Qi 104.8 h, zone 20 180.6 h); the floors were raised to match.
within(free, "free", "1T", 20, 40)
within(free, "free", "1Qi", 95, 200)
within(free, "free", last, 170, 400) -- well past 100 hours
-- Active smashing helps, but can't skip the grind.
within(smash, "smasher", "30M", 1.0, 2.0)
within(smash, "smasher", "rebirth 1", 1.5, 2.5)
within(smash, "smasher", last, 100, 400)
check(smash[last] ~= nil and free[last] ~= nil and smash[last] <= free[last], "smashing should help a little")
for i = 2, #Config.Zones do
	check(free["zone " .. i] ~= nil, "a free player never reaches zone " .. i)
end
-- Paying players and friends are still faster, but nowhere near the launch pace.
check(whale["30M"] >= 2 * oldWhale["30M"], "all passes: 30M must take at least twice as long as at launch")
check(whale["rebirth 1"] ~= nil and whale["rebirth 1"] >= 2 * oldWhale["rebirth 1"], "all passes: rebirth 1 must take at least twice as long as at launch")
check(whale["rebirth 1"] ~= nil and free["rebirth 1"] ~= nil and whale["rebirth 1"] < free["rebirth 1"], "passes should still help")
within(whale, "all passes", last, 12, 400)
-- Eggs: the pet player buys every egg on the way, and Buddies end up worth having.
for i = 2, #Config.Eggs do -- the Basic egg comes free on join; they move on to newer eggs
	check(free["first " .. Config.Eggs[i].Id .. " egg"] ~= nil, "a free pet player never buys a " .. Config.Eggs[i].Name)
end
check(freeEnd.Snow >= 30 and freeEnd.CoinBonus >= 30, "a late Buddy team gives at least +30% snow and coins")
-- Mutations: hatching in Lava Snow helps, but stays inside the same floors as everyone else.
within(planner, "event hatcher", "1T", 20, 40)
within(planner, "event hatcher", "1Qi", 95, 200)
within(planner, "event hatcher", last, 170, 400)
check(planner[last] ~= nil and free[last] ~= nil and planner[last] <= free[last], "hatching in an event should help")
check(plannerEnd.Snow <= Config.BuddyBonusCap and plannerEnd.CoinBonus <= Config.BuddyBonusCap, "mutated teams stay capped")
-- A player who never buys an egg is slower, but still gets there.
within(bare, "no pets", last, 170, 400)
check(bare[last] ~= nil and free[last] ~= nil and bare[last] > free[last], "Buddies from eggs should help")
-- The first run has no long wall: something to buy at least every 50 minutes.
check(freeEnd.MaxGap <= 0.85 * H, ("longest wait between purchases before rebirth 1 is %.2f h"):format(freeEnd.MaxGap / H))
-- With only zones 1-5 built, rebirth 1 is still reachable.
within(five, "zones 1-5 only", "rebirth 1", 1.5, 6)
-- Prices reach the quintillions and every one of them has a suffix (no "1e+21").
local F = formulasFor(Config)
for _, k in Config.UpgradeOrder do
	local top = F.upgradeCost(k, Config.Upgrades[k].Max - 1)
	check(not Format.short(top):find("e+", 1, true), "unformatted price for " .. k)
	if k ~= "Speed" then
		check(top >= 1e18, k .. " should cost quintillions at max level")
	end
end
check(F.upgradeMax("Capacity", { ["1"] = true }) == Config.UpgradeCap.Base + Config.UpgradeCap.PerZone, "zone 1 cap")
check(F.upgradeMax("Speed", { ["1"] = true }) == Config.Upgrades.Speed.Max, "Fast Boots has no zone cap")
check(F.rebirthCost(#Config.Rebirth.Costs) == math.floor(Config.Rebirth.Costs[#Config.Rebirth.Costs] * Config.Rebirth.Growth), "rebirths past the list")
-- Each zone's prop tiers fit its economy: the smallest is smashable soon after unlocking, the
-- biggest needs a near-max ball for that zone.
for i = 6, #Config.Zones do
	local zone = Config.Zones[i]
	local tiers = zone.PropTiers
	local capPrev = F.capacity(Config.UpgradeCap.Base + Config.UpgradeCap.PerZone * (i - 1))
	local capMax = F.capacity(Config.UpgradeCap.Base + Config.UpgradeCap.PerZone * i)
	check(#tiers >= 5, zone.Name .. " has at least 5 prop tiers")
	check(tiers[1].Req <= capPrev, zone.Name .. ": the smallest prop is smashable on arrival")
	check(tiers[#tiers].Req <= capMax and tiers[#tiers].Req >= capMax * 0.3, zone.Name .. ": the biggest prop needs a near-max ball")
	for j = 2, #tiers do
		check(tiers[j].Req > tiers[j - 1].Req, zone.Name .. ": tiers go up")
	end
	check(zone.Mult > Config.Zones[i - 1].Mult and zone.Cost > Config.Zones[i - 1].Cost, zone.Name .. ": pays and costs more than the zone before")
end

if #failures > 0 then
	error("PACING:\n  " .. table.concat(failures, "\n  "), 0)
end
print("\nPacing OK")
