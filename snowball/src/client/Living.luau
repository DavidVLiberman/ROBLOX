--!nonstrict
-- Living props, client side: snowmen and frozen yetis breathe, wind up, throw, stomp, wobble when
-- bumped, cheer when they land a hit, squash flat when smashed and pop back up when they respawn.
-- The server (src/server/Living.luau) decides who gets hit; this file only animates it.
-- Every pose is local (anchored parts moved on this client), so nothing here replicates.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Effects = require(script.Parent.Effects)

local player = Players.LocalPlayer
local Living = {}

local ANIM_RANGE = 170 -- only animate what's near the camera
local RING_MINE = Color3.fromRGB(255, 92, 70)
local RING_OTHER = Color3.fromRGB(150, 215, 255)

type PartRec = { part: BasePart, rel: CFrame, size: Vector3, arm: Vector3? }
type Entry = {
	model: Model,
	kind: any,
	base: CFrame,
	parts: { PartRec },
	height: number,
	hidden: boolean,
	-- pose
	hop: number,
	sy: number,
	sxz: number,
	scale: number,
	leanDir: Vector3,
	lean: number,
	yaw: number,
	arms: number,
	-- running animation: a function(t) -> done?, started at clock
	anim: ((e: any, t: number) -> boolean)?,
	animStart: number,
	phase: number,
	posed: boolean,
}

local entries: { [Model]: Entry } = {}
local fx = Instance.new("Folder")
fx.Name = "LivingFx"
fx.Parent = Workspace

local function ease(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 0.01 then f.Unit else Vector3.new(0, 0, 1)
end

local function index(model: Model): Entry?
	local existing = entries[model]
	if existing then
		return existing
	end
	local kind = Config.Living.Kinds[model.Name]
	if not kind or not model:GetAttribute("Req") then
		return nil
	end
	local base = model:GetPivot()
	local parts = {}
	local top = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local rel = base:ToObjectSpace(d.CFrame)
			-- Arms swing out and up about this axis (pivot space): outward x up.
			local arm = nil
			if d.Name == "Arm" then
				local out = Vector3.new(rel.Position.X, 0, rel.Position.Z)
				arm = if out.Magnitude > 0.1 then out.Unit:Cross(Vector3.yAxis) else nil
			end
			table.insert(parts, { part = d, rel = rel, size = d.Size, arm = arm })
			top = math.max(top, rel.Position.Y + d.Size.Y / 2)
		end
	end
	if #parts == 0 then
		return nil
	end
	local e: Entry = {
		model = model,
		kind = kind,
		base = base,
		parts = parts,
		height = math.max(top, 3),
		hidden = false,
		hop = 0,
		sy = 1,
		sxz = 1,
		scale = 1,
		leanDir = Vector3.new(0, 0, 1),
		lean = 0,
		yaw = 0,
		arms = 0,
		anim = nil,
		animStart = 0,
		phase = math.random() * 10,
		posed = false,
	}
	entries[model] = e
	return e
end

local function rest(e: Entry)
	e.hop, e.sy, e.sxz, e.scale, e.lean, e.yaw, e.arms = 0, 1, 1, 1, 0, 0, 0
end

local function apply(e: Entry)
	local axis = Vector3.yAxis:Cross(e.leanDir)
	local tilt = if math.abs(e.lean) > 0.001 then CFrame.fromAxisAngle(axis, e.lean) else CFrame.identity
	local pivot = CFrame.new(e.base.Position + Vector3.new(0, e.hop, 0)) * tilt * e.base.Rotation * CFrame.Angles(0, e.yaw, 0)
	local k = e.scale
	for _, p in e.parts do
		local pos = p.rel.Position
		local rel = p.rel - pos + Vector3.new(pos.X * e.sxz * k, pos.Y * e.sy * k, pos.Z * e.sxz * k)
		if p.arm and e.arms > 0.001 then
			-- Raise the arm about its shoulder (top end), outwards and up.
			local shoulder = (rel * CFrame.new(0, p.size.Y / 2, 0)).Position
			rel = CFrame.new(shoulder) * CFrame.fromAxisAngle(p.arm, e.arms * 2.3) * CFrame.new(-shoulder) * rel
		end
		p.part.CFrame = pivot * rel
		if k ~= 1 or e.sy ~= 1 or e.sxz ~= 1 then
			p.part.Size = p.size * Vector3.new(e.sxz * k, e.sy * k, e.sxz * k)
		elseif p.part.Size ~= p.size then
			p.part.Size = p.size
		end
	end
	e.posed = true
end

local function play(e: Entry, fn: (e: any, t: number) -> boolean)
	rest(e)
	e.anim = fn
	e.animStart = os.clock()
end

local function groundAt(pos: Vector3): Vector3
	local params = RaycastParams.new()
	local skip = { fx }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	local balls = Workspace:FindFirstChild("Snowballs")
	if balls then
		table.insert(skip, balls)
	end
	for m in entries do
		table.insert(skip, m)
	end
	params.FilterDescendantsInstances = skip
	params.FilterType = Enum.RaycastFilterType.Exclude
	local hit = Workspace:Raycast(pos + Vector3.new(0, 25, 0), Vector3.new(0, -80, 0), params)
	return if hit then hit.Position else pos
end

local function disc(pos: Vector3, radius: number, color: Color3, transparency: number): Part
	local d = Instance.new("Part")
	d.Shape = Enum.PartType.Cylinder
	d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
	d.Material = Enum.Material.Neon
	d.Color = color
	d.Transparency = transparency
	d.Size = Vector3.new(0.15, radius * 2, radius * 2)
	d.CFrame = CFrame.new(pos + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	d.Parent = fx
	return d
end

-- Telegraph: a faint ring the size of the hit, and a disc inside it that fills up as the hit lands.
local function telegraph(pos: Vector3, radius: number, duration: number, mine: boolean)
	local color = if mine then RING_MINE else RING_OTHER
	local ring = disc(pos, radius, color, if mine then 0.62 else 0.78)
	local fill = disc(pos + Vector3.new(0, 0.03, 0), 0.2, color, if mine then 0.35 else 0.6)
	local info = TweenInfo.new(duration, Enum.EasingStyle.Linear)
	TweenService:Create(fill, info, { Size = Vector3.new(0.15, radius * 2, radius * 2) }):Play()
	task.delay(duration, function()
		ring:Destroy()
		fill:Destroy()
	end)
end

local function shockwave(pos: Vector3, radius: number)
	local w = disc(pos, 1, Color3.fromRGB(235, 248, 255), 0.25)
	w.Material = Enum.Material.SmoothPlastic
	local info = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(w, info, { Size = Vector3.new(0.15, radius * 2.1, radius * 2.1), Transparency = 1 }):Play()
	task.delay(0.5, function()
		w:Destroy()
	end)
end

local function near(pos: Vector3, range: number): boolean
	return (Workspace.CurrentCamera.CFrame.Position - pos).Magnitude < range
end

-- The thrown snowball: an arc from the prop's head to the landing spot.
local function lob(from: Vector3, to: Vector3, flight: number, radius: number, mine: boolean)
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Anchored, ball.CanCollide, ball.CanQuery, ball.CanTouch = true, false, false, false
	ball.Material = Enum.Material.Snow
	ball.Color = Color3.fromRGB(248, 252, 255)
	local size = math.clamp(0.9 + radius * 0.22, 1.2, 4)
	ball.Size = Vector3.new(size, size, size)
	ball.CFrame = CFrame.new(from)
	ball.Parent = fx
	local height = math.clamp((to - from).Magnitude * 0.3, 5, 26)
	local start = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local u = math.clamp((os.clock() - start) / flight, 0, 1)
		ball.CFrame = CFrame.new(from:Lerp(to, u) + Vector3.new(0, 4 * height * u * (1 - u), 0)) * CFrame.Angles(u * 9, u * 5, 0)
		if u >= 1 then
			conn:Disconnect()
			ball:Destroy()
			if near(to, 260) then
				Effects.burst(to, radius * 0.7)
				shockwave(to, radius * 0.8)
				Effects.sound("Smash", if mine then 0.8 else 0.4, 1.15 + math.random() * 0.2)
			end
		end
	end)
end

-- Animations: each returns true when finished. t is seconds since it started.
local function throwAnim(target: Vector3, windUp: number)
	return function(e: Entry, t: number): boolean
		e.leanDir = flat(target - e.base.Position)
		if t < windUp then
			local k = ease(t / windUp)
			e.lean = -0.32 * k -- rear back
			e.sy, e.sxz = 1 - 0.14 * k, 1 + 0.06 * k
			e.arms = 0.9 * k
			return false
		end
		local r = t - windUp
		local k = math.clamp(r / 0.45, 0, 1)
		-- Lunge forward and stretch, then spring back to rest.
		local spring = math.exp(-7 * r) * math.cos(r * 16)
		e.lean = 0.36 * spring
		e.sy = 1 + 0.12 * spring
		e.sxz = 1 - 0.05 * spring
		e.arms = 0.9 * (1 - ease(k))
		return r > 0.7
	end
end

local function stompAnim(windUp: number, splash: number)
	return function(e: Entry, t: number): boolean
		if t < windUp then
			local k = ease(t / windUp)
			e.hop = 5 * k
			e.sy, e.sxz = 1 + 0.1 * k, 1 - 0.04 * k
			e.arms = 1.1 * k
			-- Shiver just before the slam.
			e.lean = if k > 0.7 then 0.05 * math.sin(t * 60) else 0
			return false
		end
		local r = t - windUp
		if r < 0.1 then
			local k = r / 0.1
			e.hop = 5 * (1 - k * k)
			e.arms = 1.1
			return false
		end
		local s = r - 0.1
		local spring = math.exp(-6 * s) * math.cos(s * 18)
		e.hop = 0
		e.lean = 0
		e.sy = 1 - 0.2 * spring
		e.sxz = 1 + 0.1 * spring
		e.arms = 1.1 * math.max(0, 1 - s * 2.5)
		return s > 0.8
	end
end

local function wobbleAnim(away: Vector3)
	return function(e: Entry, t: number): boolean
		e.leanDir = away
		local decay = math.exp(-5 * t)
		e.lean = 0.28 * decay * math.sin(t * 20)
		e.sy = 1 - 0.1 * decay * math.abs(math.cos(t * 20))
		return t > 0.9
	end
end

local function cheerAnim()
	return function(e: Entry, t: number): boolean
		-- Two happy little hops.
		local u = (t % 0.32) / 0.32
		e.hop = if t < 0.64 then 1.8 * math.sin(u * math.pi) else 0
		e.sy = if t < 0.64 then 1 + 0.08 * math.sin(u * math.pi) else 1
		e.arms = if t < 0.64 then 0.6 else 0
		return t > 0.66
	end
end

local function defeatAnim()
	return function(e: Entry, t: number): boolean
		local k = ease(t / 0.22)
		e.sy = 1 - 0.75 * k
		e.sxz = 1 + 0.35 * k
		e.yaw = 2.5 * k
		return t > 0.22
	end
end

local function respawnAnim()
	return function(e: Entry, t: number): boolean
		local k = math.clamp(t / 0.5, 0, 1)
		-- Overshoot pop: 0.2 -> ~1.12 -> 1.
		e.scale = 1 - 0.8 * math.exp(-7 * k) * math.cos(k * 9)
		return t > 0.5
	end
end

local function step()
	local cam = Workspace.CurrentCamera.CFrame.Position
	local now = os.clock()
	for _, e in entries do
		if e.hidden then
			continue
		end
		local close = (cam - e.base.Position).Magnitude < ANIM_RANGE
		if e.anim then
			rest(e)
			local done = e.anim(e, now - e.animStart)
			if done then
				e.anim = nil
				rest(e)
			end
			if close or done then
				apply(e)
			end
		elseif close then
			-- Idle: slow breathing so they read as alive, not scenery.
			rest(e)
			local b = math.sin(now * 2.2 + e.phase)
			e.sy = 1 + 0.035 * b
			e.sxz = 1 - 0.012 * b
			apply(e)
		elseif e.posed then
			rest(e)
			apply(e)
			e.posed = false
		end
	end
end

-- Called by Balls when this client smashes one: squash flat before it disappears.
function Living.isLiving(model: Model): boolean
	return Config.Living.Kinds[model.Name] ~= nil
end

function Living.defeat(model: Model): number
	local e = index(model)
	if not e then
		return 0
	end
	play(e, defeatAnim())
	task.delay(0.24, function()
		e.hidden = true
		e.anim = nil
		rest(e)
		apply(e)
	end)
	return 0.22
end

function Living.respawn(model: Model)
	local e = index(model)
	if e then
		e.hidden = false
		play(e, respawnAnim())
	end
end

local function onEffect(kind: string, who: any, a: any, b: any, c: any)
	if kind == "livingAttack" then
		local model: Model, landAt: Vector3, info = a, b, c
		if typeof(model) ~= "Instance" or typeof(landAt) ~= "Vector3" or type(info) ~= "table" then
			return
		end
		local e = index(model)
		local mine = who == player
		local ground = groundAt(landAt)
		local total = info.windUp + info.flight
		if e and not e.hidden then
			if info.attack == "stomp" then
				play(e, stompAnim(info.windUp, info.splash))
			else
				play(e, throwAnim(landAt, info.windUp))
			end
		end
		if e and e.hidden then
			return -- smashed for us: it can't hit us, so don't show it attacking
		end
		if not mine and not near(ground, 220) then
			return
		end
		telegraph(ground, info.splash, total, mine)
		if info.attack == "stomp" then
			-- "JUMP!" just before the slam for anyone standing in the ring (playtest: the timing was
			-- hard to read). The server still accepts a jump for a moment after the slam (lag).
			task.delay(math.max(0, info.windUp - 0.45), function()
				local char = player.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
				if hrp then
					local d = hrp.Position - ground
					if Vector3.new(d.X, 0, d.Z).Magnitude <= info.splash + 1.5 then
						Effects.floatText(hrp.Position + Vector3.new(0, 6, 0), "JUMP!", Color3.fromRGB(255, 230, 90), 1.6)
						Effects.sound("Whoosh", 0.7, 1.4)
					end
				end
			end)
			task.delay(info.windUp + 0.1, function()
				shockwave(ground, info.splash)
				Effects.burst(ground, 6)
				local d = (Workspace.CurrentCamera.CFrame.Position - ground).Magnitude
				if d < info.splash * 3 then
					Effects.shake(math.clamp(3 - d / (info.splash * 1.2), 0.6, 3))
				end
				if d < 200 then
					Effects.sound("BigSmash", math.clamp(1.2 - d / 200, 0.2, 1), 0.7)
				end
			end)
		elseif e then
			task.delay(info.windUp, function()
				local from = e.base.Position + Vector3.new(0, e.height + 0.5, 0)
				if near(from, 260) then
					Effects.sound("Whoosh", if mine then 0.7 else 0.35, 1.1)
				end
				lob(from, ground + Vector3.new(0, 0.6, 0), info.flight, info.splash, mine)
			end)
		end
	elseif kind == "raidDown" then
		-- The Raid Boss is beaten: squash it with a big burst (the server removes it after).
		local model: Model = a
		if typeof(model) == "Instance" then
			local pos = model:GetPivot().Position
			Living.defeat(model)
			if near(pos, 300) then
				Effects.burst(pos + Vector3.new(0, 10, 0), 14)
				Effects.sound("BigSmash", 1, 0.5)
				Effects.shake(2)
			end
		end
	elseif kind == "livingBump" then
		local model: Model, pos: Vector3 = a, b
		local e = typeof(model) == "Instance" and index(model)
		if e and not e.hidden and typeof(pos) == "Vector3" then
			play(e, wobbleAnim(flat(e.base.Position - pos)))
			if who == player then
				Effects.sound("Smash", 0.5, 0.7)
			end
		end
	elseif kind == "livingHit" then
		local pos: Vector3, loss: number, model: Model = a, b, c
		if typeof(pos) ~= "Vector3" then
			return
		end
		if near(pos, 200) then
			Effects.burst(pos, 3)
		end
		if who == player and loss and loss > 0 then
			Effects.floatText(pos + Vector3.new(0, 5, 0), "-" .. Format.short(loss) .. " snow", Color3.fromRGB(255, 140, 120), 1.1)
		end
		local e = typeof(model) == "Instance" and index(model)
		if e and not e.hidden and not e.anim then
			play(e, cheerAnim())
		end
	end
end

function Living.init()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local effect = remotes:WaitForChild("Effect") :: RemoteEvent
	effect.OnClientEvent:Connect(onEffect)
	RunService.RenderStepped:Connect(step)
	task.spawn(function()
		local props = Workspace:WaitForChild("Map"):WaitForChild("Props")
		for _, d in props:GetDescendants() do
			if d:IsA("Model") and Config.Living.Kinds[d.Name] then
				index(d)
			end
		end
		props.DescendantAdded:Connect(function(d)
			if d:IsA("Model") and Config.Living.Kinds[d.Name] then
				task.defer(index, d)
			end
		end)
	end)
end

return Living
