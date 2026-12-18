--!nonstrict
-- Eggs and Buddies. Every roll and every charge happens here, on the server: clients only name
-- an egg and a count. Free eggs (the join egg, old snow globes) wait in Buddies.Eggs.
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Formulas = require(game:GetService("ReplicatedStorage").Shared.Formulas)
local Buddies = {}
local maxXP = Config.BuddyXP[#Config.BuddyXP]
local rng = Random.new()
local mutationRng = Random.new()
local catalog = {}
for _, egg in Config.Eggs do
	local sum = 0
	for _, row in Formulas.eggPool(egg.Id) do
		assert(not catalog[row.Id] and row.Chance > 0 and row.Chance % 1 == 0, "Invalid Buddy catalog")
		assert(string.match(row.Id, "^%w+$") and table.find(Config.Rarities, row.Rarity), "Invalid Buddy " .. row.Id)
		catalog[row.Id] = row
		sum += row.Chance
	end
	assert(sum == egg.Total and sum > 0, egg.Id .. " odds must total " .. egg.Total)
end
for _, row in Config.Buddies do
	assert(catalog[row.Id], "Buddy " .. row.Id .. " is in no egg")
end

-- Set by Main to the running world event's luck multiplier (1 = normal odds).
Buddies.luck = function(): number
	return 1
end
-- Set by Main: what can make a mutation right now, e.g. { Blizzard = true, LavaSnow = true }
-- (the Giant Snowman's blizzard and the running world event's id).
Buddies.events = function(): { [string]: boolean }
	return {}
end
-- One mutation roll per hatch, a number in [0, 1). Tests replace it.
Buddies.mutationRoll = function(): number
	return mutationRng:NextNumber()
end
-- Unix time for the Egg Cart (UTC, the same clock in every server). Tests replace it.
Buddies.clock = function(): number
	return os.time()
end
-- Set by Main: shares an admin restock (/cart restock) with this server's clients.
Buddies.publishCart = function(_forced: any) end
-- Set by Main: true when Roblox policy restricts paid random items for this player
-- (PolicyService ArePaidRandomItemsRestricted). Coins can be bought with Robux, so buying an egg
-- with coins is then refused. Free eggs still open.
Buddies.restricted = function(_player: Player): boolean
	return false
end

-- Snow globes an old save earned (one at FirstGlobe smashes, then every GlobeInterval). Only used
-- once per save, to turn the unopened ones into Basic eggs.
local function legacyGlobes(smashed: number): number
	return math.max(0, 1 + math.floor(((tonumber(smashed) or 0) - Config.FirstGlobe) / Config.GlobeInterval))
end

local function eggCount(b: any): number
	local n = 0
	for _, count in b.Eggs do
		n += count
	end
	return n
end

local function tierOf(b: any, id: string): number
	return math.clamp(math.floor(tonumber(b.Tier and b.Tier[id]) or 1), 1, #Config.BuddyTiers)
end
Buddies.tierOf = tierOf
function Buddies.row(id: string): any
	return catalog[id]
end

local function levelOf(b, id)
	return Formulas.buddyLevel(b.XP[id] or 0)
end

local function mutationOf(b: any, id: string): string?
	local m = b.Mutation and b.Mutation[id]
	return if Formulas.mutation(m) then m else nil
end
Buddies.mutationOf = mutationOf

local function publishLevels(player, b)
	local levels = {}
	for _, id in b.Equipped do
		table.insert(levels, id .. "=" .. levelOf(b, id))
	end
	player:SetAttribute("BuddyLevels", table.concat(levels, ","))
end

-- Called only from confirmed smashes and qualifying sales. No client action grants XP.
function Buddies.train(player, data, amount)
	local b = data.Buddies
	local message = nil
	for _, id in b.Equipped do
		local previous = levelOf(b, id)
		b.XP[id] = math.min(maxXP, (b.XP[id] or 0) + amount)
		local level = levelOf(b, id)
		if level > previous then
			message = (if message then message .. " · " else "") .. catalog[id].Name .. " Lv " .. level
		end
	end
	if message then publishLevels(player, b) end
	return message
end

local function publish(player: Player, b: any)
	publishLevels(player, b)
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
	-- Mutations of the equipped Buddies for the follower looks: "Pip=Molten,Lumi=Aurora".
	local mutated = {}
	for _, id in b.Equipped do
		local m = mutationOf(b, id)
		if m then
			table.insert(mutated, id .. "=" .. m)
		end
	end
	player:SetAttribute("BuddyMutations", table.concat(mutated, ","))
end

-- Preserve existing saves and prevent duplicate, unknown or unowned slots granting bonuses.
function Buddies.onPlayer(player: Player, data: any)
	local b = data.Buddies
	if type(b.Tier) ~= "table" then b.Tier = {} end
	if type(b.XP) ~= "table" then b.XP = {} end
	if type(b.Owned) ~= "table" then b.Owned = {} end
	if type(b.Equipped) ~= "table" then b.Equipped = {} end
	-- Best mutation per species ({ [id] = "Molten" }), a key added with mutations: old saves start
	-- empty, and unknown species or mutation names are dropped.
	if type(b.Mutation) ~= "table" then b.Mutation = {} end
	for id, m in b.Mutation do
		if not catalog[id] or not Formulas.mutation(m) then
			b.Mutation[id] = nil
		end
	end
	-- Egg Cart buys in the current restock: { Slot = key, Bought = { ["1"] = n } }.
	local cart = data.EggCart
	if type(cart) ~= "table" or type(cart.Slot) ~= "string" or type(cart.Bought) ~= "table" then
		data.EggCart = { Slot = "", Bought = {} }
	end
	b.Hatched = math.max(0, math.floor(tonumber(b.Hatched) or 0))
	-- Eggs waiting to be opened: { [eggId] = count }. Unknown or broken entries are dropped.
	if type(b.Eggs) ~= "table" then b.Eggs = {} end
	for id, n in b.Eggs do
		if not Formulas.egg(id) or type(n) ~= "number" or not (n >= 1 and n < math.huge) then
			b.Eggs[id] = nil
		else
			b.Eggs[id] = math.floor(n)
		end
	end
	-- One-time migrations, each behind its own new saved flag (old keys are never renamed):
	-- globes an old save had earned but not opened become Basic eggs (nothing is taken away;
	-- a new save has none), then every player gets one free Basic egg.
	if b.GlobesConverted ~= true then
		local unopened = legacyGlobes(data.Smashed) - b.Hatched
		if unopened > 0 then
			b.Eggs.Basic = (b.Eggs.Basic or 0) + unopened
		end
		b.GlobesConverted = true
	end
	if b.FreeEgg ~= true then
		b.Eggs.Basic = (b.Eggs.Basic or 0) + 1
		b.FreeEgg = true
	end
	for _, values in { b.XP, b.Tier } do
		local isXP = values == b.XP
		for id, value in values do
			if not catalog[id] or type(value) ~= "number" or not (math.abs(value) < math.huge) then
				values[id] = nil
			else
				values[id] = math.clamp(math.floor(value), if isXP then 0 else 1, if isXP then maxXP else #Config.BuddyTiers)
			end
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
local function stat(b, row, key)
	return Formulas.buddyStat(row, key, tierOf(b, row.Id), levelOf(b, row.Id), mutationOf(b, row.Id))
end

function Buddies.bonus(data: any, key: string): number
	local b = data.Buddies
	local sum = 0
	for _, id in b.Equipped do
		sum += stat(b, catalog[id], key)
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
	return {
		Owned = b.Owned,
		Equipped = b.Equipped,
		Hatched = b.Hatched,
		Eggs = b.Eggs,
		Ready = eggCount(b), -- free eggs waiting to be opened
		Snow = Buddies.bonus(data, "Snow"),
		Coins = Buddies.bonus(data, "Coins"),
		Battle = Buddies.bonus(data, "Battle"),
		Speed = Buddies.bonus(data, "Speed"),
		Tier = b.Tier,
		XP = b.XP,
		Mutation = b.Mutation,
		Cart = data.EggCart,
	}
end

local function roll(eggId: string, luck: number): any
	-- World-event luck multiplies the Rare-and-up weights (Formulas.hatchWeights). At normal luck
	-- the roll is a whole number from 1 to the egg's Total, so the odds are exact.
	local weights, sum, pool = Formulas.hatchWeights(luck, eggId)
	local r = if luck == 1 then rng:NextInteger(1, sum) else rng:NextNumber() * sum
	for i, row in pool do
		r -= weights[i]
		if r <= 0 or i == #pool then
			return row
		end
	end
	error("Invalid Buddy odds")
end

-- Open `count` eggs (1, or EggMulti.Count from EggMulti.Rebirths rebirths). Free eggs of that kind
-- are used first; the rest are bought with coins, which needs the egg's zone. Nothing changes
-- unless the whole request can be paid for. Returns the hatched Buddy ids in order.
-- Give free eggs to open later (prizes). Returns the egg row, or nil for an unknown id.
function Buddies.giveEgg(player: Player, data: any, eggId: string, n: number?): any
	local egg = Formulas.egg(eggId)
	if not egg then
		return nil
	end
	local b = data.Buddies
	b.Eggs[egg.Id] = (b.Eggs[egg.Id] or 0) + math.max(1, math.floor(n or 1))
	publish(player, b)
	return egg
end

-- The best egg this player has unlocked (the Golden Snow Egg prize).
function Buddies.bestEgg(data: any): any
	local best = Config.Eggs[1]
	for _, egg in Config.Eggs do
		if Formulas.eggUnlocked(egg, data.Zones) then
			best = egg
		end
	end
	return best
end

-- Keep the best mutation a species has hatched: a better one upgrades it, a worse one changes
-- nothing. Owned, Tier, XP and the team are never touched. Returns true if it changed.
function Buddies.mutate(player: Player?, data: any, id: string, mutation: string?): boolean
	local b = data.Buddies
	if not catalog[id] or not Formulas.mutation(mutation) then
		return false
	end
	local have = mutationOf(b, id)
	if have and Formulas.mutationRank[have] >= Formulas.mutationRank[mutation :: string] then
		return false
	end
	b.Mutation[id] = mutation
	if player then publish(player, b) end
	return true
end

-- Roll `count` Buddies from an egg that has already been paid for. opts (Egg Cart offers):
-- Luck multiplies the world luck, MutationWeights/AuroraChance change the mutation odds.
-- Returns the Buddy ids and, in the same order, the mutation each one rolled ("" for none).
local function open(player: Player, data: any, egg: any, count: number, opts: any?): ({ string }, { string })
	local b = data.Buddies
	local worldLuck = Buddies.luck()
	local luck = worldLuck * ((opts and opts.Luck) or 1)
	local odds = Formulas.mutationOdds(Buddies.events(), worldLuck, opts)
	local certain = opts ~= nil and opts.MutationWeights ~= nil
	local ids, mutated, changed = {}, {}, false
	for _ = 1, count do
		local id = roll(egg.Id, luck).Id
		b.Hatched += 1
		b.Owned[id] = (b.Owned[id] or 0) + 1
		if b.Owned[id] == 1 and #b.Equipped < Config.BuddySlots then
			table.insert(b.Equipped, id)
			changed = true
		end
		local mutation = Formulas.pickMutation(odds, Buddies.mutationRoll(), certain)
		if mutation and Buddies.mutate(nil, data, id, mutation) then
			changed = true
		end
		table.insert(ids, id)
		table.insert(mutated, mutation or "")
	end
	if changed then publish(player, b) end
	return ids, mutated
end

function Buddies.hatch(player: Player, data: any, eggId: any, count: any): (boolean, any, any)
	local b = data.Buddies
	local egg = Formulas.egg(eggId or "Basic")
	if not egg then
		return false, "Choose an egg"
	end
	count = if count == nil then 1 else count
	if count ~= 1 and count ~= Config.EggMulti.Count then
		return false, "Hatch 1 or " .. Config.EggMulti.Count .. " eggs"
	end
	if count > 1 and (data.Rebirths or 0) < Config.EggMulti.Rebirths then
		return false, "Hatch x" .. count .. " unlocks at Rebirth " .. Config.EggMulti.Rebirths
	end
	local free = math.min(count, b.Eggs[egg.Id] or 0)
	local paid = count - free
	if paid > 0 then
		if not Formulas.eggUnlocked(egg, data.Zones) then
			return false, "Unlock " .. Config.Zones[egg.Zone].Name .. " to buy the " .. egg.Name
		end
		if Buddies.restricted(player) then
			return false, if free > 0 then "Open your free eggs one at a time" else "Eggs can't be bought with coins here. Free eggs still open!"
		end
		-- The policy check can yield the first time: count the free eggs again afterwards.
		free = math.min(count, b.Eggs[egg.Id] or 0)
		paid = count - free
	end
	local cost = paid * egg.Price
	if (tonumber(data.Coins) or 0) < cost then
		return false, "Not enough coins"
	end
	data.Coins -= cost
	if free > 0 then
		b.Eggs[egg.Id] -= free
		if b.Eggs[egg.Id] <= 0 then b.Eggs[egg.Id] = nil end
	end
	local ids, mutated = open(player, data, egg, count)
	return true, ids, mutated
end

-- Egg Cart ---------------------------------------------------------------------------------
-- An admin restock in this server (/cart restock): { Seed, Start, End } or nil.
local forcedCart: any = nil
function Buddies.cart(): (any, { any })
	local slot = Formulas.cartSlot(Buddies.clock(), forcedCart)
	return slot, Formulas.cartAt(slot.Seed)
end

-- New stock in this server only, for a full restock period. Seeds above any UTC slot number.
function Buddies.restockCart(): any
	local now = Buddies.clock()
	local seed = math.max(now, (forcedCart and forcedCart.Seed or 0) + 1)
	forcedCart = { Seed = seed, Start = now, End = now + Config.EggCart.Every }
	Buddies.publishCart(forcedCart)
	return Buddies.cart()
end

-- Buy one egg from the cart and hatch it at once. request = { Slot = key, Offer = index }: the
-- slot must still be the running restock. Everything is checked before the coins are taken.
function Buddies.cartBuy(player: Player, data: any, request: any): (boolean, any, any)
	if type(request) ~= "table" or type(request.Slot) ~= "string" or type(request.Offer) ~= "number" then
		return false, "Choose an offer"
	end
	-- The policy check can yield the first time, so it comes before anything is read.
	if Buddies.restricted(player) then
		return false, "Eggs can't be bought with coins here. Free eggs still open!"
	end
	local slot, offers = Buddies.cart()
	if request.Slot ~= slot.Key then
		return false, "The Egg Cart just restocked! Take a look at the new eggs."
	end
	local offer = offers[request.Offer]
	if not offer then
		return false, "Choose an offer"
	end
	local egg = Formulas.egg(offer.Egg)
	if not Formulas.eggUnlocked(egg, data.Zones) then
		return false, "Unlock " .. Config.Zones[egg.Zone].Name .. " to buy the " .. egg.Name
	end
	local cart = data.EggCart
	if cart.Slot ~= slot.Key then
		cart.Slot, cart.Bought = slot.Key, {}
	end
	local key = tostring(offer.Index)
	local bought = tonumber(cart.Bought[key]) or 0
	if bought >= offer.Stock then
		return false, "Sold out! The cart restocks soon."
	end
	if (tonumber(data.Coins) or 0) < offer.Price then
		return false, "Not enough coins"
	end
	data.Coins -= offer.Price
	cart.Bought[key] = bought + 1
	local ids, mutated = open(player, data, egg, 1, offer)
	return true, ids, mutated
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
	if focus ~= "Snow" and focus ~= "Coins" and focus ~= "Battle" then return false, "Choose Snow, Coins or Battle" end
	local b = data.Buddies
	local owned = {}
	for _, row in Config.Buddies do
		if (b.Owned[row.Id] or 0) > 0 then table.insert(owned, row) end
	end
	if #owned == 0 then return false, "Hatch a Buddy first!" end
	local size = math.min(#owned, Config.BuddySlots)
	local best, team = {}, {}
	local primary, secondary = -1, -1
	local other = if focus == "Snow" then "Coins" elseif focus == "Battle" then "Speed" else "Snow"
	local function consider(start, a, c)
		if #team == size then
			a, c = math.min(a, CAPS[focus]), math.min(c, CAPS[other])
			if a > primary or (a == primary and c > secondary) then
				primary, secondary, best = a, c, table.clone(team)
			end
			return
		end
		for i = start, #owned - (size - #team) + 1 do
			local row = owned[i]
			table.insert(team, row.Id)
			consider(i + 1, a + stat(b, row, focus), c + stat(b, row, other))
			table.remove(team)
		end
	end
	consider(1, 0, 0)
	b.Equipped = best
	publish(player, b)
	return true
end

return Buddies
