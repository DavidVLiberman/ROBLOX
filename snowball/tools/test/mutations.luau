-- From snowball/: lune run tools/test/mutations.luau
-- Buddy mutations (docs/research-eggs.md section 4): odds per event, server rolls, best-mutation-
-- only upgrades, stat multipliers and team caps, announcements, and old saves migrating.
-- Runs the production Buddies, Gameplay and Shop modules against memory-only players.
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

local passed = 0
local function check(cond, message)
	if not cond then error("FAIL: " .. message, 2) end
	passed += 1
end
local function near(a, b) return math.abs(a - b) < 1e-9 end
local function deepCopy(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in t do c[k] = deepCopy(v) end
	return c
end
local function same(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then return a == b end
	for k, v in a do if not same(v, b[k]) then return false end end
	for k in b do if a[k] == nil then return false end end
	return true
end
local ROW = {}
for _, row in Config.Buddies do ROW[row.Id] = row end

-- opts.rolls: Buddy draws (NextInteger) in order; opts.mutations: mutation rolls in order.
local function fixture(opts)
	opts = opts or {}
	local p = { attrs = {}, DisplayName = "Tester", announced = {} }
	function p:SetAttribute(k, v) self.attrs[k] = v end
	function p:GetAttribute(k) return self.attrs[k] end
	local d = { Smashed = 0, Rebirths = 1, BestSell = 1, Snow = 0, Coins = 0,
		Levels = { Capacity = 0, Power = 0, Speed = 0 }, Tutorial = 4, Zones = { ["1"] = true },
		Buddies = opts.saved or { Owned = {}, Equipped = {}, Hatched = 0, Tier = {}, XP = {}, FreeEgg = true, GlobesConverted = true } }
	for k, v in opts.data or {} do d[k] = v end
	local server = {
		Remotes = { Action = {}, Effect = { FireAllClients = function() end },
			Notify = { FireAllClients = function(_, text, kind) table.insert(p.announced, { text = text, kind = kind }) end } },
		Data = { get = function(who) if who == p then return d end end },
		Event = { active = function() return false end, add = function() end },
		WorldEvent = { mult = function() return 1 end, mods = function() return {} end },
		Quests = { add = function() return false end }, Codes = {},
		Badges = { award = function() end, onLeave = function() end },
	}
	local clock = 100
	local rng = { calls = 0, rolls = opts.rolls or {}, mcalls = 0 }
	function rng:NextInteger(lo, hi)
		self.calls += 1
		return math.clamp(self.rolls[self.calls] or 1, lo, hi)
	end
	function rng:NextNumber() error("no luck draws in this test") end
	local env = {
		require = resolve, script = { Parent = server }, workspace = {},
		game = { GetService = function() return { Shared = { Config = Config, Formulas = Formulas, Format = {} } } end },
		Random = { new = function() return rng end },
		Instance = { new = function() return {} end },
		os = { clock = function() clock += 0.2 return clock end, time = function() return 123456 end },
		warn = function(_, action, err) error(tostring(action) .. " " .. tostring(err)) end,
	}
	server.Buddies = load("server/Buddies", env)
	server.Buddies.mutationRoll = function()
		rng.mcalls += 1
		return (opts.mutations or {})[rng.mcalls] or 0.999
	end
	server.Buddies.events = function() return opts.events or {} end
	server.Gameplay = load("server/Gameplay", env)
	local shop = load("server/Shop", env)
	shop.init()
	server.Buddies.onPlayer(p, d)
	shop.onPlayer(p)
	local function fire(action, arg) return server.Remotes.Action.OnServerInvoke(p, action, arg) end
	return { p = p, d = d, b = d.Buddies, fire = fire, B = server.Buddies, rng = rng }
end

-- 1. The four mutations, worst to best, with the owner's numbers.
do
	local want = { { "Frosted", "Blizzard", 0.2, 1.5 }, { "Molten", "LavaSnow", 0.2, 1.75 },
		{ "Prismatic", "RainbowSnow", 0.15, 2 }, { "Aurora", "Always", 0.01, 3 } }
	check(#Config.Mutations == #want, "four mutations")
	for i, w in want do
		local m = Config.Mutations[i]
		check(m.Id == w[1] and m.When == w[2] and near(m.Chance, w[3]) and m.Mult == w[4], w[1] .. " numbers")
		check(string.match(m.Id, "^%a+$") ~= nil and typeof(m.Color) == "Color3", w[1] .. ": saveable id and a colour")
		check(m.Battle > 1 and m.Battle <= 1.2, w[1] .. ": only a little Battle")
		check(Formulas.mutationRank[m.Id] == i, w[1] .. ": rank " .. i)
		if i > 1 then check(m.Mult > Config.Mutations[i - 1].Mult, w[1] .. " beats the one before") end
		check(w[2] == "Always" or Config.WorldEvents[w[2]] ~= nil or w[2] == "Blizzard", w[1] .. ": a real event")
	end
	check(Formulas.mutationFor("LavaSnow").Id == "Molten" and Formulas.mutationFor("Blizzard").Id == "Frosted"
		and Formulas.mutationFor("RainbowSnow").Id == "Prismatic" and Formulas.mutationFor("DoubleSnow") == nil, "event -> mutation")
	print("PASS  Frosted, Molten, Prismatic, Aurora: chances, multipliers, order")
end

-- 2. Odds per event (best first), Aurora doubling under world-event luck, cart offers.
do
	local function odds(active, luck, offer)
		local out = {}
		for _, o in Formulas.mutationOdds(active, luck, offer) do out[o.Id] = o.Chance end
		return out, Formulas.mutationOdds(active, luck, offer)
	end
	local o, list = odds({}, 1)
	check(near(o.Aurora, 0.01) and #list == 1, "no event: Aurora 1% only")
	o, list = odds({ Blizzard = true }, 1)
	check(near(o.Frosted, 0.2) and near(o.Aurora, 0.01) and list[1].Id == "Aurora", "blizzard: Frosted 20%, best listed first")
	o = odds({ LavaSnow = true }, 1)
	check(near(o.Molten, 0.2) and o.Frosted == nil and o.Prismatic == nil, "Lava Snow: Molten 20%")
	o = odds({ RainbowSnow = true }, 1)
	check(near(o.Prismatic, 0.15) and o.Molten == nil, "Rainbow Snow: Prismatic 15%")
	o = odds({ LuckyGlobes = true }, 2)
	check(near(o.Aurora, 0.02) and o.Molten == nil, "2x Luck: Aurora doubles to 2%")
	o = odds({ MegaLuck = true }, 3)
	check(near(o.Aurora, 0.02), "3x Luck also doubles Aurora (doubles, not triples)")
	o = odds({ Blizzard = true, LavaSnow = true }, 1)
	check(near(o.Frosted, 0.2) and near(o.Molten, 0.2), "a blizzard during Lava Snow offers both")
	-- Frost-touched cart eggs: a mutation every time, weights out of 100.
	local frost = Config.EggCart.Kinds[3]
	check(frost.Kind == "Frost", "the Frost-touched kind")
	local sum = 0
	o, list = odds({}, 1, frost)
	for _, entry in list do sum += entry.Chance end
	check(near(sum, 1) and near(o.Frosted, 0.6) and near(o.Aurora, 0.02), "Frost-touched odds add up to 100%")
	-- Aurora-blessed: Aurora 25%, the event mutations as normal.
	o = odds({ LavaSnow = true }, 2, Config.EggCart.Rare)
	check(near(o.Aurora, 0.25) and near(o.Molten, 0.2), "Aurora-blessed: 25% Aurora plus the event's")
	-- Every list adds up to at most 100%.
	for _, active in { {}, { Blizzard = true, LavaSnow = true }, { Blizzard = true, RainbowSnow = true } } do
		for _, offer in { false, Config.EggCart.Rare, frost } do
			local total = 0
			for _, entry in Formulas.mutationOdds(active, 2, offer or nil) do total += entry.Chance end
			check(total <= 1 + 1e-9, "mutation odds never pass 100%")
		end
	end
	-- Walking the odds.
	_, list = odds({ LavaSnow = true }, 1)
	check(Formulas.pickMutation(list, 0) == "Aurora" and Formulas.pickMutation(list, 0.0099) == "Aurora", "0 to 1% is Aurora")
	check(Formulas.pickMutation(list, 0.01) == "Molten" and Formulas.pickMutation(list, 0.2099) == "Molten", "the next 20% is Molten")
	check(Formulas.pickMutation(list, 0.2101) == nil and Formulas.pickMutation(list, 0.9999) == nil, "the rest is none")
	_, list = odds({}, 1, frost)
	check(Formulas.pickMutation(list, 0.9999999999, true) ~= nil, "Frost-touched always gives one")
	print("PASS  odds per event, Aurora doubles under luck, cart odds, rolls walk the odds")
end

-- 3. The server rolls a mutation per hatch and stores the best one per species only.
do
	-- Basic egg rolls: 1 = Pip each time. Mutation rolls: Molten, none, Frosted, Aurora, Molten.
	local f = fixture({ rolls = { 1, 1, 1, 1, 1 }, mutations = { 0.05, 0.5, 0.05, 0.005, 0.05 }, events = { LavaSnow = true } })
	f.d.Coins = Config.Eggs[1].Price * 10
	f.b.Tier.Pip, f.b.XP.Pip = 2, 30
	local ok, ids, mutated = f.fire("hatch", { Egg = "Basic", Count = 1 })
	check(ok and ids[1] == "Pip" and mutated[1] == "Molten" and f.b.Mutation.Pip == "Molten", "a Molten Pip during Lava Snow")
	check(f.p.attrs.BuddyMutations == "Pip=Molten", "equipped mutations published for the follower looks")
	ok, ids, mutated = f.fire("hatch", { Egg = "Basic", Count = 1 })
	check(ok and mutated[1] == "" and f.b.Mutation.Pip == "Molten", "no mutation keeps Molten")
	f.B.events = function() return { Blizzard = true } end
	ok, ids, mutated = f.fire("hatch", { Egg = "Basic", Count = 1 })
	check(ok and mutated[1] == "Frosted" and f.b.Mutation.Pip == "Molten", "a worse mutation never downgrades")
	ok, ids, mutated = f.fire("hatch", { Egg = "Basic", Count = 1 })
	check(ok and mutated[1] == "Aurora" and f.b.Mutation.Pip == "Aurora", "Aurora upgrades it")
	f.B.events = function() return { LavaSnow = true } end
	ok, ids, mutated = f.fire("hatch", { Egg = "Basic", Count = 1 })
	check(ok and mutated[1] == "Molten" and f.b.Mutation.Pip == "Aurora", "Aurora stays Aurora")
	check(f.b.Owned.Pip == 5 and f.b.Tier.Pip == 2 and f.b.XP.Pip == 30 and f.b.Hatched == 5, "Owned counts hatches; Tier and XP untouched")
	check(f.rng.mcalls == 5, "one mutation roll per hatch")
	-- Buddies.mutate on its own touches nothing but the mutation.
	local before = deepCopy(f.b)
	check(not f.B.mutate(f.p, f.d, "Pip", "Prismatic"), "Prismatic is not better than Aurora")
	check(f.B.mutate(f.p, f.d, "Tuck", "Frosted") and f.b.Mutation.Tuck == "Frosted", "a first mutation")
	check(not f.B.mutate(f.p, f.d, "Tuck", "Nope") and not f.B.mutate(f.p, f.d, "Nobody", "Molten"), "unknown names refused")
	before.Mutation.Tuck = "Frosted"
	check(same(f.b, before), "nothing else changed (Owned, Tier, XP, Equipped)")
	-- Hatch x3 rolls a mutation for each Buddy; the reply lists them in order.
	local g = fixture({ rolls = { 1, 46, 74 }, mutations = { 0.5, 0.1, 0.005 }, events = { LavaSnow = true } })
	g.b.Eggs.Basic = 3
	ok, ids, mutated = g.fire("hatch", { Egg = "Basic", Count = 3 })
	check(ok and ids[1] == "Pip" and ids[2] == "Tuck" and ids[3] == "Bramble", "x3 ids")
	check(mutated[1] == "" and mutated[2] == "Molten" and mutated[3] == "Aurora", "x3 mutations in order")
	check(g.b.Mutation.Pip == nil and g.b.Mutation.Tuck == "Molten" and g.b.Mutation.Bramble == "Aurora", "x3 stored per species")
	-- Refused hatches roll nothing.
	local h = fixture({})
	h.d.Coins = 0
	check(not h.fire("hatch", { Egg = "Basic", Count = 1 }) and h.rng.mcalls == 0, "no coins: no mutation roll")
	print("PASS  server rolls, best mutation per species, never a downgrade, nothing else touched")
end

-- 4. Stat multipliers: Snow and Coins x Mult, Battle x a little, Speed unchanged; team caps hold.
do
	local pip = ROW.Pip
	check(Formulas.buddyStat(pip, "Snow", 1, 1, "Molten") == 3.5 and Formulas.buddyStat(pip, "Coins", 1, 1, "Molten") == 1.8, "Molten Pip: Snow 2 -> 3.5, Coins 1 -> 1.8 (one decimal)")
	check(Formulas.buddyStat(pip, "Snow", 3, 5, "Aurora") == 6 and Formulas.buddyStat(pip, "Snow", 3, 5) == 2, "tiers and levels never change Snow; Aurora triples it")
	-- Rainbow (x2) Lv 5 Pip: Battle 5 x 2 + 4 = 14, then Prismatic x1.1 = 15.4. Speed unchanged.
	check(Formulas.buddyStat(pip, "Battle", 3, 5) == 14 and Formulas.buddyStat(pip, "Battle", 3, 5, "Prismatic") == 15.4, "mutations stack on top of crafting tiers")
	check(Formulas.buddyStat(pip, "Speed", 3, 5, "Aurora") == Formulas.buddyStat(pip, "Speed", 3, 5), "Speed is unchanged")
	check(Formulas.buddyStat(pip, "Snow", 1, 1, "Fake") == 2, "unknown mutation: no change")
	-- The team bonus uses the mutations, and the caps still apply.
	local f = fixture({ saved = { Owned = { Pip = 1, Tuck = 1, Bramble = 1 }, Equipped = { "Pip", "Tuck", "Bramble" }, Hatched = 3,
		Mutation = { Pip = "Molten", Tuck = "Aurora" }, FreeEgg = true, GlobesConverted = true } })
	check(near(f.B.bonus(f.d, "Snow"), 8.5) and near(f.B.bonus(f.d, "Coins"), 9.8), "team Snow and Coins include mutations")
	check(f.B.snapshot(f.d).Mutation.Tuck == "Aurora", "the snapshot carries mutations to the client")
	local top = fixture({ saved = { Owned = { Wintermoon = 1, Yulelight = 1, Frostcrown = 1 }, Equipped = { "Wintermoon", "Yulelight", "Frostcrown" },
		Hatched = 3, Tier = { Wintermoon = 3, Yulelight = 3, Frostcrown = 3 }, XP = { Wintermoon = 189, Yulelight = 189, Frostcrown = 189 },
		Mutation = { Wintermoon = "Aurora", Yulelight = "Aurora", Frostcrown = "Aurora" }, FreeEgg = true, GlobesConverted = true } })
	check(top.B.bonus(top.d, "Snow") == Config.BuddyBonusCap and top.B.bonus(top.d, "Coins") == Config.BuddyBonusCap, "Snow and Coins stay capped")
	check(top.B.bonus(top.d, "Battle") == Config.BuddyBattleCap, "Battle stays capped")
	-- Best team picks a mutated Buddy over a stronger plain one.
	local g = fixture({ saved = { Owned = { Pip = 1, Tuck = 1, Bramble = 1, Sleet = 1 }, Equipped = {}, Hatched = 4,
		Mutation = { Pip = "Aurora" }, FreeEgg = true, GlobesConverted = true } })
	check(g.fire("bestTeam", "Snow") and table.find(g.b.Equipped, "Pip") ~= nil and table.find(g.b.Equipped, "Tuck") == nil, "best team counts mutations")
	print("PASS  Snow/Coins x Mult, Battle a little, stacks with tiers, team caps hold, best team uses them")
end

-- 5. Aurora hatches are announced to the whole server; Molten commons are not.
do
	local f = fixture({ rolls = { 1, 1, 100 }, mutations = { 0.05, 0.005, 0.05 }, events = { LavaSnow = true } })
	f.d.Coins = Config.Eggs[1].Price * 3
	f.fire("hatch", { Egg = "Basic", Count = 1 })
	check(#f.p.announced == 0, "a Molten Pip is not announced")
	f.fire("hatch", { Egg = "Basic", Count = 1 })
	check(#f.p.announced == 1 and f.p.announced[1].kind == "hatch:Aurora" and string.find(f.p.announced[1].text, "AURORA Pip", 1, true) ~= nil, "an Aurora Pip is announced")
	f.fire("hatch", { Egg = "Basic", Count = 1 })
	check(#f.p.announced == 2 and f.p.announced[2].kind == "hatch:Mythic" and string.find(f.p.announced[2].text, "Molten Flake", 1, true) ~= nil, "a Molten Mythic is announced as a Mythic, with its mutation")
	print("PASS  Aurora hatches announced server-wide")
end

-- 6. Old saves: no Mutation key -> empty; broken entries dropped; nothing owned changes.
do
	local saved = { Owned = { Pip = 3, Lumi = 6 }, Equipped = { "Pip", "Lumi" }, Hatched = 9, Tier = { Lumi = 2 }, XP = { Pip = 40 },
		Eggs = {}, FreeEgg = true, GlobesConverted = true }
	local keep = deepCopy(saved)
	local f = fixture({ saved = saved })
	check(type(f.b.Mutation) == "table" and next(f.b.Mutation) == nil, "an old save starts with no mutations")
	check(same(f.b.Owned, keep.Owned) and same(f.b.Equipped, keep.Equipped) and same(f.b.Tier, keep.Tier) and same(f.b.XP, keep.XP), "owned Buddies untouched")
	check(type(f.d.EggCart) == "table" and f.d.EggCart.Slot == "" and next(f.d.EggCart.Bought) == nil, "an old save gets an empty Egg Cart record")
	check(f.p.attrs.BuddyMutations == "", "no mutations published")
	local g = fixture({ saved = { Owned = { Pip = 1 }, Equipped = {}, Hatched = 1, FreeEgg = true, GlobesConverted = true,
		Mutation = { Pip = "Molten", Tuck = "Fake", Nobody = "Aurora", Lumi = 5 } }, data = { EggCart = "broken" } })
	check(g.b.Mutation.Pip == "Molten" and g.b.Mutation.Tuck == nil and g.b.Mutation.Nobody == nil and g.b.Mutation.Lumi == nil, "broken mutations dropped, good ones kept")
	check(type(g.d.EggCart) == "table" and g.d.EggCart.Slot == "", "a broken Egg Cart record is reset")
	local again = fixture({ saved = g.b })
	check(again.b.Mutation.Pip == "Molten", "mutations survive a rejoin")
	-- New saves get both keys from Data.luau defaults.
	local data = fs.readFile("src/server/Data.luau")
	check(string.find(data, "Mutation = {}", 1, true) ~= nil and string.find(data, 'EggCart = { Slot = "", Bought = {} }', 1, true) ~= nil, "Data.luau defaults")
	print("PASS  old saves migrate: empty mutations, broken entries dropped, nothing owned changed")
end

print("mutations: all passed (" .. passed .. " checks)")
