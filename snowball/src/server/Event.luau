--!nonstrict
-- The Giant Snowman: everyone's sells and smashes fill its Spirit meter.
-- When it fills, the snowman awakens and calls a x3 Blizzard for the whole server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Event = {}
Event.onStart = nil :: ((duration: number) -> ())?

local points = 0
local blizzardEnd = 0
local awakenings = 0

local function goal(): number
	return math.floor(Config.Snowman.BaseGoal + Config.Snowman.GoalPerPlayer * #Players:GetPlayers())
end

local function publish()
	ReplicatedStorage:SetAttribute("SpiritPoints", math.floor(points))
	ReplicatedStorage:SetAttribute("SpiritGoal", goal())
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
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Eye" then
			d.Material = if awake then Enum.Material.Neon else Enum.Material.SmoothPlastic
			d.Color = if awake then Color3.fromRGB(80, 220, 255) else Color3.fromRGB(25, 25, 30)
		elseif d:IsA("ParticleEmitter") or d:IsA("PointLight") then
			d.Enabled = awake
		end
	end
end

function Event.active(): boolean
	return workspace:GetServerTimeNow() < blizzardEnd
end

function Event.start(duration: number?)
	local dur = duration or Config.Snowman.BlizzardDuration
	local now = workspace:GetServerTimeNow()
	blizzardEnd = math.max(blizzardEnd, now) + dur
	points = 0
	awakenings += 1
	publish()
	setAwake(true)
	if Event.onStart then
		task.spawn(Event.onStart :: any, dur)
	end
	task.delay(dur + 0.5, function()
		if not Event.active() then
			setAwake(false)
			publish()
		end
	end)
end

function Event.add(n: number)
	if Event.active() then
		return
	end
	points += n
	if points >= goal() then
		Event.start()
	else
		publish()
	end
end

function Event.init()
	-- Build the awakening effects onto the snowman once.
	local model = snowman()
	if model then
		local head = model:FindFirstChild("Head") :: BasePart?
		if head then
			local emitter = Instance.new("ParticleEmitter")
			emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			emitter.Color = ColorSequence.new(Color3.fromRGB(200, 240, 255))
			emitter.Size = NumberSequence.new(1.2, 0)
			emitter.Lifetime = NumberRange.new(2, 4)
			emitter.Rate = 60
			emitter.Speed = NumberRange.new(15, 30)
			emitter.SpreadAngle = Vector2.new(180, 180)
			emitter.LightEmission = 1
			emitter.Enabled = false
			emitter.Parent = head
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(120, 220, 255)
			light.Range = 60
			light.Brightness = 3
			light.Enabled = false
			light.Parent = head
		end
	end
	Players.PlayerAdded:Connect(publish)
	Players.PlayerRemoving:Connect(function()
		task.defer(publish)
	end)
	publish()
end

return Event
