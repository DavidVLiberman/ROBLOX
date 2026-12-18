--!nonstrict
-- Player save data: load, autosave, save on leave and shutdown.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local Data = {}

local store: DataStore? = nil
local ok, err = pcall(function()
	store = DataStoreService:GetDataStore(Config.DataStoreName)
end)
if not ok then
	warn("[Data] DataStores unavailable (enable 'Studio Access to API Services' to save in Studio):", err)
end

local profiles: { [Player]: any } = {}
local sessions: { [Player]: string } = {}

local function defaults()
	return {
		Coins = 0,
		Snow = 0,
		Levels = { Capacity = 0, Power = 0, Speed = 0 },
		Zones = { ["1"] = true },
		Rebirths = 0,
		TotalSnow = 0,
		BestSell = 0,
		Smashed = 0,
		-- Eggs = free eggs waiting to be opened; GlobesConverted and FreeEgg are one-time
		-- migration flags (src/server/Buddies.luau onPlayer). Mutation = best mutation per species.
		Buddies = { Owned = {}, Equipped = {}, Hatched = 0, Tier = {}, XP = {}, Eggs = {}, GlobesConverted = false, FreeEgg = false, Mutation = {} },
		-- Egg Cart buys in the current restock (Slot = its key, Bought = { ["1"] = n }); a new
		-- restock resets it (src/server/Buddies.luau cartBuy).
		EggCart = { Slot = "", Bought = {} },
		Combat = { Wins = 0, Losses = 0, Streak = 0, BestStreak = 0, KOs = 0, EventWins = 0 },
		Quests = { Day = -1, Progress = {}, Claimed = {} },
		Skin = "Classic",
		Skins = { Classic = true },
		Codes = {},
		DailyDay = 0, -- streak position (1..7 then loops)
		LastDaily = 0,
		BoostEnds = 0,
		Purchases = {}, -- receipt ids already granted
		BoughtOnce = {},
		Tutorial = 0,
		PvP = false, -- avalanche mode opt-in
		Settings = { Music = true, Sfx = true, LowGfx = false, Duels = true, OtherBalls = true, SkipHatch = false },
	}
end

-- Fill in any keys added in later versions.
local function reconcile(t: any, def: any)
	for k, v in def do
		if t[k] == nil then
			t[k] = v
		elseif type(v) == "table" and type(t[k]) == "table" and next(v) ~= nil then
			reconcile(t[k], v)
		end
	end
end

local function key(player: Player): string
	return "p_" .. player.UserId
end

local LOCK_STALE = 120 -- seconds: a lock older than this is from a dead server

local inflight = 0

-- Load with a session lock so a fast server hop can't load stale data while the
-- old server is still saving. Returns the profile, or nil if loading failed.
function Data.load(player: Player): any
	local profile = nil
	local loaded = false
	if store then
		-- A player can leave and rejoin the same server before their final save completes.
		local session = HttpService:GenerateGUID(false)
		for attempt = 1, 6 do
			local lockedElsewhere = false
			local success, result = pcall(function()
				return (store :: DataStore):UpdateAsync(key(player), function(old, info)
					-- UpdateAsync can call the transform again after a conflict.
					lockedElsewhere = false
					local now = os.time()
					if type(old) == "table" and type(old._lock) == "table" and old._lock.session ~= session and now - (old._lock.t or 0) < LOCK_STALE then
						lockedElsewhere = true
						return nil -- don't write; wait for the other server to release
					end
					old = type(old) == "table" and old or defaults()
					old._lock = { job = game.JobId, session = session, t = now }
					return old, if info then info:GetUserIds() else { player.UserId }, if info then info:GetMetadata() else {}
				end)
			end)
			if success and not lockedElsewhere and type(result) == "table" then
				sessions[player] = session
				profile = result
				loaded = true
				break
			end
			warn("[Data] load attempt", attempt, lockedElsewhere and "waiting for other server's save" or "failed:", result)
			if attempt < 6 then
				task.wait(attempt * 1.5)
			end
			if not player.Parent then
				return nil
			end
		end
	else
		loaded = RunService:IsStudio() -- only local play may proceed without saving
	end
	if not loaded then
		return nil
	end
	if type(profile) ~= "table" then
		profile = defaults()
	else
		reconcile(profile, defaults())
	end
	profiles[player] = profile
	return profile
end

function Data.get(player: Player): any
	return profiles[player]
end

local function write(player: Player, profile: any, release: boolean): boolean
	local session = sessions[player]
	if not store or not session then
		return not store and RunService:IsStudio()
	end
	inflight += 1
	local okAll = false
	for attempt = 1, 3 do
		local owns = false
		local success, e = pcall(function()
			return (store :: DataStore):UpdateAsync(key(player), function(old, info)
				-- Never overwrite a successor, even on a late autosave or shutdown.
				owns = type(old) == "table" and type(old._lock) == "table" and old._lock.session == session
				if not owns then
					return nil
				end
				local snapshot = table.clone(profile)
				snapshot._lock = if release then nil else { job = game.JobId, session = session, t = os.time() }
				return snapshot, if info then info:GetUserIds() else { player.UserId }, if info then info:GetMetadata() else {}
			end)
		end)
		if success then
			okAll = owns and e ~= nil
			break
		end
		warn("[Data] save attempt", attempt, "failed:", e)
		task.wait(attempt)
	end
	inflight -= 1
	return okAll
end

function Data.save(player: Player): boolean
	local profile = profiles[player]
	if not profile then
		return false
	end
	return write(player, profile, false)
end

-- Save and unlock; the profile stays in memory until the save finishes so
-- BindToClose can still see it.
function Data.release(player: Player)
	local profile = profiles[player]
	if profile then
		write(player, profile, true)
	end
	profiles[player] = nil
	sessions[player] = nil
end

task.spawn(function()
	while true do
		task.wait(90)
		for _, player in Players:GetPlayers() do
			task.spawn(Data.save, player)
		end
	end
end)

game:BindToClose(function()
	if RunService:IsStudio() and not store then
		return
	end
	-- Save everyone still held (including players mid-release), then wait for
	-- every in-flight save to finish.
	for player, profile in profiles do
		task.spawn(write, player, profile, true)
	end
	local start = os.clock()
	task.wait(0.1)
	while inflight > 0 and os.clock() - start < 25 do
		task.wait(0.2)
	end
end)

return Data
