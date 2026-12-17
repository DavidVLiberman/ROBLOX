-- Builds zones 6-20 into the Studio map and decorates zones 1-5, in place.
--
--   cd snowball && lune run tools/map/build_zones.luau      (then tools/build.sh)
--
-- map/Map.rbxm stays the authoritative Studio map: this script only adds and replaces its own
-- generated pieces, so it is safe to re-run (idempotent) and leaves the authored zones 1-5
-- (props, gates, spawns, sell pads, ground) where they are. Generated pieces are marked by name:
--   Environment.GenWorld, Environment.GenZone<i> (6-20), Environment.GenDecor<i> (1-5),
--   Props.Zone<i>, Gates.Gate<i>, Spawns.Zone<i> and SellPads.GenZone<i> for i >= 6.
-- It also stretches the authored world edge (invisible Boundary walls, the end cliffs, the far
-- mountain ring, the horizon slab) from the end of zone 5 to the end of the last zone, and
-- refreshes the gate signs from Config (names, prices and multipliers).
-- If you hand-edit zones 6-20 in Studio, export Map.rbxm and stop re-running this script, or move
-- your edits into it: a re-run rebuilds those zones from scratch.
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local Kit = require("./kit")
local Zones = require("./zones")
local Decor = require("./decor15")

local Instance, Vector3, CFrame, Color3 = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3
local V, CF, A, rgb, M = Kit.V, Kit.CF, Kit.A, Kit.rgb, Kit.M

local MAP = "map/Map.rbxm"
local FIRST, LAST = 6, 20
local PART_BUDGET = 600

local function load(path, env)
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local env = { Color3 = roblox.Color3, Enum = roblox.Enum, math = math, string = string, table = table, tostring = tostring, setmetatable = setmetatable }
local Config = load("src/shared/Config.luau", env)
local Format = load("src/shared/Format.luau", env)
local LEN, SAFE = Config.ZoneLength, Config.Living.SafeRadius + 4
assert(#Config.Zones >= LAST, "Config.Zones lists fewer zones than the map builder makes")

local models = roblox.deserializeModel(fs.readFile(MAP))
assert(#models == 1 and models[1].Name == "Map", "map/Map.rbxm must hold one Model named Map")
local map = models[1]
local Env, Props, Gates, Spawns, Pads = map.Environment, map.Props, map.Gates, map.Spawns, map.SellPads

-- Number attributes. Lune turns any whole number into an Int32 attribute (3e9 wraps around),
-- so every number is first written as a unique non-whole sentinel (stored as Float64), and
-- the real double is patched over it in the serialized file (patchNumbers below).
local sentinels: { [string]: string } = {}
local sentinelCount = 0
local function setNumber(inst, name: string, value: number)
	sentinelCount += 1
	local code = -(sentinelCount + 0.5)
	inst:SetAttribute(name, code)
	sentinels[string.pack("<d", code)] = string.pack("<d", value)
end

-- LZ4 block decoder (binary model chunks are raw LZ4 blocks; Lune's serde wants LZ4 frames).
local function lz4Block(src: string, outLen: number): string
	local out = buffer.create(outLen)
	local ip, op, n = 1, 0, #src
	while ip <= n do
		local token = string.byte(src, ip)
		ip += 1
		local lit = bit32.rshift(token, 4)
		if lit == 15 then
			repeat
				local b = string.byte(src, ip)
				ip += 1
				lit += b
			until b ~= 255
		end
		if lit > 0 then
			buffer.writestring(out, op, string.sub(src, ip, ip + lit - 1))
			op += lit
			ip += lit
		end
		if ip > n then
			break
		end
		local offset = string.byte(src, ip) + string.byte(src, ip + 1) * 256
		ip += 2
		local ml = bit32.band(token, 15)
		if ml == 15 then
			repeat
				local b = string.byte(src, ip)
				ip += 1
				ml += b
			until b ~= 255
		end
		ml += 4
		for i = 0, ml - 1 do
			buffer.writeu8(out, op + i, buffer.readu8(out, op - offset + i))
		end
		op += ml
	end
	assert(op == outLen, "lz4 block size mismatch")
	return buffer.tostring(out)
end

-- Rewrites the sentinel doubles inside the AttributesSerialize property chunks of a binary
-- model file. Patched chunks are written back uncompressed (allowed by the format).
local function patchNumbers(bytes: string): string
	local out = { string.sub(bytes, 1, 32) }
	local pos, patched = 33, 0
	while pos <= #bytes do
		local name = string.sub(bytes, pos, pos + 3)
		local clen, ulen, reserved = string.unpack("<I4I4I4", bytes, pos + 4)
		local start = pos + 16
		local len = if clen > 0 then clen else ulen
		local data = string.sub(bytes, start, start + len - 1)
		pos = start + len
		if name == "PROP" then
			local raw = if clen > 0 then lz4Block(data, ulen) else data
			local _, nameLen = string.unpack("<I4I4", raw)
			if string.sub(raw, 9, 8 + nameLen) == "AttributesSerialize" then
				local i = 1
				while true do
					i = string.find(raw, "", i, true)
					if not i then
						break
					end
					local real = sentinels[string.sub(raw, i + 1, i + 8)]
					if real then
						raw = string.sub(raw, 1, i) .. real .. string.sub(raw, i + 9)
						patched += 1
						i += 9
					else
						i += 1
					end
				end
				data, clen = raw, 0
			end
		end
		table.insert(out, name .. string.pack("<I4I4I4", clen, ulen, reserved) .. data)
	end
	-- Fewer than sentinelCount when props that did not fit were thrown away; the read-back
	-- check after serializing proves every kept attribute.
	assert(patched > 0 and patched <= sentinelCount, ("patched %d of %d number attributes"):format(patched, sentinelCount))
	return table.concat(out)
end

local function folder(parent, name: string)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end
local function zoneNum(name: string, prefix: string): number?
	return tonumber(string.match(name, "^" .. prefix .. "(%d+)$"))
end

-- 1. Remove what an earlier run generated --------------------------------------------------
for _, c in Env:GetChildren() do
	if string.sub(c.Name, 1, 3) == "Gen" then
		c:Destroy()
	end
end
for _, pair in { { Props, "Zone" }, { Gates, "Gate" }, { Spawns, "Zone" } } do
	for _, c in pair[1]:GetChildren() do
		local n = zoneNum(c.Name, pair[2])
		if n and n >= FIRST then
			c:Destroy()
		end
	end
end
for _, c in Pads:GetChildren() do
	if string.sub(c.Name, 1, 3) == "Gen" then
		c:Destroy()
	end
end

-- 2. Stretch the world edge from zone 5's end to zone 20's end ------------------------------
local endZ = LAST * LEN -- 4800
local shift = endZ - 5 * LEN -- how far the far end moves (3600)
local template = {}
for _, c in Env:GetChildren() do
	if c:IsA("BasePart") then
		local p = c.CFrame.Position
		if c.Name == "Boundary" then
			if c.Size.X < 10 then -- side walls run the whole length
				c.Size = V(c.Size.X, c.Size.Y, endZ + 4 + 174 + 4)
				c.CFrame = CF(p.X, p.Y, (endZ + 4 - 174) / 2)
			elseif p.Z > 0 then -- far wall
				c.CFrame = CF(p.X, p.Y, endZ + 4)
			end
		elseif c.Name == "Horizon" then
			-- The authored floor stops where zone 6 starts; each new zone gets its own tinted strip.
			c.Size = V(c.Size.X, c.Size.Y, 5 * LEN + 524)
			c.CFrame = CF(p.X, p.Y, (5 * LEN - 524) / 2)
			template.horizon = c
		elseif (c.Name == "Cliff" or c.Name == "CliffSnow") and p.Z > 5 * LEN + 4 and p.Z < 5 * LEN + 34 and math.abs(p.X) < 132 then
			c.CFrame = c.CFrame + V(0, 0, shift) -- the row of cliffs that closes the far end
		elseif (c.Name == "Mountain" or c.Name == "MountainSnow") and p.Z > 1000 and p.Z < 1700 then
			c.CFrame = c.CFrame + V(0, 0, shift) -- the far arc of the mountain ring
		elseif c.Name == "Aurora" and p.Z > 5 * LEN and p.Z < 5 * LEN + 200 then
			c.CFrame = c.CFrame + V(0, 0, 1.5 * LEN) -- the old ribbons now hang over Aurora Tundra
		end
		if c.Name == "Mountain" and math.abs(p.Z - 500) < 1 and math.abs(p.X) > 800 then
			template[if p.X > 0 then "mountainR" else "mountainL"] = c
		elseif c.Name == "Fir" then
			template.pine = template.pine or c
		elseif c.Name == "Boulder" then
			template.rock = template.rock or c
		end
	end
end
for _, side in { "mountainR", "mountainL" } do
	local m = assert(template[side], "missing side mountain " .. side)
	local best, bd = nil, math.huge
	for _, c in Env:GetChildren() do
		if c.Name == "MountainSnow" and c.CFrame.LookVector:Dot(m.CFrame.LookVector) > 0.999 then
			local d = (c.CFrame.Position - m.CFrame.Position).Magnitude
			if d < bd then
				best, bd = c, d
			end
		end
	end
	template[side .. "Snow"] = assert(best, "missing snow cap for " .. side)
end
template.lamp = assert(map.Hub:FindFirstChild("Lamp"), "Hub.Lamp template missing")
for _, d in Props:GetDescendants() do
	if d:IsA("MeshPart") then
		if d.Name == "Pickets" then
			template.fence = template.fence or d
		elseif d.Name == "SnowFriend" then
			template.snowman = template.snowman or d
		end
	end
end
for _, d in map.Hub:GetDescendants() do
	if d:IsA("MeshPart") and d.Name == "Chalet" then
		template.cabin = template.cabin or d
	end
end
template.gate = assert(Gates:FindFirstChild("Gate5"))
template.pad = assert(Pads:GetChildren()[2])
template.spawn = assert(Spawns:FindFirstChild("Zone5"))

-- Mountains down both sides of the new zones, tinted toward each zone's palette.
local world = folder(Env, "GenWorld")
do
	local r = Kit.rng(77)
	local z = 5 * LEN + 40
	while z < endZ - 120 do
		local zone = Config.Zones[math.clamp(math.floor(z / LEN) + 1, FIRST, LAST)]
		for _, side in { "mountainR", "mountainL" } do
			local sign = if side == "mountainR" then 1 else -1
			local dz = z - 500 + r.range(-40, 40)
			local dx = -sign * r.range(120, 260)
			for _, key in { side, side .. "Snow" } do
				local c = template[key]:Clone()
				c.CFrame = c.CFrame + V(dx, 0, dz)
				if key == side then
					c.Color = Kit.mix(c.Color, zone.Palette.Accent, 0.22)
				else
					c.Color = Kit.mix(c.Color, zone.Palette.Ground, 0.35)
				end
				c.Parent = world
			end
		end
		z += 270
	end
	-- Floor beyond the cliffs: one strip per new zone, then a white run under the far ring.
	for i = FIRST, LAST + 1 do
		local h = template.horizon:Clone()
		local z0 = (i - 1) * LEN
		local len = if i > LAST then 1100 else LEN
		h.Name = "Horizon"
		h.Size = V(h.Size.X, h.Size.Y, len)
		h.CFrame = CF(0, h.CFrame.Position.Y, z0 + len / 2)
		if i <= LAST then
			h.Color = Kit.mix(Color3.new(1, 1, 1), Config.Zones[i].Palette.Ground, 0.6)
		end
		h.Parent = world
	end
end

-- 3. Gate signs: refreshed from Config for every gate --------------------------------------
local function gateText(gate, i: number)
	local zone = Config.Zones[i]
	local name = string.upper(zone.Name)
	local mult = "x" .. Format.short(zone.Mult) .. " SNOW"
	for _, d in gate:GetDescendants() do
		if d:IsA("TextLabel") and d.Parent and d.Parent.Parent then
			local host = d.Parent.Parent.Name
			if host == "Banner" then
				d.Text = if string.find(d.Text, "SNOW", 1, true) then name .. "  ·  " .. mult else name
			elseif host == "Wall" then
				local lines = { "LOCKED: " .. name, Format.short(zone.Cost) .. " coins to unlock", mult }
				if (zone.Rebirths or 0) > 0 then
					table.insert(lines, "REBIRTH " .. zone.Rebirths .. " NEEDED")
				end
				if zone.PvP then
					table.insert(lines, "AVALANCHE ZONE")
				end
				d.Text = table.concat(lines, "\n")
			end
		elseif d:IsA("ProximityPrompt") then
			d.ActionText = "Unlock (" .. Format.short(zone.Cost) .. " coins)"
			d.ObjectText = name
		end
	end
end

-- 4. Zone context handed to the zone and decor builders ------------------------------------
local stats = {}
local overBudget = {}

local function newZone(i: number, envFolder, propFolder)
	local z0 = (i - 1) * LEN
	local zone = Config.Zones[i]
	local zi = {
		i = i,
		z0 = z0,
		z1 = z0 + LEN,
		zc = z0 + LEN / 2,
		cfg = zone,
		pal = zone.Palette,
		rng = Kit.rng(1000 + i * 7919),
		zs = 1 + math.max(0, i - FIRST) * 0.04, -- props grow with the zone (the ball does too)
		L = 1 + math.max(0, i - FIRST) * 0.035, -- landmarks grow a little
		env = envFolder,
		props = propFolder,
		occ = {}, -- circles {x, z, r} nothing else may overlap
		safe = {}, -- spawn and sell pad centres (living props keep SAFE studs away)
		template = template,
		Config = Config,
	}
	function zi.block(x, z, r)
		table.insert(zi.occ, { x = x, z = z, r = r })
	end
	function zi.free(x, z, r): boolean
		for _, c in zi.occ do
			local dx, dz = c.x - x, c.z - z
			if dx * dx + dz * dz < (c.r + r) ^ 2 then
				return false
			end
		end
		return true
	end
	-- Finds a free spot for a circle of radius r. opts.edge: hug the cliffs; opts.safe: keep
	-- that far from spawns and pads; opts.xmin/xmax/zmin/zmax: local window (z relative to z0).
	function zi.find(r: number, opts)
		opts = opts or {}
		local rnd = zi.rng
		local xlim = opts.xlim or 100
		for _ = 1, 1500 do
			local x
			if opts.edge then
				local side = if rnd.next() < 0.5 then -1 else 1
				x = side * rnd.range(math.max(xlim - r - 10, 0), xlim - r)
			else
				x = rnd.range(opts.xmin or (-xlim + r), opts.xmax or (xlim - r))
			end
			local z = zi.z0 + rnd.range(opts.zmin or (14 + r), opts.zmax or (LEN - 12 - r))
			local ok = zi.free(x, z, r)
			if ok and opts.safe then
				for _, p in zi.safe do
					if (p.X - x) ^ 2 + (p.Z - z) ^ 2 < opts.safe ^ 2 then
						ok = false
						break
					end
				end
			end
			if ok then
				return x, z
			end
		end
		return nil
	end
	function zi.kit(origin, s, mode, parent)
		return Kit.new(parent or zi.env, origin, s or 1, mode)
	end
	-- Landmark kit: origin at (ax, 0, zc + az), scaled by L; returns the kit and a helper that
	-- blocks a local footprint circle.
	function zi.landmark(name: string, ax: number, az: number, ry: number?)
		local m = Instance.new("Model")
		m.Name = name
		m.Parent = zi.env
		local o = CF(ax, 0, zi.zc + az) * A(0, ry or 0, 0)
		local k = Kit.new(m, o, zi.L, {})
		local function foot(x, z, r)
			local p = o * V(x * zi.L, 0, z * zi.L)
			zi.block(p.X, p.Z, r * zi.L)
		end
		return k, foot
	end
	-- Reviewed Creator Store meshes (pine, rock, cabin, fence) cloned from the authored map.
	function zi.mesh(kind: string, x, z, scale, yaw, color, parent, sink)
		local t = assert(template[kind], "no mesh template " .. kind)
		local c = t:Clone()
		c.Name = if kind == "pine" then "Fir" elseif kind == "rock" then "Boulder" else t.Name
		c.Size = t.Size * scale
		c.CFrame = CF(x, c.Size.Y / 2 - (sink or 0.3), z) * A(0, yaw or 0, 0)
		if color then
			c.Color = color
		end
		c.Parent = parent or zi.env
		return c
	end
	function zi.lamp(x, z, yaw, lightColor, parent)
		local m = template.lamp:Clone()
		local pivot = m:FindFirstChild("Lantern").CFrame
		local base = CF(pivot.Position.X, 0, pivot.Position.Z)
		Kit.transform(m, CF(x, 0, z) * A(0, yaw or 0, 0) * base:Inverse())
		if lightColor then
			local glass = m:FindFirstChild("WarmGlass")
			if glass then
				local l = Instance.new("PointLight")
				l.Color = lightColor
				l.Range = 24
				l.Brightness = 1.4
				l.Shadows = false
				l.Parent = glass
			end
		end
		m.Parent = parent or zi.env
		return m
	end
	-- Scatter n items of footprint r: fn(k, x, z, yaw) draws one at the found spot.
	function zi.scatter(n: number, r: number, opts, fn)
		local placed = 0
		for _ = 1, n do
			local x, z = zi.find(r, opts)
			if x then
				local yaw = zi.rng.range(0, math.pi * 2)
				local k = Kit.new(opts.parent or zi.env, CF(x, 0, z) * A(0, yaw, 0), opts.s or 1, opts.mode or { collide = opts.collide })
				fn(k, x, z, yaw)
				if not opts.overlap then
					zi.block(x, z, r)
				end
				placed += 1
			end
		end
		return placed
	end
	return zi
end

-- 5. Props ------------------------------------------------------------------------------
-- How many of each tier (1-6). The 5th is the zone's mini-boss.
local COUNTS = { 8, 7, 6, 4, 2, 2 }
local COUNTS_LATE = { 7, 6, 5, 4, 2, 2 } -- zones 16+: bigger props, same floor

local function makeProp(zi, tier, build, s: number)
	local m = Instance.new("Model")
	m.Name = tier.Name
	local root = Kit.make("Part", m, "Root", V(1, 1, 1), CF(0, 0.5, 0), Color3.new(1, 1, 1), M.SmoothPlastic, { prop = true, collide = false })
	root.Transparency = 1
	m.PrimaryPart = root
	build(Kit.new(m, CF(), s, { prop = true }), zi)
	local reach, top = Kit.extent(m, "Root")
	setNumber(m, "Req", tier.Req)
	setNumber(m, "Radius", math.floor(math.max(2, reach * 0.8) * 10 + 0.5) / 10)
	return m, reach, top
end

local function placeProps(zi, defs)
	local tiers = zi.cfg.PropTiers
	local counts = defs.counts or (if zi.i >= 16 then COUNTS_LATE else COUNTS)
	local boss = zi.cfg.Boss and zi.cfg.Boss.Name
	for t = #tiers, 1, -1 do
		local tier = tiers[t]
		local build = assert(defs.props[tier.Name], ("zone %d has no builder for %s"):format(zi.i, tier.Name))
		local living = Config.Living.Kinds[tier.Name] ~= nil
		for n = 1, counts[t] or 1 do
			local s = zi.zs * zi.rng.range(0.92, 1.08)
			local m, reach = makeProp(zi, tier, build, s)
			if n == 1 and process.env.MAP_DEBUG then
				local parts = 0
				for _, d in m:GetDescendants() do
					if d:IsA("BasePart") then
						parts += 1
					end
				end
				print(("  zone %d %-20s reach %5.1f parts %d"):format(zi.i, tier.Name, reach, parts))
			end
			local r = reach * 0.9 + 2
			local x, z = zi.find(r, { safe = if living then SAFE + 10 + reach * 0.3 else nil })
			if not x then
				-- Shrink and retry once before giving up on this copy.
				m:Destroy()
				s *= 0.8
				m, reach = makeProp(zi, tier, build, s)
				r = reach * 0.9 + 1.5
				x, z = zi.find(r, { safe = if living then SAFE + 10 else nil })
			end
			if x then
				local yaw = if living then zi.rng.range(-0.7, 0.7) else zi.rng.range(0, math.pi * 2)
				Kit.transform(m, CF(x, 0, z) * A(0, yaw, 0))
				m.Parent = zi.props
				zi.block(x, z, r)
			else
				m:Destroy()
				print(("  warn: zone %d could not fit %s #%d"):format(zi.i, tier.Name, n))
			end
		end
		if tier.Name == boss then
			assert(living, "boss " .. boss .. " is not a Config.Living kind")
		end
	end
end

-- 6. Ground and side bounds --------------------------------------------------------------
local function cliffs(zi, style)
	local r = zi.rng
	local f = zi.env
	local grow = 1 + (zi.i - FIRST) * 0.04
	-- Same rhythm as the authored cliffs: a column every 26 studs at x = +-128.
	local k0 = math.ceil((zi.z0 + 188) / 26)
	local z = -188 + 26 * k0
	local n = 0
	while z < zi.z1 do
		n += 1
		for _, side in { -1, 1 } do
			if style.kind == "wall" or style.kind == "castle" then
				local h = (style.height or 46) * grow
				local x = side * (style.x or 124)
				local w = style.width or 16
				local wall = Kit.make("Part", f, "Wall", V(w, h, 26.4), CF(x, h / 2 - 2, z), style.cliff, style.cliffMat, {})
				local _ = wall
				Kit.make("Part", f, "WallCap", V(w + 2, 2.5, 26.6), CF(x, h - 1, z), style.cap, style.capMat, {})
				if style.kind == "castle" then
					for _, dz in { -6.5, 6.5 } do
						Kit.make("Part", f, "Merlon", V(5, 6, 6), CF(x - side * (w / 2 - 2.5), h + 3, z + dz), style.cap, style.capMat, { shadow = false })
					end
				elseif n % 2 == 0 and style.window then
					local win = Kit.make("Part", f, "Window", V(0.6, 10, 8), CF(x - side * (w / 2 + 0.1), h * 0.55, z), style.window, M.Neon, { collide = false, shadow = false })
					local _ = win
				end
			elseif style.kind == "cloud" then
				if n % 2 == 1 then
					local d = r.range(44, 62) * grow
					local b = Kit.make("Part", f, "CloudBank", V(d, d, d), CF(side * (128 + d * 0.22), d * 0.3, z + r.range(-6, 6)), style.cliff, style.cliffMat, {})
					b.Shape = roblox.Enum.PartType.Ball
					local d2 = d * r.range(0.5, 0.7)
					local b2 = Kit.make("Part", f, "CloudBank", V(d2, d2, d2), CF(side * (122 + d2 * 0.2), d * 0.62, z + r.range(8, 16)), style.cap, style.capMat, { shadow = false })
					b2.Shape = roblox.Enum.PartType.Ball
				end
			else
				local w, h, d = r.range(25, 31), r.range(32, 68) * grow * (style.heightMul or 1), r.range(26, 40)
				local yaw = r.range(-0.25, 0.25)
				local x = side * 128
				Kit.make("Part", f, "Cliff", V(w, h, d), CF(x, h / 2 - 2, z) * A(0, yaw, 0), style.cliff, style.cliffMat, {})
				Kit.make("Part", f, "CliffSnow", V(w + 1, 3, d + 1), CF(x + r.range(-0.5, 0.5), h - 2, z) * A(0, yaw, 0), style.cap, style.capMat, {})
				if style.fangs and r.next() < 0.6 then
					local fh = r.range(16, 34) * grow
					Kit.make("WedgePart", f, "Fang", V(r.range(8, 14), fh, r.range(10, 16)), CF(x - side * r.range(0, 8), h - 2 + fh / 2, z + r.range(-6, 6)) * A(0, (if side > 0 then math.pi / 2 else -math.pi / 2) + r.range(-0.3, 0.3), 0), style.fang or style.cliff, style.cliffMat, {})
				end
			end
		end
		z += 26
	end
	if style.kind == "castle" then
		-- Towers along the walls.
		for _, side in { -1, 1 } do
			for _, dz in { 40, 200 } do
				local h = (style.height or 46) * grow + 24
				local k = Kit.new(f, CF(side * 122, 0, zi.z0 + dz), 1, {})
				k.cyl("Tower", h, 24, 0, h / 2 - 2, 0, style.cliff, style.cliffMat)
				k.cyl("TowerRing", 3, 27, 0, h - 1, 0, style.cap, style.capMat)
				k.spike("Spire", 30 * grow, 22, 0, h, 0, style.accent or zi.pal.Accent, M.Glacier, 4)
			end
		end
	end
end

local function ground(zi, style)
	local mat = (roblox.Enum.Material :: any)[zi.pal.Material] or M.Snow
	local g = Kit.make("Part", zi.env, "Zone" .. zi.i .. "Ground", V(260, 4, LEN), CF(0, -2, zi.zc), zi.pal.Ground, mat, {})
	g.CanTouch = true -- like the authored grounds
end

-- 7. Gate, spawn and sell pads -------------------------------------------------------------
local function gate(zi)
	local g = template.gate:Clone()
	g.Name = "Gate" .. zi.i
	setNumber(g, "Zone", zi.i)
	local dz = zi.z0 - template.gate:GetAttribute("Zone") * LEN + LEN
	-- Later zones roll bigger balls: their gates stand taller so the ball fits under the banner.
	local pillarH = g:FindFirstChild("Pillar").Size.Y
	local lift = math.max(0, zi.i - 10) * 0.08 * pillarH
	for _, d in g:GetChildren() do
		if d:IsA("BasePart") then
			local p = d.CFrame.Position
			if d.Name == "Pillar" then
				d.Size = V(d.Size.X, d.Size.Y + lift, d.Size.Z)
				d.CFrame = CF(p.X, d.Size.Y / 2, p.Z + dz)
			elseif d.Name == "PillarCap" or d.Name == "Banner" then
				d.CFrame = CF(p.X, p.Y + lift, p.Z + dz)
			elseif d.Name == "Wall" then
				d.Size = V(d.Size.X, d.Size.Y + lift, d.Size.Z)
				d.CFrame = CF(p.X, d.Size.Y / 2, p.Z + dz)
			else
				d.CFrame = d.CFrame + V(0, 0, dz)
			end
			-- Tint the pillars toward the zone's accent colour.
			if d.Name == "Pillar" then
				d.Color = Kit.mix(d.Color, zi.pal.Accent, 0.45)
			end
		end
	end
	gateText(g, zi.i)
	g.Parent = Gates
	zi.block(0, zi.z0, 12) -- the gate's mouth
	zi.block(0, zi.z1 - 4, 12) -- the next gate's prompt
end

local function spawnAndPads(zi)
	local sp = template.spawn:Clone()
	sp.Name = "Zone" .. zi.i
	sp.CFrame = CF(0, sp.CFrame.Position.Y, zi.z0 + 20)
	sp.Parent = Spawns
	table.insert(zi.safe, sp.CFrame.Position)
	zi.block(0, zi.z0 + 26, 18) -- spawn and the walk in from the gate
	local f = folder(Pads, "GenZone" .. zi.i)
	local tp = template.pad:FindFirstChild("SellPad").CFrame.Position
	for _, spot in { { 80, 34 }, { -80, 200 } } do
		local st = template.pad:Clone()
		Kit.transform(st, CF(spot[1] - tp.X, 0, zi.z0 + spot[2] - tp.Z))
		st.Parent = f
		local pad = st:FindFirstChild("SellPad")
		table.insert(zi.safe, pad.CFrame.Position)
		zi.block(spot[1], zi.z0 + spot[2] + 3, 16)
	end
end

local function countParts(...)
	local n, lights = 0, 0
	for _, inst in { ... } do
		for _, d in inst:GetDescendants() do
			if d:IsA("BasePart") then
				n += 1
			elseif d:IsA("PointLight") then
				lights += 1
			end
		end
	end
	return n, lights
end

-- 8. Build ---------------------------------------------------------------------------------
for i = 2, 5 do
	gateText(Gates:FindFirstChild("Gate" .. i), i)
end

for i = FIRST, LAST do
	local def = assert(Zones[i], "no zone definition for zone " .. i)
	local envFolder = folder(Env, "GenZone" .. i)
	local propFolder = folder(Props, "Zone" .. i)
	local zi = newZone(i, envFolder, propFolder)
	ground(zi, def.style)
	cliffs(zi, def.style)
	gate(zi)
	spawnAndPads(zi)
	local lmName = def.landmark(zi)
	placeProps(zi, def)
	if def.deco then
		def.deco(zi)
	end
	local gateModel = Gates:FindFirstChild("Gate" .. i)
	local parts, lights = countParts(envFolder, propFolder, gateModel, Pads:FindFirstChild("GenZone" .. i))
	parts += 1 -- spawn
	local nprops = #propFolder:GetChildren()
	table.insert(stats, ("zone %2d %-20s parts %4d  lights %2d  props %2d  landmark: %s"):format(i, Config.Zones[i].Name, parts, lights, nprops, tostring(lmName)))
	if parts > PART_BUDGET then
		table.insert(overBudget, ("zone %d uses %d parts (budget %d)"):format(i, parts, PART_BUDGET))
	end
end

-- Zones 1-5: decoration only, around the authored props.
for i = 1, 5 do
	local envFolder = folder(Env, "GenDecor" .. i)
	local zi = newZone(i, envFolder, nil)
	-- Keep clear of everything authored that the player uses.
	for _, m in Props:FindFirstChild("Zone" .. i):GetChildren() do
		local p = m:FindFirstChild("Root").CFrame.Position
		zi.block(p.X, p.Z, (m:GetAttribute("Radius") or 4) * 1.3 + 3)
	end
	for _, d in Pads:GetDescendants() do
		if d.Name == "SellPad" then
			local p = d.CFrame.Position
			if p.Z >= zi.z0 and p.Z < zi.z1 then
				zi.block(p.X, p.Z + 3, 16)
				table.insert(zi.safe, p)
			end
		end
	end
	local sp = Spawns:FindFirstChild("Zone" .. i).CFrame.Position
	zi.block(sp.X, sp.Z + 6, 18)
	zi.block(0, zi.z0, 14)
	zi.block(0, zi.z1 - 4, 14)
	for _, c in Env:GetChildren() do
		-- Authored scenery inside the play area (the frozen lake is walkable, so it stays open).
		if c:IsA("BasePart") and (c.Name == "Boulder" or c.Name == "Fir") then
			local p = c.CFrame.Position
			if p.Z >= zi.z0 and p.Z < zi.z1 and math.abs(p.X) < 112 then
				zi.block(p.X, p.Z, math.max(c.Size.X, c.Size.Z) / 2 + 1)
			end
		end
	end
	local name = Decor[i](zi)
	local parts, lights = countParts(envFolder)
	table.insert(stats, ("zone %2d %-20s decor parts %4d  lights %2d  added: %s"):format(i, Config.Zones[i].Name, parts, lights, tostring(name)))
end

for _, line in stats do
	print(line)
end
if #overBudget > 0 then
	error(table.concat(overBudget, "\n"))
end

-- 6. Signs use words, not emojis (docs/research-ui-emojis-2.md): strip emoji from every sign
-- and prompt in the map, Studio-built ones included.
local function noEmoji(t: string): string
	t = string.gsub(t, "[\240-\244][\128-\191][\128-\191][\128-\191]", "") -- U+10000 and up
	t = string.gsub(t, "\226[\152-\158][\128-\191]", "") -- U+2600-27BF symbols
	t = string.gsub(t, "\226\172[\128-\191]", "") -- U+2B00-2B3F (star)
	t = string.gsub(t, "\239\184\143", "") -- variation selector
	t = string.gsub(t, "[ \t]+\n", "\n")
	t = string.gsub(t, "\n[ \t]+", "\n")
	t = string.gsub(t, "  +", "  ")
	return (string.match(t, "^%s*(.-)%s*$"))
end
for _, d in map:GetDescendants() do
	if d:IsA("TextLabel") then
		d.Text = noEmoji(d.Text)
	elseif d:IsA("ProximityPrompt") then
		d.ActionText, d.ObjectText = noEmoji(d.ActionText), noEmoji(d.ObjectText)
	end
end

local bytes = patchNumbers(roblox.serializeModel({ map }))
-- Read it back: every generated number attribute must survive exactly.
do
	local check = roblox.deserializeModel(bytes)[1]
	for i = FIRST, LAST do
		assert(check.Gates:FindFirstChild("Gate" .. i):GetAttribute("Zone") == i, "gate zone attribute")
		local tiers = {}
		for _, t in Config.Zones[i].PropTiers do
			tiers[t.Name] = t.Req
		end
		for _, m in check.Props:FindFirstChild("Zone" .. i):GetChildren() do
			assert(m:GetAttribute("Req") == tiers[m.Name], ("zone %d %s Req %s"):format(i, m.Name, tostring(m:GetAttribute("Req"))))
			assert(m:GetAttribute("Radius") > 0, "radius")
		end
	end
end
fs.writeFile(MAP, bytes)
local total = 0
for _, d in map:GetDescendants() do
	if d:IsA("BasePart") then
		total += 1
	end
end
print(("build_zones: wrote %s (%d parts in the map)"):format(MAP, total))
local _ = process
