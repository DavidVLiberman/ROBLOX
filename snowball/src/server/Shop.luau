--!nonstrict
-- Every client request goes through here: upgrades, zones, rebirth, skins, codes, gifts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Format = require(Shared.Format)
local Data = require(script.Parent.Data)
local Buddies = require(script.Parent.Buddies)
local Quests = require(script.Parent.Quests)
local Badges = require(script.Parent.Badges)
local Codes = require(script.Parent.Codes)
local Remotes = require(script.Parent.Remotes)
local Gameplay = require(script.Parent.Gameplay)

local Shop = {}

local joinTime: { [Player]: number } = {}
local claimedGifts: { [Player]: { [number]: boolean } } = {}
local rate: { [Player]: { t: number, n: number } } = {}
local pvpToggled: { [Player]: number } = {}

local function grantCoinsAndBoost(player: Player, data: any, reward: any): string
	local parts = {}
	if reward.Coins then
		local coins = math.floor(Gameplay.capacity(data) * reward.Coins * Formulas.rebirthMult(data.Rebirths))
		data.Coins += coins
		table.insert(parts, "+" .. Format.short(coins) .. " coins")
	end
	if reward.BoostMinutes then
		Gameplay.addBoost(data, reward.BoostMinutes)
		table.insert(parts, reward.BoostMinutes .. " min 2x Snow")
	end
	if reward.Skin and not data.Skins[reward.Skin] then
		data.Skins[reward.Skin] = true
		table.insert(parts, reward.Skin .. " ball skin")
	end
	Gameplay.markDirty(player)
	return table.concat(parts, ", ")
end
Shop.grant = grantCoinsAndBoost

local function skinUsable(player: Player, data: any, skin: any): boolean
	if skin.Rebirths and data.Rebirths >= skin.Rebirths then
		return true
	end
	if skin.Pass and Gameplay.hasPass(player, skin.Pass) then
		return true
	end
	return data.Skins[skin.Id] == true
end

local actions: { [string]: (Player, any, any) -> (boolean, any, any) } = {}

-- After a hatch: save, refresh speed, and announce very rare Buddies and Aurora mutations to
-- everyone in the server. ids and mutated come from Buddies.hatch / Buddies.cartBuy.
local function hatched(player: Player, ids: { string }, mutated: { string })
	Gameplay.markDirty(player)
	Gameplay.applyWalkSpeed(player)
	Badges.award(player, "FirstBuddy")
	for i, id in ids do
		local row = Buddies.row(id)
		local mutation = Formulas.mutation(mutated[i])
		if mutation and Config.AnnounceMutation[mutation.Id] then
			Remotes.Notify:FireAllClients(("%s hatched %s %s, a %s Buddy!"):format(player.DisplayName, string.upper(mutation.Name), row.Name, string.upper(row.Rarity)), "hatch:" .. mutation.Id)
		elseif Config.AnnounceRarity[row.Rarity] then
			Remotes.Notify:FireAllClients(("%s hatched %s%s, a %s Buddy!"):format(player.DisplayName, if mutation then mutation.Name .. " " else "", row.Name, string.upper(row.Rarity)), "hatch:" .. row.Rarity)
		end
	end
end

-- request = { Egg = "Rare", Count = 1 or 3 } (a bare egg id or nothing opens one Basic egg).
-- The server checks the unlock, the coins and the count, charges and rolls (Buddies.hatch).
-- Replies true, the Buddy ids, and the mutation each one rolled ("" for none).
actions.hatch = function(player, data, request)
	local eggId, count = request, 1
	if type(request) == "table" then
		eggId, count = request.Egg, request.Count
	end
	local ok, result, mutated = Buddies.hatch(player, data, eggId, count)
	if ok then
		hatched(player, result, mutated)
	end
	return ok, result, mutated
end

-- request = { Slot = restock key, Offer = index }: buy one egg from the Egg Cart, hatched at once.
actions.cartBuy = function(player, data, request)
	local ok, result, mutated = Buddies.cartBuy(player, data, request)
	if ok then
		hatched(player, result, mutated)
	end
	return ok, result, mutated
end

actions.bestTeam = function(player, data, focus)
	local ok, message = Buddies.bestTeam(player, data, focus)
	if ok then
		Gameplay.markDirty(player)
		Gameplay.applyWalkSpeed(player)
	end
	return ok, message
end

actions.craftBuddy = function(player, data, id)
	local ok, result = Buddies.craft(player, data, id)
	if ok then
		Gameplay.markDirty(player)
		Gameplay.applyWalkSpeed(player)
	end
	return ok, result
end

actions.equipBuddy = function(player, data, id)
	local ok, message = Buddies.setEquipped(player, data, id, true)
	if ok then
		Gameplay.markDirty(player)
		Gameplay.applyWalkSpeed(player)
	end
	return ok, message
end

actions.unequipBuddy = function(player, data, id)
	local ok, message = Buddies.setEquipped(player, data, id, false)
	if ok then
		Gameplay.markDirty(player)
		Gameplay.applyWalkSpeed(player)
	end
	return ok, message
end

actions.quest = function(player, data, request)
	Quests.roll(data)
	if type(request) ~= "table" or request.Day ~= data.Quests.Day then
		Gameplay.markDirty(player)
		return false, "Quests refreshed. Check today’s goals!"
	end
	local ok, message = Quests.claim(data, request.Id)
	if not ok then
		return false, message
	end
	-- A fixed share of capacity. Streak and pass multipliers do not apply.
	local coins = math.floor(Gameplay.capacity(data) * Config.QuestReward)
	data.Coins += coins
	Gameplay.markDirty(player)
	return true, "Quest reward: +" .. Format.short(coins) .. " coins"
end

actions.upgrade = function(player, data, name)
	local u = Config.Upgrades[name]
	if not u then
		return false, "Unknown upgrade"
	end
	local level = data.Levels[name] or 0
	if level >= u.Max then
		return false, "Maxed out!"
	end
	if level >= Formulas.upgradeMax(name, data.Zones) then
		local nextZone = Config.Zones[Formulas.highestZone(data.Zones) + 1]
		return false, if nextZone then "Unlock " .. nextZone.Name .. " to raise the cap" else "Maxed out!"
	end
	local cost = Formulas.upgradeCost(name, level)
	if data.Coins < cost then
		return false, "Need " .. Format.short(cost - data.Coins) .. " more coins"
	end
	data.Coins -= cost
	data.Levels[name] = level + 1
	if data.Tutorial < 3 then
		data.Tutorial = 3
	end
	if name == "Speed" then
		Gameplay.applyWalkSpeed(player)
	end
	Gameplay.markDirty(player)
	return true, u.Name .. " → level " .. (level + 1)
end

actions.unlockZone = function(player, data, index)
	index = tonumber(index) or 0
	local zone = Config.Zones[index]
	if not zone then
		return false, "Unknown zone"
	end
	local key = tostring(index)
	if data.Zones[key] then
		return false, "Already unlocked"
	end
	if not data.Zones[tostring(index - 1)] then
		return false, "Unlock the previous zone first"
	end
	-- Not built in the map yet, or needs more rebirths.
	local blocked = Formulas.zoneBlocked(index, data.Rebirths)
	if blocked then
		return false, if blocked == "Coming soon!" then zone.Name .. " is coming soon!" else blocked .. " to unlock " .. zone.Name
	end
	if data.Coins < zone.Cost then
		return false, "Need " .. Format.short(zone.Cost - data.Coins) .. " more coins"
	end
	data.Coins -= zone.Cost
	data.Zones[key] = true
	Gameplay.markDirty(player)
	Gameplay.teleport(player, index)
	Remotes.Effect:FireAllClients("zone", player, index)
	Badges.award(player, "Zone" .. index)
	return true, "Unlocked " .. zone.Name .. "! (x" .. zone.Mult .. " snow)"
end

actions.teleport = function(player, data, index)
	index = tonumber(index) or 0
	if player:GetAttribute("CarryingEgg") then
		return false, "You're carrying the Golden Snow Egg: walk it to a sell pad!"
	end
	if index ~= 0 and not data.Zones[tostring(index)] then
		return false, "Zone is locked"
	end
	if index ~= 0 and not Formulas.zoneBuilt(index) then
		return false, "That zone is coming soon!"
	end
	Gameplay.teleport(player, index)
	return true
end

actions.rebirth = function(player, data)
	local cost = Formulas.rebirthCost(data.Rebirths)
	if data.Coins < cost then
		return false, "Need " .. Format.short(cost - data.Coins) .. " more coins"
	end
	-- Rebirth keeps every zone and Fast Boots; coins, snow, Bigger Ball and Roll Power reset.
	data.Rebirths += 1
	data.Coins = 0
	data.Snow = 0
	data.Levels.Capacity = 0
	data.Levels.Power = 0
	Gameplay.markDirty(player)
	Gameplay.applyWalkSpeed(player)
	Gameplay.teleport(player, 0)
	Remotes.Effect:FireAllClients("rebirth", player, data.Rebirths)
	Badges.award(player, "FirstRebirth")
	return true, "REBIRTH " .. data.Rebirths .. "! Snow and coins are now x" .. Formulas.rebirthMult(data.Rebirths)
end

actions.equipSkin = function(player, data, id)
	for _, skin in Config.Skins do
		if skin.Id == id then
			if not skinUsable(player, data, skin) then
				return false, "Locked"
			end
			data.Skin = id
			Gameplay.applySkin(player)
			Gameplay.markDirty(player)
			return true, "Equipped " .. skin.Name
		end
	end
	return false, "Unknown skin"
end

actions.redeem = function(player, data, code)
	if type(code) ~= "string" or #code > 30 then
		return false, "Invalid code"
	end
	code = string.upper((code:gsub("%s", "")))
	local reward = Codes[code]
	if not reward then
		return false, "That code doesn't exist (yet!)"
	end
	if data.Codes[code] then
		return false, "Already redeemed"
	end
	data.Codes[code] = true
	return true, "Code redeemed: " .. grantCoinsAndBoost(player, data, reward)
end

actions.daily = function(player, data)
	local now = os.time()
	local wait = Config.Daily.CooldownHours * 3600 - (now - data.LastDaily)
	if wait > 0 then
		return false, "Come back in " .. Format.time(wait)
	end
	data.DailyDay = data.DailyDay % #Config.Daily.Rewards + 1
	data.LastDaily = now
	local reward = Config.Daily.Rewards[data.DailyDay]
	return true, "Day " .. data.DailyDay .. " reward: " .. grantCoinsAndBoost(player, data, reward)
end

actions.playtime = function(player, data, index)
	index = tonumber(index) or 0
	local gift = Config.PlaytimeGifts[index]
	if not gift then
		return false, "Unknown gift"
	end
	local claimed = claimedGifts[player]
	if claimed[index] then
		return false, "Already claimed"
	end
	local minutes = (os.clock() - joinTime[player]) / 60
	if minutes < gift.Minutes then
		return false, "Not ready yet"
	end
	claimed[index] = true
	return true, "Gift: " .. grantCoinsAndBoost(player, data, gift)
end

actions.sell = function(player, data)
	if not (Gameplay.hasPass(player, "AutoSell") or Gameplay.hasPass(player, "VIP")) then
		return false, "Get Auto Sell or VIP to sell from anywhere"
	end
	return Gameplay.sell(player), nil
end

actions.tutorial = function(player, data, step)
	step = tonumber(step) or 0
	if step > data.Tutorial and step <= 4 then
		data.Tutorial = step
		Gameplay.markDirty(player)
	end
	return true
end

actions.settings = function(player, data, s)
	if type(s) ~= "table" then
		return false
	end
	for _, k in { "Music", "Sfx", "LowGfx", "OtherBalls", "SkipHatch" } do
		if type(s[k]) == "boolean" then
			data.Settings[k] = s[k]
		end
	end
	return true
end

actions.pvp = function(player, data, on)
	if type(on) ~= "boolean" or on == data.PvP then
		return false
	end
	local wait = Config.PvP.ToggleCooldown - (os.clock() - (pvpToggled[player] or -math.huge))
	if wait > 0 then
		return false, "You can switch Avalanche mode again in " .. math.ceil(wait) .. "s"
	end
	pvpToggled[player] = os.clock()
	data.PvP = on
	if on then Gameplay.shield(player) end
	Gameplay.markDirty(player)
	return true, if on
		then "Avalanche ON: +" .. math.floor(Config.PvP.OptInBonus * 100) .. "% snow in Avalanche zones. Big balls can flatten you!"
		else "Avalanche OFF: nobody can flatten you, and you can't flatten anyone"
end

actions.giftTimes = function(player, data)
	local claimed = {}
	for i in claimedGifts[player] do
		table.insert(claimed, i)
	end
	return true, (os.clock() - joinTime[player]) :: any, claimed :: any
end

-- Other systems (duels, the fight event) add their own actions here.
function Shop.register(name: string, handler: (Player, any, any) -> (boolean, string?))
	actions[name] = handler
end

-- Actions that would pull you out of a snowball fight (set by Main once Combat exists).
local FIGHT_BLOCKED = {
	teleport = true, unlockZone = true, rebirth = true, sell = true, hatch = true, cartBuy = true, upgrade = true,
	craftBuddy = true, equipBuddy = true, unequipBuddy = true, bestTeam = true, pvp = true,
}
Shop.isFighting = nil :: ((Player) -> boolean)?

function Shop.onPlayer(player: Player)
	joinTime[player] = os.clock()
	claimedGifts[player] = {}
end

function Shop.onLeave(player: Player)
	joinTime[player] = nil
	claimedGifts[player] = nil
	rate[player] = nil
	pvpToggled[player] = nil
end

function Shop.init()
	Remotes.Action.OnServerInvoke = function(player: Player, action: any, arg: any): any
		-- simple rate limit: 12 requests/second
		local r = rate[player]
		local now = os.clock()
		if not r or now - r.t > 1 then
			r = { t = now, n = 0 }
			rate[player] = r
		end
		r.n += 1
		if r.n > 12 then
			return false, "Slow down!"
		end
		local handler = type(action) == "string" and actions[action]
		local data = Data.get(player)
		if not handler or not data or not joinTime[player] then
			return false, "Not ready"
		end
		if FIGHT_BLOCKED[action] and Shop.isFighting and Shop.isFighting(player) then
			return false, "Finish your snowball fight first!"
		end
		local ok, a, b, c = pcall(handler, player, data, arg)
		if not ok then
			warn("[Shop]", action, a)
			return false, "Something went wrong"
		end
		return a, b, c
	end
end

return Shop
