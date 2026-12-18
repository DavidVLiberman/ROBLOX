-- From snowball/: lune run tools/test/cart.luau
-- The Egg Cart (docs/research-eggs.md section 5): the same stock in every server from the UTC
-- clock, offer weights and discount maths, per-player stock that resets each restock, locked
-- offers, Roblox policy, coins charged on the server, and admin restocks.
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
-- A second, separate copy stands in for another server (or a client) working out the same stock.
local Other = load("shared/Formulas", { script = { Parent = Shared }, require = resolve })

local passed = 0
local function check(cond, message)
	if not cond then error("FAIL: " .. message, 2) end
	passed += 1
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
local E = Config.EggCart
local EGG = {}
for _, egg in Config.Eggs do EGG[egg.Id] = egg end
local T0 = 1_797_000_000 -- a Friday in 2026, UTC (any time works: the stock only reads the clock)

local function fixture(opts)
	opts = opts or {}
	local p = { attrs = {}, DisplayName = "Tester", announced = {} }
	function p:SetAttribute(k, v) self.attrs[k] = v end
	function p:GetAttribute(k) return self.attrs[k] end
	local d = { Smashed = 0, Rebirths = 0, BestSell = 1, Snow = 0, Coins = 0,
		Levels = { Capacity = 0, Power = 0, Speed = 0 }, Tutorial = 4, Zones = { ["1"] = true },
		Buddies = { Owned = {}, Equipped = {}, Hatched = 0, Tier = {}, XP = {}, FreeEgg = true, GlobesConverted = true } }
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
	local rng = { calls = 0, fcalls = 0, mcalls = 0 }
	function rng:NextInteger(lo, hi)
		self.calls += 1
		return lo
	end
	function rng:NextNumber()
		self.fcalls += 1
		return 0
	end
	local env = {
		require = resolve, script = { Parent = server }, workspace = {},
		game = { GetService = function() return { Shared = { Config = Config, Formulas = Formulas, Format = {} } } end },
		Random = { new = function() return rng end },
		Instance = { new = function() return {} end },
		os = { clock = function() clock += 0.2 return clock end, time = function() return 123456 end },
		warn = function(_, action, err) error(tostring(action) .. " " .. tostring(err)) end,
	}
	server.Buddies = load("server/Buddies", env)
	local B = server.Buddies
	local now = opts.now or T0
	B.clock = function() return now end
	B.mutationRoll = function()
		rng.mcalls += 1
		return (opts.mutations or {})[rng.mcalls] or 0.999
	end
	server.Gameplay = load("server/Gameplay", env)
	local shop = load("server/Shop", env)
	shop.init()
	B.onPlayer(p, d)
	shop.onPlayer(p)
	local function fire(action, arg) return server.Remotes.Action.OnServerInvoke(p, action, arg) end
	return { p = p, d = d, b = d.Buddies, fire = fire, B = B, rng = rng, setNow = function(t) now = t end }
end

-- The first UTC restock from `from` with an offer matching want(offer): (start time, offer).
local function findSlot(want, from)
	local n = math.floor((from or T0) / E.Every)
	for i = n, n + 200000 do
		for _, offer in Formulas.cartAt(i) do
			if want(offer) then return i * E.Every, offer end
		end
	end
	error("no restock matches")
end

-- 1. The stock comes from the UTC clock alone: every server and client agrees.
do
	for k = 1, 2000 do
		local r = Formulas.cartRandom(5_990_000 + k, k % 7)
		check(r >= 0 and r < 1 and r == r, "random numbers in [0, 1)")
	end
	local slot = Formulas.cartSlot(T0)
	check(slot.Start <= T0 and slot.End == slot.Start + 300 and slot.Start % 300 == 0, "restocks every 5 minutes on the UTC clock")
	check(Formulas.cartSlot(slot.Start).Key == slot.Key and Formulas.cartSlot(slot.End - 0.5).Key == slot.Key, "the whole 5 minutes is one restock")
	check(Formulas.cartSlot(slot.End).Key ~= slot.Key, "a new restock at the boundary")
	for seed = slot.Seed, slot.Seed + 500 do
		check(same(Formulas.cartAt(seed), Other.cartAt(seed)), "two servers see the same stock")
	end
	check(same(Formulas.cartAt(slot.Seed), Formulas.cartAt(slot.Seed)), "the same restock twice is the same")
	local differs = 0
	for seed = slot.Seed, slot.Seed + 50 do
		if not same(Formulas.cartAt(seed), Formulas.cartAt(seed + 1)) then differs += 1 end
	end
	check(differs >= 45, "neighbouring restocks differ")
	-- An admin restock wins in its own server until it ends.
	local forced = { Seed = T0 + 3, Start = T0, End = T0 + 300 }
	check(Formulas.cartSlot(T0 + 10, forced).Key == "F" .. (T0 + 3) and Formulas.cartSlot(T0 + 300, forced).Key == Formulas.cartSlot(T0 + 300).Key, "forced restock, then back to the clock")
	print("PASS  stock decided by the UTC clock, the same everywhere, new every 5 minutes")
end

-- 2. Offers: 3 per restock on different eggs, the kinds' weights, the rare Aurora egg at about
-- 2% of restocks, and the price maths.
do
	local kinds, eggs, rare, count = {}, {}, 0, 20000
	for seed = 1, count do
		local offers = Formulas.cartAt(seed)
		check(#offers == E.Offers, "three offers")
		local seen = {}
		for i, offer in offers do
			local egg = EGG[offer.Egg]
			check(egg ~= nil and not seen[offer.Egg], "each offer is a different, real egg")
			seen[offer.Egg] = true
			check(offer.Index == i and offer.Stock >= 1 and offer.Stock <= 3, "stock 1 to 3 per restock")
			kinds[offer.Kind] = (kinds[offer.Kind] or 0) + 1
			eggs[offer.Egg] = (eggs[offer.Egg] or 0) + 1
			if offer.Kind == "Discount" then
				check(table.find(E.Kinds[1].Off, offer.Off) ~= nil and offer.Off >= 25 and offer.Off <= 40, "25 to 40% off")
				check(offer.Price == math.floor(egg.Price * (100 - offer.Off) / 100) and offer.Price < egg.Price, "discount price")
				check(offer.Stock == 3, "3 discounted eggs each")
			elseif offer.Kind == "Lucky" then
				check(offer.Luck == 2 and offer.Price == math.floor(egg.Price * 1.5) and offer.Stock == 2, "Lucky: 2x luck, 1.5x price, 2 each")
			elseif offer.Kind == "Frost" then
				check(offer.MutationWeights ~= nil and offer.Price == egg.Price * 3 and offer.Stock == 1, "Frost-touched: 3x price, 1 each")
			else
				check(offer.Kind == "Aurora" and offer.Rare and i == 1 and offer.AuroraChance == 0.25 and offer.Price == egg.Price * 5 and offer.Stock == 1, "Aurora-blessed: first, 25%, 5x price, 1 each")
				rare += 1
			end
		end
	end
	local share = rare / count
	check(share >= 0.01 and share <= 0.03, ("Aurora egg in %.2f%% of restocks, wanted 1 to 3%%"):format(share * 100))
	local normal = count * E.Offers - rare
	for _, kind in E.Kinds do
		local got = kinds[kind.Kind] / normal * 100
		check(math.abs(got - kind.Weight) < 2, ("%s offers %.1f%%, weight %d%%"):format(kind.Kind, got, kind.Weight))
	end
	for _, egg in Config.Eggs do
		check((eggs[egg.Id] or 0) > count * 0.2, egg.Name .. " shows up often")
	end
	check(eggs.Basic > eggs.Secret, "early eggs show up more often than late ones")
	print(("PASS  offers: weights hold, Aurora egg in %.2f%% of restocks, prices scale from each egg"):format(share * 100))
end

-- 3. Buying: the server charges the offer's price, hatches at once, and counts the stock.
do
	local start, offer = findSlot(function(o) return o.Kind == "Discount" and o.Egg == "Basic" end)
	local f = fixture({ now = start + 7 })
	local key = Formulas.cartSlot(start + 7).Key
	f.d.Coins = offer.Price * 3 + 5
	local ok, ids, mutated = f.fire("cartBuy", { Slot = key, Offer = offer.Index, Price = 0, Count = 50 })
	check(ok and #ids == 1 and type(mutated) == "table" and f.d.Coins == offer.Price * 2 + 5, "one egg at the sale price; extra request fields ignored")
	check(f.b.Hatched == 1 and f.b.Owned[ids[1]] == 1 and f.d.EggCart.Slot == key and f.d.EggCart.Bought[tostring(offer.Index)] == 1, "hatched and counted")
	check(f.fire("cartBuy", { Slot = key, Offer = offer.Index }) and f.fire("cartBuy", { Slot = key, Offer = offer.Index }), "2nd and 3rd buys")
	local before = deepCopy(f.d)
	local sold, msg = f.fire("cartBuy", { Slot = key, Offer = offer.Index })
	check(not sold and string.find(msg, "Sold out", 1, true) ~= nil and same(f.d, before), "sold out after 3: nothing changes")
	-- The next restock resets the player's stock.
	local nextStart, nextOffer = findSlot(function(o) return o.Egg == "Basic" end, start + E.Every)
	f.setNow(nextStart + 1)
	f.d.Coins = nextOffer.Price
	local stale = f.fire("cartBuy", { Slot = key, Offer = offer.Index })
	check(not stale and f.d.Coins == nextOffer.Price, "an old restock's offer is refused")
	local key2 = Formulas.cartSlot(nextStart + 1).Key
	check(f.fire("cartBuy", { Slot = key2, Offer = nextOffer.Index }) and f.d.Coins == 0, "the next restock sells again")
	check(f.d.EggCart.Slot == key2 and f.d.EggCart.Bought[tostring(nextOffer.Index)] == 1 and f.d.EggCart.Bought[tostring(offer.Index)] == (if nextOffer.Index == offer.Index then 1 else nil), "stock reset with the restock")
	print("PASS  coins charged on the server, per-player stock, resets with each restock")
end

-- 4. Refusals change nothing: bad requests, locked eggs, too few coins, restricted players.
do
	local start, offer = findSlot(function(o) return o.Egg == "Secret" end)
	local f = fixture({ now = start + 1 })
	local key = Formulas.cartSlot(start + 1).Key
	f.d.Coins = 1e30
	local before = deepCopy(f.d)
	local ok, msg = f.fire("cartBuy", { Slot = key, Offer = offer.Index })
	check(not ok and string.find(msg, Config.Zones[EGG.Secret.Zone].Name, 1, true) ~= nil, "a locked egg's offer is refused")
	for _, bad in { nil, "1", 5, {}, { Slot = key }, { Offer = 1 }, { Slot = 5, Offer = 1 }, { Slot = key, Offer = "1" },
		{ Slot = key, Offer = 0 / 0 }, { Slot = key, Offer = 99 }, { Slot = key, Offer = 0 }, { Slot = "F1", Offer = 1 } } do
		check(not f.fire("cartBuy", bad), "bad request refused")
	end
	check(same(f.d, before) and f.rng.calls == 0 and f.rng.mcalls == 0, "refusals roll nothing and change nothing")
	-- Not enough coins.
	local s2, cheap = findSlot(function(o) return o.Egg == "Basic" end)
	local g = fixture({ now = s2 })
	g.d.Coins = cheap.Price - 1
	check(not g.fire("cartBuy", { Slot = Formulas.cartSlot(s2).Key, Offer = cheap.Index }) and g.d.Coins == cheap.Price - 1, "one coin short")
	-- Roblox policy: restricted players can't buy random eggs with coins.
	g.B.restricted = function() return true end
	g.d.Coins = cheap.Price * 10
	local r, rmsg = g.fire("cartBuy", { Slot = Formulas.cartSlot(s2).Key, Offer = cheap.Index })
	check(not r and type(rmsg) == "string" and g.d.Coins == cheap.Price * 10 and g.b.Hatched == 0, "restricted players can't buy")
	print("PASS  bad requests, locked eggs, too few coins and restricted players are refused")
end

-- 5. Offer effects: Lucky eggs roll with 2x luck, Frost-touched always mutate, Aurora-blessed 25%.
do
	local s1, lucky = findSlot(function(o) return o.Kind == "Lucky" and o.Egg == "Basic" end)
	local f = fixture({ now = s1 })
	f.d.Coins = lucky.Price
	check(f.fire("cartBuy", { Slot = Formulas.cartSlot(s1).Key, Offer = lucky.Index }) and f.rng.fcalls == 1 and f.rng.calls == 0, "Lucky: rolled on the lucky (2x) table")
	local s2, frost = findSlot(function(o) return o.Kind == "Frost" and o.Egg == "Basic" end)
	local g = fixture({ now = s2, mutations = { 0.9999999 } })
	g.d.Coins = frost.Price
	local ok, ids, mutated = g.fire("cartBuy", { Slot = Formulas.cartSlot(s2).Key, Offer = frost.Index })
	check(ok and mutated[1] ~= "" and g.b.Mutation[ids[1]] == mutated[1], "Frost-touched: a mutation even on the highest roll")
	local s3, aurora = findSlot(function(o) return o.Kind == "Aurora" and o.Egg == "Basic" end)
	local h = fixture({ now = s3, mutations = { 0.2 } })
	h.d.Coins = aurora.Price
	ok, ids, mutated = h.fire("cartBuy", { Slot = Formulas.cartSlot(s3).Key, Offer = aurora.Index })
	check(ok and mutated[1] == "Aurora" and h.p.announced[1] and h.p.announced[1].kind == "hatch:Aurora", "Aurora-blessed: 20% roll is Aurora, announced")
	print("PASS  Lucky, Frost-touched and Aurora-blessed offers work as shown")
end

-- 6. /cart restock: a new stock in this server, shared with its clients.
do
	local f = fixture({ now = T0 + 42 })
	local published
	f.B.publishCart = function(forced) published = forced end
	local oldKey = f.B.cart().Key
	local slot, offers = f.B.restockCart()
	check(slot.Key ~= oldKey and string.sub(slot.Key, 1, 1) == "F" and #offers == E.Offers, "a forced restock")
	check(published and published.Seed == slot.Seed and published.End == T0 + 42 + E.Every, "shared with clients for 5 minutes")
	check(same(offers, Formulas.cartAt(slot.Seed)), "clients work out the same offers from the seed")
	local again = f.B.restockCart()
	check(again.Key ~= slot.Key, "restocking twice gives new stock")
	f.setNow(T0 + 42 + E.Every)
	check(f.B.cart().Key == Formulas.cartSlot(T0 + 42 + E.Every).Key, "back to the UTC stock afterwards")
	print("PASS  /cart restock")
end

print("cart: all passed (" .. passed .. " checks)")
