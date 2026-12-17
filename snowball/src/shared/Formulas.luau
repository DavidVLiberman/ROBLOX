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

function Formulas.upgradeCost(name: string, level: number): number
	local u = Config.Upgrades[name]
	local cost = u.BaseCost * u.Growth ^ level
	if u.MaxSales then
		local ramp = Config.UpgradeRamp
		cost *= ramp.Growth ^ math.max(0, level - ramp.Start)
		-- Use the capacity at this upgrade's level, independent of purchase order.
		cost = math.min(cost, u.MaxSales * Formulas.capacity(level))
	end
	return math.floor(cost)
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

function Formulas.rebirthCost(rebirths: number): number
	return math.floor(Config.Rebirth.BaseCost * Config.Rebirth.Growth ^ rebirths)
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

function Formulas.sellValue(snow: number, doubleCoins: boolean, vip: boolean, buddyPercent: number?): number
	local v = snow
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

-- Apply the tier to the base stat, then the earned level bonus. Keep income unchanged.
function Formulas.buddyStat(row: any, key: string, tier: number, level: number): number
	if key ~= "Battle" and key ~= "Speed" then return row[key] end
	local bonus = (level - 1) * (if key == "Battle" then 1 else 0.1)
	return row[key] * Config.BuddyTiers[tier].Mult + bonus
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

-- Which zone (1..n) a Z coordinate is in, 0 for the hub.
function Formulas.zoneAt(z: number): number
	if z < 0 then
		return 0
	end
	return math.clamp(math.floor(z / Config.ZoneLength) + 1, 1, #Config.Zones)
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

function Formulas.livingLoss(kind: any, snow: number): number
	return math.floor(math.max(0, snow) * kind.SnowLoss)
end

return Formulas
