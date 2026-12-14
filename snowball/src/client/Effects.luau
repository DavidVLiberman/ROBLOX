--!nonstrict
-- Juice: snow bursts, flying chunks, floating numbers, sounds, camera shake, knockback.
local Debris = game:GetService("Debris")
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
function Effects.shake(amount: number)
	shake = math.max(shake, amount)
end

local function floatText(pos: Vector3, text: string, color: Color3, size: number?)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = pos
	anchor.Parent = Workspace
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(260, 70)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 400
	bb.Parent = anchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.2
	label.Parent = bb
	bb.Size = UDim2.fromOffset(260 * (size or 1), 70 * (size or 1))
	TweenService:Create(anchor, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = pos + Vector3.new(0, 10, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anchor, 1.5)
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
			if r then
				floatText(r.Position + Vector3.new(0, 5, 0), "+" .. Format.short(a) .. " 🪙", Color3.fromRGB(255, 215, 70), if mine then 1.4 else 0.8)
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
			if (cam.CFrame.Position - pos).Magnitude < 500 then
				burst(pos, radius)
				if mine then
					Effects.sound(if radius >= 6 then "BigSmash" else "Smash", 1, 0.85 + math.random() * 0.3)
					Effects.shake(math.clamp(radius / 6, 0.3, 2.5))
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

	RunService.RenderStepped:Connect(function(dt)
		if shake > 0.01 then
			local cam = Workspace.CurrentCamera
			cam.CFrame = cam.CFrame * CFrame.Angles((math.random() - 0.5) * 0.02 * shake, (math.random() - 0.5) * 0.02 * shake, 0)
			shake = math.max(0, shake - dt * 4)
		end
	end)
end

return Effects
