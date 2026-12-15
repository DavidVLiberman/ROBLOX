--!nonstrict
-- The Giant Snowman: everyone's sells and smashes fill its Spirit meter.
-- When it fills, the snowman awakens and calls a x3 Blizzard for the whole server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Event = {}
Event.onStart = nil :: ((duration: number) -> ())?

-- Points are kept in whole fifths so five smashes (0.2 each) always make exactly one sell.
local FIFTHS = 5
local points = 0
local mine: { [Player]: number } = {} -- each player's fifths this round
local blizzardStart = 0
local blizzardEnd = 0
local awakenings = 0

local function goal(): number
	return math.floor(Config.Snowman.BaseGoal + Config.Snowman.GoalPerPlayer * #Players:GetPlayers())
end

local function publishMine(player: Player)
	player:SetAttribute("SpiritMine", (mine[player] or 0) / FIFTHS)
end

local function publish()
	ReplicatedStorage:SetAttribute("SpiritPoints", points / FIFTHS)
	ReplicatedStorage:SetAttribute("SpiritGoal", goal())
	ReplicatedStorage:SetAttribute("BlizzardStart", blizzardStart)
	ReplicatedStorage:SetAttribute("BlizzardEnd", blizzardEnd)
	ReplicatedStorage:SetAttribute("Awakenings", awakenings)
end

local function snowman(): Model?
	local map = workspace:FindFirstChild("Map")
	local hub = map and map:FindFirstChild("Hub")
	return hub and hub:FindFirstChild("GiantSnowman") :: Model?
end

local function setAwake(awake: boolean)
	local model = snowman()
	if not model then
		return
	end
	model:SetAttribute("Awake", awake)
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") and d.Name == "Eye" then
			d.Material = if awake then Enum.Material.Neon else Enum.Material.SmoothPlastic
			d.Color = if awake then Color3.fromRGB(80, 220, 255) else Color3.fromRGB(25, 25, 30)
		end
	end
end

function Event.active(): boolean
	return workspace:GetServerTimeNow() < blizzardEnd
end

function Event.start(duration: number?)
	local dur = duration or Config.Snowman.BlizzardDuration
	local now = workspace:GetServerTimeNow()
	if now >= blizzardEnd then
		blizzardStart = now
	end
	blizzardEnd = math.max(blizzardEnd, now) + dur
	points = 0
	for player in mine do
		mine[player] = 0
		publishMine(player)
	end
	awakenings += 1
	publish()
	setAwake(true)
	if Event.onStart then
		task.spawn(Event.onStart :: any, dur)
	end
	-- Extensions move the deadline. Older callbacks cannot end a newer storm.
	local deadline = blizzardEnd
	task.delay(deadline - now + 0.1, function()
		if blizzardEnd == deadline then
			blizzardStart = 0
			blizzardEnd = 0
			setAwake(false)
			publish()
		end
	end)
end

function Event.add(n: number, player: Player?)
	if Event.active() then
		return
	end
	local units = math.floor(n * FIFTHS + 0.5)
	points += units
	if player then
		mine[player] = (mine[player] or 0) + units
		publishMine(player)
	end
	if points >= goal() * FIFTHS then
		Event.start()
	else
		publish()
	end
end

function Event.init()
	setAwake(false)
	Players.PlayerAdded:Connect(publish)
	Players.PlayerRemoving:Connect(function(player)
		mine[player] = nil
		task.defer(function()
			-- The goal shrinks when someone leaves: the remaining players may already have enough.
			if not Event.active() and points >= goal() * FIFTHS and #Players:GetPlayers() > 0 then
				Event.start()
			else
				publish()
			end
		end)
	end)
	publish()
end

return Event
