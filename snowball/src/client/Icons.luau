--!nonstrict
-- Simple drawn icons built from Frames, UICorner and UIStroke (no image uploads needed).
-- They share the HUD's dark-navy outline so icons and stroked text read as one family,
-- which emojis can't do (UIStroke doesn't outline them). See docs/research-ui-emojis-2.md.
--
-- Icons.draw(parent, spec, z?) fills `parent` with a square icon and returns its holder Frame.
-- spec = "kind", "kindN" (a count, e.g. "coin3" = a stack of three coins) or "kind:TEXT"
-- (a stroked tag such as "2x" over the bottom of the icon). Unknown kinds draw a plain gem.
local Icons = {}

local OUTLINE = Color3.fromRGB(14, 30, 64)
local FONT = Enum.Font.FredokaOne
local WHITE = Color3.new(1, 1, 1)

local GOLD_A, GOLD_B = Color3.fromRGB(255, 240, 140), Color3.fromRGB(240, 160, 25)
local ICE_A, ICE_B = Color3.fromRGB(250, 254, 255), Color3.fromRGB(170, 225, 255)

type Ctx = { root: Frame, z: number, strokes: { { s: UIStroke, k: number } } }

-- One shape. x, y = centre, w, h = size (all 0..1 of the icon), r = corner radius (0..0.5 of the
-- short side, 0.5 = round), rot = degrees, line = outline weight (0 = none), a/b = top/bottom colours.
local function shape(c: Ctx, x: number, y: number, w: number, h: number, a: Color3, o: { [string]: any }?): Frame
	local opt = o or {}
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.Rotation = opt.rot or 0
	f.BorderSizePixel = 0
	f.BackgroundColor3 = a
	f.BackgroundTransparency = opt.alpha or 0
	f.ZIndex = c.z + (opt.dz or 0)
	if (opt.r or 0) > 0 then
		local k = Instance.new("UICorner")
		k.CornerRadius = UDim.new(opt.r, 0)
		k.Parent = f
	end
	if opt.b then
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(a, opt.b)
		g.Rotation = 90
		f.BackgroundColor3 = WHITE
		g.Parent = f
	end
	local line = if opt.line == nil then 1 else opt.line
	if line > 0 then
		local s = Instance.new("UIStroke")
		s.Color = opt.lineColor or OUTLINE
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.LineJoinMode = Enum.LineJoinMode.Round
		s.Parent = f
		table.insert(c.strokes, { s = s, k = line })
	end
	f.Parent = opt.parent or c.root
	return f
end

-- Crossing bars: draw them outlined, then again without outline on top so the inner lines vanish.
local function bars(c: Ctx, list: { { number } }, a: Color3, b: Color3?, dz: number?)
	for pass = 0, 1 do
		for _, v in list do
			shape(c, v[1], v[2], v[3], v[4], a, { b = b, r = 0.5, rot = v[5], line = if pass == 0 then 1 else 0, dz = (dz or 0) + pass })
		end
	end
end

local function coin(c: Ctx, x: number, y: number, d: number, dz: number)
	shape(c, x, y, d, d, GOLD_A, { b = GOLD_B, r = 0.5, dz = dz })
	shape(c, x, y, d * 0.62, d * 0.62, GOLD_A, { alpha = 1, r = 0.5, line = 0.7, lineColor = Color3.fromRGB(205, 125, 20), dz = dz + 1 })
	shape(c, x - d * 0.18, y - d * 0.2, d * 0.22, d * 0.14, WHITE, { alpha = 0.35, r = 0.5, rot = -30, line = 0, dz = dz + 1 })
end

local DRAW: { [string]: (Ctx, number) -> () } = {}

DRAW.coin = function(c, n)
	local spots = ({
		{ { 0.5, 0.5, 0.86 } },
		{ { 0.38, 0.6, 0.62 }, { 0.62, 0.42, 0.62 } },
		{ { 0.3, 0.64, 0.56 }, { 0.7, 0.64, 0.56 }, { 0.5, 0.36, 0.56 } },
		{ { 0.28, 0.7, 0.5 }, { 0.72, 0.7, 0.5 }, { 0.5, 0.62, 0.5 }, { 0.5, 0.3, 0.5 } },
	})[math.clamp(n, 1, 4)]
	for i, s in spots do
		coin(c, s[1], s[2], s[3], i * 2)
	end
end

DRAW.snow = function(c)
	local list = {}
	for _, rot in { 0, 60, 120 } do
		table.insert(list, { 0.5, 0.5, 0.17, 0.94, rot })
	end
	bars(c, list, ICE_A, ICE_B)
	shape(c, 0.5, 0.5, 0.3, 0.3, Color3.fromRGB(120, 200, 255), { r = 0.5, line = 0.6, dz = 2 })
end

DRAW.ball = function(c)
	shape(c, 0.5, 0.52, 0.84, 0.84, ICE_A, { b = Color3.fromRGB(160, 205, 255), r = 0.5 })
	shape(c, 0.36, 0.34, 0.24, 0.16, WHITE, { alpha = 0.2, r = 0.5, rot = -30, line = 0, dz = 1 })
end

DRAW.skins = function(c)
	local f = shape(c, 0.5, 0.52, 0.84, 0.84, WHITE, { r = 0.5 })
	local g = Instance.new("UIGradient")
	g.Rotation = 35
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 110)),
		ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 210, 70)),
		ColorSequenceKeypoint.new(0.65, Color3.fromRGB(90, 220, 140)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 140, 255)),
	})
	g.Parent = f
	shape(c, 0.36, 0.34, 0.24, 0.16, WHITE, { alpha = 0.3, r = 0.5, rot = -30, line = 0, dz = 1 })
end

DRAW.gift = function(c)
	local red, red2 = Color3.fromRGB(255, 105, 120), Color3.fromRGB(215, 45, 75)
	shape(c, 0.36, 0.2, 0.22, 0.22, GOLD_A, { b = GOLD_B, r = 0.3, rot = 45 })
	shape(c, 0.64, 0.2, 0.22, 0.22, GOLD_A, { b = GOLD_B, r = 0.3, rot = 45 })
	shape(c, 0.5, 0.66, 0.72, 0.5, red, { b = red2, r = 0.12, dz = 1 })
	shape(c, 0.5, 0.38, 0.86, 0.2, red, { b = red2, r = 0.2, dz = 2 })
	shape(c, 0.5, 0.6, 0.16, 0.64, GOLD_A, { b = GOLD_B, dz = 3 })
end

DRAW.gem = function(c)
	shape(c, 0.5, 0.5, 0.64, 0.64, Color3.fromRGB(190, 245, 255), { b = Color3.fromRGB(40, 150, 240), r = 0.12, rot = 45 })
	shape(c, 0.42, 0.42, 0.24, 0.24, WHITE, { alpha = 0.4, r = 0.15, rot = 45, line = 0, dz = 1 })
end

DRAW.ticket = function(c)
	local t = shape(c, 0.5, 0.5, 0.92, 0.56, Color3.fromRGB(255, 160, 200), { b = Color3.fromRGB(240, 80, 150), r = 0.18, rot = -14 })
	for i = 0, 2 do
		shape(c, 0.3, 0.22 + i * 0.28, 0.07, 0.16, WHITE, { r = 0.5, line = 0, parent = t, alpha = 0.15 })
	end
	shape(c, 0.64, 0.5, 0.36, 0.36, WHITE, { r = 0.5, line = 0, parent = t, alpha = 0.55 })
end

DRAW.trophy = function(c)
	local ring = { alpha = 1, r = 0.5, line = 1.6, lineColor = Color3.fromRGB(240, 170, 30) }
	shape(c, 0.24, 0.36, 0.26, 0.26, WHITE, ring)
	shape(c, 0.76, 0.36, 0.26, 0.26, WHITE, ring)
	shape(c, 0.5, 0.7, 0.14, 0.2, GOLD_A, { b = GOLD_B, dz = 1 })
	shape(c, 0.5, 0.86, 0.52, 0.14, GOLD_A, { b = GOLD_B, r = 0.3, dz = 2 })
	shape(c, 0.5, 0.38, 0.58, 0.5, GOLD_A, { b = GOLD_B, r = 0.35, dz = 3 })
	shape(c, 0.4, 0.3, 0.1, 0.22, WHITE, { alpha = 0.35, r = 0.5, line = 0, dz = 4 })
end

DRAW.swords = function(c)
	local steel, steel2 = Color3.fromRGB(250, 252, 255), Color3.fromRGB(170, 190, 215)
	bars(c, { { 0.5, 0.46, 0.13, 0.86, 45 }, { 0.5, 0.46, 0.13, 0.86, -45 } }, steel, steel2)
	local brown = Color3.fromRGB(150, 90, 50)
	shape(c, 0.25, 0.75, 0.11, 0.22, brown, { r = 0.4, rot = 45, dz = 2 })
	shape(c, 0.75, 0.75, 0.11, 0.22, brown, { r = 0.4, rot = -45, dz = 2 })
	shape(c, 0.33, 0.67, 0.36, 0.1, GOLD_A, { b = GOLD_B, r = 0.5, rot = 45, dz = 3 })
	shape(c, 0.67, 0.67, 0.36, 0.1, GOLD_A, { b = GOLD_B, r = 0.5, rot = -45, dz = 3 })
end

DRAW.calendar = function(c)
	shape(c, 0.5, 0.56, 0.8, 0.72, WHITE, { b = Color3.fromRGB(215, 230, 250), r = 0.14 })
	shape(c, 0.5, 0.3, 0.8, 0.22, Color3.fromRGB(255, 110, 110), { b = Color3.fromRGB(220, 60, 70), r = 0.25, dz = 1 })
	shape(c, 0.34, 0.2, 0.08, 0.18, OUTLINE, { r = 0.5, line = 0, dz = 2 })
	shape(c, 0.66, 0.2, 0.08, 0.18, OUTLINE, { r = 0.5, line = 0, dz = 2 })
	for i = 0, 2 do
		shape(c, 0.3 + i * 0.2, 0.62, 0.12, 0.12, Color3.fromRGB(120, 160, 220), { r = 0.3, line = 0, dz = 1 })
	end
	shape(c, 0.3, 0.8, 0.12, 0.12, Color3.fromRGB(120, 160, 220), { r = 0.3, line = 0, dz = 1 })
end

DRAW.person = function(c)
	shape(c, 0.46, 0.3, 0.38, 0.38, WHITE, { b = ICE_B, r = 0.5 })
	shape(c, 0.46, 0.78, 0.68, 0.42, WHITE, { b = ICE_B, r = 0.5 })
end

DRAW.gear = function(c)
	local grey, grey2 = Color3.fromRGB(245, 248, 255), Color3.fromRGB(175, 185, 205)
	local list = {}
	for _, rot in { 0, 45, 90, 135 } do
		table.insert(list, { 0.5, 0.5, 0.2, 0.9, rot })
	end
	bars(c, list, grey, grey2)
	shape(c, 0.5, 0.5, 0.66, 0.66, grey, { b = grey2, r = 0.5, line = 0, dz = 2 })
	shape(c, 0.5, 0.5, 0.28, 0.28, Color3.fromRGB(90, 100, 125), { r = 0.5, line = 0.8, dz = 3 })
end

DRAW.arrow = function(c)
	local g, g2 = Color3.fromRGB(200, 255, 200), Color3.fromRGB(60, 190, 90)
	bars(c, { { 0.35, 0.36, 0.2, 0.5, 45 }, { 0.65, 0.36, 0.2, 0.5, -45 }, { 0.5, 0.6, 0.2, 0.66, 0 } }, g, g2)
end

DRAW.speed = function(c)
	local y, y2 = Color3.fromRGB(255, 245, 150), Color3.fromRGB(255, 160, 40)
	for _, dx in { -0.16, 0.16 } do
		bars(c, { { 0.46 + dx, 0.34, 0.17, 0.42, -45 }, { 0.46 + dx, 0.66, 0.17, 0.42, 45 } }, y, y2, if dx > 0 then 2 else 0)
	end
end

DRAW.pin = function(c)
	-- A map pin: a round head with a point (rotated square) whose corners stay inside the head.
	local r, r2 = Color3.fromRGB(255, 120, 120), Color3.fromRGB(220, 55, 70)
	shape(c, 0.5, 0.52, 0.38, 0.38, r, { b = r2, r = 0.15, rot = 45 })
	shape(c, 0.5, 0.36, 0.6, 0.6, r, { b = r2, r = 0.5, dz = 1 })
	shape(c, 0.5, 0.52, 0.34, 0.34, r, { b = r2, r = 0.15, rot = 45, line = 0, dz = 2 })
	shape(c, 0.5, 0.36, 0.26, 0.26, WHITE, { r = 0.5, line = 0.6, dz = 3 })
end

DRAW.rebirth = function(c)
	shape(c, 0.5, 0.5, 0.84, 0.84, Color3.fromRGB(245, 235, 255), { b = Color3.fromRGB(205, 175, 255), r = 0.5 })
	shape(c, 0.5, 0.5, 0.44, 0.44, Color3.fromRGB(150, 95, 235), { b = Color3.fromRGB(105, 60, 200), r = 0.5, dz = 1 })
	shape(c, 0.8, 0.26, 0.26, 0.26, Color3.fromRGB(255, 225, 90), { r = 0.15, rot = 45, dz = 2 })
end

DRAW.crown = function(c)
	for i, x in { 0.24, 0.5, 0.76 } do
		shape(c, x, if i == 2 then 0.34 else 0.42, 0.26, 0.26, GOLD_A, { b = GOLD_B, r = 0.2, rot = 45 })
	end
	shape(c, 0.5, 0.66, 0.76, 0.32, GOLD_A, { b = GOLD_B, r = 0.2, dz = 1 })
	for i, x in { 0.3, 0.5, 0.7 } do
		shape(c, x, 0.66, 0.11, 0.11, if i == 2 then Color3.fromRGB(90, 200, 255) else Color3.fromRGB(255, 80, 110), { r = 0.5, line = 0.5, dz = 2 })
	end
end

local function tag(c: Ctx, text: string)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 1)
	t.Position = UDim2.fromScale(0.5, 1.08)
	t.Size = UDim2.fromScale(1.1, 0.46)
	t.Font = FONT
	t.Text = text
	t.TextScaled = true
	t.TextColor3 = WHITE
	t.ZIndex = c.z + 20
	local s = Instance.new("UIStroke")
	s.Color = OUTLINE
	s.Parent = t
	table.insert(c.strokes, { s = s, k = 1.2 })
	t.Parent = c.root
end

function Icons.has(spec: string?): boolean
	local kind = spec and string.match(spec, "^(%a+)")
	return kind ~= nil and DRAW[kind] ~= nil
end

-- Clears any icon previously drawn into `parent`, then draws `spec`.
function Icons.draw(parent: GuiObject, spec: string?, z: number?): Frame
	local old = parent:FindFirstChild("Icon")
	if old then
		old:Destroy()
	end
	local kind, n, text = string.match(spec or "", "^(%a*)(%d*):?(.*)$")
	local draw = DRAW[kind or ""] or DRAW.gem
	local root = Instance.new("Frame")
	root.Name = "Icon"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = z or (parent.ZIndex + 1)
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = root
	local c: Ctx = { root = root, z = root.ZIndex, strokes = {} }
	draw(c, tonumber(n) or 1)
	if text and text ~= "" then
		tag(c, text)
	end
	-- Outline weight follows the drawn size (UIStroke is in pixels): about 1/26 of the icon.
	local function fit()
		local px = math.min(root.AbsoluteSize.X, root.AbsoluteSize.Y)
		local base = math.clamp(px / 26, 1.5, 5)
		for _, v in c.strokes do
			v.s.Thickness = base * v.k
		end
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	root.Parent = parent
	return root
end

return Icons
