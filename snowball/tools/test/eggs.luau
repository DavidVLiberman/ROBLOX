-- From snowball/: lune run tools/test/eggs.luau
-- Eggs (docs/research-eggs.md): odds, server-side prices and rolls, unlocks, Hatch x3, the free
-- join egg, old snow globes turning into eggs, luck, Roblox policy and rare-hatch announcements.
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

local EGG = {}
for _, egg in Config.Eggs do EGG[egg.Id] = egg end

-- rolls: NextInteger results in order; fractions: NextNumber results (used under luck).
local function fixture(opts)
	opts = opts or {}
	local p = { attrs = {}, DisplayName = "Tester", announced = {} }
	function p:SetAttribute(k, v) self.attrs[k] = v end
	function p:GetAttribute(k) return self.attrs[k] end
	local d = { Smashed = 0, Rebirths = 0, BestSell = 1, Snow = 0, Coins = 0,
		Levels = { Capacity = 0, Power = 0, Speed = 0 }, Tutorial = 4, Zones = { ["1"] = true },
		Buddies = opts.saved or { Owned = {}, Equipped = {}, Hatched = 0, Tier = {}, XP = {} } }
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
	local rng = { calls = 0, ranges = {}, rolls = opts.rolls or {}, fractions = opts.fractions or {}, fcalls = 0 }
	function rng:NextInteger(lo, hi)
		assert(lo == 1, "draws start at 1")
		self.calls += 1
		table.insert(self.ranges, hi)
		local r = self.rolls[self.calls] or 1
		assert(r >= 1 and r <= hi, "roll outside the egg's range")
		return r
	end
	function rng:NextNumber()
		self.fcalls += 1
		return assert(self.fractions[self.fcalls], "unexpected luck draw")
	end
	local env = {
		require = resolve, script = { Parent = server }, workspace = {},
		game = { GetService = function(_, name)
			assert(name == "ReplicatedStorage")
			return { Shared = { Config = Config, Formulas = Formulas, Format = {} } }
		end },
		Random = { new = function() return rng end },
		Instance = { new = function(class) assert(class == "Folder") return {} end },
		-- The clock moves on with every call so Shop's 12-requests-a-second limit never trips here.
		os = { clock = function() clock += 0.2 return clock end, time = function() return 123456 end },
		warn = function(_, action, err) error(tostring(action) .. " " .. tostring(err)) end,
	}
	server.Buddies = load("server/Buddies", env)
	-- Mutation rolls (one per hatch): opts.mutations in order, then "no mutation".
	rng.mcalls = 0
	server.Buddies.mutationRoll = function()
		rng.mcalls += 1
		return (opts.mutations or {})[rng.mcalls] or 0.999
	end
	server.Gameplay = load("server/Gameplay", env)
	local shop = load("server/Shop", env)
	shop.init()
	server.Buddies.onPlayer(p, d)
	shop.onPlayer(p)
	local function fire(action, arg) return server.Remotes.Action.OnServerInvoke(p, action, arg) end
	return { p = p, d = d, b = d.Buddies, fire = fire, B = server.Buddies, rng = rng }
end
local function same(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then return a == b end
	for k, v in a do if not same(v, b[k]) then return false end end
	for k in b do if a[k] == nil then return false end end
	return true
end
local function deepCopy(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in t do c[k] = deepCopy(v) end
	return c
end

-- 1. Catalog: 5 eggs in rarity order, every egg's odds add up to exactly 100%.
do
	check(#Config.Eggs == 5, "five eggs")
	for i, id in { "Basic", "Rare", "Legendary", "Mythic", "Secret" } do
		check(Config.Eggs[i].Id == id, "egg " .. i .. " is " .. id)
	end
	check(#Config.Buddies >= 25 and #Config.Buddies <= 35, "25 to 35 Buddies")
	local seen = {}
	for _, row in Config.Buddies do
		check(not seen[row.Id] and string.match(row.Id, "^%w+$") ~= nil, row.Id .. ": unique, saveable id")
		seen[row.Id] = true
		check(EGG[row.Egg] ~= nil and table.find(Config.Rarities, row.Rarity) ~= nil, row.Id .. ": known egg and rarity")
		check(row.Chance > 0 and row.Chance % 1 == 0, row.Id .. ": whole-number weight")
		check(typeof(row.Color) == "Color3" and row.Snow > 0 and row.Coins > 0 and row.Battle > 0 and row.Speed > 0, row.Id .. ": colour and stats")
	end
	-- The six original Buddies keep their ids, egg, odds and stats, so old saves work.
	local originals = { { "Pip", 45, 2, 1, 5, 1 }, { "Tuck", 28, 1, 2, 6, 1 }, { "Bramble", 15, 2, 2, 8, 3 },
		{ "Sleet", 8, 3, 2, 10, 3 }, { "Lumi", 3, 2, 3, 14, 2 }, { "Flake", 1, 3, 3, 18, 4 } }
	for i, o in originals do
		local row = Config.Buddies[i]
		check(row.Id == o[1] and row.Egg == "Basic" and row.Chance == o[2] and row.Snow == o[3] and row.Coins == o[4]
			and row.Battle == o[5] and row.Speed == o[6], o[1] .. " is unchanged")
	end
	local prevLow, prevBest, prevPrice, prevZone = -1, -1, 0, 0
	for _, egg in Config.Eggs do
		local weights, sum, pool = Formulas.hatchWeights(1, egg.Id)
		check(sum == egg.Total and #pool >= 5, egg.Name .. ": weights add up to its Total")
		local pct, low, best, lowest = 0, nil, -1, math.huge
		for i, row in pool do
			pct += weights[i] / sum * 100
			local power = row.Snow + row.Coins
			best = math.max(best, power)
			local r = Formulas.rarityRank[row.Rarity]
			if r < lowest then lowest, low = r, power end
			check(Formulas.oddsText(weights[i], sum):match("^[%d%.]+%%$") ~= nil, row.Name .. ": odds text is a percentage")
		end
		check(math.abs(pct - 100) < 1e-9, egg.Name .. ": shown odds add up to 100%")
		-- Higher eggs matter: their most common Buddy and their best Buddy both beat the egg before.
		check(low > prevLow and best > prevBest, egg.Name .. ": stats scale with the egg")
		check(egg.Price > prevPrice * 100 and egg.Zone > prevZone, egg.Name .. ": a later zone and a far bigger price")
		prevLow, prevBest, prevPrice, prevZone = low, best, egg.Price, egg.Zone
	end
	-- Secret Buddies only in the Secret egg, 1 in 100,000 or rarer.
	for _, row in Config.Buddies do
		if row.Rarity == "Secret" then
			check(row.Egg == "Secret" and row.Chance / EGG.Secret.Total <= 1e-5, row.Name .. ": a very rare Secret")
		end
	end
	check(Formulas.oddsText(10, 1e6) == "0.001%" and Formulas.oddsText(1, 1e6) == "0.0001%", "secret odds text")
	check(Formulas.oddsText(45, 100) == "45%" and Formulas.oddsText(25, 1000) == "2.5%", "common odds text")
	print("PASS  5 eggs, odds add up to 100%, originals unchanged, stats scale, secrets 1 in 100,000+")
end

-- 2. The server charges the price and rolls in the egg's own range; the client only names the egg.
do
	local f = fixture({ rolls = { 1, 1000, 1, 2, 3 }, data = { Rebirths = 1, Zones = { ["1"] = true, ["4"] = true } } })
	f.b.Eggs.Basic = nil -- spend no free egg here
	f.d.Coins = EGG.Rare.Price * 5 + 7
	local ok, ids = f.fire("hatch", { Egg = "Rare", Count = 1 })
	check(ok and ids[1] == "Mitten" and f.d.Coins == EGG.Rare.Price * 4 + 7, "one Rare egg costs exactly its price")
	check(f.rng.ranges[1] == EGG.Rare.Total, "the roll uses the Rare egg's range")
	ok, ids = f.fire("hatch", { Egg = "Rare", Count = 1 })
	check(ok and ids[1] == "Squall", "the last number of the range is the rarest Buddy")
	ok, ids = f.fire("hatch", { Egg = "Rare", Count = 3, Price = 0, Free = true })
	check(ok and #ids == 3 and f.d.Coins == 7, "Hatch x3 costs 3 eggs; extra request fields are ignored")
	check(f.b.Hatched == 5 and f.b.Owned.Mitten == 4, "five hatches recorded")
	print("PASS  prices charged on the server, x3 charges 3, rolls use each egg's range")
end

-- 3. No coins, locked eggs, bad requests and Hatch x3 before rebirth 1 change nothing.
do
	local f = fixture()
	f.b.Eggs.Basic = nil
	local before = deepCopy(f.d)
	f.d.Coins = EGG.Basic.Price - 1
	before.Coins = f.d.Coins
	check(not f.fire("hatch", { Egg = "Basic", Count = 1 }), "one coin short")
	f.d.Coins = 1e30
	before.Coins = f.d.Coins
	for _, id in { "Rare", "Legendary", "Mythic", "Secret" } do
		local ok, msg = f.fire("hatch", { Egg = id, Count = 1 })
		check(not ok and string.find(msg, Config.Zones[EGG[id].Zone].Name, 1, true) ~= nil, id .. " is locked until its zone")
	end
	for _, bad in { { Egg = "Basic", Count = 2 }, { Egg = "Basic", Count = "3" }, { Egg = "Basic", Count = 0 / 0 },
		{ Egg = "Basic", Count = -1 }, { Egg = "Basic", Count = 3 }, { Egg = "Pip" }, { Egg = {} }, "Nope", 5 } do
		check(not f.fire("hatch", bad), "bad request refused")
	end
	check(f.rng.calls == 0 and same(f.d, before), "refused hatches roll nothing and change nothing")
	-- Zones stay unlocked through rebirths, so the egg stays open.
	f.d.Zones["4"] = true
	check(f.fire("hatch", { Egg = "Rare", Count = 1 }), "Rare egg opens with Glacier Peaks")
	print("PASS  not enough coins, locked eggs, bad counts and x3 before rebirth 1 are refused")
end

-- 4. The free egg: once per player, new or existing, and opening it costs nothing.
do
	local f = fixture()
	check(f.b.Eggs.Basic == 1 and f.b.FreeEgg == true, "new player: one free Basic egg")
	f.B.onPlayer(f.p, f.d)
	check(f.b.Eggs.Basic == 1, "never twice in a session")
	local ok, ids = f.fire("hatch", { Egg = "Basic", Count = 1 })
	check(ok and #ids == 1 and f.d.Coins == 0 and f.b.Eggs.Basic == nil, "the free egg opens without coins")
	local again = fixture({ saved = f.b })
	check(again.b.Eggs.Basic == nil and again.B.snapshot(again.d).Ready == 0, "never again after a rejoin")
	-- An existing player (from before eggs) gets theirs on the next join.
	local old = fixture({ saved = { Owned = { Pip = 1 }, Equipped = { "Pip" }, Hatched = 1 }, data = { Smashed = 3 } })
	check(old.b.Eggs.Basic == 1, "existing player: one free egg on next join")
	print("PASS  free Basic egg given once, to new and existing players")
end

-- 5. Old saves: unopened globes become Basic eggs, owned Buddies are untouched, once only.
do
	local saved = {
		Owned = { Pip = 3, Flake = 1, Lumi = 6 }, Equipped = { "Flake", "Pip" }, Hatched = 10,
		Tier = { Lumi = 2 }, XP = { Pip = 40, Flake = 7 },
	}
	local keep = deepCopy(saved)
	-- 153 smashes earned 1 + floor((153 - 3) / 10) = 16 globes; 10 were opened.
	local f = fixture({ saved = saved, data = { Smashed = 153, Rebirths = 2 } })
	check(f.b.Eggs.Basic == 6 + 1, "6 unopened globes + the free egg")
	check(same(f.b.Owned, keep.Owned) and same(f.b.Equipped, keep.Equipped) and same(f.b.Tier, keep.Tier)
		and same(f.b.XP, keep.XP) and f.b.Hatched == keep.Hatched, "owned Buddies, team, tiers and XP untouched")
	check(f.p.attrs.EquippedBuddies == "Flake,Pip" and f.p.attrs.BuddyTiers == "Lumi=2", "team published as before")
	f.d.Smashed += 500
	f.B.onPlayer(f.p, f.d)
	check(f.b.Eggs.Basic == 7, "conversion runs once; smashing earns no more")
	-- Opening converted eggs needs no coins, and x3 works with rebirths.
	local ok, ids = f.fire("hatch", { Egg = "Basic", Count = 3 })
	check(ok and #ids == 3 and f.b.Eggs.Basic == 4 and f.d.Coins == 0, "converted eggs open for free")
	-- A save that opened more than it earned (admin globes) gets nothing taken away.
	local g = fixture({ saved = { Owned = { Pip = 9 }, Equipped = {}, Hatched = 9 }, data = { Smashed = 0 } })
	check(g.b.Eggs.Basic == 1 and g.b.Owned.Pip == 9 and g.b.Hatched == 9, "no negative eggs, nothing removed")
	-- Broken saved egg counts are dropped, never trusted.
	local h = fixture({ saved = { Owned = {}, Equipped = {}, Hatched = 0, Eggs = { Basic = 2.7, Secret = -4, Fake = 3, Rare = 0 / 0 }, FreeEgg = true, GlobesConverted = true } })
	check(h.b.Eggs.Basic == 2 and h.b.Eggs.Secret == nil and h.b.Eggs.Fake == nil and h.b.Eggs.Rare == nil, "broken egg counts cleaned")
	print("PASS  unopened globes become eggs once, owned Buddies untouched, nothing taken away")
end

-- 6. Free eggs first, then coins; given eggs open even when locked; restricted players can't buy.
do
	local f = fixture({ rolls = { 1, 1, 1, 1, 1, 1, 1 }, data = { Rebirths = 1 } })
	f.d.Coins = EGG.Basic.Price * 2
	check(f.fire("hatch", { Egg = "Basic", Count = 3 }) and f.d.Coins == 0 and f.b.Eggs.Basic == nil, "x3: 1 free + 2 bought")
	f.b.Eggs.Secret = 1
	local ok, ids = f.fire("hatch", { Egg = "Secret", Count = 1 })
	check(ok and ids[1] == "Iceheart" and f.rng.ranges[4] == EGG.Secret.Total, "a given Secret egg opens before its zone")
	f.B.restricted = function() return true end
	f.b.Eggs.Basic = 1
	f.d.Coins = EGG.Basic.Price * 10
	check(f.fire("hatch", { Egg = "Basic", Count = 1 }) and f.d.Coins == EGG.Basic.Price * 10, "restricted: free eggs still open")
	local ok2, msg = f.fire("hatch", { Egg = "Basic", Count = 1 })
	check(not ok2 and type(msg) == "string" and f.d.Coins == EGG.Basic.Price * 10, "restricted: can't buy eggs with coins")
	print("PASS  free eggs first, given eggs open, restricted players keep free eggs only")
end

-- 7. Luck multiplies Rare-and-up (rarer than the egg's lowest) only; the shown odds follow it.
do
	for _, egg in Config.Eggs do
		for _, row in Formulas.eggPool(egg.Id) do
			if row.Rarity == "Common" or row.Rarity == "Uncommon" then
				check(not Formulas.lucky(row, egg.Id), row.Name .. ": no luck for Common and Uncommon")
			end
		end
	end
	-- Basic egg at 2x luck: weights 45, 28, 30, 16, 6, 2 (sum 127).
	local w, sum = Formulas.hatchWeights(2, "Basic")
	check(sum == 127 and w[1] == 45 and w[2] == 28 and w[3] == 30 and w[6] == 2, "Basic egg weights under 2x luck")
	local f = fixture({ fractions = { 0.4, 126.5 / 127 } })
	f.B.luck = function() return 2 end
	local ok, ids = f.fire("hatch", { Egg = "Basic", Count = 1 })
	check(ok and ids[1] == "Tuck" and f.rng.calls == 0, "lucky roll walks the boosted table (0.4 -> Tuck, Pip at normal odds)")
	f.b.Eggs.Basic = 1
	ok, ids = f.fire("hatch", { Egg = "Basic", Count = 1 })
	check(ok and ids[1] == "Flake", "top of the lucky range is Flake")
	-- Secret egg: Secret pets get the luck, the two Legendaries don't.
	local ws, ss, pool = Formulas.hatchWeights(3, "Secret")
	for i, row in pool do
		check(ws[i] == row.Chance * (if row.Rarity == "Legendary" then 1 else 3), row.Name .. ": 3x luck in the Secret egg")
	end
	check(ss > EGG.Secret.Total, "luck raises the rare share")
	print("PASS  luck boosts Rare-and-up only, in every egg")
end

-- 8. Mythic and Secret hatches are announced to the whole server; others are not.
do
	local f = fixture({ rolls = { 1, 100, 1000000, 999990, 1 }, data = { Zones = { ["1"] = true, ["16"] = true } } })
	f.d.Coins = EGG.Secret.Price * 4
	f.fire("hatch", { Egg = "Basic", Count = 1 }) -- Pip (free egg)
	check(#f.p.announced == 0, "a Common hatch is not announced")
	f.b.Eggs.Basic = 1
	f.fire("hatch", { Egg = "Basic", Count = 1 }) -- Flake, Mythic
	check(#f.p.announced == 1 and f.p.announced[1].kind == "hatch:Mythic" and string.find(f.p.announced[1].text, "Flake", 1, true), "Mythic announced")
	local ok, ids = f.fire("hatch", { Egg = "Secret", Count = 1 })
	check(ok and ids[1] == "Wintermoon", "roll 1,000,000 is the 1 in a million Secret")
	ok, ids = f.fire("hatch", { Egg = "Secret", Count = 1 })
	check(ok and ids[1] == "Yulelight", "rolls 999,990 to 999,999 are the 1 in 100,000 Secret")
	check(#f.p.announced == 3 and f.p.announced[3].kind == "hatch:Secret" and string.find(f.p.announced[3].text, "Tester", 1, true), "Secrets announced with the hatcher's name")
	print("PASS  Mythic and Secret hatches announced to the server")
end

print("eggs: all passed (" .. passed .. " checks)")
