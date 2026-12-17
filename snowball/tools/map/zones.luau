-- Zones 6-20 for tools/map/build_zones.luau: side style, landmark, one builder per
-- Config.Zones[i].PropTiers name, and decoration. Everything is primitive Parts/WedgeParts
-- plus the reviewed meshes the builder clones (pine, rock, lamp, cabin, fence).
--
-- Builders draw at the origin, facing -Z (toward the zone's gate), at s = 1 sizes:
-- tier 1 ~ 10-14 studs tall, tier 6 ~ 40+. The builder scales them per zone.
local Kit = require("./kit")
local rgb, M = Kit.rgb, Kit.M
local V = Kit.V
local mix, shade = Kit.mix, Kit.shade

local WHITE = rgb(248, 251, 255)
local SNOW = rgb(242, 247, 255)
local ICE = rgb(176, 224, 246)
local METAL = rgb(92, 100, 118)
local WOOD = rgb(120, 82, 52)
local DARKWOOD = rgb(84, 56, 36)
local GOLD = rgb(255, 205, 84)
local PI = math.pi

-- Shared shapes ----------------------------------------------------------------------------
-- A biped mini-boss about 33 studs tall facing -Z. Arms are named "Arm" so Living.luau swings
-- them for the stomp/throw wind-up; the shoulder is each arm's top end.
local function biped(k, c)
	k.box("Leg", 5, 11, 5.5, -3.6, 5.5, 0, c.leg, c.legMat or M.SmoothPlastic)
	k.box("Leg", 5, 11, 5.5, 3.6, 5.5, 0, c.leg, c.legMat or M.SmoothPlastic)
	k.box("Body", 15, 13, 9, 0, 17.5, 0, c.body, c.bodyMat or M.SmoothPlastic)
	if c.round then
		k.ball("Head", 10, 0, 28.6, 0, c.head, c.headMat or M.SmoothPlastic)
	else
		k.box("Head", 9, 8.5, 8.5, 0, 28.3, 0, c.head, c.headMat or M.SmoothPlastic)
	end
	k.box("Eye", 1.6, 1.6, 0.4, -2, 29, -4.6, c.eye, M.Neon)
	k.box("Eye", 1.6, 1.6, 0.4, 2, 29, -4.6, c.eye, M.Neon)
	k.box("Arm", 4.2, 14, 4.6, -10, 16.5, 0, c.arm or c.body, c.armMat or c.bodyMat or M.SmoothPlastic, 0, 0, -0.12)
	k.box("Arm", 4.2, 14, 4.6, 10, 16.5, 0, c.arm or c.body, c.armMat or c.bodyMat or M.SmoothPlastic, 0, 0, 0.12)
end

-- Three stacked snowballs with stick arms (named "Arm").
local function snowman(k, c)
	k.ball("Base", 17, 0, 7.5, 0, c.snow, M.Snow)
	k.ball("Middle", 13, 0, 19, 0, c.snow, M.Snow)
	k.ball("Head", 9.5, 0, 28.5, 0, c.snow, M.Snow)
	k.box("Eye", 1.4, 1.4, 0.5, -1.8, 29.5, -4.4, c.eye, M.Neon)
	k.box("Eye", 1.4, 1.4, 0.5, 1.8, 29.5, -4.4, c.eye, M.Neon)
	k.box("Arm", 1.4, 12, 1.4, -9, 17, 0, c.arm or DARKWOOD, M.Wood, 0, 0, -0.75)
	k.box("Arm", 1.4, 12, 1.4, 9, 17, 0, c.arm or DARKWOOD, M.Wood, 0, 0, 0.75)
end

local function crate(k, x, y, z, size, color)
	k.box("Crate", size, size, size, x, y + size / 2, z, color or WOOD, M.WoodPlanks)
	k.box("Band", size + 0.2, size * 0.18, size + 0.2, x, y + size * 0.5, z, shade(color or WOOD, 0.7), M.Wood)
end

local function pineCone(k, x, y, z, h, color, snow)
	k.cyl("Trunk", h * 0.25, h * 0.08, x, y + h * 0.12, z, DARKWOOD, M.Wood)
	k.spike("Leaves", h * 0.85, h * 0.42, x, y + h * 0.15, z, color, M.Grass, 3)
	if snow then
		k.ball("Snow", h * 0.12, x, y + h * 0.95, z, SNOW, M.Snow)
	end
end

-- Edge scenery the builder can scatter: rocks and pines from the reviewed meshes.
local function meshes(zi, kind: string, n: number, scale0: number, scale1: number, color, opts)
	opts = opts or {}
	local placed = 0
	for _ = 1, n do
		local r = 6 * scale1
		local x, z = zi.find(r, { edge = opts.edge ~= false, xlim = opts.xlim or 108 })
		if x then
			zi.mesh(kind, x, z, zi.rng.range(scale0, scale1), zi.rng.range(0, PI * 2), color)
			zi.block(x, z, r * 0.7)
			placed += 1
		end
	end
	return placed
end

-- Flat ground patches (ice puddles, glow pools, frosting): never collide, never block props.
local function patches(zi, n, d0, d1, color, mat, trans)
	for _ = 1, n do
		local d = zi.rng.range(d0, d1)
		local x, z = zi.find(d / 2, {})
		if x then
			local k = zi.kit(Kit.CF(x, 0, z), 1, { collide = false, shadow = false })
			local p = k.cyl("Patch", 0.3, d, 0, 0.12, 0, color, mat)
			p.Transparency = trans or 0
		end
	end
end

local function lights(zi, n, color, opts)
	-- Glowing markers along the edges so dark zones read at night.
	opts = opts or {}
	return zi.scatter(n, 4, { edge = true, xlim = 106, mode = { collide = false } }, function(k)
		local p = if opts.gem then k.gem("Glow", 2.4, zi.rng.range(6, 11), 0, 0, 0, color, M.Neon, zi.rng.range(-0.3, 0.3), zi.rng.range(-0.3, 0.3)) else k.ball("Glow", 3, 0, 1.5, 0, color, M.Neon)
		k.light(p, color, opts.range or 28, opts.brightness or 1.6)
	end)
end

-- Overhead rock arch spanning the corridor at local z (relative to the zone start).
local function arch(zi, zLocal, h, rock, cap, drips)
	local k = zi.kit(Kit.CF(0, 0, zi.z0 + zLocal), 1, {})
	for _, sx in { -1, 1 } do
		k.box("ArchLeg", 14, h, 18, sx * 112, h / 2 - 2, 0, rock, M.Slate)
	end
	k.box("ArchTop", 238, 12, 20, 0, h + 2, 0, rock, M.Slate)
	k.box("ArchFrost", 240, 2.5, 22, 0, h + 9, 0, cap, M.Ice)
	local dk = zi.kit(Kit.CF(0, 0, zi.z0 + zLocal), 1, { collide = false, shadow = false })
	for _, x in drips do
		dk.spike("Stalactite", -zi.rng.range(10, 18), zi.rng.range(3, 5), x, h - 4, zi.rng.range(-5, 5), cap, M.Ice, 3)
	end
end

local Z = {}

-- 6 Icicle Caverns --------------------------------------------------------------------------
Z[6] = {
	style = { kind = "rock", cliff = rgb(52, 62, 88), cliffMat = M.Slate, cap = rgb(150, 205, 235), capMat = M.Ice, heightMul = 1.35 },
	landmark = function(zi)
		local k, foot = zi.landmark("Chandelier", 0, 30)
		local rock, teal = rgb(58, 68, 96), zi.pal.Accent
		for _, sx in { -1, 1 } do
			k.box("Pillar", 18, 88, 18, sx * 62, 42, 0, rock, M.Slate)
			k.box("PillarFrost", 20, 3, 20, sx * 62, 2, 0, ICE, M.Ice)
			k.gem("Crystal", 4, 14, sx * 52, 0, -8, teal, M.Neon, 0.2, sx * 0.3)
			k.gem("Crystal", 3, 9, sx * 70, 0, -9, teal, M.Neon, -0.2, -sx * 0.35)
			k.gem("Crystal", 3, 10, sx * 53, 0, 8, teal, M.Neon, -0.25, sx * 0.2)
			foot(sx * 62, 0, 15)
		end
		k.box("Lintel", 146, 14, 22, 0, 90, 0, rock, M.Slate)
		k.box("LintelFrost", 148, 3, 24, 0, 98, 0, ICE, M.Ice)
		for _, x in { -46, -30, 30, 46 } do
			k.spike("Stalactite", -14, 5, x, 83, 0, ICE, M.Ice, 3)
		end
		k.mode = { collide = false }
		k.cyl("Chain", 18, 1.6, 0, 74, 0, METAL, M.Metal)
		k.cyl("Ring", 2.2, 46, 0, 65, 0, ICE, M.Glass).Transparency = 0.25
		k.cyl("RingBand", 2.6, 40, 0, 65, 0, METAL, M.Metal)
		for a = 0, 11 do
			local t = a / 12 * 2 * PI
			k.spike("Icicle", -(12 + (a % 3) * 5), 3.6, math.cos(t) * 20, 64, math.sin(t) * 20, ICE, M.Ice, 3)
		end
		for a = 0, 5 do
			local t = (a + 0.5) / 6 * 2 * PI
			k.spike("Icicle", -20, 4.4, math.cos(t) * 11, 64, math.sin(t) * 11, rgb(140, 240, 230), M.Glass, 2)
			k.spike("Crown", 8, 2.6, math.cos(t) * 16, 66, math.sin(t) * 16, ICE, M.Ice, 1)
		end
		k.spike("Icicle", -30, 7, 0, 64, 0, ICE, M.Glass, 4)
		local orb = k.ball("Glow", 9, 0, 58, 0, teal, M.Neon)
		k.light(orb, teal, 60, 3)
		return "Giant hanging icicle chandelier on a cavern arch"
	end,
	props = {
		["Icicle"] = function(k)
			k.box("Base", 6, 1.2, 6, 0, 0.6, 0, rgb(70, 80, 105), M.Slate, 0, 0.4, 0)
			k.spike("Ice", 14, 5, 0, 0, 0, ICE, M.Ice, 3)
			k.spike("Ice", 8, 3, 2.6, 0, 1.4, ICE, M.Ice, 1, 0, -0.3)
			k.spike("Ice", 7, 2.6, -2.2, 0, -1.6, rgb(150, 235, 235), M.Glass, 1, -0.25, 0.25)
		end,
		["Stalagmite"] = function(k)
			local rock = rgb(78, 88, 116)
			k.spike("Rock", 18, 8, 0, 0, 0, rock, M.Slate, 4)
			k.spike("Rock", 10, 5, 4, 0, 2, shade(rock, 0.85), M.Slate, 2, 0, -0.25)
			k.spike("Rock", 7, 4, -3.5, 0, -2.5, shade(rock, 1.1), M.Slate, 1, -0.2, 0.2)
			k.ball("Frost", 3, 0, 17.6, 0, ICE, M.Ice)
		end,
		["Glowing Ore"] = function(k, zi)
			local rock, teal = rgb(64, 72, 98), zi.pal.Accent
			k.box("Rock", 13, 7, 11, 0, 3.5, 0, rock, M.Slate, 0, 0.3, 0.08)
			k.box("Rock", 8, 6, 8, 4, 5.5, 3, shade(rock, 1.15), M.Slate, 0.2, 0.5, 0)
			local g = k.gem("Ore", 2.6, 9, -2, 5, -1, teal, M.Neon, 0.3, -0.3)
			k.gem("Ore", 2.2, 7, 3, 6, -2, teal, M.Neon, -0.2, 0.4)
			k.gem("Ore", 1.8, 5, 0, 6, 3, rgb(150, 255, 235), M.Neon, 0.4, 0.1)
			if zi.rng.next() < 0.5 then k.light(g, teal, 16, 1.2) end
		end,
		["Frozen Mine Cart"] = function(k, zi)
			for _, x in { -3.4, 3.4 } do
				k.box("Rail", 0.8, 0.6, 26, x, 0.3, 0, METAL, M.Metal)
			end
			for _, z in { -10, -3.5, 3.5, 10 } do
				k.box("Tie", 10, 0.5, 1.6, 0, 0.25, z, DARKWOOD, M.Wood)
			end
			k.box("Cart", 10, 7, 14, 0, 6, 0, rgb(112, 72, 46), M.WoodPlanks)
			k.box("Rim", 10.8, 1, 14.8, 0, 9.6, 0, METAL, M.Metal)
			for _, x in { -5.2, 5.2 } do
				for _, z in { -4.5, 4.5 } do
					k.hcyl("Wheel", 1, 3.6, x, 2.2, z, rgb(50, 54, 64), M.Metal)
				end
			end
			k.ball("Ore", 8, 0, 9.5, 0, rgb(80, 90, 120), M.Slate)
			k.gem("Ore", 2.2, 6, -1.5, 11, -1, zi.pal.Accent, M.Neon, 0.3, 0.2)
			k.gem("Ore", 2, 5, 2, 11, 2, zi.pal.Accent, M.Neon, -0.3, -0.2)
			k.spike("Icicle", -3, 1.2, 5.4, 9.2, 0, ICE, M.Ice, 1)
			k.spike("Icicle", -3, 1.2, -5.4, 9.2, 0, ICE, M.Ice, 1)
		end,
		["Cave Troll Snowman"] = function(k, zi)
			local snow, rock = rgb(184, 200, 222), rgb(70, 80, 104)
			snowman(k, { snow = snow, eye = zi.pal.Accent, arm = rock })
			k.box("Brow", 9, 1.8, 2.4, 0, 31.6, -3.8, rock, M.Slate, 0.2, 0, 0)
			k.box("Nose", 2, 2, 3, 0, 28, -5, rgb(255, 150, 70), M.SmoothPlastic)
			for _, p in { { -4, 22, 5 }, { 3, 24, 6 }, { 0, 13, 7 } } do
				k.gem("Shard", 2, 6, p[1], p[2], p[3], zi.pal.Accent, M.Neon, 0.6, 0.2)
			end
			k.box("Moss", 18, 2, 18, 0, 1, 0, rock, M.Slate)
		end,
		["Icicle Chandelier"] = function(k, zi)
			for a = 0, 2 do
				local t = a / 3 * 2 * PI
				k.beam("Foot", V(0, 6, 0), V(math.cos(t) * 10, 0.5, math.sin(t) * 10), 1.6, 1.6, METAL, M.Metal)
			end
			k.cyl("Post", 38, 2.2, 0, 19, 0, METAL, M.Metal)
			k.cyl("Ring", 1.8, 30, 0, 36, 0, METAL, M.Metal)
			for a = 0, 3 do
				local t = a / 4 * 2 * PI + PI / 4
				k.beam("Spoke", V(0, 38, 0), V(math.cos(t) * 14, 36, math.sin(t) * 14), 1, 1, METAL, M.Metal)
			end
			for a = 0, 7 do
				local t = a / 8 * 2 * PI
				k.spike("Icicle", -(9 + (a % 2) * 6), 3, math.cos(t) * 14, 35.5, math.sin(t) * 14, ICE, M.Ice, 2)
			end
			local orb = k.ball("Glow", 6, 0, 33, 0, zi.pal.Accent, M.Neon)
			k.light(orb, zi.pal.Accent, 26, 1.6)
			k.spike("Icicle", -12, 4, 0, 31, 0, ICE, M.Glass, 3)
		end,
	},
	deco = function(zi)
		local rock, cap = rgb(52, 62, 88), rgb(150, 205, 235)
		arch(zi, 44, 78, rock, cap, { -70, -40, 40, 70 })
		arch(zi, 214, 82, rock, cap, { -60, -20, 25, 65 })
		lights(zi, 8, zi.pal.Accent, { gem = true })
		meshes(zi, "rock", 8, 1, 2, rgb(60, 70, 98))
		patches(zi, 6, 14, 26, rgb(110, 190, 225), M.Ice, 0.1)
		-- Old mine track along the left wall.
		local k = zi.kit(Kit.CF(-98, 0, zi.z0), 1, { collide = false, shadow = false })
		for _, x in { -3, 3 } do
			k.box("Rail", 0.7, 0.5, 168, x, 0.25, 104, METAL, M.Metal)
		end
		for z = 24, 184, 32 do
			k.box("Tie", 9, 0.4, 1.6, 0, 0.2, z, DARKWOOD, M.Wood)
		end
	end,
}

-- 7 Aurora Tundra -----------------------------------------------------------------------------
local AURORA_GREEN, AURORA_PURPLE = rgb(88, 245, 160), rgb(192, 123, 255)
local STONE = rgb(104, 112, 132)
Z[7] = {
	style = { kind = "rock", cliff = rgb(86, 96, 126), cliffMat = M.Rock, cap = SNOW, capMat = M.Snow },
	landmark = function(zi)
		local k, foot = zi.landmark("StoneRing", 0, 26)
		local n = 10
		for a = 0, n - 1 do
			local t = a / n * 2 * PI
			local x, z = math.cos(t) * 32, math.sin(t) * 32
			local h = 20 + (a % 3) * 4
			k.box("Stone", 7, h, 4.5, x, h / 2 - 0.5, z, if a % 2 == 0 then STONE else shade(STONE, 0.88), M.Slate, 0, -t + PI / 2, 0)
			k.box("Rune", 1.4, h * 0.5, 0.3, x * 0.93, h * 0.5, z * 0.93, if a % 2 == 0 then AURORA_GREEN else AURORA_PURPLE, M.Neon, 0, -t + PI / 2, 0)
			foot(x, z, 5)
			if a % 2 == 0 then
				local t2 = (a + 1) / n * 2 * PI
				local mx, mz = math.cos((t + t2) / 2) * 32, math.sin((t + t2) / 2) * 32
				k.box("Lintel", 6, 3.5, 22, mx, h + 1.2, mz, shade(STONE, 0.95), M.Slate, 0, -(t + t2) / 2, 0)
				k.box("LintelSnow", 6.5, 1, 22.5, mx, h + 3.3, mz, SNOW, M.Snow, 0, -(t + t2) / 2, 0)
			end
		end
		k.cyl("Altar", 3, 12, 0, 1.5, 0, STONE, M.Slate)
		local glow = k.cyl("Glyph", 0.4, 8, 0, 3.1, 0, AURORA_GREEN, M.Neon)
		k.light(glow, AURORA_GREEN, 40, 2)
		k.gem("Heart", 2.5, 8, 0, 3, 0, AURORA_PURPLE, M.Neon)
		-- Aurora ribbons overhead.
		k.mode = { collide = false, shadow = false }
		for r = 0, 5 do
			local p = k.box("Aurora", 150, 18, 1, (r % 2) * 30 - 15, 140 + r * 14, -70 + r * 28, if r % 2 == 0 then AURORA_GREEN else AURORA_PURPLE, M.Neon, 0.25 - (r % 3) * 0.15, 0.4 - r * 0.15, 0.1)
			p.Transparency = 0.55
		end
		zi.block(0, zi.zc + 26, 30 * zi.L) -- keep the ring's inside open
		return "Ancient stone ring under aurora ribbons"
	end,
	props = {
		["Sled Cache"] = function(k)
			k.box("Runner", 1, 0.8, 12, -3, 0.4, 0, METAL, M.Metal)
			k.box("Runner", 1, 0.8, 12, 3, 0.4, 0, METAL, M.Metal)
			k.box("Deck", 8, 1, 11, 0, 1.4, 0, WOOD, M.WoodPlanks)
			crate(k, -1.5, 1.9, -2, 4.5, rgb(150, 96, 60))
			crate(k, 1.8, 1.9, 2.5, 4, rgb(130, 84, 52))
			k.box("Bag", 3.5, 3, 3.5, 1.5, 7.9, -1.5, rgb(200, 70, 70), M.Fabric)
			k.box("Snow", 7, 0.8, 5, 0, 6.6, 1, SNOW, M.Snow)
		end,
		["Snow Lantern"] = function(k, zi)
			k.box("Block", 8, 3, 8, 0, 1.5, 0, SNOW, M.Snow)
			k.box("Block", 7, 3, 7, 0, 4.5, 0, SNOW, M.Snow, 0, 0.4, 0)
			local core = k.box("Core", 4, 5, 4, 0, 8.5, 0, rgb(255, 220, 140), M.Neon)
			for _, p in { { -2.6, -2.6 }, { 2.6, -2.6 }, { -2.6, 2.6 }, { 2.6, 2.6 } } do
				k.box("Post", 1.6, 5.5, 1.6, p[1], 8.75, p[2], SNOW, M.Snow)
			end
			k.box("Roof", 8.5, 2.5, 8.5, 0, 12.6, 0, SNOW, M.Snow, 0, PI / 4, 0)
			k.ball("Top", 3, 0, 14.6, 0, SNOW, M.Snow)
			if zi.rng.next() < 0.5 then k.light(core, rgb(255, 210, 140), 18, 1.4) end
		end,
		["Standing Stone"] = function(k, zi)
			k.box("Stone", 8, 20, 5, 0, 9.5, 0, STONE, M.Slate, 0.05, 0, 0.04)
			k.box("Rune", 1.4, 11, 0.3, 0, 10, -2.6, if zi.rng.next() < 0.5 then AURORA_GREEN else AURORA_PURPLE, M.Neon, 0.05, 0, 0.04)
			k.box("Snow", 8.6, 1.2, 5.6, 0, 19.7, 0, SNOW, M.Snow, 0.05, 0, 0.04)
			k.box("Footstone", 5, 3, 4, 4.5, 1.2, 2, shade(STONE, 0.85), M.Slate, 0, 0.6, 0.2)
		end,
		["Aurora Totem"] = function(k)
			local cols = { AURORA_GREEN, AURORA_PURPLE, rgb(110, 200, 255), AURORA_GREEN }
			for i = 0, 3 do
				k.box("Block", 7 - i * 0.6, 6, 7 - i * 0.6, 0, 3 + i * 6, 0, shade(STONE, 1 + i * 0.05), M.Slate, 0, i * 0.3, 0)
				k.box("Band", 7.4 - i * 0.6, 1, 7.4 - i * 0.6, 0, 5.2 + i * 6, 0, cols[i + 1], M.Neon, 0, i * 0.3, 0)
			end
			k.box("Wing", 14, 1.5, 3, 0, 20, 0, STONE, M.Slate)
			k.gem("Top", 3, 6, 0, 24, 0, AURORA_PURPLE, M.Neon)
		end,
		["Aurora Wisp"] = function(k)
			-- Floats: a glowing orb trailing ribbons. Throws snowballs (no arms).
			k.cyl("Shadow", 0.3, 14, 0, 0.15, 0, rgb(160, 200, 220), M.Snow)
			local core = k.ball("Core", 11, 0, 16, 0, AURORA_GREEN, M.Neon)
			k.ball("Glow", 15, 0, 16, 0, rgb(180, 255, 220), M.Glass).Transparency = 0.6
			k.box("Eye", 1.8, 2.2, 0.4, -2, 17, -5.6, rgb(30, 40, 70), M.SmoothPlastic)
			k.box("Eye", 1.8, 2.2, 0.4, 2, 17, -5.6, rgb(30, 40, 70), M.SmoothPlastic)
			for i = 0, 3 do
				local p = k.box("Tail", 2.5, 1, 7 + i * 1.5, (i - 1.5) * 2, 13 - i * 1.6, 6 + i, if i % 2 == 0 then AURORA_GREEN else AURORA_PURPLE, M.Neon, 0.35, (i - 1.5) * 0.2, 0)
				p.Transparency = 0.3
			end
			k.light(core, AURORA_GREEN, 26, 1.8)
		end,
		["Stone Ring"] = function(k)
			for a = 0, 6 do
				local t = a / 7 * 2 * PI
				local h = 13 + (a % 2) * 4
				k.box("Stone", 5, h, 3.5, math.cos(t) * 12, h / 2 - 0.5, math.sin(t) * 12, STONE, M.Slate, 0, -t + PI / 2, 0)
				k.box("Rune", 1, h * 0.45, 0.3, math.cos(t) * 11.2, h * 0.5, math.sin(t) * 11.2, if a % 2 == 0 then AURORA_GREEN else AURORA_PURPLE, M.Neon, 0, -t + PI / 2, 0)
			end
			k.box("Lintel", 4, 2.5, 15, 0, 18.2, 12, STONE, M.Slate, 0, PI / 2 - (0.5 / 7 * 2 * PI), 0)
			k.cyl("Center", 1, 7, 0, 0.5, 0, STONE, M.Slate)
		end,
	},
	deco = function(zi)
		meshes(zi, "pine", 12, 0.7, 1.1, nil)
		meshes(zi, "rock", 6, 0.8, 1.6, rgb(110, 118, 140))
		lights(zi, 6, AURORA_GREEN, { gem = true })
		-- Snow drifts.
		zi.scatter(6, 9, { mode = { collide = false, shadow = false }, overlap = true }, function(k)
			k.ball("Drift", 16, 0, -5, 0, SNOW, M.Snow)
		end)
	end,
}

-- 8 Frostfang Fjord ---------------------------------------------------------------------------
local FJORD_WOOD = rgb(112, 76, 50)
Z[8] = {
	style = { kind = "rock", cliff = rgb(70, 84, 104), cliffMat = M.Slate, cap = SNOW, capMat = M.Snow, fangs = true, fang = rgb(84, 98, 118), heightMul = 1.4 },
	landmark = function(zi)
		-- Frozen water under the hall.
		local w = zi.kit(Kit.CF(-66, 0, zi.zc + 10), 1, { collide = false, shadow = false })
		w.box("FrozenWater", 84, 0.4, 120, 0, 0.1, 0, rgb(70, 130, 190), M.Ice).Transparency = 0.05
		local k, foot = zi.landmark("Longhouse", -58, 10)
		-- Stilts and deck.
		for _, x in { -14, 14 } do
			for _, z in { -30, -10, 10, 30 } do
				k.cyl("Stilt", 14, 2.6, x, 6, z, DARKWOOD, M.Wood)
			end
		end
		k.box("Deck", 36, 1.6, 76, 0, 12.6, 0, FJORD_WOOD, M.WoodPlanks)
		k.box("Wall", 30, 14, 2, 0, 20.4, -32, shade(FJORD_WOOD, 0.9), M.WoodPlanks)
		k.box("Wall", 30, 14, 2, 0, 20.4, 32, shade(FJORD_WOOD, 0.9), M.WoodPlanks)
		k.box("Wall", 2, 12, 62, -14, 19.4, 0, FJORD_WOOD, M.WoodPlanks)
		k.box("Wall", 2, 12, 62, 14, 19.4, 0, FJORD_WOOD, M.WoodPlanks)
		k.box("Door", 8, 9, 0.6, 0, 17.9, -33.2, rgb(60, 40, 26), M.Wood)
		-- A-frame roof from two wedges, with snow along the ridge.
		k.wedge("Roof", 76, 16, 19, -9.5, 33.4, 0, rgb(70, 60, 56), M.Slate, 0, PI / 2, 0)
		k.wedge("Roof", 76, 16, 19, 9.5, 33.4, 0, rgb(70, 60, 56), M.Slate, 0, -PI / 2, 0)
		k.box("RoofSnow", 4, 1.5, 77, 0, 41.6, 0, SNOW, M.Snow)
		-- Crossed gable boards and shields.
		for _, z in { -38.5, 38.5 } do
			k.box("Gable", 1.2, 16, 1.2, -3, 43, z, FJORD_WOOD, M.Wood, 0, 0, 0.5)
			k.box("Gable", 1.2, 16, 1.2, 3, 43, z, FJORD_WOOD, M.Wood, 0, 0, -0.5)
		end
		for i, z in { -20, -6, 8, 22 } do
			k.cyl("Shield", 0.8, 6, 15.4, 20, z, if i % 2 == 0 then zi.pal.Accent else rgb(220, 70, 60), M.Wood, 0, 0, PI / 2)
		end
		k.beam("Ramp", V(18, 12.6, -24), V(34, 0.3, -24), 8, 1, FJORD_WOOD, M.WoodPlanks)
		local fire = k.box("Hearth", 3, 1.6, 3, 0, 14.2, 0, rgb(255, 150, 60), M.Neon)
		k.light(fire, rgb(255, 170, 90), 30, 1.6)
		foot(0, -24, 22)
		foot(0, 18, 22)
		foot(26, -24, 8)
		-- Pier posts along the frozen water.
		local pier = zi.kit(Kit.CF(-14, 0, zi.zc + 10), 1, {})
		for z = -50, 50, 20 do
			pier.cyl("Post", 8, 2, 0, 3.6, z, DARKWOOD, M.Wood)
			pier.cyl("PostSnow", 0.6, 2.4, 0, 7.8, z, SNOW, M.Snow)
			zi.block(-14, zi.zc + 10 + z, 2)
		end
		return "Longhouse on stilts over the frozen fjord"
	end,
	props = {
		["Barrel Stack"] = function(k)
			for _, p in { { -2.6, 0 }, { 2.6, 0 }, { 0, 1 } } do
				local y = if p[2] == 1 then 8 else 2.6
				k.cyl("Barrel", 5.2, 4.8, p[1], y, 0, FJORD_WOOD, M.Wood)
				k.cyl("Hoop", 0.6, 5.1, p[1], y + 1.6, 0, METAL, M.Metal)
				k.cyl("Hoop", 0.6, 5.1, p[1], y - 1.6, 0, METAL, M.Metal)
			end
			k.cyl("Snow", 0.6, 4.4, 0, 10.9, 0, SNOW, M.Snow)
		end,
		["Fish Rack"] = function(k)
			for _, x in { -6, 6 } do
				k.box("Leg", 1, 13, 1, x, 6, -2, DARKWOOD, M.Wood, 0.25, 0, 0)
				k.box("Leg", 1, 13, 1, x, 6, 2, DARKWOOD, M.Wood, -0.25, 0, 0)
			end
			k.box("Bar", 14, 1, 1, 0, 12.2, 0, DARKWOOD, M.Wood)
			for i = 0, 4 do
				k.box("Fish", 1.2, 4.5, 2, -4.8 + i * 2.4, 9.4, 0, if i % 2 == 0 then rgb(150, 170, 190) else rgb(220, 150, 110), M.SmoothPlastic)
			end
			k.box("Snow", 14.6, 0.6, 1.6, 0, 12.9, 0, SNOW, M.Snow)
		end,
		["Longboat"] = function(k, zi)
			k.box("Hull", 7, 4, 20, 0, 3, 0, FJORD_WOOD, M.WoodPlanks)
			k.wedge("Bow", 7, 4, 6, 0, 3, -13, FJORD_WOOD, M.WoodPlanks, 0, 0, 0)
			k.wedge("Stern", 7, 4, 6, 0, 3, 13, FJORD_WOOD, M.WoodPlanks, 0, PI, 0)
			k.box("Keel", 2, 1.5, 30, 0, 0.75, 0, DARKWOOD, M.Wood)
			k.box("Prow", 1.4, 8, 1.4, 0, 8, -15.5, DARKWOOD, M.Wood, -0.35, 0, 0)
			k.box("Prow", 1.4, 8, 1.4, 0, 8, 15.5, DARKWOOD, M.Wood, 0.35, 0, 0)
			k.cyl("Mast", 18, 1.2, 0, 13, 0, DARKWOOD, M.Wood)
			k.box("Sail", 12, 9, 0.4, 0, 15, 0, rgb(235, 235, 240), M.Fabric)
			k.box("Stripe", 12.1, 2.4, 0.5, 0, 15, 0, rgb(210, 60, 55), M.Fabric)
			for _, z in { -6, 0, 6 } do
				k.cyl("Shield", 0.6, 3.6, -3.7, 4.2, z, zi.pal.Accent, M.Wood, 0, 0, PI / 2)
				k.cyl("Shield", 0.6, 3.6, 3.7, 4.2, z, rgb(220, 70, 60), M.Wood, 0, 0, PI / 2)
			end
		end,
		["Fang Rock"] = function(k)
			local rock = rgb(84, 98, 118)
			k.wedge("Fang", 9, 26, 10, 0, 13, 0, rock, M.Slate)
			k.wedge("Fang", 7, 18, 8, 5, 9, 3, shade(rock, 0.9), M.Slate, 0, PI, 0)
			k.wedge("Fang", 6, 14, 7, -5, 7, 2, shade(rock, 1.1), M.Slate, 0, PI / 2, 0)
			k.box("Base", 16, 3, 13, 0, 1.5, 1, rock, M.Slate, 0, 0.3, 0)
			k.box("Snow", 9.5, 1, 4, 0, 14, 2.6, SNOW, M.Snow, -0.9, 0, 0)
		end,
		["Walrus Warden"] = function(k)
			local skin, tusk = rgb(140, 104, 86), rgb(250, 244, 226)
			k.ball("Body", 20, 0, 9.5, 2, skin, M.SmoothPlastic)
			k.ball("Belly", 16, 0, 15, -2, shade(skin, 1.08), M.SmoothPlastic)
			k.ball("Head", 12, 0, 24, -4, skin, M.SmoothPlastic)
			k.ball("Muzzle", 6, -2.2, 21.5, -9, shade(skin, 1.15), M.SmoothPlastic)
			k.ball("Muzzle", 6, 2.2, 21.5, -9, shade(skin, 1.15), M.SmoothPlastic)
			k.box("Tusk", 1.4, 9, 1.4, -2.2, 16.5, -10.4, tusk, M.SmoothPlastic, -0.15, 0, 0)
			k.box("Tusk", 1.4, 9, 1.4, 2.2, 16.5, -10.4, tusk, M.SmoothPlastic, -0.15, 0, 0)
			k.box("Eye", 1.4, 1.4, 0.4, -2.4, 26, -9.6, rgb(20, 20, 30), M.SmoothPlastic)
			k.box("Eye", 1.4, 1.4, 0.4, 2.4, 26, -9.6, rgb(20, 20, 30), M.SmoothPlastic)
			k.box("Arm", 3, 11, 6, -10, 12, -2, shade(skin, 0.9), M.SmoothPlastic, 0, 0, -0.35)
			k.box("Arm", 3, 11, 6, 10, 12, -2, shade(skin, 0.9), M.SmoothPlastic, 0, 0, 0.35)
			k.box("Helm", 9, 3, 9, 0, 30.5, -4, METAL, M.Metal)
			k.wedge("Horn", 1.6, 5, 3, -5, 32, -4, rgb(240, 232, 210), M.SmoothPlastic, 0, PI / 2, 0.4)
			k.wedge("Horn", 1.6, 5, 3, 5, 32, -4, rgb(240, 232, 210), M.SmoothPlastic, 0, -PI / 2, -0.4)
		end,
		["Longhouse"] = function(k)
			k.box("Wall", 16, 10, 28, 0, 5, 0, FJORD_WOOD, M.WoodPlanks)
			k.wedge("Roof", 30, 10, 9.5, -4.6, 15, 0, rgb(70, 60, 56), M.Slate, 0, PI / 2, 0)
			k.wedge("Roof", 30, 10, 9.5, 4.6, 15, 0, rgb(70, 60, 56), M.Slate, 0, -PI / 2, 0)
			k.box("RoofSnow", 2.4, 1.2, 30.5, 0, 20.4, 0, SNOW, M.Snow)
			k.box("Door", 5, 7, 0.5, 0, 3.5, -14.2, rgb(60, 40, 26), M.Wood)
			for _, z in { -15.5, 15.5 } do
				k.box("Gable", 0.9, 9, 0.9, -1.8, 21, z, FJORD_WOOD, M.Wood, 0, 0, 0.5)
				k.box("Gable", 0.9, 9, 0.9, 1.8, 21, z, FJORD_WOOD, M.Wood, 0, 0, -0.5)
			end
			k.box("Shield", 0.5, 4, 4, 8.3, 6, -6, rgb(220, 70, 60), M.Wood)
			k.box("Shield", 0.5, 4, 4, 8.3, 6, 6, rgb(43, 93, 140), M.Wood)
		end,
	},
	deco = function(zi)
		meshes(zi, "pine", 9, 0.8, 1.2, nil)
		meshes(zi, "rock", 6, 1, 1.8, rgb(90, 104, 124))
		-- Rolling drift waves.
		zi.scatter(5, 10, { mode = { collide = false, shadow = false }, overlap = true, xmin = 10 }, function(k)
			k.wedge("Drift", 20, 3, 8, 0, 1.5, 0, SNOW, M.Snow)
			k.wedge("Drift", 20, 3, 6, 0, 1.5, 7, SNOW, M.Snow, 0, PI, 0)
		end)
		zi.lamp(-12, zi.zc - 40, 0, rgb(255, 200, 140))
		zi.lamp(-12, zi.zc + 96, 0, rgb(255, 200, 140))
	end,
}

-- 9 Mammoth Valley ----------------------------------------------------------------------------
local FUR, IVORY, HIDE = rgb(122, 78, 46), rgb(250, 242, 222), rgb(196, 150, 104)
local function mammoth(k, ox, oy, oz, fur)
	k.box("Body", 14, 13, 24, ox, oy + 16, oz, fur, M.Fabric)
	k.ball("Hump", 13, ox, oy + 22, oz - 4, fur, M.Fabric)
	for _, x in { -4.6, 4.6 } do
		for _, z in { -8, 8 } do
			k.box("Leg", 4.6, 11, 4.6, ox + x, oy + 5.5, oz + z, shade(fur, 0.88), M.Fabric)
		end
	end
	k.box("Head", 10, 10, 8, ox, oy + 20, oz - 15, fur, M.Fabric)
	k.spike("Trunk", -13, 3.6, ox, oy + 17, oz - 19, shade(fur, 0.92), M.Fabric, 3, -0.25, 0)
	for _, x in { -3.4, 3.4 } do
		k.beam("Tusk", V(ox + x, oy + 15.5, oz - 18), V(ox + x * 1.5, oy + 10, oz - 25), 1.6, 1.6, IVORY, M.SmoothPlastic, true)
		k.beam("Tusk", V(ox + x * 1.5, oy + 10, oz - 25), V(ox + x * 1.2, oy + 15, oz - 30), 1.4, 1.4, IVORY, M.SmoothPlastic, true)
		k.box("Eye", 1.2, 1.2, 0.4, ox + x * 0.9, oy + 22, oz - 19.1, rgb(25, 20, 20), M.SmoothPlastic)
	end
end
Z[9] = {
	style = { kind = "rock", cliff = rgb(150, 118, 92), cliffMat = M.Sandstone, cap = rgb(246, 240, 228), capMat = M.Snow },
	landmark = function(zi)
		local k, foot = zi.landmark("FrozenMammoth", 66, 34)
		mammoth(k, 0, 6, 0, FUR)
		local ice = k.box("GlacierWall", 34, 52, 64, 2, 24, 0, rgb(170, 220, 245), M.Glass)
		ice.Transparency = 0.45
		k.box("GlacierCap", 36, 4, 66, 2, 51, 0, SNOW, M.Snow)
		for _, p in { { -14, -30 }, { -14, 30 }, { 16, -28 }, { 18, 26 } } do
			k.wedge("IceChunk", 14, 18, 12, p[1], 9, p[2], ICE, M.Ice, 0, if p[2] < 0 then 0 else PI, 0)
		end
		foot(2, -16, 24)
		foot(2, 16, 24)
		-- A mammoth skeleton half out of the snow on the other side.
		local s, sfoot = zi.landmark("Skeleton", -56, -46, 0.3)
		s.box("Spine", 2.4, 2.4, 40, 0, 15, 0, IVORY, M.SmoothPlastic)
		for i = 0, 5 do
			local z = -14 + i * 6
			for _, sx in { -1, 1 } do
				s.beam("Rib", V(0, 15, z), V(sx * 7, 10, z), 1.6, 1.6, IVORY, M.SmoothPlastic, true)
				s.beam("Rib", V(sx * 7, 10, z), V(sx * 6.5, 0, z + 1), 1.4, 1.4, IVORY, M.SmoothPlastic, true)
			end
		end
		s.ball("Skull", 9, 0, 13, -24, IVORY, M.SmoothPlastic)
		for _, x in { -3, 3 } do
			s.beam("Tusk", V(x, 10, -27), V(x * 2.2, 4, -34), 2, 2, IVORY, M.SmoothPlastic, true)
			s.beam("Tusk", V(x * 2.2, 4, -34), V(x * 1.6, 9, -40), 1.6, 1.6, IVORY, M.SmoothPlastic, true)
		end
		s.mode = { collide = false, shadow = false }
		s.ball("Drift", 26, 0, -8, 4, rgb(246, 240, 228), M.Snow)
		sfoot(0, -6, 22)
		return "Giant mammoth frozen in a glacier wall, plus a mammoth skeleton"
	end,
	props = {
		["Tusk"] = function(k)
			k.box("Base", 5, 1.5, 5, 0, 0.75, 0, rgb(246, 240, 228), M.Snow)
			k.beam("Tusk", V(0, 0.5, 0), V(1.5, 6, -1), 2.6, 2.6, IVORY, M.SmoothPlastic, true)
			k.beam("Tusk", V(1.5, 6, -1), V(0.5, 11, -4), 2.2, 2.2, IVORY, M.SmoothPlastic, true)
			k.beam("Tusk", V(0.5, 11, -4), V(-1.5, 13, -8), 1.6, 1.6, IVORY, M.SmoothPlastic, true)
		end,
		["Hide Tent"] = function(k)
			for a = 0, 3 do
				local t = a / 4 * 2 * PI + PI / 4
				k.beam("Pole", V(math.cos(t) * 6.5, 0, math.sin(t) * 6.5), V(-math.cos(t) * 1, 17, -math.sin(t) * 1), 0.8, 0.8, DARKWOOD, M.Wood)
			end
			k.spike("Hide", 14, 13, 0, 0, 0, HIDE, M.Fabric, 3)
			k.box("Door", 3.5, 5, 0.5, 0, 2.5, -5.6, rgb(90, 60, 40), M.Fabric)
			k.box("Stripe", 9.2, 1, 9.2, 0, 4, 0, rgb(170, 70, 50), M.Fabric, 0, PI / 4, 0)
		end,
		["Bone Pile"] = function(k)
			k.ball("Skull", 6, 0, 3, 0, IVORY, M.SmoothPlastic)
			for i = 0, 4 do
				local t = i * 1.3
				k.hcyl("Bone", 9, 1.4, math.cos(t) * 3, 1 + (i % 2) * 1.2, math.sin(t) * 3, IVORY, M.SmoothPlastic, t, 0.15)
			end
			k.beam("Tusk", V(-2, 2, -2), V(-6, 7, -5), 1.6, 1.6, IVORY, M.SmoothPlastic, true)
			k.beam("Tusk", V(2, 2, -2), V(6, 7, -5), 1.6, 1.6, IVORY, M.SmoothPlastic, true)
			k.ball("Snow", 7, 3, 0.5, 3, rgb(246, 240, 228), M.Snow)
		end,
		["Totem Pole"] = function(k)
			local cols = { rgb(170, 70, 50), rgb(60, 120, 150), rgb(220, 170, 60), rgb(120, 82, 52) }
			for i = 0, 3 do
				k.box("Carving", 6, 6, 6, 0, 3 + i * 6, 0, cols[i + 1], M.Wood)
				k.box("Eye", 1.2, 1.2, 0.4, -1.4, 4 + i * 6, -3.1, WHITE, M.SmoothPlastic)
				k.box("Eye", 1.2, 1.2, 0.4, 1.4, 4 + i * 6, -3.1, WHITE, M.SmoothPlastic)
			end
			k.box("Wing", 16, 2, 3, 0, 19, 0, rgb(220, 170, 60), M.Wood)
			k.wedge("Beak", 2, 2, 3, 0, 21, -4, rgb(230, 140, 50), M.Wood, PI, 0, 0)
			k.box("Snow", 6.6, 1, 6.6, 0, 24.5, 0, SNOW, M.Snow)
		end,
		["Woolly Mammoth"] = function(k)
			mammoth(k.sub(Kit.CF(), k.s * 0.8), 0, 0, 7, FUR)
		end,
		["Frozen Mammoth"] = function(k)
			local s = k.sub(Kit.CF(), k.s * 0.85)
			mammoth(s, 0, 2, 7, shade(FUR, 0.9))
			local ice = s.box("Ice", 20, 32, 40, 0, 15, 0, rgb(170, 220, 245), M.Glass)
			ice.Transparency = 0.45
			s.box("IceCap", 21, 2, 41, 0, 31.5, 0, SNOW, M.Snow)
		end,
	},
	deco = function(zi)
		meshes(zi, "pine", 8, 0.8, 1.2, nil)
		meshes(zi, "rock", 6, 1, 1.8, rgb(150, 125, 100))
		-- Campfires warm the valley.
		zi.scatter(4, 6, { edge = true, xlim = 104 }, function(k)
			for a = 0, 4 do
				local t = a / 5 * 2 * PI
				k.box("Stone", 2, 1.4, 2, math.cos(t) * 3.2, 0.7, math.sin(t) * 3.2, rgb(120, 110, 100), M.Slate)
			end
			local f = k.spike("Fire", 4, 3, 0, 0, 0, rgb(255, 150, 60), M.Neon, 2)
			k.light(f, rgb(255, 170, 90), 24, 1.6)
		end)
	end,
}

-- 10 Yeti Hollow ------------------------------------------------------------------------------
local YETI_FUR, YETI_SKIN = rgb(236, 244, 255), rgb(120, 150, 190)
Z[10] = {
	style = { kind = "rock", cliff = rgb(104, 114, 136), cliffMat = M.Rock, cap = SNOW, capMat = M.Snow, heightMul = 1.2 },
	landmark = function(zi)
		local k, foot = zi.landmark("TreehouseVillage", 0, 34)
		local trees = { { -62, -10, 74 }, { 58, -22, 66 }, { 6, 44, 80 } }
		for i, t in trees do
			local x, z, h = t[1], t[2], t[3]
			k.cyl("Trunk", h, 12, x, h / 2, z, rgb(104, 72, 48), M.Wood)
			for j = 0, 2 do
				k.cyl("Canopy", 9, 40 - j * 11, x, h - 6 + j * 8, z, rgb(46, 110, 80), M.Grass)
				k.cyl("CanopySnow", 2, 38 - j * 11, x, h - 1 + j * 8, z, SNOW, M.Snow)
			end
			k.cyl("Platform", 2, 32, x, 34, z, rgb(130, 92, 60), M.WoodPlanks)
			k.box("Hut", 12, 9, 12, x + 7, 39.5, z - 4, rgb(150, 110, 75), M.WoodPlanks, 0, 0.4, 0)
			k.wedge("HutRoof", 14, 5, 7, x + 7, 46.5, z - 4, YETI_FUR, M.Snow, 0, 0.4, 0)
			k.box("HutDoor", 4, 6, 0.4, x + 7 - 2.3, 38, z - 10.2, rgb(70, 50, 35), M.Wood, 0, 0.4, 0)
			foot(x, z, 9)
			local lantern = k.box("Lantern", 2, 2.5, 2, x - 10, 31, z - 10, rgb(255, 210, 140), M.Neon)
			if i ~= 2 then
				k.light(lantern, rgb(255, 210, 140), 26, 1.4)
			end
		end
		-- Rope bridges between the platforms.
		for i = 1, 3 do
			local a, b = trees[i], trees[i % 3 + 1]
			local p0, p1 = V(a[1], 34, a[2]), V(b[1], 34, b[2])
			local dir = (p1 - p0).Unit
			p0, p1 = p0 + dir * 15, p1 - dir * 15
			k.beam("Bridge", p0 + V(0, 0.5, 0), p1 + V(0, 0.5, 0), 4, 0.6, rgb(150, 110, 70), M.WoodPlanks)
			local side = V(-dir.Z, 0, dir.X) * 2.2
			k.beam("Rope", p0 + side + V(0, 3, 0), p1 + side + V(0, 3, 0), 0.4, 0.4, rgb(200, 180, 140), M.Fabric, true)
			k.beam("Rope", p0 - side + V(0, 3, 0), p1 - side + V(0, 3, 0), 0.4, 0.4, rgb(200, 180, 140), M.Fabric, true)
		end
		return "Yeti treehouse village with rope bridges"
	end,
	props = {
		["Snow Drum"] = function(k)
			k.cyl("Drum", 7, 8, 0, 3.5, 0, rgb(150, 92, 60), M.Wood)
			k.cyl("Skin", 0.6, 8.4, 0, 7.2, 0, rgb(238, 228, 205), M.Fabric)
			k.cyl("Band", 1, 8.5, 0, 1.2, 0, rgb(90, 150, 210), M.Fabric)
			k.box("Stick", 0.6, 7, 0.6, 2, 9.5, 0, DARKWOOD, M.Wood, 0, 0, 0.7)
			k.ball("Knob", 1.4, 4.3, 12, 0, WHITE, M.SmoothPlastic)
		end,
		["Yeti Footprint"] = function(k)
			local col = rgb(196, 214, 236)
			k.box("Print", 6, 0.6, 10, 0, 0.3, 1, col, M.Ice)
			for i = 0, 3 do
				k.ball("Toe", 2.6, -3 + i * 2, 0.6, -5.2, col, M.Ice)
			end
			k.ball("Rim", 9, 0, -3.2, 1, SNOW, M.Snow).Transparency = 0
			k.box("Sign", 0.5, 7, 0.5, 5, 3.5, 4, DARKWOOD, M.Wood)
			k.box("SignBoard", 4, 2.4, 0.4, 5, 6.5, 4, WOOD, M.Wood)
		end,
		["Yeti Hut"] = function(k)
			k.ball("Dome", 16, 0, 2, 0, YETI_FUR, M.Snow)
			k.box("Door", 5, 6, 3, 0, 3, -7, rgb(90, 64, 44), M.Wood)
			k.cyl("Chimney", 4, 2.2, 3, 10.5, 2, rgb(110, 100, 96), M.Slate)
			k.wedge("Horn", 1.6, 4, 2.4, -3.5, 10.5, -3, IVORY, M.SmoothPlastic, 0, PI / 2, 0.5)
			k.wedge("Horn", 1.6, 4, 2.4, 3.5, 10.5, -3, IVORY, M.SmoothPlastic, 0, -PI / 2, -0.5)
		end,
		["Treehouse"] = function(k)
			k.cyl("Trunk", 22, 4.2, 0, 11, 0, rgb(104, 72, 48), M.Wood)
			k.cyl("Platform", 1.2, 16, 0, 15, 0, rgb(130, 92, 60), M.WoodPlanks)
			k.box("Hut", 8, 6, 8, 2, 18.6, 0, rgb(150, 110, 75), M.WoodPlanks)
			k.wedge("Roof", 9, 3.5, 4.6, 2, 23.3, -2.2, YETI_FUR, M.Snow)
			k.wedge("Roof", 9, 3.5, 4.6, 2, 23.3, 2.2, YETI_FUR, M.Snow, 0, PI, 0)
			k.cyl("Canopy", 6, 18, 0, 26, 0, rgb(46, 110, 80), M.Grass)
			k.cyl("CanopySnow", 1.6, 17, 0, 29.6, 0, SNOW, M.Snow)
			for i = 0, 3 do
				k.box("Rung", 3, 0.4, 0.6, 0, 3 + i * 3, -2.3, DARKWOOD, M.Wood)
			end
		end,
		["Yeti Elder"] = function(k, zi)
			biped(k, { leg = YETI_FUR, body = YETI_FUR, head = YETI_FUR, eye = zi.pal.Accent, legMat = M.Snow, bodyMat = M.Snow, headMat = M.Snow })
			k.box("Face", 6.5, 5, 0.4, 0, 28, -4.5, YETI_SKIN, M.SmoothPlastic)
			k.box("Beard", 7, 7, 2, 0, 22, -4.8, WHITE, M.Snow)
			k.wedge("Horn", 2, 6, 3, -5.5, 34, 0, IVORY, M.SmoothPlastic, 0, PI / 2, 0.4)
			k.wedge("Horn", 2, 6, 3, 5.5, 34, 0, IVORY, M.SmoothPlastic, 0, -PI / 2, -0.4)
			k.box("Necklace", 15.4, 1.2, 9.4, 0, 22.5, 0, rgb(90, 150, 210), M.Fabric)
		end,
		["Yeti Lodge"] = function(k)
			k.box("Hall", 26, 14, 20, 0, 7, 0, rgb(150, 110, 75), M.WoodPlanks)
			k.wedge("Roof", 28, 10, 11, 0, 19, -5.5, YETI_FUR, M.Snow, 0, 0, 0)
			k.wedge("Roof", 28, 10, 11, 0, 19, 5.5, YETI_FUR, M.Snow, 0, PI, 0)
			k.box("Door", 6, 9, 0.5, 0, 4.5, -10.2, rgb(80, 56, 38), M.Wood)
			k.box("Window", 4, 3.5, 0.4, -8, 8.5, -10.2, rgb(255, 210, 140), M.Neon)
			k.box("Window", 4, 3.5, 0.4, 8, 8.5, -10.2, rgb(255, 210, 140), M.Neon)
			k.cyl("Chimney", 8, 3.5, 8, 22, 4, rgb(110, 100, 96), M.Slate)
			k.wedge("Tusk", 2, 8, 4, -6, 14, -11, IVORY, M.SmoothPlastic, 0, PI / 2, 0)
			k.wedge("Tusk", 2, 8, 4, 6, 14, -11, IVORY, M.SmoothPlastic, 0, -PI / 2, 0)
		end,
	},
	deco = function(zi)
		meshes(zi, "pine", 14, 0.8, 1.3, nil)
		meshes(zi, "rock", 5, 1, 1.6, rgb(110, 120, 140))
		zi.scatter(6, 4, { edge = true, xlim = 104 }, function(k)
			k.box("Banner Pole", 0.8, 14, 0.8, 0, 7, 0, DARKWOOD, M.Wood)
			k.box("Flag", 0.3, 6, 4, 0, 11, 2, zi.pal.Accent, M.Fabric)
		end)
	end,
}

-- 11 Prism Glacier ----------------------------------------------------------------------------
local PINK, CYAN = rgb(255, 122, 217), rgb(122, 240, 255)
local RAINBOW = { rgb(255, 90, 90), rgb(255, 160, 70), rgb(255, 230, 90), rgb(110, 230, 120), rgb(90, 190, 255), rgb(120, 110, 255), rgb(200, 110, 255) }
Z[11] = {
	style = { kind = "rock", cliff = rgb(186, 220, 246), cliffMat = M.Glacier, cap = rgb(255, 222, 246), capMat = M.Ice, heightMul = 1.2 },
	landmark = function(zi)
		local k, foot = zi.landmark("GreatPrism", 0, 30)
		k.cyl("Pedestal", 6, 44, 0, 3, 0, rgb(236, 240, 255), M.Marble)
		k.cyl("PedestalRim", 1.5, 46, 0, 6.5, 0, PINK, M.Neon)
		-- Triangle cross-section from two wedges, extruded along Z.
		local glass = rgb(240, 236, 255)
		local a = k.wedge("Prism", 24, 60, 22, 0, 37, -11, glass, M.Glass, 0, 0, 0)
		local b = k.wedge("Prism", 24, 60, 22, 0, 37, 11, glass, M.Glass, 0, PI, 0)
		a.Transparency, b.Transparency = 0.3, 0.3
		local core = k.box("Core", 3, 54, 3, 0, 34, 0, WHITE, M.Neon)
		k.light(core, PINK, 50, 2.4)
		k.mode = { collide = false, shadow = false }
		k.beam("LightIn", V(-120, 120, -40), V(0, 40, -6), 3, 3, WHITE, M.Neon).Transparency = 0.3
		for i, c in RAINBOW do
			local ang = -0.55 + (i - 1) * 0.18
			local len = 70
			local p = k.box("Rainbow", 4.5, 0.4, len, math.sin(ang) * len / 2, 0.3, 14 + math.cos(ang) * len / 2, c, M.Neon, 0, ang, 0)
			p.Transparency = 0.15
		end
		foot(0, 0, 25)
		return "Giant crystal prism splitting light into rainbows"
	end,
	props = {
		["Prism Shard"] = function(k, zi)
			local c = if zi.rng.next() < 0.5 then PINK else CYAN
			k.gem("Shard", 4, 10, 0, 0, 0, c, M.Glass, 0.15, -0.1)
			k.gem("Shard", 2.6, 6, 2.6, 0, 1.4, WHITE, M.Glass, -0.1, -0.4)
			k.box("Base", 6, 1, 6, 0, 0.5, 0, rgb(220, 232, 250), M.Glacier, 0, 0.3, 0)
		end,
		["Light Pylon"] = function(k, zi)
			k.box("Base", 6, 2, 6, 0, 1, 0, rgb(220, 226, 246), M.Marble)
			k.cyl("Shaft", 14, 2.4, 0, 9, 0, rgb(240, 244, 255), M.Marble)
			local orb = k.ball("Orb", 4.5, 0, 17.5, 0, CYAN, M.Neon)
			k.cyl("Ring", 0.8, 6.5, 0, 17.5, 0, PINK, M.Neon, 0.6, 0, 0)
			if zi.rng.next() < 0.5 then k.light(orb, CYAN, 18, 1.2) end
		end,
		["Rainbow Crystal"] = function(k)
			for i = 1, 5 do
				local t = i / 5 * 2 * PI
				k.gem("Crystal", 2.8, 9 + (i % 3) * 3, math.cos(t) * 2.4, 0, math.sin(t) * 2.4, RAINBOW[i + 1], M.Glass, math.sin(t) * 0.35, -math.cos(t) * 0.35)
			end
			k.gem("Crystal", 3.6, 16, 0, 0, 0, WHITE, M.Glass)
		end,
		["Prism Arch"] = function(k)
			for _, x in { -8, 8 } do
				k.gem("Pillar", 4, 20, x, 0, 0, if x < 0 then PINK else CYAN, M.Glass, 0, x < 0 and -0.05 or 0.05)
			end
			k.box("Top", 22, 3, 4, 0, 22, 0, WHITE, M.Glass)
			for i, c in RAINBOW do
				k.box("Band", 16, 0.6, 0.6, 0, 19 - i * 0.7, 0, c, M.Neon)
			end
		end,
		["Crystal Golem"] = function(k)
			biped(k, { leg = rgb(200, 186, 250), body = rgb(236, 226, 255), head = CYAN, eye = PINK, bodyMat = M.Glass, legMat = M.Glass, headMat = M.Glass, arm = PINK, armMat = M.Glass })
			k.gem("Spike", 3, 8, -4, 24, 2, PINK, M.Glass, 0.3, 0.4)
			k.gem("Spike", 3, 8, 4, 24, 2, CYAN, M.Glass, 0.3, -0.4)
			k.gem("Crown", 2.5, 6, 0, 32.5, 0, WHITE, M.Neon)
		end,
		["Great Prism"] = function(k)
			k.cyl("Base", 3, 22, 0, 1.5, 0, rgb(236, 240, 255), M.Marble)
			local a = k.wedge("Prism", 12, 34, 11, 0, 20, -5.5, rgb(240, 236, 255), M.Glass)
			local b = k.wedge("Prism", 12, 34, 11, 0, 20, 5.5, rgb(240, 236, 255), M.Glass, 0, PI, 0)
			a.Transparency, b.Transparency = 0.3, 0.3
			k.box("Core", 1.6, 30, 1.6, 0, 18, 0, WHITE, M.Neon)
			for i, c in RAINBOW do
				k.box("Beam", 1.6, 0.3, 9, (i - 4) * 1.6, 0.2, 10, c, M.Neon, 0, (i - 4) * 0.1, 0)
			end
		end,
	},
	deco = function(zi)
		zi.scatter(14, 5, { edge = true, xlim = 108, mode = {} }, function(k)
			k.gem("Crystal", 3, zi.rng.range(8, 16), 0, 0, 0, if zi.rng.next() < 0.5 then PINK else CYAN, M.Glass, zi.rng.range(-0.3, 0.3), zi.rng.range(-0.3, 0.3))
			k.gem("Crystal", 2, zi.rng.range(5, 9), 2.5, 0, 1, WHITE, M.Glass, 0.3, -0.3)
		end)
		lights(zi, 4, PINK, { gem = true })
		patches(zi, 6, 12, 22, rgb(220, 240, 255), M.Glass, 0.2)
	end,
}

-- 12 Sugarfrost Hills -------------------------------------------------------------------------
local CANDY_RED, MINT, GINGER, ICING = rgb(255, 72, 96), rgb(110, 231, 183), rgb(184, 112, 58), rgb(255, 250, 246)
local GUMDROPS = { rgb(255, 90, 122), rgb(110, 231, 183), rgb(255, 214, 90), rgb(160, 130, 255), rgb(255, 150, 70) }
local function cane(k, x, z, h, d, ry, seg)
	seg = seg or 6
	for i = 0, seg - 1 do
		k.cyl("Cane", h / seg, d, x, h / seg * (i + 0.5), z, if i % 2 == 0 then CANDY_RED else WHITE, M.SmoothPlastic)
	end
	-- Hook: three short segments curving over.
	local o = k.sub(Kit.CF(x * k.s, h * k.s, z * k.s) * Kit.A(0, ry or 0, 0))
	o.beam("Cane", V(0, 0, 0), V(0, d * 0.9, d * 0.9), d, d, WHITE, M.SmoothPlastic, true)
	o.beam("Cane", V(0, d * 0.9, d * 0.9), V(0, d * 0.7, d * 2.2), d, d, CANDY_RED, M.SmoothPlastic, true)
	o.beam("Cane", V(0, d * 0.7, d * 2.2), V(0, -d * 0.5, d * 2.8), d, d, WHITE, M.SmoothPlastic, true)
end
local function gingerHouse(k, w, h, d)
	k.box("Walls", w, h, d, 0, h / 2, 0, GINGER, M.SmoothPlastic)
	k.wedge("Roof", w + 2, h * 0.6, d / 2 + 1, 0, h + h * 0.3, -d / 4 - 0.5, rgb(150, 86, 44), M.SmoothPlastic)
	k.wedge("Roof", w + 2, h * 0.6, d / 2 + 1, 0, h + h * 0.3, d / 4 + 0.5, rgb(150, 86, 44), M.SmoothPlastic, 0, PI, 0)
	k.box("Icing", w + 2.4, 0.8, 1, 0, h + 0.4, -d / 2 - 0.6, ICING, M.Snow)
	k.box("Icing", w + 2.4, 0.8, 1, 0, h + 0.4, d / 2 + 0.6, ICING, M.Snow)
	k.box("Door", w * 0.25, h * 0.5, 0.5, 0, h * 0.25, -d / 2 - 0.2, rgb(110, 60, 30), M.SmoothPlastic)
	k.box("Window", w * 0.18, w * 0.18, 0.5, -w * 0.3, h * 0.6, -d / 2 - 0.2, rgb(255, 220, 120), M.Neon)
	k.box("Window", w * 0.18, w * 0.18, 0.5, w * 0.3, h * 0.6, -d / 2 - 0.2, rgb(255, 220, 120), M.Neon)
	for i = 0, 2 do
		k.ball("Gumdrop", w * 0.12, -w * 0.3 + i * w * 0.3, h * 1.55, 0, GUMDROPS[i + 1], M.SmoothPlastic)
	end
end
local function windmill(k, h, w)
	for i = 0, 2 do
		local ww = w * (1 - i * 0.14)
		k.box("Tower", ww, h / 3, ww, 0, h / 6 + i * h / 3, 0, GINGER, M.SmoothPlastic)
		k.box("Icing", ww + 0.8, h * 0.02, ww + 0.8, 0, (i + 1) * h / 3, 0, ICING, M.Snow)
	end
	local top = w * 0.58
	k.spike("Roof", h * 0.3, top * 1.3, 0, h, 0, CANDY_RED, M.SmoothPlastic, 3)
	k.ball("RoofTop", top * 0.3, 0, h * 1.31, 0, ICING, M.SmoothPlastic)
	k.box("Door", w * 0.25, h * 0.2, 0.5, 0, h * 0.1, -w / 2 - 0.2, rgb(110, 60, 30), M.SmoothPlastic)
	k.box("Window", w * 0.15, w * 0.15, 0.5, 0, h * 0.5, -w * 0.43 - 0.2, rgb(255, 220, 120), M.Neon)
	-- Blades on the front, striped like candy canes.
	local hub = h * 0.82
	k.hcyl("Hub", 3, w * 0.22, 0, hub, -w * 0.45, ICING, M.SmoothPlastic, PI / 2)
	for b = 0, 3 do
		local t = b / 4 * 2 * PI + 0.3
		for seg = 0, 2 do
			local r = w * 0.25 + seg * w * 0.28
			k.box("Blade", w * 0.12, w * 0.28, 0.6, math.cos(t) * r, hub + math.sin(t) * r, -w * 0.48, if seg % 2 == 0 then CANDY_RED else WHITE, M.SmoothPlastic, 0, 0, t - PI / 2)
		end
	end
end
Z[12] = {
	style = { kind = "rock", cliff = rgb(255, 176, 204), cliffMat = M.SmoothPlastic, cap = ICING, capMat = M.Snow },
	landmark = function(zi)
		local k, foot = zi.landmark("GingerbreadWindmill", 58, 30)
		windmill(k, 64, 26)
		foot(0, 0, 21)
		-- Giant lollipops by the windmill.
		for i, p in { { -26, -18 }, { -24, 20 } } do
			k.cyl("Stick", 26, 1.6, p[1], 13, p[2], WHITE, M.SmoothPlastic)
			k.cyl("Candy", 2, 14, p[1], 28, p[2], GUMDROPS[i], M.SmoothPlastic, PI / 2, 0, 0)
			k.cyl("Swirl", 2.2, 8, p[1], 28, p[2], WHITE, M.SmoothPlastic, PI / 2, 0, 0)
			foot(p[1], p[2], 5)
		end
		return "Gingerbread windmill with candy-striped blades"
	end,
	props = {
		["Gumdrop"] = function(k, zi)
			local c = GUMDROPS[zi.rng.int(1, #GUMDROPS)]
			k.ball("Gumdrop", 11, 0, 2.5, 0, c, M.SmoothPlastic)
			k.cyl("Base", 1, 10, 0, 0.5, 0, shade(c, 0.85), M.SmoothPlastic)
			for i = 0, 3 do
				k.box("Sugar", 0.8, 0.8, 0.8, math.cos(i * 1.7) * 3.4, 5.8 + (i % 2), math.sin(i * 1.7) * 3.4, WHITE, M.Snow)
			end
		end,
		["Candy Cane"] = function(k)
			cane(k, 0, 0, 15, 2.4, 0, 4)
			k.ball("Snow", 5, 0, 0, 0, ICING, M.Snow)
		end,
		["Gumdrop Tree"] = function(k)
			k.cyl("Trunk", 12, 2.2, 0, 6, 0, WHITE, M.SmoothPlastic)
			k.cyl("Stripe", 2, 2.4, 0, 4, 0, MINT, M.SmoothPlastic)
			k.cyl("Stripe", 2, 2.4, 0, 9, 0, MINT, M.SmoothPlastic)
			k.ball("Top", 12, 0, 16, 0, MINT, M.SmoothPlastic)
			for i = 0, 5 do
				local t = i / 6 * 2 * PI
				k.ball("Gumdrop", 3.2, math.cos(t) * 5.5, 16 + (i % 2) * 2.5, math.sin(t) * 5.5, GUMDROPS[i % #GUMDROPS + 1], M.SmoothPlastic)
			end
			k.ball("Gumdrop", 3.6, 0, 22.5, 0, CANDY_RED, M.SmoothPlastic)
		end,
		["Cookie House"] = function(k)
			gingerHouse(k, 14, 10, 12)
			k.ball("Gumdrop", 3, -8.5, 1.2, -7, GUMDROPS[1], M.SmoothPlastic)
			k.ball("Gumdrop", 3, 8.5, 1.2, -7, GUMDROPS[2], M.SmoothPlastic)
		end,
		["Gingerbread Brute"] = function(k)
			biped(k, { leg = GINGER, body = GINGER, head = GINGER, eye = rgb(60, 30, 20), round = true })
			for i = 0, 2 do
				k.ball("Button", 2, 0, 21 - i * 3.5, -4.6, GUMDROPS[i + 1], M.SmoothPlastic)
			end
			k.box("Smile", 4, 0.6, 0.4, 0, 26.2, -5, ICING, M.SmoothPlastic)
			for _, x in { -10, 10 } do
				k.box("Icing", 4.6, 0.8, 5, x, 12, 0, ICING, M.Snow)
			end
			k.box("Icing", 15.4, 0.8, 9.4, 0, 11.5, 0, ICING, M.Snow)
		end,
		["Gingerbread Windmill"] = function(k)
			windmill(k, 34, 14)
		end,
	},
	deco = function(zi)
		-- Candy canes and lollipops along the edges, peppermint discs on the ground.
		zi.scatter(10, 4, { edge = true, xlim = 108, mode = {} }, function(k)
			if zi.rng.next() < 0.6 then
				cane(k, 0, 0, zi.rng.range(14, 24), 2.6, 0, 4)
			else
				local h = zi.rng.range(12, 20)
				k.cyl("Stick", h, 1.2, 0, h / 2, 0, WHITE, M.SmoothPlastic)
				k.cyl("Candy", 1.6, 9, 0, h + 3, 0, GUMDROPS[zi.rng.int(1, #GUMDROPS)], M.SmoothPlastic, PI / 2, 0, 0)
				k.cyl("Swirl", 1.8, 5, 0, h + 3, 0, WHITE, M.SmoothPlastic, PI / 2, 0, 0)
			end
		end)
		for _ = 1, 7 do
			local x, z = zi.find(6, {})
			if x then
				local k = zi.kit(Kit.CF(x, 0, z), 1, { collide = false, shadow = false })
				k.cyl("Peppermint", 0.3, 11, 0, 0.15, 0, WHITE, M.SmoothPlastic)
				for i = 0, 2 do
					k.box("Swirl", 1.6, 0.35, 10, 0, 0.2, 0, CANDY_RED, M.SmoothPlastic, 0, i * PI / 3, 0)
				end
			end
		end
		patches(zi, 5, 14, 22, rgb(255, 214, 230), M.SmoothPlastic, 0)
	end,
}

-- 13 Snowglobe Workshop ---------------------------------------------------------------------
local TOY_RED, TOY_GREEN, TOY_BLUE = rgb(217, 75, 59), rgb(60, 150, 90), rgb(70, 120, 210)
local function globe(k, d, base)
	k.cyl("Base", base, d * 0.9, 0, base / 2, 0, rgb(120, 40, 36), M.Wood)
	k.cyl("Trim", base * 0.2, d * 0.94, 0, base, 0, GOLD, M.Foil)
	k.cyl("SnowFloor", 1, d * 0.8, 0, base + 0.6, 0, WHITE, M.Snow)
	k.box("House", d * 0.18, d * 0.16, d * 0.18, -d * 0.12, base + 1 + d * 0.08, 0, TOY_RED, M.SmoothPlastic)
	k.wedge("Roof", d * 0.2, d * 0.1, d * 0.2, -d * 0.12, base + 1 + d * 0.21, 0, WHITE, M.Snow)
	k.spike("Tree", d * 0.35, d * 0.16, d * 0.16, base + 1, d * 0.05, TOY_GREEN, M.Grass, 3)
	local g = k.ball("Glass", d, 0, base + d * 0.46, 0, rgb(220, 240, 255), M.Glass)
	g.Transparency = 0.6
	return g
end
Z[13] = {
	style = { kind = "wall", cliff = rgb(158, 74, 58), cliffMat = M.Brick, cap = rgb(120, 82, 52), capMat = M.Wood, window = rgb(255, 214, 140), height = 50 },
	landmark = function(zi)
		local k, foot = zi.landmark("SnowglobeFactory", 0, 36)
		local g = globe(k, 54, 10)
		k.light(g, rgb(255, 230, 180), 40, 1.5)
		foot(0, 0, 30)
		-- Conveyor belts feeding the globe, with gifts riding them.
		for _, row in { { -54, -26 }, { -54, 26 } } do
			local x, z = row[1], row[2]
			k.box("Belt", 56, 1.4, 10, x, 4.2, z, rgb(54, 58, 66), M.Rubber)
			k.box("BeltEdge", 56, 0.6, 0.8, x, 5, z - 5.2, rgb(255, 205, 60), M.SmoothPlastic)
			k.box("BeltEdge", 56, 0.6, 0.8, x, 5, z + 5.2, rgb(255, 205, 60), M.SmoothPlastic)
			for lx = -24, 24, 16 do
				k.box("Leg", 2, 3.6, 8, x + lx, 1.8, z, METAL, M.Metal)
			end
			for i = 0, 3 do
				local c = ({ TOY_RED, TOY_GREEN, TOY_BLUE, GOLD })[i + 1]
				k.box("Gift", 5, 5, 5, x - 21 + i * 13, 7.4, z, c, M.SmoothPlastic, 0, i * 0.4, 0)
				k.box("Ribbon", 5.2, 5.2, 1, x - 21 + i * 13, 7.4, z, WHITE, M.SmoothPlastic, 0, i * 0.4, 0)
			end
			for fx = -24, 24, 12 do
				foot(x + fx, z, 7)
			end
		end
		-- Overhead trusses.
		local t = zi.kit(Kit.CF(0, 0, zi.z0), 1, { collide = false })
		for _, z in { 70, 150, 220 } do
			t.box("Truss", 236, 4, 4, 0, 86, z, DARKWOOD, M.Wood)
			t.box("Truss", 4, 3, 4, -60, 82, z, DARKWOOD, M.Wood)
			t.box("Truss", 4, 3, 4, 60, 82, z, DARKWOOD, M.Wood)
			local bulb = t.ball("Bulb", 3, 0, 80, z, rgb(255, 220, 150), M.Neon)
			t.light(bulb, rgb(255, 220, 160), 50, 1.4)
			t.cyl("Cord", 6, 0.3, 0, 83, z, METAL, M.Metal)
		end
		return "Giant snowglobe factory with conveyor belts"
	end,
	props = {
		["Toy Crate"] = function(k)
			crate(k, 0, 0, 0, 8, rgb(170, 120, 70))
			k.ball("Ball", 3.6, -1.5, 9, -1, TOY_RED, M.SmoothPlastic)
			k.box("Block", 2.6, 2.6, 2.6, 2, 8.8, 1.5, TOY_BLUE, M.SmoothPlastic, 0, 0.5, 0)
			k.box("Block", 2.2, 2.2, 2.2, 0.5, 10.5, 1, GOLD, M.SmoothPlastic, 0.3, 0.2, 0)
		end,
		["Gear"] = function(k)
			local o = k.sub(Kit.CF(0, 9 * k.s, 0))
			o.hcyl("Wheel", 2.4, 14, 0, 0, 0, GOLD, M.Foil, PI / 2)
			o.hcyl("Hub", 3, 4.5, 0, 0, 0, METAL, M.Metal, PI / 2)
			for i = 0, 7 do
				local t = i / 8 * 2 * PI
				o.box("Tooth", 2.6, 3, 2.2, math.cos(t) * 7.8, math.sin(t) * 7.8, 0, GOLD, M.Foil, 0, 0, t + PI / 2)
			end
			k.box("Stand", 8, 2, 4, 0, 1, 0, METAL, M.Metal)
			k.box("Stand", 1.6, 8, 1.6, 0, 5, 0, METAL, M.Metal)
		end,
		["Nutcracker"] = function(k)
			k.box("Base", 6, 1.5, 6, 0, 0.75, 0, GOLD, M.Foil)
			k.box("Leg", 1.8, 6, 1.8, -1.3, 4.5, 0, WHITE, M.SmoothPlastic)
			k.box("Leg", 1.8, 6, 1.8, 1.3, 4.5, 0, WHITE, M.SmoothPlastic)
			k.box("Coat", 5, 6, 3.4, 0, 10.5, 0, TOY_RED, M.SmoothPlastic)
			k.box("Belt", 5.2, 0.8, 3.6, 0, 8.2, 0, rgb(30, 30, 30), M.SmoothPlastic)
			k.box("Sleeve", 1.4, 5, 1.6, -3.2, 10.5, 0, TOY_RED, M.SmoothPlastic)
			k.box("Sleeve", 1.4, 5, 1.6, 3.2, 10.5, 0, TOY_RED, M.SmoothPlastic)
			k.box("Head", 3.6, 3.6, 3.4, 0, 15.3, 0, rgb(255, 220, 190), M.SmoothPlastic)
			k.box("Beard", 3.8, 1.6, 0.6, 0, 14, -1.8, WHITE, M.SmoothPlastic)
			k.cyl("Hat", 5, 3.6, 0, 19.6, 0, rgb(30, 30, 40), M.SmoothPlastic)
			k.box("Plume", 0.8, 2, 0.8, 0, 23, 0, GOLD, M.Foil)
		end,
		["Toy Train"] = function(k)
			k = k.sub(Kit.CF(0, 0, -3 * k.s))
			k.box("Engine", 6, 6, 9, 0, 4, -6, TOY_RED, M.SmoothPlastic)
			k.box("Cab", 6, 5, 4, 0, 9, -3, TOY_BLUE, M.SmoothPlastic)
			k.cyl("Stack", 4, 2, 0, 9, -9, rgb(40, 40, 50), M.Metal)
			k.box("Car", 6, 4, 8, 0, 3.4, 4, TOY_GREEN, M.SmoothPlastic)
			k.box("Car", 6, 4, 8, 0, 3.4, 13, GOLD, M.SmoothPlastic)
			for _, z in { -9, -3, 2, 6, 11, 15 } do
				k.hcyl("Wheel", 7, 2.4, 0, 1.2, z, rgb(30, 30, 40), M.Metal)
			end
			k.box("Track", 7, 0.3, 26, 0, 0.15, 3, DARKWOOD, M.Wood)
		end,
		["Clockwork Snowman"] = function(k)
			snowman(k, { snow = WHITE, eye = rgb(255, 180, 60), arm = METAL })
			k.cyl("Hat", 6, 7, 0, 35.5, 0, TOY_RED, M.SmoothPlastic)
			k.cyl("Brim", 0.8, 10, 0, 32.6, 0, TOY_RED, M.SmoothPlastic)
			k.hcyl("Key", 6, 1.2, 0, 19, 8, GOLD, M.Foil, PI / 2)
			k.box("KeyWing", 0.8, 5, 3, 0, 19, 11.5, GOLD, M.Foil)
			for i = 0, 2 do
				k.box("Bolt", 1.4, 1.4, 0.6, 0, 22 - i * 3.6, -6.5, METAL, M.Metal)
			end
		end,
		["Snowglobe"] = function(k)
			globe(k, 30, 6)
		end,
	},
	deco = function(zi)
		-- Workbenches and gift piles along the brick walls; lamps light the floor.
		zi.scatter(6, 8, { edge = true, xlim = 108 }, function(k)
			k.box("Bench", 14, 1.2, 7, 0, 5.4, 0, rgb(150, 100, 60), M.WoodPlanks)
			for _, x in { -6, 6 } do
				for _, z in { -2.6, 2.6 } do
					k.box("BenchLeg", 1, 5, 1, x, 2.5, z, DARKWOOD, M.Wood)
				end
			end
			k.box("Toy", 3, 3, 3, -3, 7.5, 0, TOY_BLUE, M.SmoothPlastic)
			k.ball("Toy", 3, 3, 7.5, 0, TOY_RED, M.SmoothPlastic)
		end)
		zi.scatter(6, 5, { edge = true, xlim = 106 }, function(k)
			for i = 0, 2 do
				local c = ({ TOY_RED, TOY_GREEN, TOY_BLUE })[i + 1]
				k.box("Gift", 4, 4, 4, (i - 1) * 3, 2 + (i % 2) * 3.5, (i % 2) * 1.5, c, M.SmoothPlastic, 0, i, 0)
			end
		end)
		for _, p in { { -70, 70 }, { 70, 120 }, { -40, 225 }, { 40, 225 } } do
			if zi.free(p[1], zi.z0 + p[2], 3) then
				zi.lamp(p[1], zi.z0 + p[2], 0, rgb(255, 214, 150))
				zi.block(p[1], zi.z0 + p[2], 3)
			end
		end
	end,
}

-- 14 Iceberg Bay ------------------------------------------------------------------------------
local HULL, SAIL = rgb(104, 66, 44), rgb(240, 236, 224)
local function ship(k, len, w)
	k.box("Hull", w, w * 0.6, len, 0, w * 0.3, 0, HULL, M.WoodPlanks)
	k.wedge("Bow", w, w * 0.6, len * 0.22, 0, w * 0.3, -len / 2 - len * 0.11, HULL, M.WoodPlanks)
	k.box("Deck", w * 0.94, 0.6, len, 0, w * 0.6 + 0.3, 0, rgb(150, 110, 70), M.WoodPlanks)
	k.box("Stripe", w + 0.2, w * 0.08, len, 0, w * 0.42, 0, GOLD, M.SmoothPlastic)
	for i, z in { -len * 0.25, len * 0.15 } do
		local h = len * (0.75 - i * 0.1)
		k.cyl("Mast", h, w * 0.1, 0, w * 0.6 + h / 2, z, DARKWOOD, M.Wood)
		k.box("Sail", w * 1.3, h * 0.35, 0.5, 0, w * 0.6 + h * 0.55, z, SAIL, M.Fabric)
		k.box("Sail", w * 1.0, h * 0.25, 0.5, 0, w * 0.6 + h * 0.85, z, SAIL, M.Fabric)
		k.box("Yard", w * 1.4, 0.6, 0.6, 0, w * 0.6 + h * 0.74, z, DARKWOOD, M.Wood)
	end
	k.box("Cabin", w * 0.8, w * 0.4, len * 0.2, 0, w * 0.6 + w * 0.2, len * 0.38, rgb(120, 80, 52), M.WoodPlanks)
end
Z[14] = {
	style = { kind = "rock", cliff = rgb(176, 214, 238), cliffMat = M.Ice, cap = SNOW, capMat = M.Snow, heightMul = 1.15 },
	landmark = function(zi)
		local water = zi.kit(Kit.CF(-60, 0, zi.zc + 30), 1, { collide = false, shadow = false })
		water.cyl("Water", 0.3, 120, 0, 0.12, 0, rgb(30, 100, 160), M.Glass).Transparency = 0.1
		local k, foot = zi.landmark("FrozenGalleon", -58, 32, 0.25)
		local s = k.sub(Kit.CF(0, 4 * k.s, 0) * Kit.A(0.06, 0, 0.12))
		ship(s, 64, 18)
		s.box("Flag", 0.3, 6, 9, 0, 66, -16, zi.pal.Accent, M.Fabric)
		s.box("CrowsNest", 5, 2.5, 5, 0, 52, -16, DARKWOOD, M.Wood)
		-- Iceberg locking the stern and one side.
		for _, p in { { -14, 12, 18, 30, 28 }, { 12, 10, 22, 24, 30 }, { -6, 8, 26, 16, 20 }, { 14, 12, -20, 22, 16 } } do
			k.wedge("Iceberg", p[4], p[5], p[4] * 0.9, p[1], p[5] / 2, p[3], rgb(200, 232, 250), M.Glacier, 0, if p[1] < 0 then PI / 2 else -PI / 2, 0)
		end
		k.box("IceSheet", 40, 8, 30, 0, 4, 24, ICE, M.Ice, 0, 0.2, 0)
		foot(0, -20, 18)
		foot(0, 14, 22)
		return "Frozen galleon locked in an iceberg"
	end,
	props = {
		["Anchor"] = function(k)
			k.box("Shaft", 1.4, 12, 1.4, 0, 7, 0, METAL, M.Metal)
			k.box("Stock", 8, 1.2, 1.2, 0, 12, 0, METAL, M.Metal)
			k.cyl("Ring", 0.8, 3.2, 0, 14.2, 0, METAL, M.Metal, PI / 2, 0, 0)
			k.beam("Arm", V(0, 1, 0), V(-4.5, 4.5, 0), 1.4, 1.4, METAL, M.Metal)
			k.beam("Arm", V(0, 1, 0), V(4.5, 4.5, 0), 1.4, 1.4, METAL, M.Metal)
			k.wedge("Fluke", 1.2, 2.4, 2.4, -4.8, 4.8, 0, METAL, M.Metal, 0, -PI / 2, 0)
			k.wedge("Fluke", 1.2, 2.4, 2.4, 4.8, 4.8, 0, METAL, M.Metal, 0, PI / 2, 0)
			k.ball("Snow", 5, 0, 0, 0, SNOW, M.Snow)
		end,
		["Cannon"] = function(k)
			k.box("Carriage", 5, 3, 8, 0, 2.6, 0, HULL, M.Wood)
			k.hcyl("Wheel", 0.8, 4, -2.9, 2, -2.5, DARKWOOD, M.Wood)
			k.hcyl("Wheel", 0.8, 4, 2.9, 2, -2.5, DARKWOOD, M.Wood)
			k.hcyl("Wheel", 0.8, 4, -2.9, 2, 2.5, DARKWOOD, M.Wood)
			k.hcyl("Wheel", 0.8, 4, 2.9, 2, 2.5, DARKWOOD, M.Wood)
			k.hcyl("Barrel", 12, 3.4, 0, 5.6, -2, rgb(50, 54, 62), M.Metal, PI / 2, 0.15)
			k.cyl("Muzzle", 1, 4, 0, 6.5, -8, rgb(40, 42, 50), M.Metal, PI / 2 - 0.15, 0, 0)
			for i = 0, 2 do
				k.ball("Snowball", 2.4, 3.5 + i * 0.4, 1.2 + (i == 2 and 1.6 or 0), 4 + (i % 2) * 2, WHITE, M.Snow)
			end
		end,
		["Treasure Chest"] = function(k)
			k.box("Chest", 10, 6, 7, 0, 3, 0, HULL, M.WoodPlanks)
			k.hcyl("Lid", 10, 7, 0, 6, 0, shade(HULL, 1.1), M.WoodPlanks)
			for _, x in { -3.5, 3.5 } do
				k.box("Band", 1, 6.4, 7.4, x, 3.2, 0, GOLD, M.Foil)
			end
			k.box("Lock", 1.6, 2, 0.6, 0, 5, -3.7, GOLD, M.Foil)
			for i = 0, 3 do
				k.cyl("Coin", 0.4, 2, -3 + i * 2, 0.2, -5.5 + (i % 2), GOLD, M.Foil)
			end
			k.ball("Gem", 1.8, 0, 9.6, 0, rgb(80, 220, 255), M.Neon)
		end,
		["Ship Mast"] = function(k, zi)
			k.box("Deck", 10, 1.4, 10, 0, 0.7, 0, rgb(150, 110, 70), M.WoodPlanks, 0.1, 0.4, 0.05)
			k.cyl("Mast", 28, 1.6, 0, 14, 0, DARKWOOD, M.Wood, 0.06, 0, 0.1)
			k.box("Yard", 14, 0.7, 0.7, 1.4, 20, 0, DARKWOOD, M.Wood, 0, 0, 0.1)
			k.box("Sail", 12, 9, 0.4, 1.2, 15.4, 0, SAIL, M.Fabric, 0.15, 0, 0.1)
			k.box("CrowsNest", 4, 2, 4, 2.6, 26, 0, DARKWOOD, M.Wood, 0, 0, 0.1)
			k.box("Flag", 0.2, 3, 5, 3, 30, 2.5, zi.pal.Accent, M.Fabric)
			k.wedge("Ice", 10, 6, 8, -2, 3, 4, ICE, M.Ice, 0, PI, 0)
		end,
		["Penguin Captain"] = function(k)
			k.ball("Body", 20, 0, 10, 0, rgb(36, 40, 52), M.SmoothPlastic)
			k.ball("Belly", 16, 0, 10, -3.2, WHITE, M.SmoothPlastic)
			k.ball("Head", 12, 0, 23, -0.5, rgb(36, 40, 52), M.SmoothPlastic)
			k.box("Face", 7, 6, 1, 0, 23, -5.6, WHITE, M.SmoothPlastic)
			k.wedge("Beak", 3, 2, 4, 0, 21.8, -7.6, rgb(255, 150, 50), M.SmoothPlastic, PI, 0, 0)
			k.box("Eye", 1.3, 1.6, 0.4, -1.8, 24.2, -6.2, rgb(20, 20, 30), M.SmoothPlastic)
			k.box("Eye", 1.3, 1.6, 0.4, 1.8, 24.2, -6.2, rgb(20, 20, 30), M.SmoothPlastic)
			k.box("Arm", 2, 11, 5, -10, 12, 0, rgb(36, 40, 52), M.SmoothPlastic, 0, 0, -0.3)
			k.box("Arm", 2, 11, 5, 10, 12, 0, rgb(36, 40, 52), M.SmoothPlastic, 0, 0, 0.3)
			k.box("Hat", 14, 3, 6, 0, 30, 0, rgb(30, 30, 36), M.SmoothPlastic)
			k.box("HatBand", 14.2, 0.8, 6.2, 0, 29, 0, GOLD, M.Foil)
			k.ball("Badge", 1.8, 0, 30.5, -3, GOLD, M.Foil)
			k.box("Foot", 4, 1, 5, -3, 0.5, -3, rgb(255, 150, 50), M.SmoothPlastic)
			k.box("Foot", 4, 1, 5, 3, 0.5, -3, rgb(255, 150, 50), M.SmoothPlastic)
		end,
		["Frozen Galleon"] = function(k)
			local s = k.sub(Kit.CF(0, 1 * k.s, 2 * k.s) * Kit.A(0, 0, 0.1))
			ship(s, 28, 9)
			k.box("Ice", 14, 6, 18, 0, 3, 8, ICE, M.Ice, 0, 0.2, 0)
		end,
	},
	deco = function(zi)
		-- Ice floes on dark water and small bergs along the shore.
		for _ = 1, 6 do
			local x, z = zi.find(9, { xmin = 0 })
			if x then
				local k = zi.kit(Kit.CF(x, 0, z), 1, { collide = false, shadow = false })
				k.cyl("Water", 0.25, 18, 0, 0.1, 0, rgb(40, 110, 170), M.Glass)
				k.cyl("Floe", 1, 9, 2, 0.5, 1, WHITE, M.Snow)
			end
		end
		zi.scatter(8, 8, { edge = true, xlim = 108, mode = {} }, function(k)
			k.wedge("Berg", 10, zi.rng.range(10, 22), 10, 0, 5, 0, rgb(210, 236, 250), M.Glacier)
			k.wedge("Berg", 8, zi.rng.range(6, 12), 8, 4, 3, 4, ICE, M.Ice, 0, PI, 0)
		end)
		zi.scatter(4, 3, { edge = true, xlim = 104, mode = {} }, function(k)
			k.cyl("Buoy", 4, 3, 0, 2, 0, rgb(255, 90, 70), M.SmoothPlastic)
			k.cyl("Stripe", 1, 3.2, 0, 2.5, 0, WHITE, M.SmoothPlastic)
		end)
	end,
}

-- 15 Steamvent Springs ------------------------------------------------------------------------
local STEAM, SPRING, TRAVERTINE, ROOFRED = rgb(250, 252, 255), rgb(79, 209, 197), rgb(232, 208, 180), rgb(190, 70, 56)
local function steam(k, x, y, z, h, d)
	local p = k.cyl("Steam", h, d, x, y + h / 2, z, STEAM, M.SmoothPlastic)
	p.Transparency = 0.45
	p.CanCollide = false
	local b = k.ball("Puff", d * 1.6, x, y + h, z, STEAM, M.SmoothPlastic)
	b.Transparency = 0.5
	b.CanCollide = false
end
local function pagoda(k, tiers, w)
	local y = 0
	for i = 0, tiers - 1 do
		local ww = w * (1 - i * 0.18)
		local h = w * 0.42
		k.box("Floor", ww * 0.72, h, ww * 0.72, 0, y + h / 2, 0, rgb(236, 226, 206), M.SmoothPlastic)
		k.box("Roof", ww * 1.1, w * 0.08, ww * 1.1, 0, y + h + w * 0.04, 0, ROOFRED, M.SmoothPlastic)
		k.box("RoofSnow", ww * 0.9, w * 0.06, ww * 0.9, 0, y + h + w * 0.11, 0, SNOW, M.Snow)
		y += h + w * 0.14
	end
	k.spike("Spire", w * 0.5, w * 0.12, 0, y, 0, GOLD, M.Foil, 2)
end
Z[15] = {
	style = { kind = "rock", cliff = rgb(112, 106, 102), cliffMat = M.Slate, cap = SNOW, capMat = M.Snow },
	landmark = function(zi)
		local k, foot = zi.landmark("HotSpringTerraces", 50, 30)
		for i, t in { { 60, 4 }, { 44, 9 }, { 28, 14 } } do
			local d, h = t[1], t[2]
			k.cyl("Terrace", h, d, -i * 2, h / 2, 0, TRAVERTINE, M.Sandstone)
			local w = k.cyl("Pool", 0.6, d - 5, -i * 2, h + 0.1, 0, SPRING, M.Glass)
			w.Transparency = 0.15
		end
		local hot = k.ball("Glow", 4, -6, 14, 0, rgb(255, 170, 90), M.Neon)
		k.light(hot, rgb(255, 180, 110), 40, 1.6)
		k.mode = { collide = false, shadow = false }
		steam(k, -6, 14, 0, 46, 7)
		steam(k, 8, 9, -12, 28, 5)
		steam(k, -16, 4, 18, 20, 4)
		foot(-4, 0, 31)
		-- A pagoda on the far bank.
		local p, pfoot = zi.landmark("Pagoda", -64, -44)
		pagoda(p, 4, 24)
		pfoot(0, 0, 14)
		-- A warm stream across the zone with a red hump bridge.
		local z = zi.z0 + 104
		local w = zi.kit(Kit.CF(0, 0, z), 1, { collide = false, shadow = false })
		w.box("Stream", 236, 0.3, 10, 0, 0.12, 0, SPRING, M.Glass).Transparency = 0.2
		local b = zi.kit(Kit.CF(0, 0, z), 1, {})
		b.hcyl("Bridge", 16, 30, 0, -10.6, 0, ROOFRED, M.Wood, PI / 2)
		for _, sx in { -7, 7 } do
			b.box("Rail", 0.8, 3, 22, sx, 5.6, 0, ROOFRED, M.Wood)
		end
		zi.block(0, z, 16)
		return "Terraced hot-spring pools with geysers, and a pagoda"
	end,
	props = {
		["Stone Lantern"] = function(k, zi)
			local stone = rgb(150, 146, 140)
			k.box("Base", 6, 1.6, 6, 0, 0.8, 0, stone, M.Slate)
			k.cyl("Post", 6, 2.4, 0, 4.6, 0, stone, M.Slate)
			k.box("Shelf", 5, 1, 5, 0, 8, 0, stone, M.Slate)
			local light = k.box("Light", 3.4, 3, 3.4, 0, 10, 0, rgb(255, 180, 100), M.Neon)
			k.box("Roof", 7, 1.2, 7, 0, 12, 0, stone, M.Slate, 0, PI / 4, 0)
			k.spike("Cap", 2.6, 4, 0, 12.6, 0, stone, M.Slate, 2)
			k.box("Snow", 5.5, 0.5, 5.5, 0, 12.8, 0, SNOW, M.Snow, 0, PI / 4, 0)
			if zi.rng.next() < 0.5 then k.light(light, rgb(255, 180, 100), 16, 1.1) end
		end,
		["Bamboo Bath"] = function(k)
			k.cyl("Tub", 5, 12, 0, 2.5, 0, rgb(170, 130, 80), M.WoodPlanks)
			k.cyl("Hoop", 0.8, 12.4, 0, 1.4, 0, rgb(80, 120, 70), M.Wood)
			k.cyl("Hoop", 0.8, 12.4, 0, 4, 0, rgb(80, 120, 70), M.Wood)
			k.cyl("Water", 0.4, 11, 0, 4.9, 0, SPRING, M.Glass).Transparency = 0.1
			for i = 0, 3 do
				k.cyl("Bamboo", 10 + i * 2, 1, -7 + i * 0.4, 5 + i, 4 - i * 1.6, rgb(120, 180, 90), M.Wood)
			end
			k.beam("Spout", V(-6.5, 11, 0), V(-3, 7.5, 0), 1, 1, rgb(120, 180, 90), M.Wood, true)
			k.mode = { prop = true, collide = false }
			steam(k, 1, 5, 0, 6, 3)
		end,
		["Steam Vent"] = function(k)
			local rock = rgb(120, 112, 106)
			k.box("Mound", 10, 4, 10, 0, 2, 0, rock, M.Slate, 0, 0.3, 0)
			k.box("Mound", 7, 3, 7, 1, 5, -1, shade(rock, 1.1), M.Slate, 0, 0.9, 0)
			k.cyl("Rim", 1, 4, 1, 7, -1, rgb(255, 160, 90), M.Neon)
			k.box("Crust", 4, 1, 4, -3, 4.5, 3, TRAVERTINE, M.Sandstone, 0.2, 0, 0)
			k.mode = { prop = true, collide = false }
			steam(k, 1, 7, -1, 14, 3.5)
		end,
		["Pagoda"] = function(k)
			pagoda(k, 3, 12)
		end,
		["Steam Golem"] = function(k)
			local stone = rgb(104, 98, 96)
			biped(k, { leg = stone, body = stone, head = stone, eye = rgb(255, 150, 60), legMat = M.Slate, bodyMat = M.Slate, headMat = M.Slate })
			k.box("Crack", 1, 8, 0.4, -2, 18, -4.6, rgb(255, 140, 60), M.Neon, 0, 0, 0.3)
			k.box("Crack", 1, 6, 0.4, 3, 16, -4.6, rgb(255, 140, 60), M.Neon, 0, 0, -0.4)
			k.box("Moss", 15.4, 1.4, 9.4, 0, 24.4, 0, rgb(90, 140, 90), M.Grass)
			k.mode = { prop = true, collide = false }
			steam(k, -4, 32, 2, 6, 2.5)
			steam(k, 4, 32, 2, 8, 2.5)
		end,
		["Geyser Terrace"] = function(k)
			for i, t in { { 22, 2.5 }, { 15, 5 }, { 8, 7.5 } } do
				k.cyl("Terrace", t[2], t[1], 0, t[2] / 2, 0, TRAVERTINE, M.Sandstone)
				k.cyl("Pool", 0.5, t[1] - 3, 0, t[2] + 0.1, 0, SPRING, M.Glass).Transparency = 0.15
				local _ = i
			end
			k.mode = { prop = true, collide = false }
			steam(k, 0, 7.5, 0, 26, 3.5)
		end,
	},
	deco = function(zi)
		-- Bamboo groves, stone lanterns and a red bridge over a warm stream.
		zi.scatter(8, 5, { edge = true, xlim = 108, mode = {} }, function(k)
			for i = 0, 4 do
				local h = zi.rng.range(14, 24)
				k.cyl("Bamboo", h, 1.2, math.cos(i * 1.3) * 2.4, h / 2, math.sin(i * 1.3) * 2.4, rgb(110, 170, 80), M.Wood)
			end
		end)
		meshes(zi, "rock", 6, 1, 1.8, rgb(120, 114, 110))
		meshes(zi, "pine", 4, 0.8, 1.1, nil)
	end,
}

-- 16 Starfall Snowfield ---------------------------------------------------------------------
local STAR, NIGHT_ROCK = rgb(255, 230, 128), rgb(44, 52, 96)
-- A five-point star standing in the XY plane (faces -Z). Each point is two mirrored wedges.
local function star(k, x, y, z, r, color, rx)
	local o = k.sub(Kit.CF(x * k.s, y * k.s, z * k.s) * Kit.A(rx or 0, 0, 0))
	local core = o.ball("Core", r * 0.8, 0, 0, 0, color, M.Neon)
	local len, half, thick = r * 0.75, r * 0.24, r * 0.3
	for i = 0, 4 do
		local p = o.sub(Kit.A(0, 0, -i / 5 * 2 * PI))
		p.wedge("Point", thick, len, half, -half / 2, r * 0.3 + len / 2, 0, color, M.Neon, 0, PI / 2, 0)
		p.wedge("Point", thick, len, half, half / 2, r * 0.3 + len / 2, 0, color, M.Neon, 0, -PI / 2, 0)
	end
	return core
end
Z[16] = {
	style = { kind = "rock", cliff = rgb(40, 46, 90), cliffMat = M.Slate, cap = rgb(84, 96, 160), capMat = M.Snow, heightMul = 1.1 },
	landmark = function(zi)
		local k, foot = zi.landmark("StarCrater", 0, 30)
		for a = 0, 13 do
			local t = a / 14 * 2 * PI
			k.box("Rim", 14, 7 + (a % 3) * 2, 8, math.cos(t) * 30, 3, math.sin(t) * 30, NIGHT_ROCK, M.Slate, 0.35, -t + PI / 2, 0)
		end
		local floor = k.cyl("Glow", 0.4, 52, 0, 0.2, 0, rgb(255, 214, 120), M.Neon)
		floor.Transparency = 0.35
		local core = star(k, 0, 18, 4, 16, STAR, -0.35)
		k.light(core, STAR, 60, 3)
		k.ball("Halo", 22, 0, 18, 4, rgb(255, 246, 200), M.Glass).Transparency = 0.75
		foot(0, 0, 36)
		return "Fallen star glowing in a crater"
	end,
	props = {
		["Star Shard"] = function(k, zi)
			local g = k.gem("Shard", 3.4, 10, 0, 0, 0, STAR, M.Neon, 0.2, 0.15)
			k.gem("Shard", 2.2, 6, 2.2, 0, 1.6, rgb(255, 250, 210), M.Neon, -0.3, -0.3)
			k.box("Rock", 6, 1.6, 6, 0, 0.8, 0, NIGHT_ROCK, M.Slate, 0, 0.5, 0)
			if zi.rng.next() < 0.5 then k.light(g, STAR, 14, 1) end
		end,
		["Telescope Rig"] = function(k)
			for a = 0, 2 do
				local t = a / 3 * 2 * PI
				k.beam("Leg", V(0, 10, 0), V(math.cos(t) * 5, 0, math.sin(t) * 5), 0.9, 0.9, METAL, M.Metal)
			end
			k.box("Mount", 2.4, 2, 2.4, 0, 10.6, 0, METAL, M.Metal)
			k.hcyl("Tube", 13, 3, 0, 13.5, -1, rgb(70, 80, 150), M.SmoothPlastic, PI / 2, 0.55)
			k.hcyl("Lens", 1, 3.8, 0, 17, -6.5, GOLD, M.Foil, PI / 2, 0.55)
			k.box("Crate", 4, 3, 4, 4, 1.5, 3, WOOD, M.WoodPlanks)
		end,
		["Meteor Rock"] = function(k)
			k.ball("Rock", 12, 0, 5, 0, rgb(56, 50, 66), M.Basalt)
			k.ball("Rock", 7, 4, 3.5, 3, rgb(66, 58, 74), M.Basalt)
			for i = 0, 3 do
				k.box("Crack", 0.6, 6, 0.6, math.cos(i * 1.6) * 5.6, 6, math.sin(i * 1.6) * 5.6, rgb(255, 130, 60), M.Neon, math.sin(i) * 0.6, i * 1.6, 0.4)
			end
			k.cyl("Scorch", 0.2, 16, 0, 0.1, 0, rgb(30, 28, 44), M.Slate)
		end,
		["Star Crater"] = function(k)
			for a = 0, 7 do
				local t = a / 8 * 2 * PI
				k.box("Rim", 8, 4, 4, math.cos(t) * 11, 1.6, math.sin(t) * 11, NIGHT_ROCK, M.Slate, 0.4, -t + PI / 2, 0)
			end
			k.cyl("Glow", 0.4, 18, 0, 0.2, 0, rgb(255, 214, 120), M.Neon)
			local c = star(k, 0, 8, 0, 8, STAR, -0.3)
			k.light(c, STAR, 22, 1.4)
		end,
		["Star Sentinel"] = function(k)
			local armor = rgb(52, 58, 110)
			biped(k, { leg = armor, body = armor, head = armor, eye = STAR, legMat = M.Metal, bodyMat = M.Metal, headMat = M.Metal })
			star(k, 0, 19, -4.8, 4, STAR)
			k.box("Cape", 13, 16, 0.6, 0, 16, 4.8, rgb(30, 34, 80), M.Fabric)
			star(k, 0, 36, 0, 5, STAR)
		end,
		["Fallen Star"] = function(k)
			for a = 0, 9 do
				local t = a / 10 * 2 * PI
				k.box("Rim", 10, 5, 5, math.cos(t) * 16, 2, math.sin(t) * 16, NIGHT_ROCK, M.Slate, 0.4, -t + PI / 2, 0)
			end
			local c = star(k, 0, 14, 0, 14, STAR, -0.4)
			k.light(c, STAR, 34, 2)
		end,
	},
	deco = function(zi)
		lights(zi, 7, STAR, { gem = true })
		meshes(zi, "rock", 8, 1, 2, rgb(60, 66, 110))
		-- Little glowing star bits in the snow.
		zi.scatter(14, 2, { overlap = true, mode = { collide = false, shadow = false } }, function(k)
			k.gem("Bit", 1.2, 2, 0, 0, 0, STAR, M.Neon, 0.6, 0.3)
		end)
	end,
}

-- 17 Skydrift Floes ---------------------------------------------------------------------------
local CLOUD, SKYBLUE = rgb(252, 253, 255), rgb(142, 201, 255)
local function island(k, x, y, z, d, zi)
	k.cyl("Top", 4, d, x, y, z, SNOW, M.Snow)
	k.cyl("Rock", 6, d * 0.9, x, y - 5, z, rgb(150, 176, 210), M.Glacier)
	k.cyl("Rock", 8, d * 0.62, x, y - 12, z, rgb(130, 160, 200), M.Glacier)
	k.cyl("Rock", 10, d * 0.32, x, y - 21, z, rgb(115, 145, 190), M.Glacier)
	k.spike("Icicle", -12, d * 0.12, x, y - 26, z, ICE, M.Ice, 2)
	return y + 2
end
Z[17] = {
	style = { kind = "cloud", cliff = CLOUD, cliffMat = M.Snow, cap = rgb(232, 244, 255), capMat = M.Snow },
	landmark = function(zi)
		local k = zi.landmark("FloatingIsles", 0, 0)
		k.mode = {}
		local isles = { { -62, 120, -10, 46 }, { 8, 150, 56, 54 }, { 66, 112, -50, 40 } }
		for i, p in isles do
			local top = island(k, p[1], p[2], p[3], p[4], zi)
			local m = zi.mesh("pine", 0, 0, 1.1, i, nil, k.parent)
			m.CFrame = Kit.CF(p[1] * k.s + 6, (top + 2) * k.s + m.Size.Y / 2 - 0.3, zi.zc + p[3] * k.s - 6)
			if i == 2 then
				k.box("Hut", 14, 10, 12, p[1] - 8, top + 5, p[3] + 6, rgb(150, 110, 75), M.WoodPlanks)
				k.wedge("HutRoof", 16, 6, 7, p[1] - 8, top + 13, p[3] + 2.5, SNOW, M.Snow)
				k.wedge("HutRoof", 16, 6, 7, p[1] - 8, top + 13, p[3] + 9.5, SNOW, M.Snow, 0, PI, 0)
			end
		end
		for i = 1, 3 do
			local a, b = isles[i], isles[i % 3 + 1]
			local p0, p1 = V(a[1], a[2] + 2, a[3]), V(b[1], b[2] + 2, b[3])
			local dir = (p1 - p0).Unit
			p0, p1 = p0 + dir * a[4] * 0.45, p1 - dir * b[4] * 0.45
			local mid = (p0 + p1) / 2 - V(0, 8, 0)
			k.beam("Bridge", p0, mid, 5, 0.6, rgb(160, 120, 80), M.WoodPlanks)
			k.beam("Bridge", mid, p1, 5, 0.6, rgb(160, 120, 80), M.WoodPlanks)
			local side = V(-dir.Z, 0, dir.X) * 2.6
			for _, sd in { side, -side } do
				k.beam("Rope", p0 + sd + V(0, 3.5, 0), mid + sd + V(0, 3.5, 0), 0.4, 0.4, rgb(210, 190, 150), M.Fabric, true)
				k.beam("Rope", mid + sd + V(0, 3.5, 0), p1 + sd + V(0, 3.5, 0), 0.4, 0.4, rgb(210, 190, 150), M.Fabric, true)
			end
		end
		return "Floating ice islands linked by rope bridges"
	end,
	props = {
		["Cloud Puff"] = function(k)
			k.ball("Cloud", 8, 0, 4, 0, CLOUD, M.Snow)
			k.ball("Cloud", 6, 3.8, 3, 1, CLOUD, M.Snow)
			k.ball("Cloud", 5.5, -3.5, 3, -1, CLOUD, M.Snow)
			k.ball("Cloud", 5, 1, 7.5, 0, CLOUD, M.Snow)
		end,
		["Balloon Sled"] = function(k)
			k.box("Runner", 1, 0.8, 11, -2.6, 0.4, 0, METAL, M.Metal)
			k.box("Runner", 1, 0.8, 11, 2.6, 0.4, 0, METAL, M.Metal)
			k.box("Deck", 7, 1, 10, 0, 1.4, 0, rgb(200, 70, 70), M.WoodPlanks)
			for i, c in { rgb(255, 120, 150), SKYBLUE, rgb(255, 214, 90) } do
				local bx, bz = (i - 2) * 3.2, (i % 2) * 2 - 1
				k.beam("String", V(bx * 0.3, 2, bz * 0.3), V(bx, 13, bz), 0.2, 0.2, WHITE, M.SmoothPlastic)
				k.ball("Balloon", 5, bx, 15.5, bz, c, M.SmoothPlastic)
			end
		end,
		["Rope Bridge"] = function(k)
			for _, z in { -10, 10 } do
				for _, x in { -3.4, 3.4 } do
					k.box("Post", 1.2, 9, 1.2, x, 4.5, z, DARKWOOD, M.Wood)
				end
			end
			for i = 0, 6 do
				k.box("Plank", 6, 0.6, 2.2, 0, 3 - math.sin(i / 6 * PI) * 1.2, -8.4 + i * 2.8, rgb(160, 120, 80), M.WoodPlanks)
			end
			k.box("Rope", 0.4, 0.4, 20, -3.4, 7, 0, rgb(210, 190, 150), M.Fabric)
			k.box("Rope", 0.4, 0.4, 20, 3.4, 7, 0, rgb(210, 190, 150), M.Fabric)
			k.ball("Cloud", 7, 0, 0, -10, CLOUD, M.Snow)
			k.ball("Cloud", 7, 0, 0, 10, CLOUD, M.Snow)
		end,
		["Sky Lantern"] = function(k)
			k.cyl("Anchor", 1, 4, 0, 0.5, 0, METAL, M.Metal)
			k.beam("Tether", V(0, 1, 0), V(0, 14, 0), 0.3, 0.3, WHITE, M.SmoothPlastic)
			local l = k.box("Lantern", 6, 8, 6, 0, 19, 0, rgb(255, 170, 90), M.Neon)
			l.Transparency = 0.1
			k.box("Frame", 6.6, 0.8, 6.6, 0, 23.2, 0, rgb(200, 70, 50), M.SmoothPlastic)
			k.box("Frame", 6.6, 0.8, 6.6, 0, 14.8, 0, rgb(200, 70, 50), M.SmoothPlastic)
			k.light(l, rgb(255, 180, 100), 20, 1.2)
		end,
		["Storm Owl"] = function(k)
			local feather = rgb(120, 136, 168)
			k.ball("Body", 18, 0, 11, 0, feather, M.Fabric)
			k.ball("Belly", 13, 0, 10, -3.5, rgb(220, 226, 238), M.Fabric)
			k.ball("Head", 13, 0, 23, 0, feather, M.Fabric)
			for _, x in { -2.8, 2.8 } do
				k.cyl("EyeRing", 0.6, 5, x, 24, -5.6, WHITE, M.SmoothPlastic, PI / 2, 0, 0)
				k.cyl("Eye", 0.8, 2.8, x, 24, -5.9, rgb(255, 214, 60), M.Neon, PI / 2, 0, 0)
				k.wedge("Tuft", 2, 5, 3, x * 1.4, 30, 0, shade(feather, 0.85), M.Fabric, 0, 0, x > 0 and -0.3 or 0.3)
			end
			k.wedge("Beak", 1.6, 2, 2, 0, 21.5, -6.6, rgb(255, 180, 60), M.SmoothPlastic, PI, 0, 0)
			k.box("Arm", 3, 14, 8, -10, 13, 1, shade(feather, 0.9), M.Fabric, 0, 0, -0.25)
			k.box("Arm", 3, 14, 8, 10, 13, 1, shade(feather, 0.9), M.Fabric, 0, 0, 0.25)
			k.box("Bolt", 1, 5, 0.4, 0, 12, -6.2, rgb(255, 240, 120), M.Neon, 0, 0, 0.4)
			k.ball("Cloud", 14, 0, 2, 2, CLOUD, M.Snow)
		end,
		["Floating Isle"] = function(k, zi)
			k.ball("Cloud", 14, 0, 2, 0, CLOUD, M.Snow)
			k.ball("Cloud", 10, 7, 2, 2, CLOUD, M.Snow)
			k.ball("Cloud", 10, -6, 2, -3, CLOUD, M.Snow)
			local top = island(k, 0, 34, 0, 22, zi)
			pineCone(k, 3, top, 2, 12, rgb(46, 110, 80), true)
		end,
	},
	deco = function(zi)
		-- Clouds drifting in the play area (walk-through) and up in the sky.
		zi.scatter(10, 8, { overlap = true, mode = { collide = false, shadow = false } }, function(k)
			k.ball("Cloud", zi.rng.range(8, 14), 0, 0.5, 0, CLOUD, M.Snow).Transparency = 0.15
			k.ball("Cloud", zi.rng.range(6, 10), 5, 0, 2, CLOUD, M.Snow).Transparency = 0.15
		end)
		local sky = zi.kit(Kit.CF(0, 0, zi.zc), 1, { collide = false, shadow = false })
		for i = 0, 7 do
			local x, y, z = zi.rng.range(-150, 150), zi.rng.range(70, 180), zi.rng.range(-110, 110)
			for j = 0, 2 do
				local d = zi.rng.range(18, 34)
				sky.ball("SkyCloud", d, x + j * d * 0.6, y + (j % 2) * 4, z, CLOUD, M.Snow).Transparency = 0.1
			end
			local _ = i
		end
		zi.scatter(4, 5, { edge = true, xlim = 104, mode = {} }, function(k)
			local p = k.cyl("JumpPad", 0.8, 9, 0, 0.4, 0, SKYBLUE, M.Neon)
			p.CanCollide = false
			k.cyl("PadRim", 0.6, 10, 0, 0.3, 0, WHITE, M.SmoothPlastic)
		end)
	end,
}

-- 18 Frozen Citadel ---------------------------------------------------------------------------
local CITADEL, CITADEL_DARK, ROYAL = rgb(196, 208, 236), rgb(140, 152, 196), rgb(91, 107, 214)
local function knight(k, color, eye, plume)
	biped(k, { leg = color, body = color, head = color, eye = eye, legMat = M.Glacier, bodyMat = M.Glacier, headMat = M.Glacier })
	k.box("Visor", 9.2, 1.4, 0.5, 0, 29, -4.6, rgb(40, 46, 80), M.SmoothPlastic)
	k.box("Plume", 1.4, 6, 6, 0, 35, 0, plume, M.Fabric)
	k.box("Shield", 1, 10, 8, -13, 15, -2, ROYAL, M.Metal)
	k.box("Emblem", 1.2, 3, 3, -13.2, 15, -2, WHITE, M.Neon)
end
Z[18] = {
	style = { kind = "castle", cliff = CITADEL, cliffMat = M.Glacier, cap = CITADEL_DARK, capMat = M.Glacier, height = 44, accent = ROYAL },
	landmark = function(zi)
		local k, foot = zi.landmark("ThroneHall", 0, 40)
		-- Colonnade with arches, open to walk through.
		for _, sx in { -1, 1 } do
			for i = 0, 3 do
				local z = -42 + i * 24
				k.cyl("Column", 64, 8, sx * 36, 32, z, CITADEL, M.Marble)
				k.box("Capital", 11, 3, 11, sx * 36, 65, z, CITADEL_DARK, M.Glacier)
				foot(sx * 36, z, 6)
				if i < 3 then
					k.box("Arch", 4, 6, 24, sx * 36, 69, z + 12, CITADEL, M.Glacier)
				end
			end
		end
		for i = 0, 3 do
			k.box("Beam", 76, 4, 4, 0, 72, -42 + i * 24, CITADEL_DARK, M.Glacier)
		end
		k.box("Carpet", 14, 0.3, 90, 0, 0.15, -6, ROYAL, M.Fabric).CanCollide = false
		-- Throne on a dais at the back.
		k.box("Dais", 30, 3, 16, 0, 1.5, 34, CITADEL_DARK, M.Glacier)
		k.box("Dais", 22, 3, 12, 0, 4.5, 36, CITADEL, M.Marble)
		k.box("Seat", 12, 4, 8, 0, 8, 36, ROYAL, M.Glacier)
		k.box("Back", 12, 22, 3, 0, 19, 40, CITADEL, M.Glass)
		for _, x in { -5, 0, 5 } do
			k.spike("Spike", 8 + (x == 0 and 6 or 0), 3, x, 30, 40, ICE, M.Ice, 2)
		end
		local gem = k.ball("Gem", 4, 0, 24, 38.4, rgb(140, 200, 255), M.Neon)
		k.light(gem, rgb(160, 200, 255), 40, 2)
		foot(0, 35, 17)
		zi.block(0, zi.zc + 40 - 4 * zi.L, 34 * zi.L) -- keep the hall itself open
		return "Ice palace throne hall with a colonnade"
	end,
	props = {
		["Banner"] = function(k)
			k.box("Base", 4, 1, 4, 0, 0.5, 0, CITADEL_DARK, M.Glacier)
			k.cyl("Pole", 16, 1, 0, 8, 0, METAL, M.Metal)
			k.box("Bar", 7, 0.6, 0.6, 0, 15, 0, METAL, M.Metal)
			k.box("Cloth", 6, 9, 0.3, 0, 10.2, 0, ROYAL, M.Fabric)
			k.box("Emblem", 2.4, 2.4, 0.4, 0, 11, 0, WHITE, M.Neon, 0, 0, PI / 4)
			k.ball("Finial", 1.4, 0, 16.6, 0, GOLD, M.Foil)
		end,
		["Ice Knight"] = function(k)
			-- A statue on a plinth (not a fighter).
			k.box("Plinth", 8, 3, 8, 0, 1.5, 0, CITADEL_DARK, M.Marble)
			local s = k.sub(Kit.CF(0, 3 * k.s, 0), k.s * 0.5)
			knight(s, rgb(210, 226, 250), rgb(140, 200, 255), ROYAL)
		end,
		["Chandelier"] = function(k)
			k.box("Base", 6, 1.2, 6, 0, 0.6, 0, CITADEL_DARK, M.Glacier)
			k.cyl("Stem", 16, 1.2, 0, 8, 0, METAL, M.Metal)
			for a = 0, 5 do
				local t = a / 6 * 2 * PI
				k.beam("Arm", V(0, 13, 0), V(math.cos(t) * 5, 15, math.sin(t) * 5), 0.6, 0.6, METAL, M.Metal)
				k.box("Flame", 0.9, 1.6, 0.9, math.cos(t) * 5, 16.4, math.sin(t) * 5, rgb(140, 200, 255), M.Neon)
			end
			local top = k.box("Flame", 1.4, 2.4, 1.4, 0, 17.4, 0, rgb(140, 200, 255), M.Neon)
			k.light(top, rgb(150, 200, 255), 16, 1)
		end,
		["Ice Throne"] = function(k)
			k.box("Step", 14, 2, 12, 0, 1, 0, CITADEL_DARK, M.Glacier)
			k.box("Seat", 10, 5, 8, 0, 4.5, 1, ROYAL, M.Glacier)
			k.box("Back", 10, 16, 2.4, 0, 14, 4.6, CITADEL, M.Glass)
			for _, x in { -5.2, 5.2 } do
				k.box("ArmRest", 1.6, 3, 8, x, 8, 1, CITADEL, M.Glacier)
			end
			for _, x in { -3.5, 0, 3.5 } do
				k.spike("Spike", if x == 0 then 9 else 6, 2.2, x, 22, 4.6, ICE, M.Ice, 2)
			end
			k.ball("Gem", 2.4, 0, 17, 3.2, rgb(140, 200, 255), M.Neon)
		end,
		["Frost Knight"] = function(k)
			knight(k, rgb(170, 186, 230), rgb(140, 200, 255), rgb(220, 60, 70))
		end,
		["Citadel Tower"] = function(k)
			k.cyl("Tower", 30, 12, 0, 15, 0, CITADEL, M.Glacier)
			k.cyl("Ring", 3, 14, 0, 30, 0, CITADEL_DARK, M.Glacier)
			for a = 0, 5 do
				local t = a / 6 * 2 * PI
				k.box("Merlon", 2.4, 3, 2.4, math.cos(t) * 6, 33, math.sin(t) * 6, CITADEL_DARK, M.Glacier)
			end
			k.spike("Spire", 16, 12, 0, 31.5, 0, ROYAL, M.Glacier, 4)
			k.box("Door", 4, 7, 0.6, 0, 3.5, -6, rgb(60, 70, 110), M.Metal)
			k.box("Window", 2, 4, 0.6, 0, 20, -6, rgb(150, 200, 255), M.Neon)
		end,
	},
	deco = function(zi)
		-- Braziers and ice-mirror panels (the mirror maze hint).
		zi.scatter(6, 4, { edge = true, xlim = 104, mode = {} }, function(k)
			k.cyl("Brazier", 4, 4, 0, 2, 0, METAL, M.Metal)
			k.cyl("Bowl", 1.4, 6, 0, 4.6, 0, METAL, M.Metal)
			local f = k.spike("Fire", 4, 4.5, 0, 5.2, 0, rgb(140, 200, 255), M.Neon, 2)
			k.light(f, rgb(150, 200, 255), 24, 1.4)
		end)
		zi.scatter(6, 6, { mode = {} }, function(k)
			local m = k.box("Mirror", 10, 14, 1, 0, 7, 0, rgb(220, 236, 255), M.Glass)
			m.Reflectance = 0.4
			m.Transparency = 0.2
			k.box("Frame", 11, 1, 1.4, 0, 14.4, 0, CITADEL_DARK, M.Glacier)
		end)
	end,
}

-- 19 Comet Crater -----------------------------------------------------------------------------
local VOID, COMET_CYAN, COMET_ROCK = rgb(180, 108, 255), rgb(99, 245, 255), rgb(46, 34, 66)
local function comet(k, d, sink, tail, tailLen)
	tailLen = tailLen or 1.6
	local rock = k.ball("Comet", d, 0, d / 2 - sink, 0, COMET_ROCK, M.Basalt)
	for i = 0, 5 do
		local t = i / 6 * 2 * PI
		k.box("Crack", d * 0.06, d * 0.5, d * 0.05, math.cos(t) * d * 0.47, d / 2 - sink + math.sin(i) * d * 0.15, math.sin(t) * d * 0.47, if i % 2 == 0 then COMET_CYAN else VOID, M.Neon, math.sin(i * 2) * 0.5, -t, 0.3)
	end
	k.mode = { prop = k.mode.prop, collide = false, shadow = false }
	for i = 0, tail - 1 do
		local p = k.box("Tail", d * (0.5 - i * 0.1), d * (0.45 - i * 0.08), d * tailLen, (i - 1) * d * 0.15, d / 2 - sink + d * tailLen * 0.3 + i * d * 0.12, d * tailLen * 0.55 + i * d * 0.08, if i % 2 == 0 then COMET_CYAN else VOID, M.Neon, -0.55, 0, 0)
		p.Transparency = 0.35 + i * 0.12
	end
	return rock
end
Z[19] = {
	style = { kind = "rock", cliff = rgb(50, 38, 74), cliffMat = M.Basalt, cap = rgb(170, 120, 255), capMat = M.Ice, heightMul = 1.2 },
	landmark = function(zi)
		local k, foot = zi.landmark("Comet", -38, 28, -1.75)
		comet(k, 42, 15, 4)
		k.mode = {}
		local l1 = k.ball("Glow", 4, 0, 20, -24, COMET_CYAN, M.Neon)
		k.light(l1, COMET_CYAN, 60, 2.5)
		local l2 = k.ball("Glow", 4, 0, 34, 22, VOID, M.Neon)
		k.light(l2, VOID, 60, 2.5)
		for a = 0, 8 do
			local t = a / 9 * 2 * PI
			k.gem("IceShard", 5, 12 + (a % 3) * 6, math.cos(t) * 26, 0, math.sin(t) * 26, rgb(160, 110, 240), M.Ice, math.sin(t) * 0.4, -math.cos(t) * 0.4)
		end
		foot(0, 0, 30)
		return "Comet half-buried in purple ice"
	end,
	props = {
		["Void Crystal"] = function(k)
			k.gem("Crystal", 3.6, 11, 0, 0, 0, VOID, M.Neon, 0.15, 0.1)
			k.gem("Crystal", 2.4, 7, 2.4, 0, 1.4, rgb(90, 50, 160), M.Glass, -0.3, -0.3)
			k.gem("Crystal", 2, 6, -2.2, 0, -1.2, rgb(90, 50, 160), M.Glass, 0.3, 0.3)
		end,
		["Alien Geode"] = function(k)
			k.ball("Shell", 10, 0, 4.2, 0, rgb(70, 60, 86), M.Basalt)
			k.cyl("Cut", 1, 8, 0, 4.2, -4.2, COMET_CYAN, M.Neon, PI / 2, 0, 0)
			for i = 0, 3 do
				k.gem("Inner", 1.3, 2.6, -2.2 + i * 1.5, 2.4 + (i % 2) * 2.6, -4.6, rgb(200, 255, 255), M.Glass, -PI / 2, 0)
			end
		end,
		["Comet Shard"] = function(k, zi)
			local g = k.gem("Shard", 4, 15, 0, 0, 0, COMET_CYAN, M.Neon, 0.35, 0.2)
			k.ball("Rock", 7, -1, 1.5, 1.5, COMET_ROCK, M.Basalt)
			k.box("Trail", 2, 1, 7, 0, 5, 4.5, COMET_CYAN, M.Neon, -0.5, 0, 0).Transparency = 0.5
			if zi.rng.next() < 0.5 then k.light(g, COMET_CYAN, 16, 1.1) end
		end,
		["Crater Rock"] = function(k)
			for a = 0, 4 do
				local t = a / 5 * PI
				k.box("Rim", 7, 6 + a % 2 * 3, 4, math.cos(t) * 7, 2.5, math.sin(t) * 5, COMET_ROCK, M.Basalt, 0.4, -t + PI / 2, 0)
			end
			k.cyl("Glow", 0.3, 14, 0, 0.2, 2, VOID, M.Neon).Transparency = 0.3
			k.gem("Ice", 3, 9, 0, 0, 3, rgb(160, 110, 240), M.Ice, 0.2, 0)
		end,
		["Comet Wisp"] = function(k)
			k.cyl("Shadow", 0.3, 14, 0, 0.15, 0, rgb(80, 60, 120), M.Slate)
			local core = k.ball("Core", 11, 0, 17, 0, COMET_CYAN, M.Neon)
			k.ball("Glow", 16, 0, 17, 0, rgb(200, 160, 255), M.Glass).Transparency = 0.6
			k.box("Eye", 1.8, 2.2, 0.4, -2, 18, -5.6, rgb(30, 20, 60), M.SmoothPlastic)
			k.box("Eye", 1.8, 2.2, 0.4, 2, 18, -5.6, rgb(30, 20, 60), M.SmoothPlastic)
			for i = 0, 2 do
				k.box("Tail", 5 - i, 4 - i, 6 + i * 2, 0, 18 + i * 1.5, 6 + i * 2, if i % 2 == 0 then VOID else COMET_CYAN, M.Neon, -0.3, 0, 0).Transparency = 0.3 + i * 0.15
			end
			k.light(core, COMET_CYAN, 26, 1.8)
		end,
		["The Comet"] = function(k)
			comet(k, 20, 5, 3, 0.7)
		end,
	},
	deco = function(zi)
		lights(zi, 7, VOID, { gem = true })
		zi.scatter(10, 5, { edge = true, xlim = 108, mode = {} }, function(k)
			k.gem("IceShard", 4, zi.rng.range(10, 18), 0, 0, 0, rgb(150, 100, 235), M.Ice, zi.rng.range(-0.3, 0.3), zi.rng.range(-0.3, 0.3))
			k.gem("IceShard", 2.6, zi.rng.range(6, 10), 3, 0, 1, rgb(120, 80, 210), M.Ice, 0.3, -0.2)
		end)
		meshes(zi, "rock", 6, 1, 2, rgb(70, 56, 96))
		patches(zi, 6, 10, 20, VOID, M.Neon, 0.6)
	end,
}

-- 20 Heart of Winter --------------------------------------------------------------------------
local HEART_ICE, HEART_GLOW, HEART_GOLD = rgb(210, 240, 255), rgb(255, 150, 200), rgb(255, 216, 107)
local function heart(k, x, y, z, size, mat)
	local r = size * 0.5
	k.ball("Heart", size * 1.02, x - r * 0.72, y + r * 0.5, z, HEART_ICE, mat)
	k.ball("Heart", size * 1.02, x + r * 0.72, y + r * 0.5, z, HEART_ICE, mat)
	k.box("Heart", size, size, size * 0.85, x, y - r * 0.35, z, HEART_ICE, mat, 0, 0, PI / 4)
	local core = k.ball("Core", size * 0.6, x, y, z, HEART_GLOW, M.Neon)
	return core
end
local function snowflake(k, y, len, w, color, branches)
	for a = 0, 2 do
		k.box("Flake", w, w * 0.4, len, 0, y, 0, color, M.Ice, 0, a / 3 * PI, 0)
	end
	if branches then
		for a = 0, 5 do
			local t = a / 6 * 2 * PI
			local cx, cz = math.sin(t) * len * 0.33, math.cos(t) * len * 0.33
			k.box("Branch", w * 0.6, w * 0.35, len * 0.22, cx, y, cz, color, M.Ice, 0, t + PI / 4, 0)
			k.box("Branch", w * 0.6, w * 0.35, len * 0.22, cx, y, cz, color, M.Ice, 0, t - PI / 4, 0)
		end
	end
end
Z[20] = {
	style = { kind = "rock", cliff = rgb(214, 236, 252), cliffMat = M.Glacier, cap = WHITE, capMat = M.Snow, heightMul = 1.3 },
	landmark = function(zi)
		local k, foot = zi.landmark("HeartOfWinter", 0, 30)
		k.cyl("Pedestal", 4, 60, 0, 2, 0, rgb(235, 245, 255), M.Marble)
		k.cyl("Pedestal", 4, 44, 0, 6, 0, rgb(225, 238, 255), M.Marble)
		k.cyl("GoldRing", 1, 46, 0, 8.3, 0, HEART_GOLD, M.Foil)
		snowflake(k, 8.6, 56, 5, rgb(180, 226, 255), true)
		k.cyl("Stem", 22, 10, 0, 19, 0, rgb(200, 232, 255), M.Glass).Transparency = 0.2
		local core = heart(k, 0, 46, 0, 26, M.Glass)
		for _, d in k.parent:GetChildren() do
			if d.Name == "Heart" then
				d.Transparency = 0.25
			end
		end
		k.light(core, HEART_GLOW, 60, 3)
		-- Crown of spires around the pedestal.
		for a = 0, 5 do
			local t = a / 6 * 2 * PI + PI / 6
			k.gem("Spire", 4, 18 + (a % 2) * 8, math.cos(t) * 25, 8, math.sin(t) * 25, HEART_ICE, M.Glass, math.sin(t) * 0.15, -math.cos(t) * 0.15)
			k.ball("Gold", 3, math.cos(t) * 25, 8.4, math.sin(t) * 25, HEART_GOLD, M.Foil)
		end
		foot(0, 0, 31)
		return "Giant ice heart on a pedestal of snowflakes"
	end,
	props = {
		["Heart Crystal"] = function(k)
			k.box("Base", 6, 1.4, 6, 0, 0.7, 0, rgb(235, 245, 255), M.Marble)
			heart(k, 0, 7, 0, 6, M.Glass)
			for _, d in k.parent:GetChildren() do
				if d.Name == "Heart" then
					d.Transparency = 0.2
				end
			end
		end,
		["Snowflake Pedestal"] = function(k)
			k.cyl("Pedestal", 8, 6, 0, 4, 0, rgb(235, 245, 255), M.Marble)
			k.cyl("Top", 1, 8, 0, 8.5, 0, HEART_GOLD, M.Foil)
			local s = k.sub(Kit.CF(0, 14 * k.s, 0) * Kit.A(PI / 2, 0, 0))
			snowflake(s, 0, 12, 1.4, rgb(170, 222, 255))
		end,
		["Crown Spire"] = function(k)
			k.gem("Spire", 5, 24, 0, 0, 0, HEART_ICE, M.Glass)
			k.cyl("Crown", 3, 8, 0, 16, 0, HEART_GOLD, M.Foil)
			for a = 0, 4 do
				local t = a / 5 * 2 * PI
				k.spike("Point", 3, 1.4, math.cos(t) * 3.4, 17.5, math.sin(t) * 3.4, HEART_GOLD, M.Foil, 1)
			end
			k.ball("Jewel", 2, 0, 16, -3.6, HEART_GLOW, M.Neon)
		end,
		["Frost Heart"] = function(k)
			k.cyl("Stand", 4, 12, 0, 2, 0, rgb(235, 245, 255), M.Marble)
			local c = heart(k, 0, 17, 0, 14, M.Glass)
			for _, d in k.parent:GetChildren() do
				if d.Name == "Heart" then
					d.Transparency = 0.25
				end
			end
			k.light(c, HEART_GLOW, 20, 1.3)
		end,
		["Winter Titan"] = function(k)
			biped(k, { leg = rgb(190, 222, 250), body = HEART_ICE, head = HEART_ICE, eye = HEART_GLOW, legMat = M.Glacier, bodyMat = M.Glacier, headMat = M.Glacier, arm = rgb(180, 216, 248), armMat = M.Glacier })
			k.cyl("Crown", 3, 9, 0, 34, 0, HEART_GOLD, M.Foil)
			for a = 0, 4 do
				local t = a / 5 * 2 * PI
				k.spike("Point", 4, 1.6, math.cos(t) * 3.8, 35.5, math.sin(t) * 3.8, HEART_GOLD, M.Foil, 1)
			end
			heart(k, 0, 19, -4.8, 4, M.Glass)
			k.box("Pauldron", 6, 3, 7, -10, 23.5, 0, HEART_GOLD, M.Foil)
			k.box("Pauldron", 6, 3, 7, 10, 23.5, 0, HEART_GOLD, M.Foil)
		end,
		["Heart of Winter"] = function(k)
			k.cyl("Pedestal", 3, 26, 0, 1.5, 0, rgb(235, 245, 255), M.Marble)
			snowflake(k, 3.4, 24, 2, rgb(180, 226, 255), true)
			k.cyl("Stem", 10, 4, 0, 8, 0, rgb(200, 232, 255), M.Glass)
			local c = heart(k, 0, 22, 0, 14, M.Glass)
			for _, d in k.parent:GetChildren() do
				if d.Name == "Heart" then
					d.Transparency = 0.25
				end
			end
			k.light(c, HEART_GLOW, 26, 1.6)
		end,
	},
	deco = function(zi)
		meshes(zi, "pine", 10, 0.8, 1.3, rgb(236, 246, 255))
		zi.scatter(8, 5, { edge = true, xlim = 108, mode = {} }, function(k)
			k.gem("Spire", 3.4, zi.rng.range(12, 22), 0, 0, 0, HEART_ICE, M.Glass, zi.rng.range(-0.2, 0.2), zi.rng.range(-0.2, 0.2))
			k.ball("Gold", 2.4, 0, 0.6, 0, HEART_GOLD, M.Foil)
		end)
		zi.scatter(4, 4, { edge = true, xlim = 104, mode = {} }, function(k)
			local s = k.sub(Kit.CF(0, 9, 0) * Kit.A(PI / 2, 0, 0))
			k.cyl("Post", 8, 1.2, 0, 4, 0, HEART_GOLD, M.Foil)
			snowflake(s, 0, 10, 1.2, rgb(180, 226, 255))
		end)
		lights(zi, 4, HEART_GLOW, { gem = true })
	end,
}

return Z
