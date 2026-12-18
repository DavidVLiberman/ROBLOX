--!nonstrict
-- Snowball Smash Simulator: server entry point.
local Players = game:GetService("Players")

local Data = require(script.Parent.Data)
local Remotes = require(script.Parent.Remotes)
local Event = require(script.Parent.Event)
local Gameplay = require(script.Parent.Gameplay)
local Shop = require(script.Parent.Shop)
local Monetization = require(script.Parent.Monetization)
local Leaderboard = require(script.Parent.Leaderboard)
local Social = require(script.Parent.Social)
local Badges = require(script.Parent.Badges)
local Arenas = require(script.Parent.Arenas)
local Combat = require(script.Parent.Combat)
local Duels = require(script.Parent.Duels)
local FightEvent = require(script.Parent.FightEvent)
local Living = require(script.Parent.Living)
local Admin = require(script.Parent.Admin)
local WorldEvent = require(script.Parent.WorldEvent)
local Raid = require(script.Parent.Raid)
local EggChase = require(script.Parent.EggChase)
local Buddies = require(script.Parent.Buddies)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Formulas = require(game:GetService("ReplicatedStorage").Shared.Formulas)
local Format = require(game:GetService("ReplicatedStorage").Shared.Format)

-- The build bakes the village lighting. Alpine transitions each client independently.

-- Systems ------------------------------------------------------------------
Event.onStart = function(duration: number)
	for _, player in Players:GetPlayers() do
		local data = Data.get(player)
		if data then
			local gift = math.floor(Formulas.capacity(data.Levels.Capacity) * Config.Snowman.GiftCapacityFraction)
			data.Coins += gift
			Gameplay.markDirty(player)
			Badges.award(player, "WokeSnowman")
			Gameplay.notify(player, "THE GIANT SNOWMAN AWAKENS! x3 snow for " .. duration .. "s + " .. Format.short(gift) .. " coins gift! Hatch now for a chance at Frosted Buddies!", "event")
		end
	end
end
Event.init()
WorldEvent.init()
Buddies.luck = function()
	return WorldEvent.mult("Luck")
end
-- Mutations: Frosted during the Giant Snowman's blizzard, Molten in Lava Snow, Prismatic in
-- Rainbow Snow (Config.Mutations). Aurora can roll any time.
Buddies.events = function()
	local active = { Blizzard = Event.active() }
	local world = WorldEvent.current()
	if world ~= "" then
		active[world] = true
	end
	return active
end
-- An admin restock (/cart restock) reaches this server's clients through these attributes;
-- without one they work the stock out from the UTC clock.
Buddies.publishCart = function(forced)
	local storage = game:GetService("ReplicatedStorage")
	storage:SetAttribute("CartSeed", forced and forced.Seed or 0)
	storage:SetAttribute("CartStart", forced and forced.Start or 0)
	storage:SetAttribute("CartEnd", forced and forced.End or 0)
end
-- Coins can be bought with Robux, so coin eggs are paid random items under Roblox policy:
-- players whose policy restricts them can't buy eggs (free eggs still open). Asked once per
-- player; if Roblox can't answer, assume restricted for that try and ask again next time.
local PolicyService = game:GetService("PolicyService")
local paidRandomRestricted: { [Player]: boolean } = {}
Buddies.restricted = function(player: Player): boolean
	local known = paidRandomRestricted[player]
	if known == nil then
		local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
		if not ok or type(info) ~= "table" then
			return true
		end
		known = info.ArePaidRandomItemsRestricted ~= false
		if player.Parent then
			paidRandomRestricted[player] = known
		end
	end
	return known
end
Players.PlayerAdded:Connect(function(player) -- ask early so the first egg purchase doesn't wait
	task.spawn(Buddies.restricted, player)
end)
Gameplay.init()
Living.init()
Raid.init()
-- The Golden Snow Egg pays one free egg: the best one the deliverer has unlocked.
EggChase.grantPrize = function(player, data)
	local egg = Buddies.giveEgg(player, data, Buddies.bestEgg(data).Id, 1)
	return egg and ("+1 free " .. egg.Name .. "! Open it in Snow Buddies.") or nil
end
EggChase.init()
Shop.init()
Monetization.init()
Leaderboard.init()
Arenas.build()
Combat.init()
Shop.isFighting = Combat.isFighting
Duels.init()
FightEvent.init()
Admin.init()

local function onPlayerAdded(player: Player)
	local profile = Data.load(player)
	if profile == nil then
		if player.Parent then
			player:Kick("Snow servers are busy right now. Your progress is safe, please rejoin!")
		end
		return
	end
	if not player.Parent then
		Data.release(player)
		return
	end
	Gameplay.onPlayer(player)
	Shop.onPlayer(player)
	Monetization.onPlayer(player)
	Admin.onPlayer(player)
	Social.onPlayer(player)
	Badges.award(player, "Welcome")
	player:SetAttribute("Loaded", true)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayerAdded, p)
end

Players.PlayerRemoving:Connect(function(player)
	Gameplay.onLeave(player)
	Shop.onLeave(player)
	Social.onLeave(player)
	Badges.onLeave(player)
	paidRandomRestricted[player] = nil
	Data.release(player)
end)

local _ = Remotes
print(Config.GameName .. " server ready")
