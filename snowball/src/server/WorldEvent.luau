--!nonstrict
-- World events (Config.World / Config.WorldEvents): Lava Snow, Rainbow Snow, 2x Luck, Snowman
-- Uprising... One starts at the top of every UTC hour in every server at once (the schedule is
-- worked out from the clock, so servers never need to talk). Admins can start one early with
-- /event; "global" sends it to every server through MessagingService.
--
-- Clients read ReplicatedStorage attributes: WorldEvent (id or ""), WorldEventStart, WorldEventEnd,
-- WorldEventNext, WorldEventNextAt.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MessagingService = game:GetService("MessagingService")

local Config = require(ReplicatedStorage.Shared.Config)
local Formulas = require(ReplicatedStorage.Shared.Formulas)

local WorldEvent = {}
local TOPIC = "SnowballWorldEvent"
local NONE = {}

-- An admin-started (or admin-stopped) event: wins over the schedule until it finishes.
-- id == "" means "no event" (a /event stop).
local override: { id: string, start: number, finish: number }? = nil
local current = ""

function WorldEvent.state(now: number): (string, number, number)
	if override and now < override.finish then
		return override.id, override.start, override.finish
	end
	local id, start, finish = Formulas.worldEventAt(now)
	return id or "", start, finish
end

-- The running event's row ({} between events). Read by Gameplay, Buddies and Living.
function WorldEvent.mods(): any
	return Config.WorldEvents[current] or NONE
end

-- The running event's id ("" between events). Read by Buddies for mutations.
function WorldEvent.current(): string
	return current
end

function WorldEvent.mult(key: string): number
	return WorldEvent.mods()[key] or 1
end

local function publish()
	local now = os.time()
	local id, start, finish = WorldEvent.state(now)
	current = id
	local nextId, nextAt = Formulas.nextWorldEvent(now)
	ReplicatedStorage:SetAttribute("WorldEvent", id)
	ReplicatedStorage:SetAttribute("WorldEventStart", start)
	ReplicatedStorage:SetAttribute("WorldEventEnd", finish)
	ReplicatedStorage:SetAttribute("WorldEventNext", nextId)
	ReplicatedStorage:SetAttribute("WorldEventNextAt", nextAt)
end

local function apply(id: string, start: number, finish: number)
	if id ~= "" and not Config.WorldEvents[id] then
		return
	end
	if finish <= os.time() then
		return
	end
	override = { id = id, start = start, finish = finish }
	publish()
end

-- Start (or with id "" stop) an event for `seconds`. Returns false for an unknown id.
function WorldEvent.start(id: string, seconds: number, global: boolean?): boolean
	if id ~= "" and not Config.WorldEvents[id] then
		return false
	end
	local now = os.time()
	local finish = now + math.max(10, seconds)
	if id == "" then
		-- Stopping: hold "no event" until the scheduled one would have ended.
		local _, _, schedEnd = Formulas.worldEventAt(now)
		finish = math.max(now + 1, schedEnd)
	end
	apply(id, now, finish)
	if global then
		task.spawn(function()
			local ok, err = pcall(MessagingService.PublishAsync, MessagingService, TOPIC, { id = id, start = now, finish = finish })
			if not ok then
				warn("[WorldEvent] global publish failed: " .. tostring(err))
			end
		end)
	end
	return true
end

-- "lava" -> "LavaSnow", "2xluck"/"luck" -> "LuckyGlobes"... nil if nothing matches.
function WorldEvent.find(name: string): string?
	local function squash(s: string): string
		return (string.lower((string.gsub(s, "[%s_%-]", ""))))
	end
	local want = squash(name)
	if want == "" then
		return nil
	end
	-- Exact id or name first, then an id that starts with it, then a name that contains it.
	for pass = 1, 3 do
		for id, row in Config.WorldEvents do
			local i, n = squash(id), squash(row.Name)
			if (pass == 1 and (i == want or n == want)) or (pass == 2 and string.sub(i, 1, #want) == want) or (pass == 3 and string.find(n, want, 1, true)) then
				return id
			end
		end
	end
	return nil
end

function WorldEvent.init()
	task.spawn(function()
		local ok, err = pcall(MessagingService.SubscribeAsync, MessagingService, TOPIC, function(message)
			local d = message.Data
			if type(d) == "table" and type(d.id) == "string" and type(d.finish) == "number" then
				apply(d.id, tonumber(d.start) or os.time(), d.finish)
			end
		end)
		if not ok then
			warn("[WorldEvent] global events unavailable here: " .. tostring(err))
		end
	end)
	publish()
	task.spawn(function()
		while true do
			task.wait(1)
			publish()
		end
	end)
end

return WorldEvent
