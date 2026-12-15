--!nonstrict
-- Giant Snowman. All geometry is built once. A single tween poses the face and both
-- branches, including their accessories, only when the server changes Awake.
local TweenService = game:GetService("TweenService")
local Effects = require(script.Parent.Effects)
local Awakening = {}
local cf, rot, vec, rgb = CFrame.new, CFrame.Angles, Vector3.new, Color3.fromRGB
local felt, snow = Enum.Material.Fabric, Enum.Material.Snow
local berry, ivory, ink = rgb(221,43,63), rgb(255,245,212), rgb(30,38,68)

function Awakening.init()
	local model = workspace:WaitForChild("Map"):WaitForChild("Hub"):WaitForChild("GiantSnowman")
	local head = model:WaitForChild("Head")
	local face = cf(head.Position) * rot(0, math.rad(-30), 0)
	local headParts, arms = {}, {}
	local function detail(name, size, at, color, material, shape)
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.CanTouch, part.CanQuery, part.CanCollide, part.CastShadow = false, false, false, false
		part.Shape = shape or Enum.PartType.Ball
		part.Size, part.CFrame = size, at
		part.Material, part.Color = material, color
		part.Parent = model
		return part
	end
	local function attach(part)
		headParts[part] = face:ToObjectSpace(part.CFrame)
	end

	-- The built-in eyes, carrot and hat follow the same nod as the sculpted details.
	for _, part in model:GetChildren() do
		local name = part.Name
		if name == "Arm" then
			local side = if part.Position.X < head.Position.X then -1 else 1
			local pivot = face * cf(side * 7, -10.5, 0)
			local pieces = { [part] = cf(side * 7, 0, 0) }
			arms[side] = { pivot = pivot, parts = pieces }
			part.Size = vec(15, 1.35, 1.35)
			part.Shape = Enum.PartType.Cylinder
			-- White cuffs, knitted mittens and thumbs.
			local function glove(label, at, size, color, shape)
				local item = detail(label, size, pivot * at, color, felt, shape)
				pieces[item] = at
			end
			glove("Cuff", cf(side * 13.5, 0, 0), vec(1.5, 3.5, 3.5), ivory, Enum.PartType.Cylinder)
			glove("Mitten", cf(side * 16.1, 0, 0), vec(5.4, 4.3, 3.6), berry)
			glove("Thumb", cf(side * 15.2, 1.75, -0.65) * rot(0,0,-side * 0.5), vec(1.9, 2.8, 2), berry)
		elseif name == "Head" or name == "Eye" or name:sub(1,3) == "Hat" or name == "Carrot" then
			if name == "Hat" or name == "HatBrim" then
				part.Color, part.Material = ink, felt
			elseif name == "Carrot" then
				part.Size = vec(3.1, 2.4, 2.4)
				part.CFrame = face * cf(0,-0.4,-7.65) * rot(0,math.pi/2,0)
			end
			attach(part)
		elseif name == "Scarf" then
			part.Color = berry
		end
	end
	attach(detail("CarrotTip", vec(1.9,1.9,5.2), face * cf(0,-0.4,-9.3), rgb(255,147,39), Enum.Material.SmoothPlastic))
	for i = -3, 3 do
		local x, y = i * 1.05, -2.95 + i * i * 0.125
		local z = -math.sqrt(49 - x*x - y*y)
		attach(detail("Coal", vec(0.74,0.74,0.74), face * cf(x,y,z), ink, Enum.Material.SmoothPlastic))
	end
	for _, side in {-1,1} do
		attach(detail("Blush", vec(2.5,1.2,0.46), face * cf(4.05*side,-0.75,-5.6) * rot(0,-side*0.62,0), rgb(255,158,150), snow))
		attach(detail("Glint", vec(0.53,0.53,0.53), face * cf(2.4*side-0.29,2.28,-6.86), ivory, Enum.Material.Neon))
	end
	attach(detail("Snowcap", vec(10.7,1.45,10.7), face * cf(0,14.45,0), Color3.new(1,1,1), snow))
	for i = -1,1 do
		attach(detail("Holly", vec(1.45,3.2,0.7), face * cf(-3.4+i,8.75,-4.05) * rot(0,0,-i*0.81), rgb(27,140,104), felt))
	end
	attach(detail("Berry", vec(1.75,1.75,1.75), face * cf(-3.35,7.95,-4.58), berry, felt))
	local tail = face * cf(4.25,-10.1,-7.8) * rot(-0.07,-0.3,0.13)
	detail("ScarfTail", vec(3.8,10.1,1.45), tail, berry, felt, Enum.PartType.Block)
	for _, y in {-3.7,-2.6} do
		detail("ScarfStripe", vec(3.84,0.56,1.5), tail * cf(0,y,0), ivory, felt, Enum.PartType.Block)
	end
	detail("Knot", vec(4.2,3.6,3.3), face * cf(3.55,-5.55,-6.85), berry, felt)

	local stars = Instance.new("ParticleEmitter")
	stars.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	stars.Color = ColorSequence.new(rgb(255,242,168), rgb(139,245,255))
	stars.Size = NumberSequence.new(1.65,0)
	stars.Lifetime = NumberRange.new(1.1,2.1)
	stars.Speed = NumberRange.new(12,25)
	stars.SpreadAngle = Vector2.new(160,160)
	stars.LightEmission = 1
	stars.Enabled = false
	stars.Parent = head
	local light = Instance.new("PointLight")
	light.Color = rgb(108,221,255)
	light.Range, light.Brightness, light.Enabled = 32, 1.7, false
	light.Parent = head

	local function pose(t)
		local wave = math.sin(math.pi * t)
		local neck = face * cf(0, 0.8*t, 0) * rot(-0.14 + 0.24*t, 0.18*wave, -0.085*wave)
		for part, offset in headParts do
			part.CFrame = neck * offset
		end
		for side, arm in arms do
			local angle = side * (-0.32 + 1.13*t) + 0.17*wave
			local shoulder = arm.pivot * rot(0, 0, angle)
			for part, offset in arm.parts do
				part.CFrame = shoulder * offset
			end
		end
	end
	local amount = Instance.new("NumberValue")
	amount.Changed:Connect(pose)
	local function update()
		local awake = model:GetAttribute("Awake") == true
		light.Enabled = awake and Effects.quality >= 1
		if awake then
			stars:Emit(math.ceil(48 * Effects.quality))
		end
		local info = TweenInfo.new(if awake then 1.1 else 1.5, if awake then Enum.EasingStyle.Back else Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		TweenService:Create(amount, info, { Value = if awake then 1 else 0 }):Play()
	end
	pose(0)
	model:GetAttributeChangedSignal("Awake"):Connect(update)
	update()
end

return Awakening
