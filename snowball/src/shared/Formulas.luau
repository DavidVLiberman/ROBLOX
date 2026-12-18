--!nonstrict
-- Pure game math shared by server and client (also unit-tested with Lune).
local Config = require(script.Parent.Config)

local Formulas = {}

export type Data = {
	Coins: number,
	Snow: number,
	Levels: { [string]: number },
	Zones: { [string]: boolean },
	Rebirths: number,
	Passes: { [string]: boolean }?,
	BoostEnds: number,
}

-- cost(level) = BaseCost x Growth per level, and from each Steeper step's From level on that
-- step's Growth instead. The first levels cost what they always did; later ones climb faster
-- than what they give (Bigger Ball x1.55, Roll Power x1.3 a level).
function Formulas.upgradeCost(name: string, level: number): number
	local u = Config.Upgrades[name]
	local cost, from, growth = u.BaseCost, 0, u.Growth
	for _, step in u.Steeper or {} do
		if level <= step.From then
			break
		end
		cost *= growth ^ (step.From - from)
		from, growth = step.From, step.Growth
	end
	return math.floor(cost * growth ^ (level - from))
end

-- Highest zone index unlocked in a save's Zones table ({ ["1"] = true, ... }).
function Formulas.highestZone(zones: { [string]: boolean }?): number
	local top = 1
	for key, on in zones or {} do
		local i = tonumber(key)
		if on and i and i > top and Config.Zones[i] then
			top = i
		end
	end
	return top
end

-- The level an upgrade can be bought up to right now. Bigger Ball and Roll Power are capped per
-- zone (Config.UpgradeCap): the cap rises with every zone you unlock, so income can't run away
-- from the zone prices. Levels a save already has above the cap are kept; only buying stops.
function Formulas.upgradeMax(name: string, zones: { [string]: boolean }?): number
	local u = Config.Upgrades[name]
	local cap = Config.UpgradeCap
	if not cap or not cap.Upgrades[name] then
		return u.Max
	end
	return math.min(u.Max, cap.Base + cap.PerZone * Formulas.highestZone(zones))
end

function Formulas.capacity(level: number): number
	return math.floor(Config.BaseCapacity * Config.CapacityGrowth ^ level)
end

function Formulas.walkSpeed(level: number, speedPass: boolean): number
	local s = Config.BaseWalkSpeed + Config.SpeedPerLevel * level
	return if speedPass then s * 1.3 else s
end

function Formulas.powerMult(level: number): number
	return Config.PowerGrowth ^ level
end

-- Rebirth N+1 costs Config.Rebirth.Costs[N+1] (each about the price of the zone it opens), then
-- every rebirth past the list costs Growth times the one before.
function Formulas.rebirthCost(rebirths: number): number
	local costs = Config.Rebirth.Costs
	local n = rebirths + 1
	if n <= #costs then
		return costs[n]
	end
	return math.floor(costs[#costs] * Config.Rebirth.Growth ^ (n - #costs))
end

function Formulas.rebirthMult(rebirths: number): number
	return 1 + Config.Rebirth.MultPerRebirth * rebirths
end

-- Snow gathered per second while rolling.
function Formulas.rollRate(powerLevel: number, zoneIndex: number, rebirths: number, doubleSnow: boolean, boosted: boolean, blizzard: boolean): number
	local zone = Config.Zones[zoneIndex]
	if not zone then
		return 0
	end
	local r = Config.BaseRollRate * Formulas.powerMult(powerLevel) * zone.Mult * Formulas.rebirthMult(rebirths)
	if doubleSnow then
		r *= 2
	end
	if boosted then
		r *= 2
	end
	if blizzard then
		r *= Config.Snowman.BlizzardMult
	end
	return r
end

-- Coins for selling `snow`. Rebirths multiply coins as well as snow (Config.Rebirth).
function Formulas.sellValue(snow: number, doubleCoins: boolean, vip: boolean, buddyPercent: number?, rebirths: number?): number
	local v = snow * Formulas.rebirthMult(rebirths or 0)
	if doubleCoins then
		v *= 2
	end
	if vip then
		v *= 1.25
	end
	return math.floor(v * (100 + (buddyPercent or 0)) / 100)
end

-- The holiday event running at unix time t, if any.
function Formulas.eventAt(t: number): any
	for _, e in Config.Events do
		if t >= e.Start and t < e.End then
			return e
		end
	end
	return nil
end

-- The next event starting within the teaser window, if any.
function Formulas.upcomingEvent(t: number): any
	local best = nil
	for _, e in Config.Events do
		if e.Start > t and e.Start - t <= Config.EventTeaserHours * 3600 and (not best or e.Start < best.Start) then
			best = e
		end
	end
	return best
end

function Formulas.buddyLevel(xp: number): number
	for level = #Config.BuddyXP, 2, -1 do
		if xp >= Config.BuddyXP[level] then return level end
	end
	return 1
end

-- Mutations (Config.Mutations), worst first: rank 1 = Frosted ... 4 = Aurora.
local mutations, mutationRank = {}, {}
for i, m in Config.Mutations do
	mutations[m.Id] = m
	mutationRank[m.Id] = i
end
Formulas.mutationRank = mutationRank
function Formulas.mutation(id: any): any
	return if type(id) == "string" then mutations[id] else nil
end
-- The mutation an event makes possible ("Blizzard" or a world event id), or nil.
function Formulas.mutationFor(source: string?): any
	for _, m in Config.Mutations do
		if m.When == source then
			return m
		end
	end
	return nil
end

local function round1(x: number): number
	return math.floor(x * 10 + 0.5) / 10
end

-- Apply the tier to the base stat, then the earned level bonus, then the mutation (if any):
-- tiers change Battle and Speed only; a mutation multiplies Snow and Coins, and Battle a little.
function Formulas.buddyStat(row: any, key: string, tier: number, level: number, mutation: string?): number
	local m = mutations[mutation or ""]
	if key == "Snow" or key == "Coins" then
		return if m then round1(row[key] * m.Mult) else row[key]
	end
	if key ~= "Battle" and key ~= "Speed" then return row[key] end
	local bonus = (level - 1) * (if key == "Battle" then 1 else 0.1)
	local value = row[key] * Config.BuddyTiers[tier].Mult + bonus
	return if m and key == "Battle" then round1(value * m.Battle) else value
end

-- Actual snow at entry, with diminishing returns. An empty ball can still compete.
function Formulas.battlePower(snow: number, rebirths: number, battlePercent: number?): number
	local base = Config.BaseCapacity
	local growth = 1 + 0.75 * math.log(1 + math.max(0, snow) / base, 2)
	return math.floor(base * growth * Formulas.rebirthMult(rebirths) * (1 + (battlePercent or 0) / 100))
end

-- Shield damage of one hit from an attacker with power a on a defender with power d.
function Formulas.hitDamage(a: number, d: number): number
	local c = Config.Combat
	local ratio = math.max(a, 1) / math.max(d, 1)
	return c.BaseDamage * math.clamp(ratio ^ c.RatioExponent, c.MinMult, c.MaxMult)
end

-- Snowball diameter in studs for a given amount of snow.
function Formulas.diameter(snow: number): number
	local b = Config.Ball
	local l = math.log10(1 + math.max(0, snow))
	return math.min(b.MinDiameter + b.Scale * l ^ b.Exponent, b.MaxDiameter)
end

-- How many zones the map has ground for: Spawns.Zone1..ZoneN without gaps. Config can list
-- zones the map hasn't built yet; those show "Coming soon" and can't be unlocked or entered.
-- Server and client each call setBuiltZones(map) once the map exists. Until then (and in the
-- Lune tests, which have no map) every Config zone counts as built.
Formulas.builtZones = #Config.Zones

function Formulas.setBuiltZones(map: any): number
	local spawns = map and map:FindFirstChild("Spawns")
	if spawns then
		local n = 0
		while n < #Config.Zones and spawns:FindFirstChild("Zone" .. (n + 1)) do
			n += 1
		end
		Formulas.builtZones = math.max(n, 1)
	end
	return Formulas.builtZones
end

function Formulas.zoneBuilt(index: number): boolean
	return index >= 1 and index <= Formulas.builtZones and Config.Zones[index] ~= nil
end

-- Which zone (1..n) a Z coordinate is in, 0 for the hub. Past the last built zone counts as
-- that zone (there is no ground beyond it).
function Formulas.zoneAt(z: number): number
	if z < 0 then
		return 0
	end
	return math.clamp(math.floor(z / Config.ZoneLength) + 1, 1, Formulas.builtZones)
end

-- Why zone `index` can't be unlocked yet, or nil if only coins stand in the way.
function Formulas.zoneBlocked(index: number, rebirths: number): string?
	local zone = Config.Zones[index]
	if not zone then
		return "Unknown zone"
	end
	if not Formulas.zoneBuilt(index) then
		return "Coming soon!"
	end
	if (zone.Rebirths or 0) > rebirths then
		return "Needs Rebirth " .. zone.Rebirths
	end
	return nil
end

-- Living props (snowmen fight back): flight time of a thrown snowball, who a hit catches,
-- and how much carried snow it knocks off.
function Formulas.livingFlight(distance: number): number
	return math.max(Config.Living.MinFlight, distance / Config.Living.ThrowSpeed)
end

-- dx/dz: player's offset from the landing point (throw) or from the yeti (stomp).
-- A stomp only catches players standing on the ground: jumping dodges it.
function Formulas.livingCatches(kind: any, dx: number, dz: number, grounded: boolean): boolean
	if kind.Attack == "stomp" and not grounded then
		return false
	end
	local reach = kind.Splash + 1.5
	return dx * dx + dz * dz <= reach * reach
end

function Formulas.livingLoss(kind: any, snow: number, zone: number?): number
	return math.floor(math.max(0, snow) * Formulas.livingLossShare(kind, zone))
end

local function regionOf(zone: number?): number
	local z = zone and Config.Zones[zone]
	return if z then z.Region or 1 else 1
end

-- Share of carried snow one hit takes: the kind's own, plus a little in later regions.
function Formulas.livingLossShare(kind: any, zone: number?): number
	return kind.SnowLoss + (Config.Living.RegionLoss[regionOf(zone)] or 0)
end

-- Seconds a living prop waits between attacks, after its region and any world event (rate).
function Formulas.livingEvery(kind: any, zone: number?, rate: number?): number
	local L = Config.Living
	return math.max(L.MinEvery, kind.Every * (L.RegionEvery[regionOf(zone)] or 1) / (rate or 1))
end

-- World events ---------------------------------------------------------------------------
-- The scheduled world event at unix time t: (id, start, finish), or nil between events.
function Formulas.worldEventAt(t: number): (string?, number, number)
	local W = Config.World
	local hour = math.floor(t / W.Cycle)
	local start = hour * W.Cycle
	if t - start >= W.Duration then
		return nil, start, start
	end
	return W.Rotation[(hour * W.Step) % #W.Rotation + 1], start, start + W.Duration
end

-- The next scheduled world event after t: (id, start).
function Formulas.nextWorldEvent(t: number): (string, number)
	local W = Config.World
	local hour = math.floor(t / W.Cycle) + 1
	return W.Rotation[(hour * W.Step) % #W.Rotation + 1], hour * W.Cycle
end

-- Eggs (docs/research-eggs.md). Each egg's pool is its Buddies in catalog order.
local eggs, pools = {}, {}
for _, egg in Config.Eggs do
	eggs[egg.Id] = egg
	pools[egg.Id] = {}
end
for _, row in Config.Buddies do
	table.insert(assert(pools[row.Egg], "Buddy in an unknown egg"), row)
end
function Formulas.egg(id: any): any
	return if type(id) == "string" then eggs[id] else nil
end
function Formulas.eggPool(id: string): { any }
	return pools[id] or {}
end

-- Hatch weights for one egg under a luck multiplier. Luck multiplies every Buddy that is Rare or
-- up AND rarer than the egg's lowest rarity; the rest stay (so luck still matters in eggs that
-- hold no Common or Uncommon). Returns the weights in pool order, their sum and the pool.
local rank = {}
for i, name in Config.Rarities do
	rank[name] = i
end
Formulas.rarityRank = rank
function Formulas.lucky(row: any, eggId: string?): boolean
	local lowest = math.huge
	for _, other in pools[eggId or row.Egg] or {} do
		lowest = math.min(lowest, rank[other.Rarity] or 1)
	end
	local r = rank[row.Rarity] or 1
	return r >= rank.Rare and r > lowest
end
function Formulas.hatchWeights(luck: number?, eggId: string?): ({ number }, number, { any })
	local pool = pools[eggId or "Basic"] or {}
	local weights, sum = {}, 0
	for i, row in pool do
		local w = row.Chance
		if (luck or 1) ~= 1 and Formulas.lucky(row, eggId or "Basic") then
			w *= luck or 1
		end
		weights[i] = w
		sum += w
	end
	return weights, sum, pool
end

-- Odds as text, e.g. "45%", "2.5%", "0.001%". Shown for every Buddy in the egg shop.
function Formulas.oddsText(weight: number, sum: number): string
	local pct = weight / sum * 100
	if pct >= 10 then
		return string.format("%.4g%%", pct)
	end
	-- Five significant digits, never scientific notation: "2.5%", "1.0989%", "0.0001%".
	local decimals = math.clamp(4 - math.floor(math.log10(math.max(pct, 1e-12))), 0, 14)
	local text = string.format("%." .. decimals .. "f", pct)
	if string.find(text, ".", 1, true) then
		text = string.gsub(string.gsub(text, "0+$", ""), "%.$", "")
	end
	return text .. "%"
end

-- Mutation chances for one hatch, best first: { { Id = "Aurora", Chance = 0.01 }, ... }. They add
-- up to at most 1; the rest is "no mutation". active = { Blizzard = true, LavaSnow = true, ... }
-- (what is running now), luck = the world event's luck (Aurora doubles under it), offer = an Egg
-- Cart offer: MutationWeights makes a mutation certain, AuroraChance raises Aurora's chance.
function Formulas.mutationOdds(active: any, luck: number?, offer: any?): { any }
	local out = {}
	if offer and offer.MutationWeights then
		local sum = 0
		for _, m in Config.Mutations do
			sum += offer.MutationWeights[m.Id] or 0
		end
		for i = #Config.Mutations, 1, -1 do
			local w = offer.MutationWeights[Config.Mutations[i].Id] or 0
			if w > 0 then
				table.insert(out, { Id = Config.Mutations[i].Id, Chance = w / sum })
			end
		end
		return out
	end
	for i = #Config.Mutations, 1, -1 do
		local m = Config.Mutations[i]
		local chance = if m.When == "Always" or (type(active) == "table" and active[m.When]) then m.Chance else 0
		if chance > 0 and m.LuckDoubles and (luck or 1) > 1 then
			chance *= 2
		end
		if offer and offer.AuroraChance and m.Id == "Aurora" then
			chance = math.max(chance, offer.AuroraChance)
		end
		if chance > 0 then
			table.insert(out, { Id = m.Id, Chance = chance })
		end
	end
	return out
end

-- Walk the odds with r in [0, 1): the mutation hatched, or nil. certain = the odds add up to 1
-- (a Frost-touched egg): rounding can never leave it without one.
function Formulas.pickMutation(odds: { any }, r: number, certain: boolean?): string?
	for _, o in odds do
		r -= o.Chance
		if r < 0 then
			return o.Id
		end
	end
	return if certain and #odds > 0 then odds[#odds].Id else nil
end

-- Egg Cart (Config.EggCart) ---------------------------------------------------------------
-- (a * b) mod 2^32 without losing precision in doubles.
local function mul32(a: number, b: number): number
	local lo, hi = bit32.band(a, 0xFFFF), bit32.rshift(a, 16)
	return ((hi * b) % 65536 * 65536 + lo * b) % 4294967296
end
-- A number in [0, 1) from (seed, k): plain integer maths, so every server and client agrees.
function Formulas.cartRandom(seed: number, k: number): number
	local h = bit32.bxor(mul32(seed % 4294967296, 0x9E3779B1), mul32(k % 4294967296, 0x85EBCA77))
	h = mul32(bit32.bxor(h, bit32.rshift(h, 16)), 0x85EBCA6B)
	h = mul32(bit32.bxor(h, bit32.rshift(h, 13)), 0xC2B2AE35)
	return bit32.bxor(h, bit32.rshift(h, 16)) / 4294967296
end

-- The restock running at unix time t: { Key, Seed, Start, End }. forced = an admin restock in
-- this server ({ Seed, Start, End }, /cart restock), which wins until it ends.
function Formulas.cartSlot(t: number, forced: any?): any
	if type(forced) == "table" and forced.Seed and t >= forced.Start and t < forced.End then
		return { Key = "F" .. forced.Seed, Seed = forced.Seed, Start = forced.Start, End = forced.End }
	end
	local every = Config.EggCart.Every
	local n = math.floor(t / every)
	return { Key = tostring(n), Seed = n, Start = n * every, End = (n + 1) * every }
end

-- The offers of one restock, worked out from its seed alone. Each offer is on a different egg.
-- { Index, Kind, Name, Egg, Price, Stock, Off?, Luck?, MutationWeights?, AuroraChance?, Rare? }
function Formulas.cartAt(seed: number): { any }
	local E = Config.EggCart
	local k = 0
	local function draw(): number
		k += 1
		return Formulas.cartRandom(seed, k)
	end
	local function pick(list: { any }, weight: (any) -> number): any
		local sum = 0
		for _, item in list do
			sum += weight(item)
		end
		local r = draw() * sum
		for _, item in list do
			r -= weight(item)
			if r < 0 then
				return item
			end
		end
		return list[#list]
	end
	local offers, used = {}, {}
	local rare = draw() < E.RareChance
	for i = 1, math.min(E.Offers, #Config.Eggs) do
		local kind = if rare and i == 1 then E.Rare else pick(E.Kinds, function(row) return row.Weight end)
		local egg = pick(Config.Eggs, function(row)
			return if used[row.Id] then 0 else E.EggWeights[row.Id] or 0
		end)
		used[egg.Id] = true
		local offer = {
			Index = i, Kind = kind.Kind, Name = kind.Name, Egg = egg.Id, Stock = kind.Stock, Luck = kind.Luck,
			MutationWeights = kind.MutationWeights, AuroraChance = kind.AuroraChance, Rare = kind == E.Rare or nil,
		}
		if kind.Off then
			offer.Off = kind.Off[math.floor(draw() * #kind.Off) + 1]
			offer.Price = math.floor(egg.Price * (100 - offer.Off) / 100)
		else
			offer.Price = math.floor(egg.Price * kind.PriceMult)
		end
		table.insert(offers, offer)
	end
	return offers
end

-- True once the egg's zone is unlocked (zones are kept through rebirths).
function Formulas.eggUnlocked(egg: any, zones: any): boolean
	return egg ~= nil and (egg.Zone <= 1 or (type(zones) == "table" and zones[tostring(egg.Zone)] == true))
end

return Formulas
