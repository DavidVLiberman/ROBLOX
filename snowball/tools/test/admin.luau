-- Admin commands: amount parsing, and only the owner (or Studio, or Config.Admin.UserIds) gets them.
-- Run from the game folder: lune run tools/test/admin.luau
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local env = { Color3 = roblox.Color3, Enum = roblox.Enum, math = math, string = string, table = table, tostring = tostring, tonumber = tonumber, setmetatable = setmetatable, pcall = pcall, type = type }
local Config = luau.load(fs.readFile("src/shared/Config.luau"), { debugName = "Config", environment = env })()
local function check(cond, msg)
	if not cond then
		error("FAIL: " .. msg)
	end
	print("ok  " .. msg)
end

local studio, creatorType, creatorId = false, roblox.Enum.CreatorType.User, 111
local stub = setmetatable({}, { __index = function() return function() end end })
local services = {
	RunService = { IsStudio = function() return studio end },
	Players = stub, ReplicatedStorage = { Shared = { Config = Config, Format = stub } }, TextChatService = stub,
}
local game = setmetatable({ GetService = function(_, name) return services[name] end }, {
	__index = function(_, k)
		if k == "CreatorType" then return creatorType elseif k == "CreatorId" then return creatorId end
		return nil
	end,
})
local aenv = setmetatable({
	game = game,
	Enum = roblox.Enum,
	script = { Parent = stub },
	require = function(m) return if m == Config then Config else stub end,
}, { __index = env })
local Admin = luau.load(fs.readFile("src/server/Admin.luau"), { debugName = "Admin", environment = aenv })()

local P = Admin.parseAmount
check(P("100") == 100 and P("1.5m") == 1.5e6 and P("2B") == 2e9 and P("3qa") == 3e15, "amounts with suffixes")
check(P("max") == 1e30 and P("inf") == 1e30, "max / inf")
check(P("-5k") == -5000, "negative amounts take coins away")
check(P("abc") == nil and P("5zz") == nil and P(nil) == nil, "junk is rejected")

local function player(id, rank)
	return { UserId = id, GetRankInGroup = function() return rank or 0 end }
end
check(Admin.isAdmin(player(111)), "the owner is an admin")
check(not Admin.isAdmin(player(222)), "another player is not")
studio = true
check(Admin.isAdmin(player(222)), "anyone in a Studio playtest is")
studio = false
table.insert(Config.Admin.UserIds, 333)
check(Admin.isAdmin(player(333)), "Config.Admin.UserIds are admins")
creatorType, creatorId = roblox.Enum.CreatorType.Group, 999
check(Admin.isAdmin(player(444, 255)) and not Admin.isAdmin(player(445, 254)), "group games: rank 255 only")

-- Teleporting other players is a visit (no saved unlock) and keeps them on the leaderboard;
-- giving them things does not.
do
	local saved = {}
	local function mkPlayer(name)
		local attrs = {}
		local p = { Name = name, DisplayName = name, UserId = #saved + 1, pivots = 0 }
		p.Character = { PivotTo = function() p.pivots += 1 end }
		function p:GetAttribute(k) return attrs[k] end
		function p:SetAttribute(k, v) attrs[k] = v end
		saved[p] = { Zones = { ["1"] = true }, Coins = 0, Buddies = { Eggs = {}, Owned = {}, Equipped = {}, Mutation = {} } }
		return p
	end
	local owner, friend = mkPlayer("Owner"), mkPlayer("Friend")
	local notes = {}
	local Data = { get = function(p) return saved[p] end }
	local Gameplay = {
		teleport = function(p) p.pivots += 1 end,
		notify = function(_, msg) table.insert(notes, msg) end,
		markDirty = function() end, shield = function() end,
		character = function(p) return p.Character, { Position = roblox.Vector3.new(0, 3, 2000) } end,
	}
	local Formulas = { builtZones = 20, zoneAt = function(z) return math.floor((z + 100) / 240) + 1 end,
		egg = function(id) return { Name = id .. " Egg" } end }
	local Format = { abbreviate = tostring }
	local restocks = 0
	local Buddies = { onPlayer = function() end, restockCart = function()
		restocks += 1
		return { Key = "F1" }, { { Name = "Sale", Egg = "Basic" }, { Name = "Lucky", Egg = "Rare" } }
	end }
	local parent = { Data = Data, Gameplay = Gameplay, Buddies = Buddies, Monetization = stub, Event = stub, FightEvent = stub }
	local mocks = { [Config] = true, [Data] = true, [Gameplay] = true, [Formulas] = true, [Format] = true, [Buddies] = true }
	services.Players = { GetPlayers = function() return { owner, friend } end }
	services.ReplicatedStorage = { Shared = { Config = Config, Format = Format, Formulas = Formulas } }
	local benv = setmetatable({
		game = game, Enum = roblox.Enum, Vector3 = roblox.Vector3, CFrame = roblox.CFrame, warn = function() end,
		script = { Parent = parent },
		require = function(m) return if mocks[m] then m else stub end,
	}, { __index = env })
	studio = true
	local A = luau.load(fs.readFile("src/server/Admin.luau"), { debugName = "Admin", environment = benv })()

	A.run(owner, "tp", { "6", "@Friend" })
	check(friend.pivots == 1 and not saved[friend].Zones["6"], "/tp 6 @Friend moves them without unlocking zone 6")
	check(friend:GetAttribute("AdminVisit") == 6, "...and gives a visit for this session")
	check(not saved[friend].AdminUsed and saved[owner].AdminUsed, "...and keeps them on the leaderboard (the admin is marked)")

	A.run(owner, "bring", { "@Friend" })
	check(friend.pivots == 2 and not saved[friend].AdminUsed, "/bring @Friend moves them, still on the leaderboard")
	check(friend:GetAttribute("AdminVisit") == 9, "...with a visit to the zone the admin stands in")

	A.run(owner, "goto", { "@Friend" })
	check(owner.pivots == 1, "/goto @Friend moves the admin")

	A.run(owner, "tp", { "4" })
	check(saved[owner].Zones["4"] == true, "/tp on yourself still unlocks the zone")

	A.run(owner, "eggs", { "secret", "5" })
	A.run(owner, "eggs", { "3" })
	A.run(owner, "globes", { "2" })
	A.run(owner, "eggs", { "nope", "2" })
	local eggs = saved[owner].Buddies.Eggs
	check(eggs.Secret == 5 and eggs.Basic == 5 and eggs.nope == nil, "/eggs secret 5, /eggs 3 and /globes 2 give free eggs")

	A.run(owner, "mutate", { "pip", "molten" })
	local ob = saved[owner].Buddies
	check(ob.Mutation.Pip == "Molten" and ob.Owned.Pip == 1 and table.find(ob.Equipped, "Pip") ~= nil, "/mutate pip molten gives a Molten Pip")
	A.run(owner, "mutate", { "pip", "aurora" })
	A.run(owner, "mutate", { "pip", "lava" })
	check(ob.Mutation.Pip == "Aurora", "/mutate sets any mutation; unknown names change nothing")
	A.run(owner, "mutate", { "pip", "none" })
	check(ob.Mutation.Pip == nil and ob.Owned.Pip == 1, "/mutate pip none clears it and keeps the Buddy")
	local notesBefore = #notes
	A.run(owner, "cart", { "restock" })
	check(restocks == 1 and string.find(notes[#notes], "Sale Basic Egg", 1, true) ~= nil and #notes == notesBefore + 1, "/cart restock restocks this server and lists the offers")
	A.run(owner, "cart", {})
	check(restocks == 1, "/cart alone only shows the usage")

	A.run(owner, "coins", { "1m", "@Friend" })
	check(saved[friend].AdminUsed == true, "giving coins to someone keeps them off the leaderboard")
end
