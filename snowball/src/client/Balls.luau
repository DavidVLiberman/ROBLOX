--!nonstrict
-- Rolls every snowball visually, zooms your camera out as your ball grows,
-- falling snow, and hides gates you've unlocked.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local player = Players.LocalPlayer
local Balls = {}

local angles: { [BasePart]: number } = {}
Balls.zones = {} :: { [string]: boolean }

local function ownerRoot(ball: BasePart): BasePart?
	local weld = ball:FindFirstChild("BallWeld") :: Weld?
	return weld and weld.Part0
end

-- Each ball kicks up a little snow behind it while it rolls (client-only, cheap).
local trails: { [BasePart]: ParticleEmitter } = {}
local lowGfxTrails = false
local function trailFor(ball: BasePart): ParticleEmitter
	local e = trails[ball]
	if e and e.Parent then
		return e
	end
	local att = Instance.new("Attachment")
	att.Name = "TrailAttachment"
	att.Parent = ball
	e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(250, 253, 255))
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.5, 0.9)
	e.Speed = NumberRange.new(2, 6)
	e.SpreadAngle = Vector2.new(60, 60)
	e.EmissionDirection = Enum.NormalId.Top
	e.Acceleration = Vector3.new(0, -6, 0)
	e.LightInfluence = 0.8
	e.Rate = 0
	e.Parent = att
	trails[ball] = e
	return e
end

local function rollAll(dt: number)
	local folder = Workspace:FindFirstChild("Snowballs")
	if not folder then
		return
	end
	local t = os.clock()
	for _, ball in folder:GetChildren() do
		if ball:IsA("BasePart") then
			local root = ownerRoot(ball)
			local weld = ball:FindFirstChild("BallWeld") :: Weld?
			if root and weld then
				local v = root.AssemblyLinearVelocity
				local forward = v:Dot(root.CFrame.LookVector)
				local r = math.max(ball.Size.X / 2, 0.5)
				local a = (angles[ball] or 0) - forward * dt / r
				angles[ball] = a
				weld.C1 = CFrame.Angles(a, 0, 0)
				local trail = trailFor(ball)
				local att = trail.Parent :: Attachment
				local speed = math.abs(forward)
				att.WorldPosition = ball.Position - Vector3.new(0, ball.Size.Y / 2 - 0.3, 0)
				trail.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, math.clamp(r * 0.35, 0.6, 8)), NumberSequenceKeypoint.new(1, math.clamp(r * 0.8, 1.2, 16)) })
				trail.Rate = if speed > 3 then math.clamp(speed * 0.8, 4, 22) * (if lowGfxTrails then 0.3 else 1) else 0
				if ball:GetAttribute("Skin") == "Rainbow" then
					ball.Color = Color3.fromHSV((t * 0.25 + ball.Size.X * 0.01) % 1, 0.75, 1)
				end
			end
		end
	end
	for ball in angles do
		if not ball.Parent then
			angles[ball] = nil
			trails[ball] = nil
		end
	end
end

local function myDiameter(): number
	local folder = Workspace:FindFirstChild("Snowballs")
	local mine = folder and folder:FindFirstChild(player.Name) :: BasePart?
	return if mine then mine.Size.X else 3
end

local currentZoom = 0
local function updateCamera()
	local d = myDiameter()
	local want = math.clamp(d * 1.15 + 6, 10, 380)
	if math.abs(want - currentZoom) > 0.5 then
		currentZoom = want
		player.CameraMinZoomDistance = math.min(want, 380)
		player.CameraMaxZoomDistance = math.max(want * 2.2, 60)
	end
end

local lowGraphics = false
local snowEmitter: ParticleEmitter? = nil
local function snowRate(): number
	local blizzard = (ReplicatedStorage:GetAttribute("BlizzardEnd") or 0) > Workspace:GetServerTimeNow()
	local rate = if blizzard then 120 else 30
	return if lowGraphics then rate * 0.35 else rate
end

function Balls.setLowGraphics(on: boolean)
	lowGraphics = on
	lowGfxTrails = on
	if snowEmitter then
		snowEmitter.Rate = snowRate()
	end
end

local function snowfall()
	local part = Instance.new("Part")
	part.Name = "Snowfall"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.new(140, 1, 140)
	part.Parent = Workspace.CurrentCamera
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Rate = snowRate()
	e.Lifetime = NumberRange.new(4, 5)
	e.Speed = NumberRange.new(10, 16)
	e.SpreadAngle = Vector2.new(25, 25)
	e.Size = NumberSequence.new(0.4)
	e.Color = ColorSequence.new(Color3.new(1, 1, 1))
	e.LightEmission = 0.4
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-60, 60)
	e.Parent = part
	snowEmitter = e
	RunService.RenderStepped:Connect(function()
		part.CFrame = CFrame.new(Workspace.CurrentCamera.CFrame.Position + Vector3.new(0, 45, 0))
	end)
	-- Only touch the rate when a blizzard starts or ends.
	ReplicatedStorage:GetAttributeChangedSignal("BlizzardEnd"):Connect(function()
		e.Rate = snowRate()
		local left = (ReplicatedStorage:GetAttribute("BlizzardEnd") or 0) - Workspace:GetServerTimeNow()
		if left > 0 then
			task.delay(left + 0.2, function()
				e.Rate = snowRate()
			end)
		end
	end)
end

-- Smashed props: the server only flips the model's "Crushed" attribute; we hide it here.
local function watchProp(model: Model)
	local parts = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, { d, d.Transparency, d.CanCollide })
		end
	end
	local function apply()
		local crushed = model:GetAttribute("Crushed") == true
		for _, p in parts do
			p[1].Transparency = if crushed then 1 else p[2]
			p[1].CanCollide = if crushed then false else p[3]
		end
	end
	model:GetAttributeChangedSignal("Crushed"):Connect(apply)
	if model:GetAttribute("Crushed") then
		apply()
	end
end

local function watchProps()
	local map = Workspace:WaitForChild("Map")
	local props = map:WaitForChild("Props")
	for _, d in props:GetDescendants() do
		if d:IsA("Model") and d:GetAttribute("Req") then
			watchProp(d)
		end
	end
end

-- Unlocked gates become see-through and walkable for you only.
function Balls.refreshGates()
	local map = Workspace:FindFirstChild("Map")
	local gates = map and map:FindFirstChild("Gates")
	if not gates then
		return
	end
	for _, gate in gates:GetChildren() do
		local zone = gate:GetAttribute("Zone")
		local open = zone ~= nil and Balls.zones[tostring(zone)] == true
		for _, d in gate:GetDescendants() do
			if d:IsA("BasePart") and d.Name == "Wall" then
				d.CanCollide = not open
				d.Transparency = if open then 1 else 0.35
				for _, g in d:GetChildren() do
					if g:IsA("SurfaceGui") then
						g.Enabled = not open
					end
				end
			elseif d:IsA("ProximityPrompt") then
				d.Enabled = not open
			end
		end
	end
end

function Balls.init()
	RunService.RenderStepped:Connect(function(dt)
		rollAll(dt)
		updateCamera()
	end)
	snowfall()
	task.spawn(watchProps)
	local _ = Config
end

return Balls
