-- Generates map/OriginalLayout.rbxm (the whole world) with Lune: `lune run tools/buildmap.luau`
-- Zones run along +Z: zone k covers z = (k-1)*240 .. k*240. The hub village sits at z < 0.
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")

local Instance = roblox.Instance
local Vector3 = roblox.Vector3
local CFrame = roblox.CFrame
local Color3 = roblox.Color3
local Enum = roblox.Enum
local UDim2 = roblox.UDim2

local ZONE_LEN = 240
local HALF_W = 110
local NZONES = 5

-- Deterministic random -------------------------------------------------------
local seed = 1337
local function rand(): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end
local function rrange(a: number, b: number): number
	return a + (b - a) * rand()
end
local function pick<T>(t: { T }): T
	return t[math.floor(rand() * #t) + 1]
end

local rgb = Color3.fromRGB
local M = Enum.Material
local SNOW = rgb(244, 248, 255)

-- Part helpers ---------------------------------------------------------------------
local function part(parent, name: string, size, cf, color, material, shape: string?)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape == "Ball" then
		p.Shape = Enum.PartType.Ball
	elseif shape == "Cylinder" then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Parent = parent
	return p
end

local function wedge(parent, name, size, cf, color, material)
	local p = Instance.new("WedgePart")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Vertical cylinder whose bottom sits at `base`.
local function vcyl(parent, name, height, diameter, base, color, material)
	return part(parent, name, Vector3.new(height, diameter, diameter), CFrame.new(base + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2), color, material, "Cylinder")
end

local function ball(parent, name, d, center, color, material)
	return part(parent, name, Vector3.new(d, d, d), CFrame.new(center), color, material, "Ball")
end

local function model(parent, name: string)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

local function folder(parent, name: string)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function sign(p, face, text: string, bg, fg, ppu: number?)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = ppu or 20
	g.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundColor3 = bg or rgb(20, 40, 80)
	l.BackgroundTransparency = if bg then 0 else 1
	l.TextColor3 = fg or rgb(255, 255, 255)
	l.TextScaled = true
	l.FontFace = roblox.Font.fromEnum(Enum.Font.FredokaOne)
	l.Text = text
	l.TextStrokeTransparency = 0.3
	l.Parent = g
	g.Parent = p
	return g
end

-- Local-space placement: everything for a prop is built relative to an origin CFrame.
local function at(origin, x, y, z)
	return origin * CFrame.new(x, y, z)
end

-- Props --------------------------------------------------------------------------
-- Each builder: (m: Model, o: CFrame, s: number scale) -> radius
local wood = rgb(120, 80, 50)
local darkWood = rgb(90, 58, 36)
local pineGreen = rgb(40, 110, 70)

local function pine(m, o, s)
	local trunkH = 4 * s
	vcyl(m, "Trunk", trunkH, 1.6 * s, at(o, 0, 0, 0).Position, darkWood, M.Wood)
	local y = trunkH * 0.7
	local tiers = { { 9, 5 }, { 7, 4.5 }, { 4.6, 4 }, { 2.4, 3 } }
	for _, t in tiers do
		local d, h = t[1] * s, t[2] * s
		vcyl(m, "Leaves", h, d, at(o, 0, y, 0).Position, pineGreen, M.Grass)
		vcyl(m, "SnowCap", 0.5 * s, d * 0.92, at(o, 0, y + h, 0).Position, SNOW, M.Snow)
		y += h * 0.72
	end
	return 4.5 * s
end

local function fence(m, o, s)
	for _, x in { -5, 0, 5 } do
		part(m, "Post", Vector3.new(0.8, 4, 0.8), at(o, x, 2, 0), wood, M.Wood)
		part(m, "Snow", Vector3.new(1, 0.3, 1), at(o, x, 4.15, 0), SNOW, M.Snow)
	end
	part(m, "Rail", Vector3.new(10.6, 0.6, 0.4), at(o, 0, 1.4, 0), wood, M.WoodPlanks)
	part(m, "Rail", Vector3.new(10.6, 0.6, 0.4), at(o, 0, 3, 0), wood, M.WoodPlanks)
	return 5.2
end

local function snowman(m, o, s)
	ball(m, "Bottom", 4 * s, at(o, 0, 1.8 * s, 0).Position, SNOW, M.Snow)
	ball(m, "Middle", 3 * s, at(o, 0, 4.4 * s, 0).Position, SNOW, M.Snow)
	ball(m, "Head", 2.2 * s, at(o, 0, 6.6 * s, 0).Position, SNOW, M.Snow)
	part(m, "Carrot", Vector3.new(1.4 * s, 0.4 * s, 0.4 * s), at(o, 0, 6.6 * s, -1.4 * s) * CFrame.Angles(0, math.pi / 2, 0), rgb(255, 130, 30), M.SmoothPlastic, "Cylinder")
	ball(m, "Coal", 0.35 * s, at(o, -0.45 * s, 7 * s, -0.95 * s).Position, rgb(20, 20, 25), M.SmoothPlastic)
	ball(m, "Coal", 0.35 * s, at(o, 0.45 * s, 7 * s, -0.95 * s).Position, rgb(20, 20, 25), M.SmoothPlastic)
	vcyl(m, "Hat", 1.2 * s, 1.6 * s, at(o, 0, 7.5 * s, 0).Position, rgb(25, 25, 30), M.SmoothPlastic)
	return 2.2 * s
end

local function bench(m, o, s)
	part(m, "Seat", Vector3.new(6, 0.5, 2), at(o, 0, 1.8, 0), wood, M.WoodPlanks)
	part(m, "Back", Vector3.new(6, 2, 0.4), at(o, 0, 3, 0.9), wood, M.WoodPlanks)
	part(m, "Snow", Vector3.new(6, 0.3, 2), at(o, 0, 2.2, 0), SNOW, M.Snow)
	for _, x in { -2.6, 2.6 } do
		part(m, "Leg", Vector3.new(0.5, 1.8, 2), at(o, x, 0.9, 0), rgb(50, 50, 60), M.Metal)
	end
	return 3.2
end

local function present(m, o, s)
	local c = pick({ rgb(220, 50, 60), rgb(50, 160, 80), rgb(60, 110, 230), rgb(170, 80, 220) })
	local size = rrange(2.5, 4)
	part(m, "Box", Vector3.new(size, size, size), at(o, 0, size / 2, 0), c, M.SmoothPlastic)
	part(m, "Ribbon", Vector3.new(size + 0.1, size + 0.1, 0.5), at(o, 0, size / 2, 0), rgb(255, 215, 60), M.SmoothPlastic)
	part(m, "Ribbon", Vector3.new(0.5, size + 0.1, size + 0.1), at(o, 0, size / 2, 0), rgb(255, 215, 60), M.SmoothPlastic)
	ball(m, "Bow", 1.2, at(o, 0, size + 0.4, 0).Position, rgb(255, 215, 60), M.SmoothPlastic)
	return size * 0.7
end

local function bush(m, o, s)
	for i = 1, 3 do
		local d = rrange(2.5, 3.8)
		local p = at(o, (i - 2) * 1.8, d * 0.4, rrange(-0.6, 0.6)).Position
		ball(m, "Bush", d, p, rgb(50, 120, 70), M.Grass)
		ball(m, "Snow", d * 0.8, p + Vector3.new(0, d * 0.25, 0), SNOW, M.Snow)
	end
	return 3
end

local function sled(m, o, s)
	part(m, "Deck", Vector3.new(2.4, 0.4, 5), at(o, 0, 1.2, 0), rgb(200, 40, 50), M.WoodPlanks)
	for _, x in { -1, 1 } do
		part(m, "Runner", Vector3.new(0.3, 0.3, 5.6), at(o, x, 0.4, 0), rgb(200, 200, 210), M.Metal)
		part(m, "Strut", Vector3.new(0.3, 0.9, 0.3), at(o, x, 0.8, -1.6), rgb(200, 200, 210), M.Metal)
		part(m, "Strut", Vector3.new(0.3, 0.9, 0.3), at(o, x, 0.8, 1.6), rgb(200, 200, 210), M.Metal)
	end
	return 3
end

local function lamp(m, o, s)
	vcyl(m, "Pole", 9 * s, 0.6 * s, o.Position, rgb(40, 40, 50), M.Metal)
	local bulb = ball(m, "Bulb", 1.6 * s, at(o, 0, 9.4 * s, 0).Position, rgb(255, 230, 150), M.Neon)
	local light = Instance.new("PointLight")
	light.Range = 18
	light.Brightness = 1.5
	light.Color = rgb(255, 220, 150)
	light.Parent = bulb
	return 1.5 * s
end

local function cabin(m, o, s, wallColor)
	local w, h, d = 14 * s, 8 * s, 11 * s
	part(m, "Walls", Vector3.new(w, h, d), at(o, 0, h / 2, 0), wallColor or rgb(150, 90, 55), M.WoodPlanks)
	local roofH = 4.5 * s
	wedge(m, "Roof", Vector3.new(w + 1.5 * s, roofH, d / 2 + 1 * s), at(o, 0, h + roofH / 2, -(d / 4 + 0.5 * s)), rgb(170, 60, 50), M.Slate)
	wedge(m, "Roof", Vector3.new(w + 1.5 * s, roofH, d / 2 + 1 * s), at(o, 0, h + roofH / 2, d / 4 + 0.5 * s) * CFrame.Angles(0, math.pi, 0), rgb(170, 60, 50), M.Slate)
	wedge(m, "RoofSnow", Vector3.new(w + 1.6 * s, roofH * 0.35, d / 2 + 1.1 * s), at(o, 0, h + roofH * 0.9, -(d / 4 + 0.5 * s) * 0.4), SNOW, M.Snow)
	part(m, "Door", Vector3.new(2.6 * s, 4.6 * s, 0.3), at(o, 0, 2.3 * s, -d / 2 - 0.1), darkWood, M.Wood)
	for _, x in { -w / 3.2, w / 3.2 } do
		part(m, "Window", Vector3.new(2.4 * s, 2.2 * s, 0.3), at(o, x, h * 0.6, -d / 2 - 0.1), rgb(255, 210, 120), M.Neon)
	end
	part(m, "Chimney", Vector3.new(2 * s, 5 * s, 2 * s), at(o, w / 3, h + 3.5 * s, d / 5), rgb(120, 110, 110), M.Brick)
	return math.max(w, d) * 0.55
end

local function logpile(m, o, s)
	local rows = { 3, 2, 1 }
	for r, n in rows do
		for i = 1, n do
			local x = (i - (n + 1) / 2) * 1.9
			part(m, "Log", Vector3.new(7, 1.8, 1.8), at(o, 0, 0.9 + (r - 1) * 1.55, x) * CFrame.Angles(0, 0, 0), darkWood, M.Wood, "Cylinder")
		end
	end
	part(m, "Snow", Vector3.new(7, 0.4, 2.2), at(o, 0, 4.1, 0), SNOW, M.Snow)
	return 4
end

local function campfire(m, o, s)
	for i = 1, 5 do
		local a = i * math.pi * 2 / 5
		ball(m, "Stone", 1.2, at(o, math.cos(a) * 1.8, 0.4, math.sin(a) * 1.8).Position, rgb(110, 110, 120), M.Slate)
	end
	part(m, "Log", Vector3.new(3, 0.7, 0.7), at(o, 0, 0.5, 0) * CFrame.Angles(0, 0.6, 0.3), darkWood, M.Wood, "Cylinder")
	part(m, "Log", Vector3.new(3, 0.7, 0.7), at(o, 0, 0.5, 0) * CFrame.Angles(0, -0.6, -0.3), darkWood, M.Wood, "Cylinder")
	local fire = ball(m, "Fire", 1.6, at(o, 0, 1.2, 0).Position, rgb(255, 140, 40), M.Neon)
	local light = Instance.new("PointLight")
	light.Range = 16
	light.Color = rgb(255, 150, 60)
	light.Brightness = 2
	light.Parent = fire
	return 2.4
end

local function rowboat(m, o, s)
	part(m, "Hull", Vector3.new(4 * s, 1.6 * s, 9 * s), at(o, 0, 0.8 * s, 0), rgb(160, 90, 50), M.WoodPlanks)
	wedge(m, "Bow", Vector3.new(4 * s, 1.6 * s, 3 * s), at(o, 0, 0.8 * s, -6 * s), rgb(160, 90, 50), M.WoodPlanks)
	part(m, "Seat", Vector3.new(4 * s, 0.4 * s, 1 * s), at(o, 0, 1.6 * s, 0), rgb(220, 220, 230), M.WoodPlanks)
	part(m, "Snow", Vector3.new(3.4 * s, 0.4 * s, 7 * s), at(o, 0, 1.7 * s, 1 * s), SNOW, M.Snow)
	return 5 * s
end

local function icestack(m, o, s)
	local n = math.floor(rrange(3, 6))
	for i = 1, n do
		local size = rrange(3, 5) * s
		part(m, "Ice", Vector3.new(size, size, size), at(o, rrange(-2, 2) * s, size / 2 + (i > 3 and 4 * s or 0), rrange(-2, 2) * s) * CFrame.Angles(0, rand() * 3, 0), rgb(160, 220, 255), M.Ice)
	end
	return 4 * s
end

local function lighthouse(m, o, s)
	local y = 0
	for i = 1, 5 do
		vcyl(m, "Band", 5 * s, (6 - i * 0.6) * s, at(o, 0, y, 0).Position, if i % 2 == 0 then rgb(230, 230, 235) else rgb(200, 40, 50), M.SmoothPlastic)
		y += 5 * s
	end
	local top = ball(m, "Light", 3 * s, at(o, 0, y + 1.5 * s, 0).Position, rgb(255, 240, 160), M.Neon)
	local light = Instance.new("PointLight")
	light.Range = 40
	light.Brightness = 2
	light.Parent = top
	return 3.5 * s
end

local function snowfort(m, o, s)
	local r = 7 * s
	for i = 1, 10 do
		local a = i * math.pi * 2 / 10
		if i ~= 8 then
			part(m, "Wall", Vector3.new(4.6 * s, 4 * s, 2 * s), at(o, math.cos(a) * r, 2 * s, math.sin(a) * r) * CFrame.Angles(0, -a + math.pi / 2, 0), SNOW, M.Snow)
		end
	end
	vcyl(m, "Flagpole", 10 * s, 0.4 * s, o.Position, rgb(90, 90, 100), M.Metal)
	part(m, "Flag", Vector3.new(0.2, 2 * s, 3 * s), at(o, 0, 9 * s, 1.6 * s), rgb(60, 140, 255), M.Fabric)
	return r + 1
end

local function icespike(m, o, s)
	local h = rrange(14, 22) * s
	for i = 1, 3 do
		local hh = h * (1 - (i - 1) * 0.25)
		wedge(m, "Spike", Vector3.new(3 * s, hh, 3 * s), at(o, (i - 2) * 2.2 * s, hh / 2, 0) * CFrame.Angles(0, i * 1.3, 0), rgb(150, 215, 255), M.Glacier)
	end
	return 4 * s
end

local function crystals(m, o, s)
	for i = 1, 6 do
		local h = rrange(8, 18) * s
		part(m, "Crystal", Vector3.new(2.2 * s, h, 2.2 * s), at(o, rrange(-3, 3) * s, h * 0.4, rrange(-3, 3) * s) * CFrame.Angles(rrange(-0.4, 0.4), rand() * 3, rrange(-0.4, 0.4)), pick({ rgb(120, 230, 255), rgb(170, 150, 255), rgb(120, 255, 220) }), M.Glass)
	end
	return 5 * s
end

local function tent(m, o, s)
	part(m, "Base", Vector3.new(10 * s, 0.4, 8 * s), at(o, 0, 0.2, 0), rgb(80, 80, 90), M.Fabric)
	wedge(m, "Side", Vector3.new(10 * s, 6 * s, 4 * s), at(o, 0, 3 * s, -2 * s), rgb(255, 130, 40), M.Fabric)
	wedge(m, "Side", Vector3.new(10 * s, 6 * s, 4 * s), at(o, 0, 3 * s, 2 * s) * CFrame.Angles(0, math.pi, 0), rgb(255, 130, 40), M.Fabric)
	part(m, "Crate", Vector3.new(3 * s, 3 * s, 3 * s), at(o, 7 * s, 1.5 * s, 0), rgb(150, 110, 60), M.WoodPlanks)
	return 6 * s
end

local function igloo(m, o, s)
	local d = 16 * s
	ball(m, "Dome", d, at(o, 0, 0, 0).Position, rgb(235, 245, 255), M.Ice)
	part(m, "Entrance", Vector3.new(5 * s, 5 * s, 5 * s), at(o, 0, 2.5 * s, -d / 2) * CFrame.Angles(0, math.pi / 2, 0), rgb(235, 245, 255), M.Ice, "Cylinder")
	part(m, "Door", Vector3.new(0.3, 3.4 * s, 3.4 * s), at(o, 0, 2.2 * s, -d / 2 - 2.4 * s) * CFrame.Angles(0, math.pi / 2, 0), rgb(30, 40, 60), M.SmoothPlastic, "Cylinder")
	return d / 2
end

local function snowcat(m, o, s)
	part(m, "Body", Vector3.new(8 * s, 4 * s, 12 * s), at(o, 0, 4 * s, 0), rgb(230, 60, 50), M.Metal)
	part(m, "Cab", Vector3.new(7 * s, 4 * s, 5 * s), at(o, 0, 8 * s, -2 * s), rgb(230, 60, 50), M.Metal)
	part(m, "Glass", Vector3.new(6.6 * s, 2.6 * s, 0.3), at(o, 0, 8.3 * s, -4.6 * s), rgb(120, 180, 230), M.Glass)
	for _, x in { -4.6, 4.6 } do
		part(m, "Track", Vector3.new(2 * s, 3 * s, 13 * s), at(o, x * s, 1.5 * s, 0), rgb(40, 40, 45), M.DiamondPlate)
	end
	part(m, "Blade", Vector3.new(11 * s, 3 * s, 0.8 * s), at(o, 0, 1.8 * s, -7.5 * s), rgb(200, 200, 210), M.Metal)
	return 7.5 * s
end

local function plane(m, o, s)
	part(m, "Fuselage", Vector3.new(26 * s, 5 * s, 5 * s), at(o, 0, 3 * s, 0) * CFrame.Angles(0, math.pi / 2, 0.12), rgb(230, 230, 235), M.Metal, "Cylinder")
	part(m, "Wing", Vector3.new(30 * s, 0.8 * s, 6 * s), at(o, 0, 2.6 * s, -1 * s) * CFrame.Angles(0, 0, 0.15), rgb(200, 60, 60), M.Metal)
	part(m, "Tail", Vector3.new(0.8 * s, 6 * s, 4 * s), at(o, 0, 6 * s, 11 * s), rgb(200, 60, 60), M.Metal)
	part(m, "Stabilizer", Vector3.new(10 * s, 0.6 * s, 3 * s), at(o, 0, 4 * s, 11.5 * s), rgb(200, 60, 60), M.Metal)
	ball(m, "Snowdrift", 9 * s, at(o, 3 * s, 0, -12 * s).Position, SNOW, M.Snow)
	return 14 * s
end

local function lifttower(m, o, s)
	part(m, "Pole", Vector3.new(2 * s, 34 * s, 2 * s), at(o, 0, 17 * s, 0), rgb(90, 95, 110), M.Metal)
	part(m, "Arm", Vector3.new(16 * s, 1.5 * s, 1.5 * s), at(o, 0, 33 * s, 0), rgb(90, 95, 110), M.Metal)
	for _, x in { -6.5, 6.5 } do
		part(m, "Chair", Vector3.new(4 * s, 0.6 * s, 2.5 * s), at(o, x * s, 27 * s, 0), rgb(60, 130, 230), M.SmoothPlastic)
		part(m, "Hanger", Vector3.new(0.4 * s, 6 * s, 0.4 * s), at(o, x * s, 30 * s, 0), rgb(60, 60, 70), M.Metal)
	end
	return 8 * s
end

local function radiotower(m, o, s)
	local h = 60 * s
	for _, c in { { -2, -2 }, { 2, -2 }, { -2, 2 }, { 2, 2 } } do
		part(m, "Leg", Vector3.new(0.8 * s, h, 0.8 * s), at(o, c[1] * s, h / 2, c[2] * s), rgb(200, 70, 60), M.Metal)
	end
	for y = 6, h - 4, 8 * s do
		part(m, "Brace", Vector3.new(4.8 * s, 0.6 * s, 4.8 * s), at(o, 0, y, 0), rgb(230, 230, 235), M.Metal)
	end
	local top = ball(m, "Beacon", 2.4 * s, at(o, 0, h + 1.2 * s, 0).Position, rgb(255, 40, 40), M.Neon)
	local light = Instance.new("PointLight")
	light.Color = rgb(255, 50, 50)
	light.Range = 30
	light.Parent = top
	return 4 * s
end

local function yeti(m, o, s)
	local fur = rgb(235, 240, 250)
	part(m, "Legs", Vector3.new(8 * s, 8 * s, 5 * s), at(o, 0, 4 * s, 0), fur, M.Snow)
	part(m, "Body", Vector3.new(12 * s, 12 * s, 8 * s), at(o, 0, 14 * s, 0), fur, M.Snow)
	part(m, "Head", Vector3.new(7 * s, 7 * s, 7 * s), at(o, 0, 23.5 * s, 0), fur, M.Snow)
	part(m, "Face", Vector3.new(5 * s, 4 * s, 0.4), at(o, 0, 23 * s, -3.6 * s), rgb(120, 170, 220), M.SmoothPlastic)
	for _, x in { -1.2, 1.2 } do
		part(m, "Eye", Vector3.new(1 * s, 1 * s, 0.3), at(o, x * s, 23.8 * s, -3.85 * s), rgb(80, 220, 255), M.Neon)
	end
	for _, x in { -8, 8 } do
		part(m, "Arm", Vector3.new(4 * s, 13 * s, 4 * s), at(o, x * s, 13 * s, 0) * CFrame.Angles(0, 0, x > 0 and 0.25 or -0.25), fur, M.Snow)
	end
	return 9 * s
end

local function observatory(m, o, s)
	vcyl(m, "Base", 14 * s, 26 * s, o.Position, rgb(210, 210, 220), M.Concrete)
	ball(m, "Dome", 24 * s, at(o, 0, 14 * s, 0).Position, rgb(190, 200, 215), M.Metal)
	part(m, "Telescope", Vector3.new(16 * s, 3 * s, 3 * s), at(o, 0, 24 * s, -6 * s) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, 0, 0.6), rgb(60, 70, 90), M.Metal, "Cylinder")
	return 13 * s
end

-- Prop tables per zone: { name, builder, scale, required snow }
local ZONE_PROPS = {
	{
		{ "Fence", fence, 1, 5, 7 },
		{ "Present", present, 1, 8, 6 },
		{ "Bush", bush, 1, 10, 6 },
		{ "Bench", bench, 1, 14, 5 },
		{ "Snowman", snowman, 1, 18, 6 },
		{ "Sled", sled, 1, 24, 4 },
		{ "Lamp Post", lamp, 1, 32, 3 },
	},
	{
		{ "Small Pine", pine, 1.2, 100, 10 },
		{ "Campfire", campfire, 1, 150, 4 },
		{ "Log Pile", logpile, 1, 250, 6 },
		{ "Pine Tree", pine, 1.9, 450, 9 },
		{ "Big Snowman", snowman, 2.4, 800, 4 },
		{ "Giant Pine", pine, 2.8, 1300, 5 },
		{ "Cabin", cabin, 1, 2500, 3 },
	},
	{
		{ "Rowboat", rowboat, 1, 3000, 6 },
		{ "Ice Blocks", icestack, 1, 6000, 7 },
		{ "Fishing Hut", cabin, 0.8, 9000, 5 },
		{ "Frozen Pine", pine, 3.4, 16000, 8 },
		{ "Lighthouse", lighthouse, 1.2, 30000, 3 },
		{ "Snow Fort", snowfort, 1.2, 55000, 3 },
		{ "Lake House", cabin, 1.6, 85000, 3 },
	},
	{
		{ "Ice Spike", icespike, 1.4, 100000, 9 },
		{ "Crystal Cluster", crystals, 1.4, 250000, 7 },
		{ "Research Tent", tent, 1.4, 450000, 4 },
		{ "Igloo", igloo, 1.3, 800000, 4 },
		{ "Snowcat", snowcat, 1.3, 1500000, 3 },
		{ "Crashed Plane", plane, 1.4, 4000000, 2 },
	},
	{
		{ "Ski Lift Tower", lifttower, 1.4, 6000000, 6 },
		{ "Summit Pine", pine, 5, 12000000, 7 },
		{ "Ski Lodge", cabin, 2.6, 25000000, 3 },
		{ "Radio Tower", radiotower, 1.3, 50000000, 2 },
		{ "Frozen Yeti", yeti, 1.5, 120000000, 2 },
		{ "Observatory", observatory, 1.4, 300000000, 1 },
	},
}

local ZONES = {
	{ name = "SNOWY MEADOW", ground = rgb(242, 247, 255), mat = M.Snow, cost = "FREE", mult = "x1" },
	{ name = "PINE FOREST", ground = rgb(232, 242, 250), mat = M.Snow, cost = "500", mult = "x5" },
	{ name = "FROZEN LAKE", ground = rgb(226, 238, 252), mat = M.Snow, cost = "8K", mult = "x25" },
	{ name = "GLACIER PEAKS", ground = rgb(205, 230, 250), mat = M.Glacier, cost = "120K", mult = "x120" },
	{ name = "BLIZZARD SUMMIT", ground = rgb(236, 236, 252), mat = M.Snow, cost = "2.5M", mult = "x600" },
}

-- Build ----------------------------------------------------------------------------------
local map = model(nil, "Map")
local env = folder(map, "Environment")
local hub = folder(map, "Hub")
local gates = folder(map, "Gates")
local propsRoot = folder(map, "Props")
local spawns = folder(map, "Spawns")
local pads = folder(map, "SellPads")

local function spawnMarker(name, pos)
	-- Face +Z (into the zones). CFrame.new(pos) faced -Z, so every teleport left you looking back at the village.
	-- (Not CFrame.lookAt: Lune 0.10's lookAt ignores the target and still returns -Z.)
	local p = part(spawns, name, Vector3.new(4, 1, 4), CFrame.new(pos) * CFrame.Angles(0, math.pi, 0), rgb(255, 255, 255), M.SmoothPlastic)
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
end

local sellSpots = {}
local function sellPad(pos, d)
	local m = model(pads, "SellStation")
	local pad = part(m, "SellPad", Vector3.new(0.6, d, d), CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2), rgb(255, 205, 60), M.Neon, "Cylinder")
	pad.CanCollide = false
	part(m, "Rim", Vector3.new(0.4, d + 2, d + 2), CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2), rgb(60, 70, 90), M.Metal, "Cylinder")
	vcyl(m, "Post", 10, 0.8, pos + Vector3.new(0, 0, d / 2 + 2), rgb(60, 70, 90), M.Metal)
	local board = part(m, "Sign", Vector3.new(10, 4, 0.6), CFrame.new(pos + Vector3.new(0, 11, d / 2 + 2)) * CFrame.Angles(0, math.pi, 0), rgb(20, 40, 80), M.SmoothPlastic)
	sign(board, Enum.NormalId.Front, "💰 SELL SNOW", rgb(255, 200, 50), rgb(40, 30, 10))
	sign(board, Enum.NormalId.Back, "💰 SELL SNOW", rgb(255, 200, 50), rgb(40, 30, 10))
	local light = Instance.new("PointLight")
	light.Color = rgb(255, 210, 90)
	light.Range = 20
	light.Brightness = 2
	light.Parent = pad
	table.insert(sellSpots, pos)
end

-- Ground: one big under-plate plus a tile per zone.
part(env, "Horizon", Vector3.new(2048, 2, 2048), CFrame.new(0, -3, 500), rgb(238, 244, 255), M.Snow)
part(env, "HubGround", Vector3.new(HALF_W * 2 + 40, 4, 180), CFrame.new(0, -2, -90), rgb(242, 247, 255), M.Snow)
for k = 1, NZONES do
	local z0 = (k - 1) * ZONE_LEN
	part(env, "Zone" .. k .. "Ground", Vector3.new(HALF_W * 2 + 40, 4, ZONE_LEN), CFrame.new(0, -2, z0 + ZONE_LEN / 2), ZONES[k].ground, ZONES[k].mat)
end

-- Cliffs along the sides and ends, plus invisible walls.
local function cliff(x, z, w)
	local h = rrange(30, 75)
	local p = part(env, "Cliff", Vector3.new(w, h, rrange(26, 40)), CFrame.new(x, h / 2 - 2, z) * CFrame.Angles(0, rrange(-0.3, 0.3), rrange(-0.08, 0.08)), rgb(105, 115, 135), M.Rock)
	part(env, "CliffSnow", Vector3.new(w + 1, 3, p.Size.Z + 1), p.CFrame * CFrame.new(0, h / 2, 0), SNOW, M.Snow)
end
local zMin, zMax = -180, NZONES * ZONE_LEN
for z = zMin, zMax + 20, 26 do
	cliff(-(HALF_W + 18), z, rrange(24, 34))
	cliff(HALF_W + 18, z, rrange(24, 34))
end
for x = -HALF_W - 20, HALF_W + 20, 26 do
	cliff(x, zMax + 18, 30)
	cliff(x, zMin - 8, 30)
end
local function invisWall(size, pos)
	local p = part(env, "Boundary", size, CFrame.new(pos), rgb(255, 255, 255), M.SmoothPlastic)
	p.Transparency = 1
end
invisWall(Vector3.new(4, 400, zMax - zMin + 60), Vector3.new(-HALF_W - 4, 200, (zMax + zMin) / 2))
invisWall(Vector3.new(4, 400, zMax - zMin + 60), Vector3.new(HALF_W + 4, 200, (zMax + zMin) / 2))
invisWall(Vector3.new(HALF_W * 2 + 20, 400, 4), Vector3.new(0, 200, zMax + 4))
invisWall(Vector3.new(HALF_W * 2 + 20, 400, 4), Vector3.new(0, 200, zMin + 6))

-- Distant mountains for the skyline.
for i = 1, 26 do
	local a = (i / 26) * math.pi * 2
	local r = rrange(700, 900)
	local h = rrange(150, 320)
	local pos = Vector3.new(math.cos(a) * r, h / 2 - 10, 500 + math.sin(a) * r * 1.2)
	wedge(env, "Mountain", Vector3.new(rrange(220, 380), h, h * 0.9), CFrame.new(pos) * CFrame.Angles(0, a, 0), rgb(150, 165, 190), M.Rock)
	wedge(env, "MountainSnow", Vector3.new(rrange(160, 260), h * 0.45, h * 0.42), CFrame.new(pos + Vector3.new(0, h * 0.29, 0)) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, h * 0.24), SNOW, M.Snow)
end

-- Hub village ----------------------------------------------------------------------------
part(hub, "Plaza", Vector3.new(0.6, 110, 110), CFrame.new(0, 0.05, -85) * CFrame.Angles(0, 0, math.pi / 2), rgb(170, 175, 190), M.Cobblestone, "Cylinder")
part(hub, "PlazaRing", Vector3.new(0.7, 26, 26), CFrame.new(0, 0.1, -85) * CFrame.Angles(0, 0, math.pi / 2), rgb(120, 200, 255), M.Ice, "Cylinder")
part(hub, "Path", Vector3.new(16, 0.6, 60), CFrame.new(0, 0.05, -30), rgb(170, 175, 190), M.Cobblestone)

local spawn = Instance.new("SpawnLocation")
spawn.Name = "SpawnLocation"
spawn.Anchored = true
spawn.Size = Vector3.new(14, 0.4, 14)
spawn.CFrame = CFrame.new(0, 0.4, -125) * CFrame.Angles(0, math.pi, 0)
spawn.Color = rgb(120, 200, 255)
spawn.Material = M.Ice
spawn.Duration = 0
spawn.Neutral = true
spawn.TopSurface = Enum.SurfaceType.Smooth
spawn.Parent = hub
spawnMarker("Hub", Vector3.new(0, 1, -120))

-- Christmas tree in the middle of the plaza.
do
	local tree = model(hub, "ChristmasTree")
	local o = CFrame.new(0, 0, -85)
	pine(tree, o, 4.2)
	for i = 1, 40 do
		local y = rrange(4, 40)
		local radius = (1 - y / 46) * 17 + 1
		local a = rand() * math.pi * 2
		ball(tree, "Ornament", 1.8, Vector3.new(math.cos(a) * radius, y, -85 + math.sin(a) * radius), pick({ rgb(255, 60, 70), rgb(255, 215, 60), rgb(80, 180, 255), rgb(170, 90, 255) }), M.Neon)
	end
	local star = ball(tree, "Star", 4, Vector3.new(0, 47, -85), rgb(255, 220, 80), M.Neon)
	local light = Instance.new("PointLight")
	light.Range = 40
	light.Brightness = 3
	light.Color = rgb(255, 220, 120)
	light.Parent = star
end

-- Giant Snowman.
do
	local sm = model(hub, "GiantSnowman")
	local base = Vector3.new(-50, 0, -60)
	ball(sm, "Bottom", 26, base + Vector3.new(0, 11, 0), SNOW, M.Snow)
	ball(sm, "Middle", 19, base + Vector3.new(0, 29, 0), SNOW, M.Snow)
	ball(sm, "Head", 14, base + Vector3.new(0, 42, 0), SNOW, M.Snow)
	local face = CFrame.new(base + Vector3.new(0, 42, 0)) * CFrame.Angles(0, math.rad(-30), 0)
	part(sm, "Carrot", Vector3.new(7, 2, 2), face * CFrame.new(0, -0.5, -9) * CFrame.Angles(0, math.pi / 2, 0), rgb(255, 130, 30), M.SmoothPlastic, "Cylinder")
	ball(sm, "Eye", 2, (face * CFrame.new(-2.4, 2, -6)).Position, rgb(25, 25, 30), M.SmoothPlastic)
	ball(sm, "Eye", 2, (face * CFrame.new(2.4, 2, -6)).Position, rgb(25, 25, 30), M.SmoothPlastic)
	vcyl(sm, "HatBrim", 1, 16, base + Vector3.new(0, 47.5, 0), rgb(25, 25, 30), M.SmoothPlastic)
	vcyl(sm, "Hat", 8, 10, base + Vector3.new(0, 48.5, 0), rgb(25, 25, 30), M.SmoothPlastic)
	vcyl(sm, "HatBand", 1.6, 10.3, base + Vector3.new(0, 49, 0), rgb(200, 40, 50), M.SmoothPlastic)
	vcyl(sm, "Scarf", 3, 15, base + Vector3.new(0, 35.5, 0), rgb(200, 40, 50), M.Fabric)
	for i = 1, 3 do
		ball(sm, "Button", 2, (CFrame.new(base + Vector3.new(0, 24 + i * 3.4, 0)) * CFrame.Angles(0, math.rad(-30), 0) * CFrame.new(0, 0, -9.2)).Position, rgb(25, 25, 30), M.SmoothPlastic)
	end
	part(sm, "Arm", Vector3.new(16, 1.4, 1.4), CFrame.new(base + Vector3.new(-14, 33, 0)) * CFrame.Angles(0, 0, 0.5), darkWood, M.Wood)
	part(sm, "Arm", Vector3.new(16, 1.4, 1.4), CFrame.new(base + Vector3.new(14, 33, 0)) * CFrame.Angles(0, 0, -0.5), darkWood, M.Wood)
	local plaque = part(sm, "Plaque", Vector3.new(16, 5, 0.6), CFrame.new(base + Vector3.new(14, 3, -14)) * CFrame.Angles(0, math.pi + math.rad(-30), 0), rgb(20, 40, 80), M.SmoothPlastic)
	sign(plaque, Enum.NormalId.Front, "⛄ Sell snow to fill my Spirit!\nWhen I wake up: x3 BLIZZARD", rgb(20, 40, 80))
end

-- Snow Factory (sell building).
do
	local f = model(hub, "SnowFactory")
	local o = CFrame.new(55, 0, -70)
	part(f, "Building", Vector3.new(26, 18, 18), o * CFrame.new(0, 9, 0), rgb(70, 130, 210), M.SmoothPlastic)
	part(f, "Roof", Vector3.new(28, 2, 20), o * CFrame.new(0, 19, 0), SNOW, M.Snow)
	part(f, "Chimney", Vector3.new(4, 10, 4), o * CFrame.new(8, 24, 4), rgb(120, 120, 130), M.Brick)
	part(f, "Door", Vector3.new(10, 10, 0.4), o * CFrame.new(0, 5, -9.1), rgb(30, 50, 90), M.SmoothPlastic)
	local signP = part(f, "Sign", Vector3.new(22, 5, 0.6), o * CFrame.new(0, 15, -9.4), rgb(255, 200, 50), M.SmoothPlastic)
	sign(signP, Enum.NormalId.Front, "❄️ SNOW FACTORY 💰", rgb(255, 200, 50), rgb(40, 30, 10))
	sellPad(Vector3.new(55, 0, -94), 18)
end

-- Leaderboard.
do
	local lb = model(hub, "Leaderboard")
	part(lb, "Board", Vector3.new(26, 20, 1), CFrame.new(-45, 14, -140) * CFrame.Angles(0, math.pi, 0), rgb(20, 40, 80), M.SmoothPlastic)
	for _, x in { -57, -33 } do
		vcyl(lb, "Leg", 24, 1.6, Vector3.new(x, 0, -140.8), rgb(60, 70, 90), M.Metal)
	end
end

-- Welcome sign.
do
	local w = model(hub, "Welcome")
	local p = part(w, "Board", Vector3.new(34, 8, 1), CFrame.new(40, 12, -140) * CFrame.Angles(0, math.pi, 0), rgb(20, 40, 80), M.SmoothPlastic)
	sign(p, Enum.NormalId.Front, "❄️ SNOWBALL SMASH ❄️\nRoll • Smash • Sell • Grow", rgb(20, 40, 80), rgb(200, 235, 255))
	for _, x in { 26, 54 } do
		vcyl(w, "Leg", 16, 1.4, Vector3.new(x, 0, -140.8), rgb(60, 70, 90), M.Metal)
	end
end

-- Village cabins around the hub edge (decor).
for i, spot in { Vector3.new(-85, 0, -120), Vector3.new(-88, 0, -40), Vector3.new(88, 0, -120), Vector3.new(90, 0, -20), Vector3.new(-30, 0, -165) } do
	local c = model(hub, "House" .. i)
	local face = if spot.X < 0 then math.pi / 2 else -math.pi / 2
	cabin(c, CFrame.new(spot) * CFrame.Angles(0, face, 0), 1.3, pick({ rgb(160, 90, 60), rgb(90, 120, 170), rgb(170, 70, 70), rgb(110, 150, 100) }))
end
for i = 1, 10 do
	local a = i * math.pi * 2 / 10
	local p = Vector3.new(math.cos(a) * 58, 0, -85 + math.sin(a) * 58)
	lamp(model(hub, "Lamp"), CFrame.new(p), 1.2)
end

-- Zones ---------------------------------------------------------------------------------------
for k = 1, NZONES do
	local z0 = (k - 1) * ZONE_LEN
	local zinfo = ZONES[k]
	spawnMarker("Zone" .. k, Vector3.new(0, 1, z0 + 20))

	-- Entrance arch.
	local g = model(gates, "Gate" .. k)
	g:SetAttribute("Zone", k)
	for _, x in { -HALF_W + 4, HALF_W - 4 } do
		part(g, "Pillar", Vector3.new(8, 48, 8), CFrame.new(x, 24, z0), rgb(120, 190, 240), M.Ice)
		part(g, "PillarCap", Vector3.new(10, 3, 10), CFrame.new(x, 49.5, z0), SNOW, M.Snow)
	end
	local banner = part(g, "Banner", Vector3.new(HALF_W * 2 - 8, 8, 2), CFrame.new(0, 46, z0), rgb(20, 40, 80), M.SmoothPlastic)
	sign(banner, Enum.NormalId.Front, "❄️ " .. zinfo.name .. "  " .. zinfo.mult .. " SNOW ❄️", rgb(20, 40, 80), rgb(200, 235, 255), 10)
	sign(banner, Enum.NormalId.Back, "❄️ " .. zinfo.name .. " ❄️", rgb(20, 40, 80), rgb(200, 235, 255), 10)
	if k >= 2 then
		local wall = part(g, "Wall", Vector3.new(HALF_W * 2 - 16, 42, 2), CFrame.new(0, 21, z0), rgb(150, 210, 255), M.Ice)
		wall.Transparency = 0.35
		sign(wall, Enum.NormalId.Front, "🔒 " .. zinfo.name .. "\n💰 " .. zinfo.cost .. " to unlock\n" .. zinfo.mult .. " SNOW" .. (if k >= 4 then "\n⚠️ AVALANCHE ZONE" else ""), nil, rgb(255, 255, 255), 6)
		local pp = part(g, "PromptPart", Vector3.new(4, 4, 4), CFrame.new(0, 4, z0 - 4), rgb(255, 255, 255), M.SmoothPlastic)
		pp.Transparency = 1
		pp.CanCollide = false
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Unlock (" .. zinfo.cost .. " 💰)"
		prompt.ObjectText = zinfo.name
		prompt.MaxActivationDistance = 40
		prompt.RequiresLineOfSight = false
		prompt.HoldDuration = 0
		prompt.Parent = pp
	end

	-- Sell pads at the start and far end of each zone.
	sellPad(Vector3.new(80, 0, z0 + 34), 16)
	sellPad(Vector3.new(-80, 0, z0 + ZONE_LEN - 40), 16)

	-- Zone dressing.
	if k == 3 then
		part(env, "FrozenLake", Vector3.new(0.4, 150, 150), CFrame.new(0, 0.05, z0 + 125) * CFrame.Angles(0, 0, math.pi / 2), rgb(150, 210, 250), M.Ice, "Cylinder")
	elseif k == 5 then
		for i = 1, 6 do
			local ribbon = part(env, "Aurora", Vector3.new(rrange(150, 260), rrange(10, 22), 1), CFrame.new(rrange(-150, 150), rrange(160, 230), z0 + 260 + i * 25) * CFrame.Angles(rrange(-0.3, 0.3), rrange(-0.4, 0.4), rrange(-0.2, 0.2)), pick({ rgb(90, 255, 180), rgb(150, 110, 255), rgb(90, 200, 255) }), M.Neon)
			ribbon.Transparency = 0.55
			ribbon.CanCollide = false
		end
	end
	for _ = 1, 10 do
		local x = pick({ rrange(-100, -70), rrange(70, 100) })
		local r = rrange(3, 7)
		ball(env, "Rock", r * 2, Vector3.new(x, r * 0.3, rrange(z0 + 20, z0 + ZONE_LEN - 20)), rgb(120, 125, 140), M.Slate)
	end

	-- Smashable props.
	local zf = folder(propsRoot, "Zone" .. k)
	local placed = {}
	local function free(x: number, z: number, r: number): boolean
		if math.abs(x) < 10 and z < z0 + 40 then
			return false -- keep the zone entrance clear
		end
		for _, s in sellSpots do
			if (Vector3.new(x, 0, z) - Vector3.new(s.X, 0, s.Z)).Magnitude < r + 16 then
				return false
			end
		end
		if k == 3 and (Vector3.new(x, 0, z) - Vector3.new(0, 0, z0 + 125)).Magnitude < 70 and r > 6 then
			return false -- big things stay off the ice
		end
		for _, p in placed do
			if (Vector3.new(x, 0, z) - p[1]).Magnitude < r + p[2] + 3 then
				return false
			end
		end
		return true
	end
	for _, def in ZONE_PROPS[k] do
		local name, builder, scale, req, count = def[1], def[2], def[3], def[4], def[5]
		for _ = 1, count do
			for _try = 1, 40 do
				local x = rrange(-HALF_W + 16, HALF_W - 16)
				local z = rrange(z0 + 14, z0 + ZONE_LEN - 14)
				local guessR = 4 * scale
				if free(x, z, guessR) then
					local m = model(zf, name)
					local o = CFrame.new(x, 0, z) * CFrame.Angles(0, rand() * math.pi * 2, 0)
					local r = builder(m, o, scale)
					m:SetAttribute("Req", req)
					m:SetAttribute("Radius", r)
					-- Pivot at the prop's base so the server knows where it stands.
					local root = part(m, "Root", Vector3.new(1, 1, 1), o * CFrame.new(0, 0.5, 0), rgb(255, 255, 255), M.SmoothPlastic)
					root.Transparency = 1
					root.CanCollide = false
					root.CanQuery = false
					m.PrimaryPart = root
					table.insert(placed, { Vector3.new(x, 0, z), r })
					break
				end
			end
		end
	end
end

-- Performance pass: nothing in this map uses Touched, only big parts cast shadows,
-- and tiny decorations are skipped by raycasts (camera occlusion, etc.).
local shadows = 0
for _, d in map:GetDescendants() do
	if d:IsA("BasePart") then
		d.CanTouch = false
		local big = math.max(d.Size.X, d.Size.Y, d.Size.Z)
		d.CastShadow = big >= 14 and d.Transparency < 0.5 and d.Material ~= M.Neon
		if d.CastShadow then
			shadows += 1
		end
		if big < 4 then
			d.CanQuery = false
		end
	elseif d:IsA("PointLight") then
		d.Shadows = false
		d.Range = math.min(d.Range, 24)
	end
end
print("shadow casters:", shadows)

local bytes = roblox.serializeModel({ map })
fs.writeFile("map/OriginalLayout.rbxm", bytes)
local count = 0
for _, d in map:GetDescendants() do
	if d:IsA("BasePart") then
		count += 1
	end
end
print(("Map built: %d parts, %d bytes"):format(count, #bytes))
