--!nonstrict
-- Owner-only chat commands for testing: "/coins 1m", "/zones", "/buddy all rainbow"...
-- Type /cmds in chat for the list. Commands never show in chat and are hidden from autocomplete.
--
-- Who can use them (checked on the server for every command, never trusted from a client):
--   * the game's owner (the user who owns the place, or rank 255 in the owning group),
--   * anyone listed in Config.Admin.UserIds,
--   * anyone in a Studio playtest.
-- Anyone who uses a command is kept off the global leaderboard (data.AdminUsed), so test coins
-- never show up as a real record.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Data = require(script.Parent.Data)
local Gameplay = require(script.Parent.Gameplay)
local Buddies = require(script.Parent.Buddies)
local Monetization = require(script.Parent.Monetization)
local Event = require(script.Parent.Event)
local FightEvent = require(script.Parent.FightEvent)
local WorldEvent = require(script.Parent.WorldEvent)
local Raid = require(script.Parent.Raid)
local EggChase = require(script.Parent.EggChase)

local Admin = {}

-- "1.5m" -> 1500000, "max"/"inf" -> a huge number. Shared with tools/test/admin.luau.
local SUFFIX = { k = 1e3, m = 1e6, b = 1e9, t = 1e12, qa = 1e15, qi = 1e18, sx = 1e21, sp = 1e24, oc = 1e27, no = 1e30, dc = 1e33 }
function Admin.parseAmount(s: string?): number?
	if not s then
		return nil
	end
	s = string.lower(s)
	if s == "max" or s == "inf" then
		return 1e30
	end
	local num, suffix = string.match(s, "^(%-?[%d%.]+)(%a*)$")
	local n = tonumber(num)
	if not n then
		return nil
	end
	if suffix ~= "" then
		local mult = SUFFIX[suffix]
		if not mult then
			return nil
		end
		n *= mult
	end
	return n
end

local function isAdmin(player: Player): boolean
	if RunService:IsStudio() then
		return true
	end
	if table.find(Config.Admin.UserIds, player.UserId) then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User then
		return player.UserId == game.CreatorId
	end
	local ok, rank = pcall(player.GetRankInGroup, player, game.CreatorId)
	return ok and rank >= Config.Admin.GroupRank
end
Admin.isAdmin = isAdmin

local function findBuddy(name: string): any
	name = string.lower(name)
	for _, row in Config.Buddies do
		if string.lower(row.Id) == name or string.lower(row.Name or row.Id) == name then
			return row
		end
	end
	return nil
end

local function findPass(name: string): string?
	name = string.lower(name)
	for key in Config.GamePasses do
		if string.lower(key) == name then
			return key
		end
	end
	return nil
end

-- Only zones the map has ground for (Config can list zones that aren't built yet).
local function zoneCount(): number
	return Formulas.builtZones
end

type Ctx = { player: Player, by: Player, data: any, args: { string } }
type Command = { usage: string, help: string, run: (ctx: Ctx) -> string?, moveOnly: boolean? }

local commands: { [string]: Command } = {}
local order: { string } = {}
local function command(name: string, usage: string, help: string, run: (ctx: Ctx) -> string?)
	commands[name] = { usage = usage, help = help, run = run }
	table.insert(order, name)
end

-- Moving someone into a zone they haven't unlocked gives them a visit for this server session
-- (the AdminVisit attribute, read by the gate check in Gameplay): nothing is saved, and they stay
-- on the leaderboard.
local function allowVisit(player: Player, zone: number)
	if zone >= 1 then
		local data = Data.get(player)
		if data and not data.Zones[tostring(zone)] then
			player:SetAttribute("AdminVisit", math.max(player:GetAttribute("AdminVisit") or 0, zone))
		end
	end
end

local function moveTo(player: Player, cf: CFrame)
	local char = player.Character
	if char then
		allowVisit(player, Formulas.zoneAt(cf.Position.Z))
		char:PivotTo(cf)
		Gameplay.shield(player)
	end
end

command("coins", "/coins 1m", "add coins (k, m, b, t, qa... or max)", function(c)
	local n = Admin.parseAmount(c.args[1])
	if not n then
		return "Usage: /coins 1m"
	end
	c.data.Coins = math.max(0, c.data.Coins + n)
	return "Coins: " .. Format.short(c.data.Coins)
end)

command("snow", "/snow max", "fill your snowball (up to its capacity)", function(c)
	local n = Admin.parseAmount(c.args[1] or "max") or 1e30
	Gameplay.addSnow(c.player, c.data, n)
	Gameplay.refreshBall(c.player)
	return "Snow: " .. Format.short(c.data.Snow)
end)

command("rebirth", "/rebirth 5", "add rebirths", function(c)
	local n = math.floor(Admin.parseAmount(c.args[1] or "1") or 1)
	c.data.Rebirths = math.max(0, c.data.Rebirths + n)
	return "Rebirths: " .. c.data.Rebirths
end)

command("upgrade", "/upgrade all max", "raise Capacity, Power, Speed or all (levels or max)", function(c)
	local which = string.lower(c.args[1] or "all")
	local amount = c.args[2] or "max"
	local done = {}
	for _, key in Config.UpgradeOrder do
		if which == "all" or string.lower(key) == which then
			local lvl = c.data.Levels[key] or 0
			local top = Formulas.upgradeMax(key, c.data.Zones) -- the cap for the zones you have
			local add = Admin.parseAmount(amount) or top
			c.data.Levels[key] = math.clamp(math.floor(lvl + add), 0, math.max(top, lvl))
			table.insert(done, key .. " " .. c.data.Levels[key])
		end
	end
	if #done == 0 then
		return "Usage: /upgrade Capacity|Power|Speed|all [levels|max]"
	end
	Gameplay.applyWalkSpeed(c.player)
	return "Levels: " .. table.concat(done, ", ")
end)

command("zones", "/zones", "unlock every zone", function(c)
	for i = 1, zoneCount() do
		c.data.Zones[tostring(i)] = true
	end
	return "All " .. zoneCount() .. " zones unlocked"
end)

command("tp", "/tp 5", "teleport to a zone (0 = hub)", function(c)
	local arg = c.args[1] and string.lower(c.args[1])
	local z = if arg == "hub" then 0 else math.clamp(math.floor(tonumber(arg) or 1), 0, zoneCount())
	local where = if z == 0 then "the hub" else Config.Zones[z].Name
	if c.player ~= c.by then
		-- Someone else: a visit, not an unlock.
		allowVisit(c.player, z)
		Gameplay.teleport(c.player, z)
		Gameplay.notify(c.player, "You were teleported to " .. where, "info")
		return "Sent to " .. where
	end
	if z >= 1 then
		c.data.Zones[tostring(z)] = true
	end
	Gameplay.teleport(c.player, z)
	return "Teleported to " .. where
end)
commands.tp.moveOnly = true

command("bring", "/bring @Name", "bring players to you (@all = everyone)", function(c)
	if c.player == c.by then
		return "Usage: /bring @Name or /bring @all"
	end
	local _, hrp = Gameplay.character(c.by)
	if not hrp then
		return "You have no character"
	end
	local offset = Vector3.new(math.random(-6, 6), 0, math.random(-6, 6))
	moveTo(c.player, CFrame.new(hrp.Position + offset + Vector3.new(0, 1, 0)))
	Gameplay.notify(c.player, c.by.DisplayName .. " brought you to them", "info")
	return "Brought"
end)
commands.bring.moveOnly = true

command("goto", "/goto @Name", "teleport yourself to a player", function(c)
	if c.player == c.by then
		return "Usage: /goto @Name"
	end
	local _, hrp = Gameplay.character(c.player)
	if not hrp then
		return "They have no character"
	end
	moveTo(c.by, CFrame.new(hrp.Position + Vector3.new(0, 1, 4)))
	return "Went to them"
end)
commands["goto"].moveOnly = true

command("skins", "/skins", "own every ball skin", function(c)
	for _, skin in Config.Skins do
		c.data.Skins[skin.Id] = true
	end
	return "All skins owned (pick one in Skins)"
end)

command("buddy", "/buddy all rainbow max", "give a Buddy (or all): normal|golden|rainbow, max = max level", function(c)
	local which = string.lower(c.args[1] or "all")
	local tierName = string.lower(c.args[2] or "normal")
	local tier = 1
	for i, t in Config.BuddyTiers do
		if string.lower(t.Name) == tierName then
			tier = i
		end
	end
	local maxLevel = string.lower(c.args[3] or "") == "max" or string.lower(c.args[2] or "") == "max"
	local rows = {}
	if which == "all" then
		rows = Config.Buddies
	else
		local row = findBuddy(which)
		if not row then
			local names = {}
			for _, r in Config.Buddies do
				table.insert(names, r.Id)
			end
			return "Unknown Buddy. Try: all, " .. table.concat(names, ", ")
		end
		rows = { row }
	end
	local b = c.data.Buddies
	for _, row in rows do
		b.Owned[row.Id] = math.max(b.Owned[row.Id] or 0, 1)
		b.Tier[row.Id] = math.max(b.Tier[row.Id] or 1, tier)
		if maxLevel then
			b.XP[row.Id] = Config.BuddyXP[#Config.BuddyXP]
		end
		if #b.Equipped < Config.BuddySlots and not table.find(b.Equipped, row.Id) then
			table.insert(b.Equipped, row.Id)
		end
	end
	Buddies.onPlayer(c.player, c.data) -- re-checks and republishes the team
	Gameplay.applyWalkSpeed(c.player)
	return ("Gave %d Buddy species (%s%s)"):format(#rows, Config.BuddyTiers[tier].Name, if maxLevel then ", max level" else "")
end)

-- Set a Buddy's mutation for testing (gives the Buddy if needed). "none" clears it.
command("mutate", "/mutate pip molten", "set a Buddy's mutation (frosted, molten, prismatic, aurora or none; all = every owned Buddy)", function(c)
	local which, want = string.lower(c.args[1] or ""), string.lower(c.args[2] or "")
	local mutation = nil
	for _, m in Config.Mutations do
		if string.lower(m.Id) == want then
			mutation = m.Id
		end
	end
	if not mutation and want ~= "none" then
		local names = {}
		for _, m in Config.Mutations do
			table.insert(names, string.lower(m.Id))
		end
		return "Usage: /mutate <buddy|all> <" .. table.concat(names, "|") .. "|none>"
	end
	local b = c.data.Buddies
	local rows = {}
	if which == "all" then
		for _, row in Config.Buddies do
			if (b.Owned[row.Id] or 0) > 0 then table.insert(rows, row) end
		end
	else
		local row = findBuddy(which)
		if not row then
			return "Unknown Buddy. Try /mutate pip molten"
		end
		rows = { row }
	end
	for _, row in rows do
		b.Owned[row.Id] = math.max(b.Owned[row.Id] or 0, 1)
		b.Mutation[row.Id] = mutation
		if #b.Equipped < Config.BuddySlots and not table.find(b.Equipped, row.Id) then
			table.insert(b.Equipped, row.Id)
		end
	end
	Buddies.onPlayer(c.player, c.data) -- re-checks and republishes the team
	return ("%d Buddy species now %s"):format(#rows, mutation or "without a mutation")
end)

-- A new Egg Cart stock in this server now (every other server keeps the UTC stock).
command("cart", "/cart restock", "restock the Egg Cart in this server now", function(c)
	if string.lower(c.args[1] or "") ~= "restock" then
		return "Usage: /cart restock"
	end
	local _, offers = Buddies.restockCart()
	local names = {}
	for _, offer in offers do
		table.insert(names, offer.Name .. " " .. Formulas.egg(offer.Egg).Name)
	end
	return "Egg Cart restocked: " .. table.concat(names, ", ")
end)
commands.cart.moveOnly = true -- server-wide: doesn't give the admin anything personally

-- Free eggs to open in Buddies (opening a given egg never needs its zone or coins).
local function giveEggs(c: any, eggName: string?, amount: string?): string
	local egg = nil
	for _, row in Config.Eggs do
		if string.lower(row.Id) == string.lower(eggName or "") or string.lower(row.Name) == string.lower(eggName or "") then
			egg = row
		end
	end
	if not egg then
		local names = {}
		for _, row in Config.Eggs do
			table.insert(names, row.Id)
		end
		return "Unknown egg. Try: " .. table.concat(names, ", ")
	end
	local n = math.clamp(math.floor(Admin.parseAmount(amount or "1") or 1), 1, 1000)
	local eggs = c.data.Buddies.Eggs
	eggs[egg.Id] = (eggs[egg.Id] or 0) + n
	Gameplay.markDirty(c.player)
	return "+" .. n .. " " .. egg.Name .. (if n == 1 then "" else "s") .. " to open in Buddies"
end
command("eggs", "/eggs secret 10", "add free eggs to open in Buddies (basic, rare, legendary, mythic, secret)", function(c)
	if c.args[1] and Admin.parseAmount(c.args[1]) then
		return giveEggs(c, "Basic", c.args[1]) -- "/eggs 10" means Basic eggs
	end
	return giveEggs(c, c.args[1] or "Basic", c.args[2])
end)
command("globes", "/globes 10", "add Basic eggs to open in Buddies (old name for /eggs basic)", function(c)
	return giveEggs(c, "Basic", c.args[1])
end)

command("pass", "/pass all", "turn on a game pass for you (all, DoubleSnow, DoubleCoins, AutoSell, Speed, VIP)", function(c)
	local which = c.args[1] or "all"
	c.data.AdminPasses = c.data.AdminPasses or {}
	local given = {}
	for key in Config.GamePasses do
		if string.lower(which) == "all" or key == findPass(which) then
			c.data.AdminPasses[key] = true
			Monetization.grantPass(c.player, key)
			table.insert(given, key)
		end
	end
	if #given == 0 then
		return "Unknown pass. Try: all, DoubleSnow, DoubleCoins, AutoSell, Speed, VIP"
	end
	return "Passes on: " .. table.concat(given, ", ")
end)

command("boost", "/boost 30", "2x snow boost for N minutes", function(c)
	local m = Admin.parseAmount(c.args[1] or "30") or 30
	Gameplay.addBoost(c.data, m)
	return "2x Snow boost +" .. m .. " min"
end)

command("blizzard", "/blizzard 90", "wake the Giant Snowman now (x3 snow for everyone)", function(c)
	Event.start(tonumber(c.args[1]))
	return nil -- the event announces itself
end)

command("fight", "/fight", "open a server-wide Snowball Fight now", function(_c)
	if FightEvent.openNow(true) then
		return "Snowball Fight opening!"
	end
	return "A Snowball Fight is already running"
end)

command("event", "/event lava 15 global", "start a world event for N minutes (global = every server). /event list, /event stop", function(c)
	local what = string.lower(c.args[1] or "list")
	local global = table.find(c.args, "global") ~= nil or table.find(c.args, "all") ~= nil
	if what == "list" then
		local names = {}
		for id, row in Config.WorldEvents do
			table.insert(names, string.lower(id) .. " (" .. row.Name .. ")")
		end
		table.sort(names)
		return "Events: " .. table.concat(names, ", ")
	end
	if what == "stop" or what == "off" then
		WorldEvent.start("", 0, global)
		return "World event stopped" .. (if global then " in every server" else "")
	end
	local id = WorldEvent.find(what)
	if not id then
		return "No event called " .. what .. ". Try /event list"
	end
	local minutes = math.clamp(tonumber(c.args[2]) or Config.World.Duration / 60, 1, 120)
	WorldEvent.start(id, minutes * 60, global)
	return Config.WorldEvents[id].Name .. " for " .. minutes .. " min" .. (if global then " in every server!" else "!")
end)
commands.event.moveOnly = true -- server-wide: doesn't give the admin anything personally

command("raid", "/raid 3", "land a Raid Boss now (zone number, or none = busiest zone). /raid stop", function(c)
	local arg = string.lower(c.args[1] or "")
	if arg == "stop" or arg == "off" then
		Raid.stop()
		return "Raid stopped"
	end
	if Raid.spawn(tonumber(arg)) then
		return "Raid Boss landed!"
	end
	return "A Raid Boss is already up (/raid stop first)"
end)
commands.raid.moveOnly = true

command("goldegg", "/goldegg 2", "drop a Golden Snow Egg now (zone number, or none = busiest zone). /goldegg stop", function(c)
	local arg = string.lower(c.args[1] or "")
	if arg == "stop" or arg == "off" then
		EggChase.stop()
		return "Golden Snow Egg removed"
	end
	if EggChase.spawn(tonumber(arg)) then
		return "Golden Snow Egg dropped!"
	end
	return "One is already out (/goldegg stop first)"
end)
commands.goldegg.moveOnly = true

command("speed", "/speed 60", "walk speed until you respawn (no number = normal)", function(c)
	local _, _, hum = Gameplay.character(c.player)
	if not hum then
		return "No character"
	end
	local n = tonumber(c.args[1])
	if n then
		hum.WalkSpeed = math.clamp(n, 1, 300)
	else
		Gameplay.applyWalkSpeed(c.player)
	end
	return "Walk speed " .. hum.WalkSpeed
end)

command("cmds", "/cmds", "list the admin commands", function(c)
	local lines = {}
	for _, name in order do
		table.insert(lines, commands[name].usage .. ": " .. commands[name].help)
	end
	for _, line in lines do
		Gameplay.notify(c.player, line, "info")
	end
	return "Add @Name (or @all) to a command to target other players"
end)

local function targets(by: Player, args: { string }): ({ Player }, { string })
	local rest, picked = {}, nil
	for _, a in args do
		if string.sub(a, 1, 1) == "@" then
			local want = string.lower(string.sub(a, 2))
			picked = picked or {}
			for _, p in Players:GetPlayers() do
				if want == "all" or string.sub(string.lower(p.Name), 1, #want) == want or string.sub(string.lower(p.DisplayName), 1, #want) == want then
					table.insert(picked, p)
				end
			end
		else
			table.insert(rest, a)
		end
	end
	return picked or { by }, rest
end

function Admin.run(by: Player, name: string, args: { string })
	if not isAdmin(by) then
		return -- not an admin: stay silent, as if the command doesn't exist
	end
	local cmd = commands[name]
	if not cmd then
		Gameplay.notify(by, "Unknown command. Type /cmds", "warn")
		return
	end
	local list, rest = targets(by, args)
	if #list == 0 then
		Gameplay.notify(by, "No player matches that @name", "warn")
		return
	end
	local byData = Data.get(by)
	if byData then
		byData.AdminUsed = true
	end
	if name == "goto" and #list > 1 then
		list = { list[1] }
	end
	for _, player in list do
		local data = Data.get(player)
		if data then
			if not cmd.moveOnly then
				data.AdminUsed = true -- given something: keep them off the leaderboard
			end
			local ok, msg = pcall(cmd.run, { player = player, by = by, data = data, args = rest })
			Gameplay.markDirty(player)
			if not ok then
				warn("[Admin] /" .. name .. " failed: " .. tostring(msg))
				Gameplay.notify(by, "/" .. name .. " failed: " .. tostring(msg), "error")
			elseif msg then
				local who = if player == by then "" else player.DisplayName .. ": "
				Gameplay.notify(by, who .. msg, "good")
			end
		end
	end
end

-- Re-applies passes turned on with /pass after a rejoin.
function Admin.onPlayer(player: Player)
	local data = Data.get(player)
	if data and data.AdminPasses and isAdmin(player) then
		for key in data.AdminPasses do
			if Config.GamePasses[key] then
				Monetization.grantPass(player, key)
			end
		end
	end
end

function Admin.init()
	local folder = Instance.new("Folder")
	folder.Name = "AdminCommands"
	for _, name in order do
		local cmd = Instance.new("TextChatCommand")
		cmd.Name = "Admin_" .. name
		cmd.PrimaryAlias = "/" .. name
		cmd.AutocompleteVisible = false
		cmd.Triggered:Connect(function(source: TextSource, text: string)
			local player = Players:GetPlayerByUserId(source.UserId)
			if not player then
				return
			end
			local args = {}
			for word in string.gmatch(text, "%S+") do
				table.insert(args, word)
			end
			table.remove(args, 1) -- the "/name" itself
			Admin.run(player, name, args)
		end)
		cmd.Parent = folder
	end
	folder.Parent = TextChatService
end

return Admin
