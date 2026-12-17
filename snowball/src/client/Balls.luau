--!nonstrict
-- Rolls every snowball visually, zooms your camera out as your ball grows,
-- falling snow, and hides gates you've unlocked.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Living = require(script.Parent.Living)

local player = Players.LocalPlayer
local Balls = {}

local lowGraphics = false
local showOthers = true
local visuals = {}
Balls.zones = {} :: { [string]: boolean }

-- Powder is emitted against the direction of travel at the contact patch.
-- The attachment is world-oriented so it never rotates into the ground.
local function makeTrail(ball: BasePart)
	local att = Instance.new("Attachment")
	att.Name = "TrailAttachment"
	att.Parent = ball
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(202, 230, 255), Color3.new(1, 1, 1))
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(0.4, 0.67),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Lifetime = NumberRange.new(0.32, 0.58)
	e.Speed = NumberRange.new(5, 10)
	e.SpreadAngle = Vector2.new(20, 55)
	e.EmissionDirection = Enum.NormalId.Front
	e.Acceleration = Vector3.new(0, -18, 0)
	e.LightInfluence = 0.65
	e.Rate = 0
	e.Parent = att
	return e
end

local function updateTrail(ball, fx, mine, velocity)
	local speed = velocity.Magnitude
	local close = mine or (not lowGraphics and (Workspace.CurrentCamera.CFrame.Position - ball.Position).Magnitude <= 150)
	if speed < Config.MinRollSpeed or not close then
		if fx.trail and fx.trail.Rate > 0 then
			fx.trail.Rate = 0
		end
		return
	end
	local trail = fx.trail or makeTrail(ball)
	fx.trail = trail
	-- Ignore the local punch tween for particle sizing.
	local diameter = ball:GetAttribute("Diameter") or ball.Size.X
	if diameter ~= fx.diameter then
		fx.diameter = diameter
		local width = math.clamp(diameter * 0.21, 0.65, 3)
		trail.Size = NumberSequence.new(width, width * 2)
	end
	local rate = math.round(math.clamp(speed, 5, 24) * (if lowGraphics then 0.3 elseif mine then 1 else 0.5))
	if trail.Rate ~= rate then
		trail.Rate = rate
	end
	local back = -velocity.Unit
	local origin = ball.Position + back * math.min(diameter * 0.19, 4) - Vector3.yAxis * (diameter * 0.5 - 0.3)
	trail.Parent.WorldCFrame = CFrame.lookAt(origin, origin + back + Vector3.yAxis * 0.7)
end

-- A small local pool rides the visible surface. Anchored cosmetic parts have
-- no joints, network ownership or influence on the character's assembly.
local function makeClump(ball, index)
	local y = (index * 0.618034 % 1) * 2 - 1
	local r = math.sqrt(1 - y * y)
	local angle = index * 2.16
	local offset = Vector3.new(math.cos(angle) * r, y, math.sin(angle) * r)
	local ice = index % 4 == 0
	local part = Instance.new("Part")
	part.Name = if ice then "IceChip" else "SnowClump"
	part.Shape = if ice then Enum.PartType.Block else Enum.PartType.Ball
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.CastShadow = false
	part.Material = if ice then Enum.Material.SmoothPlastic else Enum.Material.Snow
	part.Color = if ice then Color3.fromRGB(157, 212, 246) else Color3.fromRGB(225, 242, 255)
	part.Parent = ball
	local k = 0.085 + (index % 3) * 0.022
	return { part = part, offset = offset, size = (if ice then Vector3.new(1, 0.58, 0.65) else Vector3.one) * k }
end

local function dressBall(ball, fx)
	local d = ball.Size.X
	local count = if lowGraphics then 0 else math.clamp(math.floor(d * 1.25), 3, 14)
	local changed = fx.size ~= d or fx.count ~= count
	if changed then
		fx.count, fx.size = count, d
		for i = #fx.clumps + 1, count do
			fx.clumps[i] = makeClump(ball, i)
		end
		for i, v in fx.clumps do
			v.part.Transparency = if i <= count then 0 else 1
			if i <= count then
				v.part.Size = v.size * d
			end
		end
	end
	local cf = ball.CFrame
	for i = 1, count do
		local v = fx.clumps[i]
		v.part.CFrame = cf * CFrame.new(v.offset * (d * 0.476))
	end
end

function Balls.setShowOthers(enabled: boolean)
	showOthers = enabled
end

-- Keep the grain and rolling shadows of PackedPowder, but lift deep shade
-- with white and give Classic a pale ice edge against the snow on the ground.
local function updatePowder(ball, fx, classic)
	if classic and not fx.powder then
		local fill = Instance.new("Highlight")
		fill.Name = "PowderLight"
		fill.DepthMode = Enum.HighlightDepthMode.Occluded
		fill.FillColor = Color3.new(1, 1, 1)
		fill.FillTransparency = 0.32
		fill.OutlineColor = Color3.fromRGB(148, 217, 255)
		fill.OutlineTransparency = 0.42
		fill.Parent = ball
		fx.powder = fill
	elseif fx.powder and fx.powder.Enabled ~= classic then
		fx.powder.Enabled = classic
	end
end

-- Only the rolling balls live here. Never hide incoming fight projectiles.
-- Apply before looking for the weld so a newly replicated ball cannot flash.
local function setHidden(ball, fx, hidden)
	if fx.hidden == hidden then return end
	fx.hidden = hidden
	if hidden then
		fx.previousShadow = ball.CastShadow
		fx.previousAlpha = ball.LocalTransparencyModifier
		ball.CastShadow = false
		ball.LocalTransparencyModifier = 1
		if fx.powder then fx.powder.Enabled = false end
		if fx.trail then
			fx.trail.Rate = 0
			fx.trail:Clear()
		end
	else
		ball.CastShadow = fx.previousShadow
		ball.LocalTransparencyModifier = fx.previousAlpha
	end
end

local function rollAll(dt: number)
	local folder = Workspace:FindFirstChild("Snowballs")
	if not folder then
		return
	end
	local t = os.clock()
	for _, ball in folder:GetChildren() do
		if not ball:IsA("BasePart") then continue end
		local mine = ball.Name == player.Name
		local fx = visuals[ball]
		if not fx then
			fx = { angle = 0, clumps = {}, hidden = false }
			visuals[ball] = fx
		end
		setHidden(ball, fx, not mine and not showOthers)
		if fx.hidden then continue end
		local skin = ball:GetAttribute("Skin")
		updatePowder(ball, fx, skin == "Classic")
		local weld = ball:FindFirstChild("BallWeld") :: Weld?
		local root = weld and weld.Part0
		if not weld or not root then continue end
		local v = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
		local forward = v:Dot(root.CFrame.LookVector)
		if math.abs(forward) > 0.05 then
			-- C1 rotates inversely to the ball. Positive travel rolls toward local -Z.
			fx.angle = (fx.angle + forward * dt / math.max(ball.Size.X / 2, 0.5)) % (2 * math.pi)
			weld.C1 = CFrame.Angles(fx.angle, 0, 0)
		end
		updateTrail(ball, fx, mine, v)
		if mine then
			dressBall(ball, fx)
		end
		if skin == "Rainbow" then
			ball.Color = Color3.fromHSV((t * 0.25 + ball.Size.X * 0.01) % 1, 0.75, 1)
		end
	end
	for ball in visuals do
		if not ball.Parent then visuals[ball] = nil end
	end
end

local function myDiameter(): number
	local folder = Workspace:FindFirstChild("Snowballs")
	local mine = folder and folder:FindFirstChild(player.Name) :: BasePart?
	return if mine then mine.Size.X else 3
end

local currentZoom = 0
local function updateCamera(dt: number)
	local d = myDiameter()
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if hum then
		-- The tiny ball is otherwise behind the avatar from the spawn camera.
		local offset = Vector3.new(2.8, 1.8, 0) * math.clamp((8 - d) / 5, 0, 1)
		if (hum.CameraOffset - offset).Magnitude > 0.01 then
			hum.CameraOffset = hum.CameraOffset:Lerp(offset, 1 - math.exp(-dt * 9))
		elseif hum.CameraOffset ~= offset then
			hum.CameraOffset = offset
		end
	end
	local want = math.clamp(d * 1.15 + 6, 10, 380)
	if math.abs(want - currentZoom) > 0.5 then
		currentZoom = want
		player.CameraMinZoomDistance = math.min(want, 380)
		player.CameraMaxZoomDistance = math.max(want * 2.2, 60)
	end
end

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
type PropEntry = { model: Model, root: BasePart, req: number, kind: string, zone: number, height: number, label: any?, crushed: boolean }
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
				l.text.Text = Format.short(e.req) .. " snow"
				l.bb.StudsOffsetWorldSpace = Vector3.new(0, e.height + 2, 0)
				l.bb.Parent = e.root
				l.color = nil
			end
			l.bb.MaxDistance = maxD
			l.bb.Enabled = not e.crushed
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
		if e.kind == kind and not e.crushed then
			local d = (e.root.Position - from).Magnitude
			if d < bestD then
				bestPos, bestD = e.root.Position, d
			end
		end
	end
	return bestPos
end

-- Smashed props are per player: the server tells only the smasher ("crush" effect), and
-- this client hides the prop for itself until it respawns. Everyone else still sees it.
local propParts: { [Model]: { any } } = {}
local pendingCrush: { [Model]: boolean } = {}
local function applyCrush(model: Model, crushed: boolean)
	local parts = propParts[model]
	if not parts then
		pendingCrush[model] = crushed or nil -- streamed in later: apply when it's indexed
		return
	end
	for _, p in parts do
		p[1].Transparency = if crushed then 1 else p[2]
		p[1].CanCollide = if crushed then false else p[3]
	end
	local e = entryOf[model]
	if e then
		e.crushed = crushed
		if e.label then
			e.label.bb.Enabled = not crushed
		end
	end
end
local function watchProp(model: Model)
	local parts = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, { d, d.Transparency, d.CanCollide })
		end
	end
	propParts[model] = parts
	if pendingCrush[model] then
		pendingCrush[model] = nil
		applyCrush(model, true)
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
				local e: PropEntry = { model = d, root = root, req = d:GetAttribute("Req"), kind = d.Name, zone = zone, height = size.Y, label = nil, crushed = false }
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
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes")
	local effect = remotes:WaitForChild("Effect") :: RemoteEvent
	effect.OnClientEvent:Connect(function(kind: string, _who: any, model: any, crushed: any)
		if kind == "crush" and typeof(model) == "Instance" and model:IsA("Model") then
			if Living.isLiving(model) then
				-- Snowmen squash flat before they vanish, and pop back up when they return.
				if crushed == true then
					task.delay(Living.defeat(model), applyCrush, model, true)
				else
					applyCrush(model, false)
					Living.respawn(model)
				end
				return
			end
			applyCrush(model, crushed == true)
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		rollAll(dt)
		updateCamera(dt)
	end)
	snowfall()
	task.spawn(watchProps)
	local _ = Config
end

return Balls
