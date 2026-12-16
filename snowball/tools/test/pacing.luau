-- Simulates a sensible player (no smashing, no purchases) to check the progression pacing.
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

local d = { Coins = 0, Snow = 0, Levels = { Capacity = 0, Power = 0, Speed = 0 }, Zones = { [1] = true }, Rebirths = 0 }
local t, events = 0, {}
local function mark(name)
	if not events[name] then
		events[name] = t
		print(string.format("%7.1f min (%4.0f s)  %s", t / 60, t, name))
	end
end
local SELL_TRIP = 12 -- seconds walking to a pad and back
while t < 4 * 3600 and d.Rebirths < 3 do
	local zone = 1
	for i = #Config.Zones, 1, -1 do
		if d.Zones[i] then zone = i break end
	end
	local cap = Formulas.capacity(d.Levels.Capacity)
	local rate = Formulas.rollRate(d.Levels.Power, zone, d.Rebirths, false, false, false)
	if not events["first sell"] then
		rate *= Config.FirstFillBoost -- matches Gameplay.rate: until the first sell
	end
	local fill = (cap - d.Snow) / rate
	t += math.max(fill, 1) + SELL_TRIP
	d.Coins += Formulas.sellValue(cap, false, false)
	d.Snow = 0
	mark("first sell")
	-- spend greedily
	local bought = true
	while bought do
		bought = false
		local nz = Config.Zones[zone + 1]
		if Formulas.rebirthCost(d.Rebirths) <= d.Coins and zone == #Config.Zones then
			d.Rebirths += 1
			mark("rebirth " .. d.Rebirths)
			d.Coins, d.Levels, d.Zones = 0, { Capacity = 0, Power = 0, Speed = 0 }, { [1] = true, [2] = true }
			break
		end
		if nz and d.Coins >= nz.Cost then
			d.Coins -= nz.Cost
			d.Zones[zone + 1] = true
			mark("unlock " .. nz.Name .. (d.Rebirths > 0 and (" (after rebirth " .. d.Rebirths .. ")") or ""))
			bought = true
		elseif not nz and d.Coins >= Formulas.rebirthCost(d.Rebirths) * 0.999 then
			-- handled above
		else
			-- save for the next zone once it is within 4 sells
			local saving = nz and nz.Cost <= 4 * Formulas.sellValue(cap, false, false)
			local best, bestCost = nil, math.huge
			for _, k in { "Capacity", "Power", "Speed" } do
				local lvl = d.Levels[k]
				local c = Formulas.upgradeCost(k, lvl)
				if k == "Speed" then c *= 3 end -- deprioritise
				if lvl < Config.Upgrades[k].Max and c < bestCost then best, bestCost = k, c end
			end
			if best and not saving then
				local real = Formulas.upgradeCost(best, d.Levels[best])
				if d.Coins >= real then
					d.Coins -= real
					d.Levels[best] += 1
					mark("first upgrade")
					bought = true
				end
			end
		end
	end
end
print(string.format("end at %.0f min: coins %.3g, cap lvl %d, pow lvl %d, cap %.3g, diameter %.1f", t / 60, d.Coins, d.Levels.Capacity, d.Levels.Power, Formulas.capacity(d.Levels.Capacity), Formulas.diameter(Formulas.capacity(d.Levels.Capacity))))

-- Regression limits for the no-purchases, no-smash baseline.
assert(events["first sell"] < 30, "First sale took 30 seconds or longer")
assert(events["unlock Pine Forest"] >= 240 and events["unlock Pine Forest"] <= 360, "Pine outside 4–6 minutes")
assert(math.abs(events["rebirth 1"] / 60 - 35) <= 3, "First rebirth outside 35 ± 3 minutes")
