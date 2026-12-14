--!nonstrict
-- Juice: snow bursts, flying chunks, floating numbers, sounds, camera shake, knockback.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Audio = require(script.Parent.Audio)
local Format = require(ReplicatedStorage.Shared.Format)

local player = Players.LocalPlayer
local Effects = {}
Effects.onSell = nil :: ((coins: number) -> ())?

function Effects.sound(name: string, volume: number?, pitch: number?)
	Audio.play(name, volume, pitch)
end

local shake = 0
local shakeSeed = math.random() * 100
function Effects.shake(amount: number)
	shake = math.max(shake, math.min(amount, 3))
end

local fovPunch = 0
function Effects.punchFov(amount: number)
	fovPunch = math.max(fovPunch, amount)
end

-- Your own snowball swells for a moment when it eats something.
function Effects.punchBall()
	local folder = Workspace:FindFirstChild("Snowballs")
	local ball = folder and folder:FindFirstChild(player.Name)
	if not ball or not ball:IsA("BasePart") then
		return
	end
	local d = ball:GetAttribute("Diameter") or ball.Size.X
	ball.Size = Vector3.one * d * 1.14
	TweenService:Create(ball, TweenInfo.new(0.35, Enum.EasingStyle.Elastic), { Size = Vector3.one * (ball:GetAttribute("Diameter") or d) }):Play()
end

-- Pooled number popups: pop in with a bounce, drift up, fade.
local popPool: { { anchor: Part, label: TextLabel, scale: UIScale, busy: boolean } } = {}
local function getPop()
	for _, p in popPool do
		if not p.busy then
			return p
		end
	end
	if #popPool >= 10 then
		return nil
	end
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Parent = Workspace.CurrentCamera
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(280, 76)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 250
	bb.Parent = anchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Parent = bb
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(14, 30, 64)
	stroke.Parent = label
	local scale = Instance.new("UIScale")
	scale.Parent = label
	local p = { anchor = anchor, label = label, scale = scale, busy = false }
	table.insert(popPool, p)
	return p
end

local function floatText(pos: Vector3, text: string, color: Color3, size: number?)
	local p = getPop()
	if not p then
		return
	end
	p.busy = true
	p.anchor.Position = pos
	p.label.Text = text
	p.label.TextColor3 = color
	p.label.TextTransparency = 0
	local stroke = p.label:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Transparency = 0
	end
	local s = size or 1
	p.scale.Scale = 0.2
	TweenService:Create(p.scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = s }):Play()
	TweenService:Create(p.anchor, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = pos + Vector3.new(0, 9, 0) }):Play()
	task.delay(0.8, function()
		TweenService:Create(p.label, TweenInfo.new(0.45), { TextTransparency = 1 }):Play()
		if stroke then
			TweenService:Create(stroke, TweenInfo.new(0.45), { Transparency = 1 }):Play()
		end
	end)
	task.delay(1.35, function()
		p.busy = false
	end)
end
Effects.floatText = floatText

-- One emitter host, reused for every burst: zero physics parts, very cheap.
Effects.quality = 1 -- 0.4 on low graphics
local host: Part? = nil
local chunks: ParticleEmitter, puff: ParticleEmitter, sparks: ParticleEmitter, confettiE: ParticleEmitter
local function emitters()
	if host and host.Parent then
		return
	end
	local h = Instance.new("Part")
	h.Name = "FxHost"
	h.Anchored = true
	h.CanCollide = false
	h.CanQuery = false
	h.CanTouch = false
	h.Transparency = 1
	h.Size = Vector3.new(1, 1, 1)
	h.Parent = Workspace.CurrentCamera
	host = h
	local function e(props): ParticleEmitter
		local pe = Instance.new("ParticleEmitter")
		pe.Rate = 0
		pe.LockedToPart = false
		for k, v in props do
			(pe :: any)[k] = v
		end
		pe.Parent = h
		return pe
	end
	chunks = e({
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(250, 253, 255)),
		Lifetime = NumberRange.new(0.7, 1.3),
		Speed = NumberRange.new(25, 55),
		SpreadAngle = Vector2.new(80, 80),
		Acceleration = Vector3.new(0, -90, 0),
		Drag = 1.5,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-200, 200),
		EmissionDirection = Enum.NormalId.Top,
		LightInfluence = 0.6,
	})
	puff = e({
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(Color3.new(1, 1, 1)),
		Lifetime = NumberRange.new(0.8, 1.4),
		Speed = NumberRange.new(4, 14),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 2,
		LightInfluence = 0.8,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) }),
	})
	sparks = e({
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(170, 230, 255)),
		LightEmission = 1,
		Lifetime = NumberRange.new(0.4, 0.8),
		Speed = NumberRange.new(20, 40),
		SpreadAngle = Vector2.new(180, 180),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0) }),
	})
	confettiE = e({
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 120)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 220, 80)),
			ColorSequenceKeypoint.new(0.66, Color3.fromRGB(90, 220, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 110, 255)),
		}),
		LightEmission = 0.8,
		Lifetime = NumberRange.new(1.2, 2),
		Speed = NumberRange.new(30, 60),
		SpreadAngle = Vector2.new(60, 60),
		Acceleration = Vector3.new(0, -40, 0),
		Drag = 1,
		Size = NumberSequence.new(0.7),
		RotSpeed = NumberRange.new(-300, 300),
		EmissionDirection = Enum.NormalId.Top,
	})
end

local function emitAt(pe: ParticleEmitter, pos: Vector3, count: number)
	emitters();
	(host :: Part).Position = pos
	pe:Emit(math.max(1, math.floor(count * Effects.quality)))
end

local function burst(pos: Vector3, radius: number, color: Color3?)
	emitters()
	local r = math.clamp(radius, 1, 40)
	chunks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, math.clamp(r * 0.35, 0.6, 7)), NumberSequenceKeypoint.new(1, 0) })
	chunks.Speed = NumberRange.new(20 + r, 45 + r * 2)
	chunks.Color = ColorSequence.new(color or Color3.fromRGB(250, 253, 255))
	puff.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, r * 0.7), NumberSequenceKeypoint.new(1, r * 1.6) })
	emitAt(chunks, pos + Vector3.new(0, r * 0.3, 0), math.clamp(r * 2, 10, 36))
	emitAt(puff, pos + Vector3.new(0, r * 0.3, 0), math.clamp(r, 5, 14))
	emitAt(sparks, pos + Vector3.new(0, r * 0.5, 0), 10)
end
Effects.burst = burst

local function confetti(pos: Vector3)
	emitAt(confettiE, pos + Vector3.new(0, 4, 0), 60)
end

local function root(p: Player?): BasePart?
	local char = p and p.Character
	return char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
end

function Effects.init()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local effect = remotes:WaitForChild("Effect") :: RemoteEvent
	local knock = remotes:WaitForChild("Knockback") :: RemoteEvent

	effect.OnClientEvent:Connect(function(kind: string, who: Player?, a: any, b: any, c: any)
		local mine = who == player
		if kind == "sell" then
			local r = root(who)
			if r and (mine or (Workspace.CurrentCamera.CFrame.Position - r.Position).Magnitude < 120) then
				floatText(r.Position + Vector3.new(0, 5, 0), "+" .. Format.short(a) .. " 🪙", Color3.fromRGB(255, 215, 70), if mine then 1.3 else 0.7)
			end
			if mine then
				Effects.sound("Sell", 1, 1)
				if Effects.onSell then
					Effects.onSell(a)
				end
			end
		elseif kind == "smash" then
			local pos: Vector3, radius: number, reward: number = a, b, c
			local cam = Workspace.CurrentCamera
			local dist = (cam.CFrame.Position - pos).Magnitude
			if mine or dist < 300 then
				burst(pos, if mine then radius else radius * 0.6)
				if mine then
					Effects.punchBall()
					if radius >= 6 then
						Effects.punchFov(math.clamp(radius * 0.8, 5, 12))
					end
					Effects.sound(if radius >= 6 then "BigSmash" else "Smash", 1, 0.85 + math.random() * 0.3)
					Effects.shake(math.clamp(radius / 5, 0.5, 3))
					if reward and reward > 0 then
						floatText(pos + Vector3.new(0, radius + 3, 0), "SMASH! +" .. Format.short(reward) .. " ❄️", Color3.fromRGB(150, 225, 255), 1.2)
					end
				end
			end
		elseif kind == "respawn" then
			local pos: Vector3, radius: number = a, b
			if (Workspace.CurrentCamera.CFrame.Position - pos).Magnitude < 300 then
				burst(pos, radius * 0.5)
			end
		elseif kind == "zone" or kind == "rebirth" then
			local r = root(who)
			if r then
				confetti(r.Position)
			end
			if mine then
				Effects.sound("Fanfare")
			end
		end
	end)

	knock.OnClientEvent:Connect(function(velocity: Vector3)
		local r = root(player)
		if r then
			r.AssemblyLinearVelocity = velocity
			Effects.shake(2)
			Effects.sound("Whoosh")
			Effects.sound("BigSmash", 0.8, 0.8)
		end
	end)

	local baseFov = Workspace.CurrentCamera.FieldOfView
	local fovNow = 0
	-- Runs right after the default camera so the shake isn't overwritten.
	RunService:BindToRenderStep("SnowballCameraFx", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local cam = Workspace.CurrentCamera
		if shake > 0.01 then
			-- Smooth positional shake (noise, not random jitter), fades out fast.
			local t = os.clock() * 28
			local off = Vector3.new(math.noise(t, shakeSeed), math.noise(shakeSeed, t), 0) * shake * 0.6
			cam.CFrame = cam.CFrame * CFrame.new(off) * CFrame.Angles(0, 0, math.noise(t, t) * 0.01 * shake)
			shake = math.max(0, shake - dt * 6)
		end
		if fovPunch > 0.05 or fovNow > 0.05 then
			fovNow += (fovPunch - fovNow) * math.min(1, dt * 25)
			fovPunch = math.max(0, fovPunch - dt * 30)
			cam.FieldOfView = baseFov + fovNow
		end
	end)
end

return Effects
