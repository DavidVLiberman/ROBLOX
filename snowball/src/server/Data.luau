--!nonstrict
-- Player save data: load, autosave, save on leave and shutdown.
local DataStoreService = game:GetService("DataStoreService")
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
local canSave: { [Player]: boolean } = {}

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
		Settings = { Music = true, Sfx = true, LowGfx = false },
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

function Data.load(player: Player): any
	local profile = nil
	local loaded = false
	if store then
		for attempt = 1, 4 do
			local success, result = pcall(function()
				return (store :: DataStore):GetAsync(key(player))
			end)
			if success then
				profile = result
				loaded = true
				break
			end
			warn("[Data] load attempt", attempt, "failed:", result)
			task.wait(attempt)
		end
	end
	if type(profile) ~= "table" then
		profile = defaults()
	else
		reconcile(profile, defaults())
	end
	-- Only save if we actually read (or there is no store and we're in Studio offline).
	canSave[player] = loaded
	profiles[player] = profile
	return profile
end

function Data.get(player: Player): any
	return profiles[player]
end

function Data.save(player: Player): boolean
	local profile = profiles[player]
	if not profile then
		return false
	end
	if not store then
		return true -- Studio offline: nothing to persist to
	end
	if not canSave[player] then
		return false
	end
	for attempt = 1, 3 do
		local success, e = pcall(function()
			(store :: DataStore):UpdateAsync(key(player), function()
				return profile
			end)
		end)
		if success then
			return true
		end
		warn("[Data] save attempt", attempt, "failed:", e)
		task.wait(attempt)
	end
	return false
end

function Data.release(player: Player)
	Data.save(player)
	profiles[player] = nil
	canSave[player] = nil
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
	local pending = 0
	for _, player in Players:GetPlayers() do
		pending += 1
		task.spawn(function()
			Data.save(player)
			pending -= 1
		end)
	end
	local start = os.clock()
	while pending > 0 and os.clock() - start < 25 do
		task.wait(0.2)
	end
end)

return Data
