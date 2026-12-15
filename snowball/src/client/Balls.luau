--!nonstrict
-- Rolls every snowball visually, zooms your camera out as your ball grows,
-- falling snow, and hides gates you've unlocked.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)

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

local refreshLabelDistance: () -> () = function() end
function Balls.setLowGraphics(on: boolean)
	lowGraphics = on
	refreshLabelDistance()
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

-- Requirement labels over props ---------------------------------------------------
-- One pooled BillboardGui per prop, created lazily only for props near you and refreshed at
-- 4 Hz. Colour: green = you can smash it now, orange = your ball can hold enough but isn't full
-- enough yet, red = you need a Bigger Ball first.
type PropEntry = { model: Model, root: BasePart, req: number, kind: string, zone: number, height: number, label: any? }
local propList: { PropEntry } = {}
local entryOf: { [Model]: PropEntry } = {}
local labelPool: { any } = {}
Balls.snow = 0
Balls.cap = 0
local UIC = Config.UI or {}
local LABEL_RANGE = UIC.PropLabelRange or 120
local function labelMaxDistance(): number
	return if lowGraphics then (UIC.PropLabelMaxDistanceLow or 45) else (UIC.PropLabelMaxDistance or 70)
end
local GREEN = Color3.fromRGB(70, 210, 110)
local ORANGE = Color3.fromRGB(255, 150, 50)
local RED = Color3.fromRGB(240, 85, 85)
local DARK = Color3.fromRGB(14, 30, 64)

local function newLabel()
	local bb = Instance.new("BillboardGui")
	bb.Name = "ReqLabel"
	-- Mostly in studs (scale) so the pill shrinks with distance like the prop it labels, plus a
	-- small pixel floor so far labels stay readable. A fixed 120x36 px pill dwarfed benches and fences.
	bb.Size = UDim2.new(3.4, 34, 1.05, 12)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	local pill = Instance.new("Frame")
	pill.Size = UDim2.fromScale(1, 1)
	pill.BackgroundTransparency = 0.25
	pill.BackgroundColor3 = GREEN
	pill.Parent = bb
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = pill
	local ps = Instance.new("UIStroke")
	ps.Color = DARK
	ps.Thickness = 2
	ps.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ps.Parent = pill
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.new(1, -12, 1, -6)
	text.Position = UDim2.fromOffset(6, 3)
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = Color3.new(1, 1, 1)
	text.Parent = pill
	local ts = Instance.new("UIStroke")
	ts.Color = DARK
	ts.Thickness = 2.5
	ts.Parent = text
	return { bb = bb, pill = pill, text = text, color = nil :: Color3? }
end

local function releaseLabel(e: PropEntry)
	local l = e.label
	if l then
		e.label = nil
		l.bb.Enabled = false
		l.bb.Parent = nil
		table.insert(labelPool, l)
	end
end

local function labelColor(req: number): Color3
	if Balls.snow >= req then
		return GREEN
	elseif Balls.cap >= req then
		return ORANGE
	end
	return RED
end

local function updateLabels()
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local from = if hrp then hrp.Position else Workspace.CurrentCamera.CFrame.Position
	local maxD = labelMaxDistance()
	for _, e in propList do
		local near = e.root.Parent ~= nil and (e.root.Position - from).Magnitude < LABEL_RANGE
		if near then
			local l = e.label
			if not l then
				l = table.remove(labelPool) or newLabel()
				e.label = l
				l.text.Text = "❄️ " .. Format.short(e.req)
				l.bb.StudsOffsetWorldSpace = Vector3.new(0, e.height + 2, 0)
				l.bb.Parent = e.root
				l.color = nil
			end
			l.bb.MaxDistance = maxD
			l.bb.Enabled = e.model:GetAttribute("Crushed") ~= true
			local col = labelColor(e.req)
			if col ~= l.color then
				l.color = col
				l.pill.BackgroundColor3 = col
			end
		elseif e.label then
			releaseLabel(e)
		end
	end
end

refreshLabelDistance = function()
	for _, e in propList do
		if e.label then
			e.label.bb.MaxDistance = labelMaxDistance()
		end
	end
end

-- Sorted unique prop kinds (lowest requirement per kind), for "You can now smash X!".
function Balls.propKinds(): { { kind: string, req: number, zone: number } }
	local best: { [string]: { kind: string, req: number, zone: number } } = {}
	for _, e in propList do
		local b = best[e.kind]
		if not b or e.req < b.req then
			best[e.kind] = { kind = e.kind, req = e.req, zone = e.zone }
		end
	end
	local list = {}
	for _, v in best do
		table.insert(list, v)
	end
	table.sort(list, function(a, b)
		return a.req < b.req
	end)
	return list
end

function Balls.nearestProp(kind: string, from: Vector3): Vector3?
	local bestPos, bestD = nil, math.huge
	for _, e in propList do
		if e.kind == kind and e.model:GetAttribute("Crushed") ~= true then
			local d = (e.root.Position - from).Magnitude
			if d < bestD then
				bestPos, bestD = e.root.Position, d
			end
		end
	end
	return bestPos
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
		local e = entryOf[model]
		if e and e.label then
			e.label.bb.Enabled = not crushed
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
			local root = d.PrimaryPart or d:FindFirstChild("Root")
			if root and root:IsA("BasePart") then
				local zoneFolder = d.Parent
				local zone = tonumber(zoneFolder and string.match(zoneFolder.Name, "^Zone(%d+)$")) or 0
				local _, size = d:GetBoundingBox()
				local e: PropEntry = { model = d, root = root, req = d:GetAttribute("Req"), kind = d.Name, zone = zone, height = size.Y, label = nil }
				table.insert(propList, e)
				entryOf[d] = e
			end
			watchProp(d)
		end
	end
	while true do
		task.wait(0.25)
		updateLabels()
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
