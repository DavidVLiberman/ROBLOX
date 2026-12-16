--!nonstrict
-- The crush count is the only source of globes. No balances or rolls come from clients.
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Buddies = {}
local rng = Random.new()
local catalog = {}
local total = 0
for _, row in Config.Buddies do
	assert(not catalog[row.Id] and row.Chance > 0 and row.Chance % 1 == 0, "Invalid Buddy catalog")
	catalog[row.Id] = row
	total += row.Chance
end
assert(total == 100, "Buddy odds must total 100%")

local function earned(smashed: number): number
	return math.max(0, 1 + math.floor((smashed - Config.FirstGlobe) / Config.GlobeInterval))
end

local function tierOf(b: any, id: string): number
	return math.clamp(math.floor(tonumber(b.Tier and b.Tier[id]) or 1), 1, #Config.BuddyTiers)
end
Buddies.tierOf = tierOf

local function publish(player: Player, b: any)
	player:SetAttribute("EquippedBuddies", table.concat(b.Equipped, ","))
	-- Tiers for the follower visuals: "Pip=2,Lumi=3" (only upgraded species are listed).
	local tiers = {}
	for _, row in Config.Buddies do
		local t = tierOf(b, row.Id)
		if t > 1 then
			table.insert(tiers, row.Id .. "=" .. t)
		end
	end
	player:SetAttribute("BuddyTiers", table.concat(tiers, ","))
end

-- Preserve existing saves and prevent duplicate, unknown or unowned slots granting bonuses.
function Buddies.onPlayer(player: Player, data: any)
	local b = data.Buddies
	if type(b.Tier) ~= "table" then
		b.Tier = {}
	end
	for id, t in b.Tier do
		if not catalog[id] or type(t) ~= "number" then
			b.Tier[id] = nil
		end
	end
	local equipped = {}
	for _, id in ipairs(b.Equipped) do
		if catalog[id] and (b.Owned[id] or 0) > 0 and not table.find(equipped, id) then
			table.insert(equipped, id)
			if #equipped == Config.BuddySlots then break end
		end
	end
	b.Equipped = equipped
	publish(player, b)
end

local CAPS = { Snow = Config.BuddyBonusCap, Coins = Config.BuddyBonusCap, Battle = Config.BuddyBattleCap, Speed = Config.BuddySpeedCap }
function Buddies.bonus(data: any, key: string): number
	local b = data.Buddies
	local sum = 0
	for _, id in b.Equipped do
		-- Tiers boost the battle stats only; Snow and Coins keep the tested economy.
		local mult = if key == "Battle" or key == "Speed" then Config.BuddyTiers[tierOf(b, id)].Mult else 1
		sum += catalog[id][key] * mult
	end
	return math.min(math.floor(sum * 10 + 0.5) / 10, CAPS[key])
end

-- Feed duplicates into a species to raise its tier for good (Normal -> Golden -> Rainbow).
function Buddies.craft(player: Player, data: any, id: any): (boolean, string?)
	local b = data.Buddies
	if type(id) ~= "string" or not catalog[id] or (b.Owned[id] or 0) <= 0 then
		return false, "Hatch that Buddy first!"
	end
	local tier = tierOf(b, id)
	local nextTier = Config.BuddyTiers[tier + 1]
	if not nextTier then
		return false, "Already at the top tier!"
	end
	local have = b.Owned[id] - 1 -- duplicates beyond the one being upgraded
	if have < nextTier.Cost then
		return false, "Need " .. (nextTier.Cost - have) .. " more " .. catalog[id].Name .. " duplicates"
	end
	b.Owned[id] -= nextTier.Cost
	b.Tier[id] = tier + 1
	publish(player, b)
	return true, nextTier.Name
end

function Buddies.snapshot(data: any)
	local b = data.Buddies
	local count = earned(data.Smashed)
	return {
		Owned = b.Owned,
		Equipped = b.Equipped,
		Hatched = b.Hatched,
		Ready = math.max(0, count - b.Hatched),
		Remaining = Config.FirstGlobe + count * Config.GlobeInterval - data.Smashed,
		Snow = Buddies.bonus(data, "Snow"),
		Coins = Buddies.bonus(data, "Coins"),
		Battle = Buddies.bonus(data, "Battle"),
		Speed = Buddies.bonus(data, "Speed"),
		Tier = b.Tier,
	}
end

function Buddies.hatch(player: Player, data: any): (boolean, string)
	local b = data.Buddies
	if b.Hatched >= earned(data.Smashed) then
		return false, "Smash more props to earn a snow globe!"
	end
	local roll = rng:NextInteger(1, total)
	for _, row in Config.Buddies do
		roll -= row.Chance
		if roll <= 0 then
			local id = row.Id
			b.Hatched += 1
			b.Owned[id] = (b.Owned[id] or 0) + 1
			if b.Owned[id] == 1 and #b.Equipped < Config.BuddySlots then
				table.insert(b.Equipped, id)
				publish(player, b)
			end
			return true, id
		end
	end
	error("Invalid Buddy odds")
end

function Buddies.setEquipped(player: Player, data: any, id: any, equip: boolean): (boolean, string?)
	local b = data.Buddies
	if type(id) ~= "string" or not catalog[id] or (b.Owned[id] or 0) <= 0 then
		return false, "Hatch that Buddy first!"
	end
	local slot = table.find(b.Equipped, id)
	if equip then
		if slot then return false, "Already equipped" end
		if #b.Equipped >= Config.BuddySlots then return false, "Remove a Buddy first!" end
		table.insert(b.Equipped, id)
	else
		if not slot then return false, "Already removed" end
		table.remove(b.Equipped, slot)
	end
	publish(player, b)
	return true
end

-- Only an explicit request may replace the team. Compare actual capped bonuses,
-- with the secondary bonus breaking ties, then keep the first catalog match.
function Buddies.bestTeam(player: Player, data: any, focus: any): (boolean, string?)
	if focus ~= "Snow" and focus ~= "Coins" then return false, "Choose snow or coins" end
	local b = data.Buddies
	local owned = {}
	for _, row in Config.Buddies do
		if (b.Owned[row.Id] or 0) > 0 then table.insert(owned, row) end
	end
	if #owned == 0 then return false, "Hatch a Buddy first!" end
	local size = math.min(#owned, Config.BuddySlots)
	local best, team = {}, {}
	local primary, secondary = -1, -1
	local other = if focus == "Snow" then "Coins" else "Snow"
	local function consider(start, a, c)
		if #team == size then
			a, c = math.min(a, Config.BuddyBonusCap), math.min(c, Config.BuddyBonusCap)
			if a > primary or (a == primary and c > secondary) then
				primary, secondary, best = a, c, table.clone(team)
			end
			return
		end
		for i = start, #owned - (size - #team) + 1 do
			local row = owned[i]
			table.insert(team, row.Id)
			consider(i + 1, a + row[focus], c + row[other])
			table.remove(team)
		end
	end
	consider(1, 0, 0)
	b.Equipped = best
	publish(player, b)
	return true
end

return Buddies
