--!nonstrict
-- Local guide for a first roll. World coordinates follow the authored village
-- plaza and the Meadow route exercised in tools/test/studio/meadow.luau.
local Models = require(script.Parent.BuddyModels)
local Players = game:GetService("Players")
local Config = require(game.ReplicatedStorage.Shared.Config)
local Trail = {}
local folder, counter
local previous = -1
local v, rgb = Vector3.new, Color3.fromRGB
local ice, gold, navy = rgb(42, 174, 255), rgb(255, 179, 41), rgb(26, 57, 113)

local function part(name, shape, size, cf, color)
	local p = Instance.new("Part")
	p.Name, p.Anchored = name, true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Shape, p.Size, p.CFrame = shape, size, cf
	p.Material, p.Color = Enum.Material.SmoothPlastic, color
	p.Parent = folder
	return p
end

local function makeTrail(openBuddies)
	folder = Instance.new("Folder")
	folder.Name = "FirstGlobeTrail"
	local marks = {v(0,0,-120),v(0,0,-58),v(-22.5,0,3),v(-22.5,0,133),v(-65,0,186),v(-80,0,200)}
	local step = 0
	for i = 2, #marks do
		local from, to = marks[i-1], marks[i]
		local heading = (to-from).Unit
		local n = math.ceil((to-from).Magnitude / 6)
		local color = if i <= 4 then ice else gold
		for j = 0, n-1 do
			local pos = from:Lerp(to,j/n)
			local plaza = pos.X^2 + (pos.Z+85)^2 < 55^2 or (math.abs(pos.X) < 8 and pos.Z < 0)
			local center = pos + v(0, if plaza then .40 else .05, 0)
			local frame = CFrame.lookAt(center,center+heading)
			if step % 5 == 0 then
				for _, side in {-1,1} do
					part("Forward",Enum.PartType.Block,v(2.65,.065,.8),
						frame*CFrame.new(side,0,0)*CFrame.Angles(0,-side*.65,0), color)
				end
			else
				local foot = frame*CFrame.new(if step%2 == 0 then .82 else -.82,0,0)
				part("Boot",Enum.PartType.Cylinder,v(.07,1.3,1.6),foot*CFrame.Angles(0,0,math.pi/2),color)
				part("Heel",Enum.PartType.Block,v(1,.07,.6),foot*CFrame.new(0,0,1.2),color)
			end
			step += 1
		end
	end
	-- A glimpse of a real collectable, built with the same parts as a hatched Pip.
	local base = CFrame.new(11,.35,-88)
	for i, ring in {{8,1,navy},{7,.6,gold},{6.6,.38,ice}} do
		part("Pedestal",Enum.PartType.Cylinder,v(ring[2],ring[1],ring[1]),
			base*CFrame.new(0,({.5,1.28,1.73})[i],0)*CFrame.Angles(0,0,math.pi/2),ring[3])
	end
	local globe = part("SnowGlobe",Enum.PartType.Ball,v(8,8,8),base*CFrame.new(0,5,0),rgb(137,218,255))
	globe.Transparency = .76
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name, prompt.ActionText = "BuddyPrompt", "Snow Buddies"
	prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 12, false
	prompt.Triggered:Connect(function() openBuddies("Buddies") end)
	prompt.Parent = globe
	local pip = Models.display("Pip")
	pip:ScaleTo(2.65)
	pip:PivotTo(base*CFrame.new(0,4.4,0)*CFrame.Angles(0,.3,0))
	pip.Parent = folder
	local sign = Instance.new("BillboardGui")
	sign.Name, sign.Adornee, sign.Size = "FirstBuddy", globe, UDim2.fromOffset(164,44)
	sign.StudsOffsetWorldSpace, sign.MaxDistance = v(0,5.7,0), 64
	sign.Parent = globe
	counter = Instance.new("TextLabel")
	counter.Size, counter.BackgroundTransparency = UDim2.fromScale(1,1), 1
	counter.TextScaled, counter.Font, counter.TextColor3 = true, Enum.Font.FredokaOne, Color3.new(1,1,1)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness, stroke.Color, stroke.Parent = 2, navy, counter
	counter.Parent = sign
	folder.Parent = workspace
end

function Trail.update(state, zone, openBuddies)
	local b = state.Buddies
	if not b or (b.Hatched > 0 and state.Tutorial >= 2) or zone > 1 then
		if folder then
			folder:Destroy()
			folder, counter, previous = nil, nil, -1
		end
		return
	end
	local active = not Players.LocalPlayer:GetAttribute("Fight")
	if not folder and active then makeTrail(openBuddies) end
	if not folder then return end
	local parent = if active then workspace else nil
	if folder.Parent ~= parent then folder.Parent = parent end
	counter.Parent.Enabled = b.Hatched == 0
	local count = math.min(state.Smashed,Config.FirstGlobe)
	if count ~= previous then
		previous = count
		counter.Text = if count >= Config.FirstGlobe then "Globe ready!" else "First Buddy\nSmash "..count.." / "..Config.FirstGlobe
	end
end
return Trail
