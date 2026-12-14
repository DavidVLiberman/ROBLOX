--!nonstrict
-- Juice: snow bursts, flying chunks, floating numbers, sounds, camera shake, knockback.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)

local player = Players.LocalPlayer
local Effects = {}
Effects.onSell = nil :: ((coins: number) -> ())?

local sounds: { [string]: Sound } = {}
function Effects.sound(name: string, volume: number?, pitch: number?)
	local id = (Config.Sounds :: any)[name]
	if not id or id == "" then
		return
	end
	local s = sounds[name]
	if not s then
		s = Instance.new("Sound")
		s.SoundId = id
		s.Parent = SoundService
		sounds[name] = s
	end
	local snd = s :: Sound
	snd.Volume = volume or 0.6
	snd.PlaybackSpeed = pitch or 1
	SoundService:PlayLocalSound(snd)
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

local function burst(pos: Vector3, radius: number, color: Color3?)
	local count = math.clamp(math.floor(radius * 1.5), 8, 26)
	for _ = 1, count do
		local chunk = Instance.new("Part")
		chunk.Shape = Enum.PartType.Ball
		local s = math.clamp(radius * (0.12 + math.random() * 0.18), 0.6, 9)
		chunk.Size = Vector3.new(s, s, s)
		chunk.Material = Enum.Material.Snow
		chunk.Color = color or Color3.fromRGB(245, 250, 255)
		chunk.CanCollide = false
		chunk.CanQuery = false
		chunk.CanTouch = false
		chunk.Position = pos + Vector3.new((math.random() - 0.5) * radius, math.random() * radius * 0.6 + 1, (math.random() - 0.5) * radius)
		chunk.Parent = Workspace
		chunk.AssemblyLinearVelocity = Vector3.new((math.random() - 0.5) * 70, 40 + math.random() * 50, (math.random() - 0.5) * 70)
		TweenService:Create(chunk, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 0.6 }):Play()
		Debris:AddItem(chunk, 1.7)
	end
	local a = Instance.new("Part")
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.Transparency = 1
	a.Size = Vector3.new(1, 1, 1)
	a.Position = pos + Vector3.new(0, 2, 0)
	a.Parent = Workspace
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.new(1, 1, 1))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, radius * 0.6), NumberSequenceKeypoint.new(1, radius * 1.4) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.8, 1.4)
	e.Speed = NumberRange.new(radius, radius * 2)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 0
	e.Parent = a
	e:Emit(math.clamp(math.floor(radius), 6, 30))
	Debris:AddItem(a, 2)
end
Effects.burst = burst

local function confetti(pos: Vector3)
	for _ = 1, 30 do
		local c = Instance.new("Part")
		c.Size = Vector3.new(0.6, 0.1, 0.6)
		c.Material = Enum.Material.Neon
		c.Color = Color3.fromHSV(math.random(), 0.8, 1)
		c.CanCollide = false
		c.CanQuery = false
		c.Position = pos + Vector3.new(0, 4, 0)
		c.Parent = Workspace
		c.AssemblyLinearVelocity = Vector3.new((math.random() - 0.5) * 60, 50 + math.random() * 40, (math.random() - 0.5) * 60)
		c.AssemblyAngularVelocity = Vector3.new(math.random() * 20, math.random() * 20, math.random() * 20)
		Debris:AddItem(c, 2.5)
	end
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
				Effects.sound("Sell", 0.7, 1.1)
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
					Effects.sound("Smash", 0.8, 0.9 + math.random() * 0.3)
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
		end
	end)

	knock.OnClientEvent:Connect(function(velocity: Vector3)
		local r = root(player)
		if r then
			r.AssemblyLinearVelocity = velocity
			Effects.shake(2)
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
