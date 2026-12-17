-- Decoration for the authored zones 1-5 (tools/map/build_zones.luau). Adds landmarks and
-- scenery only: the builder has already blocked every authored prop, sell pad, spawn and gate,
-- so nothing here moves or covers what the player uses.
local roblox = require("@lune/roblox")
local Kit = require("./kit")
local rgb, M, V, CF, A = Kit.rgb, Kit.M, Kit.V, Kit.CF, Kit.A
local Instance, Enum, UDim2 = roblox.Instance, roblox.Enum, roblox.UDim2

local SNOW = rgb(244, 248, 255)
local WOOD, DARKWOOD = rgb(120, 82, 52), rgb(84, 56, 36)
local PI = math.pi

-- A painted board with the same sign style as the gates and sell pads.
local function sign(part, face, text: string, bg, fg)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 20
	g.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundColor3 = bg
	l.BackgroundTransparency = 0
	l.TextColor3 = fg
	l.TextScaled = true
	l.FontFace = roblox.Font.fromEnum(Enum.Font.FredokaOne)
	l.Text = text
	l.TextStrokeTransparency = 0.6
	l.Parent = g
	g.Parent = part
end

local function signpost(zi, x, z, text: string, accent)
	local k = zi.kit(CF(x, 0, z), 1, {})
	k.box("SignPost", 1.2, 14, 1.2, -6, 7, 0, DARKWOOD, M.Wood)
	k.box("SignPost", 1.2, 14, 1.2, 6, 7, 0, DARKWOOD, M.Wood)
	local board = k.box("SignBoard", 16, 5, 0.8, 0, 11, 0, WOOD, M.Wood)
	sign(board, Enum.NormalId.Front, text, rgb(20, 40, 80), rgb(255, 255, 255))
	sign(board, Enum.NormalId.Back, text, rgb(20, 40, 80), rgb(255, 255, 255))
	k.box("SignSnow", 16.6, 0.8, 1.4, 0, 13.8, 0, SNOW, M.Snow)
	k.box("SignTrim", 16.4, 0.5, 1, 0, 8.3, 0, accent, M.SmoothPlastic)
	zi.block(x, z, 9)
end

-- Lamp posts down the middle path and fences along the edges, wherever the authored props
-- leave room.
local function lampsAndFences(zi, lampColor)
	for z = 40, 220, 45 do
		for _, x in { -16, 16 } do
			local wz = zi.z0 + z + (if x > 0 then 22 else 0)
			if wz < zi.z1 - 14 and zi.free(x, wz, 3) then
				zi.lamp(x, wz, if x > 0 then PI else 0, lampColor)
				zi.block(x, wz, 3)
			end
		end
	end
	for _, side in { -1, 1 } do
		local x = side * 104
		for z = 14, 226, 7 do
			local wz = zi.z0 + z
			if zi.free(x, wz, 3.5) then
				zi.mesh("fence", x, wz, 1, PI / 2, nil, nil, 0)
				zi.block(x, wz, 2.5)
			end
		end
	end
end

local function bunting(zi, x0, z0, x1, z1, y)
	local k = zi.kit(CF(), 1, { collide = false, shadow = false })
	k.beam("Rope", V(x0, y, z0), V(x1, y, z1), 0.25, 0.25, rgb(240, 240, 240), M.Fabric, true)
	local cols = { rgb(230, 70, 70), rgb(255, 214, 90), rgb(80, 170, 255), rgb(90, 200, 120) }
	local n = 9
	for i = 1, n do
		local t = i / (n + 1)
		local x, z = x0 + (x1 - x0) * t, z0 + (z1 - z0) * t
		local yaw = math.atan2(x1 - x0, z1 - z0)
		k.wedge("Pennant", 0.2, 2.6, 2, x, y - 1.3, z, cols[(i - 1) % #cols + 1], M.Fabric, PI, yaw + PI / 2, 0)
	end
end

local D = {}

-- 1 Snowy Meadow: the big tree and the village sign ----------------------------------------
-- A spot for a zone's main piece: by the edge if there is room, else anywhere free, then smaller.
-- Returns x, z and the scale to build at (nil if the zone is full).
local function spot(zi, r: number, opts)
	for _, s in { 1, 0.85, 0.7 } do
		local x, z = zi.find(r * s, opts)
		if x then
			return x, z, s
		end
		local o = table.clone(opts)
		o.edge = nil
		o.xlim = 104
		x, z = zi.find(r * s, o)
		if x then
			return x, z, s
		end
	end
	warn(("zone %d: no room for its decor centrepiece"):format(zi.i))
	return nil, nil, 1
end

D[1] = function(zi)
	signpost(zi, -24, zi.z0 + 16, "SNOWY MEADOW", zi.pal.Accent)
	local x, z, sc = spot(zi, 22, { edge = true, xlim = 104 })
	if x then
		local k = zi.kit(CF(x, 0, z), sc, {})
		k.cyl("Trunk", 30, 7, 0, 15, 0, rgb(104, 72, 48), M.Wood)
		for i = 0, 3 do
			local t = i / 4 * 2 * PI + 0.4
			k.beam("Branch", V(0, 20 + i * 2, 0), V(math.cos(t) * 11, 30 + i * 2, math.sin(t) * 11), 2.2, 2.2, rgb(104, 72, 48), M.Wood, true)
		end
		for _, b in { { 0, 36, 0, 24 }, { 9, 31, 4, 18 }, { -9, 32, -3, 18 }, { 3, 33, -10, 16 }, { -4, 31, 10, 16 } } do
			k.ball("Canopy", b[4], b[1], b[2], b[3], rgb(60, 130, 80), M.Grass)
			k.ball("CanopySnow", b[4] * 0.86, b[1], b[2] + b[4] * 0.2, b[3], SNOW, M.Snow)
		end
		local cols = { rgb(255, 80, 80), rgb(255, 214, 90), rgb(90, 170, 255), rgb(255, 120, 220) }
		for i = 0, 7 do
			local t = i / 8 * 2 * PI
			k.ball("Ornament", 1.8, math.cos(t) * 12, 27 + (i % 3) * 2, math.sin(t) * 12, cols[i % 4 + 1], M.Neon)
		end
		k.ball("Star", 3.2, 0, 49, 0, zi.pal.Accent, M.Neon)
		zi.block(x, z, 18 * sc)
	end
	lampsAndFences(zi, rgb(255, 214, 150))
	bunting(zi, -100, zi.z0 + 8, -40, zi.z0 + 8, 18)
	bunting(zi, 40, zi.z0 + 8, 100, zi.z0 + 8, 18)
	return "Big tree with ornaments, village sign, lamp posts, fences, bunting"
end

-- 2 Pine Forest: lumber mill with a waterwheel ----------------------------------------------
D[2] = function(zi)
	signpost(zi, -24, zi.z0 + 16, "PINE FOREST", zi.pal.Accent)
	local x, z, sc = spot(zi, 22, { edge = true, xlim = 106 })
	if x then
		local side = if x > 0 then 1 else -1
		-- Face the mill toward the middle of the zone.
		local k = zi.kit(CF(x, 0, z) * A(0, if side > 0 then PI / 2 else -PI / 2, 0), sc, {})
		k.box("Mill", 22, 14, 16, 0, 7, 2, rgb(140, 96, 60), M.WoodPlanks)
		k.wedge("Roof", 24, 7, 9, 0, 17.5, -2.5, rgb(90, 64, 44), M.WoodPlanks)
		k.wedge("Roof", 24, 7, 9, 0, 17.5, 6.5, rgb(90, 64, 44), M.WoodPlanks, 0, PI, 0)
		k.box("RoofSnow", 24.5, 1, 3, 0, 21.4, 2, SNOW, M.Snow)
		k.box("Door", 5, 8, 0.6, -4, 4, -6.2, rgb(70, 48, 32), M.Wood)
		k.box("Window", 4, 3, 0.6, 5, 9, -6.2, rgb(255, 214, 150), M.Neon)
		k.cyl("Chimney", 8, 2.6, 7, 20, 5, rgb(120, 110, 104), M.Slate)
		-- Waterwheel on the end wall, over a frozen stream.
		local wx = -13
		k.hcyl("Axle", 3, 1.6, wx + 1, 9, 2, DARKWOOD, M.Wood)
		k.hcyl("Wheel", 1.2, 18, wx - 0.5, 9, 2, rgb(110, 76, 48), M.Wood)
		k.hcyl("WheelHub", 1.4, 12, wx - 0.5, 9, 2, rgb(150, 110, 70), M.Wood)
		for i = 0, 7 do
			local t = i / 8 * 2 * PI
			k.box("Paddle", 2.4, 1, 4, wx - 0.5, 9 + math.sin(t) * 9, 2 + math.cos(t) * 9, DARKWOOD, M.Wood, t, 0, 0)
		end
		local stream = k.box("FrozenStream", 6, 0.3, 40, wx - 2, 0.12, 2, rgb(150, 205, 240), M.Ice)
		stream.CanCollide = false
		-- Log pile and a saw bench by the door.
		for i = 0, 2 do
			k.hcyl("Log", 10, 2.4, 6, 1.2 + i * 2.1, -10 - (i % 2) * 1.2, rgb(120, 84, 54), M.Wood)
		end
		zi.block(x, z, 20 * sc)
	end
	lampsAndFences(zi, rgb(255, 200, 140))
	return "Lumber mill with a waterwheel, lamp posts, fences"
end

-- 3 Frozen Lake: lighthouse on an ice island -------------------------------------------------
D[3] = function(zi)
	signpost(zi, -24, zi.z0 + 16, "FROZEN LAKE", zi.pal.Accent)
	local x, z, sc = spot(zi, 16, { edge = true, xlim = 104 })
	if x then
		local k = zi.kit(CF(x, 0, z), sc, {})
		k.cyl("Island", 2, 30, 0, 0.6, 0, rgb(200, 230, 250), M.Ice)
		k.cyl("IslandSnow", 1.2, 24, 0, 1.6, 0, SNOW, M.Snow)
		for i = 0, 5 do
			local d = 12 - i * 0.9
			k.cyl("Tower", 7, d, 0, 5.4 + i * 7, 0, if i % 2 == 0 then rgb(245, 245, 250) else rgb(220, 60, 60), M.SmoothPlastic)
		end
		k.cyl("Deck", 1.2, 11, 0, 44.6, 0, rgb(60, 64, 76), M.Metal)
		local lamp = k.cyl("Lamp", 5, 6.4, 0, 47.8, 0, rgb(255, 236, 150), M.Neon)
		k.light(lamp, rgb(255, 236, 160), 50, 2.2)
		k.spike("Cap", 5, 8, 0, 50.3, 0, rgb(220, 60, 60), M.SmoothPlastic, 2)
		k.box("Door", 3, 5, 0.6, 0, 4.4, -5.9, rgb(70, 48, 32), M.Wood)
		zi.block(x, z, 16 * sc)
	end
	-- Ice-fishing flags dotted around the open ice.
	zi.scatter(6, 2.5, { xmin = -60, xmax = 60, zmin = 40, zmax = 180, mode = { collide = false } }, function(k)
		k.cyl("Hole", 0.2, 3, 0, 0.1, 0, rgb(40, 100, 160), M.SmoothPlastic)
		k.box("FlagPole", 0.3, 4, 0.3, 1.6, 2, 0, DARKWOOD, M.Wood)
		k.box("Flag", 0.2, 1.4, 2, 1.6, 3.4, 1, rgb(255, 90, 70), M.Fabric)
	end)
	lampsAndFences(zi, rgb(255, 236, 170))
	return "Lighthouse on an ice island, ice-fishing flags, lamp posts, fences"
end

-- 4 Glacier Peaks: crystal arch over the path and a research camp ----------------------------
D[4] = function(zi)
	signpost(zi, -24, zi.z0 + 16, "GLACIER PEAKS", zi.pal.Accent)
	-- The arch's legs stand in the cliffs, its span high over the middle.
	local best
	for z = 60, 200, 10 do
		if zi.free(-106, zi.z0 + z, 6) and zi.free(106, zi.z0 + z, 6) then
			best = z
			break
		end
	end
	if best then
		local k = zi.kit(CF(0, 0, zi.z0 + best), 1, {})
		local ice, glow = rgb(170, 230, 255), zi.pal.Accent
		for _, sx in { -1, 1 } do
			k.gem("ArchLeg", 9, 44, sx * 106, 0, 0, ice, M.Glacier, 0, -sx * 0.18)
			k.gem("ArchLeg", 6, 26, sx * 98, 0, 4, glow, M.Glass, 0.15, -sx * 0.3)
			zi.block(sx * 106, zi.z0 + best, 6)
		end
		k.mode = { collide = false }
		for i = -5, 5 do
			local x = i * 18
			local y = 52 + math.cos(i / 5 * PI / 2) * 10
			k.gem("ArchCrystal", 8, 12, x, y - 6, 0, if i % 2 == 0 then ice else glow, M.Glass, 0, -x / 220)
		end
		local core = k.ball("ArchGlow", 6, 0, 60, 0, glow, M.Neon)
		k.light(core, glow, 50, 2)
	end
	-- Research camp: flags on the ridge.
	zi.scatter(5, 3, { edge = true, xlim = 104, mode = { collide = false } }, function(k)
		k.box("FlagPole", 0.5, 12, 0.5, 0, 6, 0, rgb(92, 100, 118), M.Metal)
		k.box("Flag", 0.2, 3, 5, 0, 10.4, 2.6, rgb(255, 140, 50), M.Fabric)
	end)
	lampsAndFences(zi, rgb(200, 236, 255))
	return "Crystal arch over the path, research flags, lamp posts, fences"
end

-- 5 Blizzard Summit: the summit spire with its flag, wind drifts -----------------------------
D[5] = function(zi)
	signpost(zi, -24, zi.z0 + 16, "BLIZZARD SUMMIT", zi.pal.Accent)
	local x, z, sc = spot(zi, 16, { edge = true, xlim = 106, zmin = 120 })
	if x then
		local k = zi.kit(CF(x, 0, z), sc, {})
		local rock = rgb(120, 124, 150)
		k.box("Spire", 22, 20, 20, 0, 10, 0, rock, M.Slate, 0, 0.3, 0)
		k.box("Spire", 16, 20, 15, 1, 28, -1, rock, M.Slate, 0, 0.9, 0.05)
		k.box("Spire", 10, 18, 10, 0, 46, 0, rock, M.Slate, 0, 0.2, -0.05)
		k.wedge("SpireTop", 8, 10, 8, 0, 60, 0, rock, M.Slate)
		for _, y in { 20, 38, 55 } do
			k.box("SpireSnow", 14 - y * 0.12, 1.5, 12 - y * 0.1, 0.5, y, 0, SNOW, M.Snow, 0, y * 0.05, 0)
		end
		k.cyl("FlagPole", 14, 0.8, 0, 72, 0, rgb(92, 100, 118), M.Metal)
		k.box("Flag", 0.3, 5, 8, 0, 76, 4, zi.pal.Accent, M.Fabric)
		zi.block(x, z, 16 * sc)
	end
	-- Wind-swept drifts.
	zi.scatter(6, 8, { mode = { collide = false, shadow = false }, overlap = true }, function(k)
		k.wedge("Drift", 14, 3, 9, 0, 1.4, 0, SNOW, M.Snow)
	end)
	lampsAndFences(zi, rgb(220, 200, 255))
	bunting(zi, -100, zi.z0 + 8, -40, zi.z0 + 8, 18)
	bunting(zi, 40, zi.z0 + 8, 100, zi.z0 + 8, 18)
	return "Summit spire with a flag, wind drifts, lamp posts, fences, bunting"
end

return D
