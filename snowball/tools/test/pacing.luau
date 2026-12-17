-- No purchases. Compare two routes with the released five-zone curve. These are
-- deterministic scenarios, not predictions of any particular player's playtime.
-- Run from snowball/ with lune run tools/test/pacing.luau.
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local function load(path, env)
	return luau.load(fs.readFile("src/shared/" .. path .. ".luau"), { environment = env, injectGlobals = true })()
end
local Config = load("Config", { Color3 = roblox.Color3, Enum = roblox.Enum })
local Format = load("Format", {})
local F = load("Formulas", { require = function() return Config end, script = { Parent = { Config = true } } })

-- Released prices for the comparison run only. Both versions use the same
-- first five gates, roll rate, capacity curve, bonuses and rebirth threshold.
local function originalCost(key, level)
	local u = Config.Upgrades[key]
	return math.floor(u.BaseCost * u.Growth ^ level)
end

local function simulate(cost, active, goal, rebirths)
	local levels = { Capacity = 0, Power = 0, Speed = 0 }
	local zone = if rebirths == 0 then 1 else Config.ZonesKeptOnRebirth
	local time, coins, sales, boostEnd, giftIndex = 0, 0, 0, 0, 1
	local result = { unlock = {} }
	while time < 24 * 3600 do
		local cap = F.capacity(levels.Capacity)
		local rate = F.rollRate(levels.Power, zone, rebirths, false, time < boostEnd, false)
		if sales == 0 and rebirths == 0 then rate *= Config.FirstFillBoost end
		-- Baseline: roll only and allow 12 s to return to a pad. Active route:
		-- 6 s to a pad, claim session gifts, and assume smashes contribute
		-- 40% of each fill once the zone's first prop is in reach.
		local fill = cap
		if active and cap >= Config.FirstTargets[zone].Req then
			fill = math.max(0.6 * cap, Config.FirstTargets[zone].Req)
		end
		time += math.max(1, fill / rate) + (if active then 6 else 12)
		sales += 1
		result.firstSell = result.firstSell or time
		coins += F.sellValue(cap, false, false)
		local gift = Config.PlaytimeGifts[giftIndex]
		if active and gift and time >= 60 * gift.Minutes then
			coins += math.floor(cap * (gift.Coins or 0) * F.rebirthMult(rebirths))
			boostEnd = math.max(boostEnd, time) + 60 * (gift.BoostMinutes or 0)
			giftIndex += 1
		end

		-- Buy the cheapest upgrade (lower priority for speed) or unlock the
		-- next gate. Save for the next gate when it's within four full sales.
		while true do
			local gate = Config.Zones[zone + 1]
			local reached = if goal == "rebirth" then coins >= F.rebirthCost(rebirths)
				else zone == #Config.Zones and cap >= Config.FirstTargets[zone].Req * 10
			if reached then
				result.time, result.sales = time, sales
				return result
			end
			if gate and coins >= gate.Cost then
				coins -= gate.Cost
				zone += 1
				result.unlock[zone] = time
			elseif gate and gate.Cost <= 4 * cap then
				break
			else
				local best, price = nil, math.huge
				for _, key in Config.UpgradeOrder do
					local level = levels[key]
					local score = cost(key, level) * (if key == "Speed" then 3 else 1)
					if level < Config.Upgrades[key].Max and score < price then
						best, price = key, score
					end
				end
				if not best or coins < cost(best, levels[best]) then break end
				coins -= cost(best, levels[best])
				levels[best] += 1
			end
		end
	end
	error("Progress stalled on " .. goal .. " in " .. Config.Zones[zone].Name)
end

for _, active in { false, true } do
	local release = simulate(originalCost, active, "rebirth", 0)
	local first = simulate(F.upgradeCost, active, "rebirth", 0)
	local second = simulate(F.upgradeCost, active, "rebirth", 1)
	local endgame = simulate(F.upgradeCost, active, "endgame", 0)
	print(string.format("%s | 30M: %.1f -> %.1f min | 180M after rebirth: %.1f min | 2.5Qi smash: %.1f min (%d sales)",
		if active then "active" else "rolling", release.time / 60, first.time / 60, second.time / 60, endgame.time / 60, endgame.sales))
	for i = 2, #Config.Zones do
		print(string.format("%2d %18s %7s %6.1f min", i, Config.Zones[i].Name, Format.short(Config.Zones[i].Cost), endgame.unlock[i] / 60))
	end
end

