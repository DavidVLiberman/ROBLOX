--!nonstrict
-- Friends in the same server boost snow (co-play is a strong Roblox ranking signal),
-- and players who arrive from a Share Link / invite get a one-time welcome boost.
local Players = game:GetService("Players")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Data = require(script.Parent.Data)
local Gameplay = require(script.Parent.Gameplay)

local Social = {}

local friendCache: { [string]: boolean } = {}

local function pairKey(a: Player, b: Player): string
	local x, y = a.UserId, b.UserId
	if x > y then
		x, y = y, x
	end
	return x .. ":" .. y
end

local function areFriends(a: Player, b: Player): boolean
	local k = pairKey(a, b)
	local cached = friendCache[k]
	if cached ~= nil then
		return cached
	end
	local ok, res = pcall(a.IsFriendsWithAsync, a, b.UserId)
	local v = ok and res == true
	if ok then
		friendCache[k] = v
	end
	return v
end

local function recount()
	local list = Players:GetPlayers()
	for _, p in list do
		local n = 0
		for _, q in list do
			if q ~= p and areFriends(p, q) then
				n += 1
			end
		end
		local before = p:GetAttribute("FriendsHere") or 0
		p:SetAttribute("FriendsHere", n)
		if n > before then
			local pct = math.floor(math.min(n, Config.Friends.MaxFriends) * Config.Friends.BoostPerFriend * 100 + 0.5)
			Gameplay.notify(p, "👋 Friend joined! +" .. pct .. "% snow while you play together", "good")
		end
	end
end

function Social.onPlayer(player: Player)
	task.spawn(recount)
	-- Welcome boost for Share Link / invite joins (once per account).
	local ok, join = pcall(player.GetJoinData, player)
	local launch = ok and join and join.LaunchData
	local data = Data.get(player)
	if data and type(launch) == "string" and launch ~= "" and not data.WelcomeBoost then
		data.WelcomeBoost = true
		Gameplay.addBoost(data, Config.Friends.WelcomeBoostMinutes)
		Gameplay.markDirty(player)
		Gameplay.notify(player, "🎁 Welcome! 2x snow for " .. Config.Friends.WelcomeBoostMinutes .. " minutes", "good")
	end
end

function Social.onLeave(_player: Player)
	task.delay(1, recount)
end

return Social
