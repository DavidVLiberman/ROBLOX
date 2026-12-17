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
