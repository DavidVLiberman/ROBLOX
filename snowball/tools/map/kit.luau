-- Part-building helpers for tools/map/build_zones.luau. Primitive Parts and WedgeParts only, so
-- everything stays inside tools/test/mapSafety.luau's allowed classes.
local roblox = require("@lune/roblox")

local Instance, Vector3, CFrame, Color3, Enum = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles

local Kit = {}
Kit.M = Enum.Material
Kit.rgb = Color3.fromRGB
Kit.V, Kit.CF, Kit.A = V, CF, A

function Kit.mix(a, b, t: number)
	return a:Lerp(b, t)
end

function Kit.shade(c, f: number)
	return Color3.new(math.clamp(c.R * f, 0, 1), math.clamp(c.G * f, 0, 1), math.clamp(c.B * f, 0, 1))
end

-- Deterministic random, one stream per zone so rebuilding one zone never moves another.
function Kit.rng(seed: number)
	local s = seed % 2147483647
	if s <= 0 then
		s += 2147483646
	end
	local r = {}
	function r.next(): number
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
	function r.range(a: number, b: number): number
		return a + (b - a) * r.next()
	end
	function r.int(a: number, b: number): number
		return math.floor(r.range(a, b + 1 - 1e-9))
	end
	function r.pick(t)
		return t[r.int(1, #t)]
	end
	return r
end

-- Every part made here: anchored, smooth, and (outside props) no touch events.
-- mode.prop: prop parts are not queried and cast no shadow (matches the authored props).
local function make(class: string, parent, name: string, size, cf, color, material, mode)
	local p = Instance.new(class)
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanTouch = false
	if mode then
		if mode.prop then
			p.CanQuery = false
			p.CastShadow = false
		end
		if mode.collide == false then
			p.CanCollide = false
		end
		if mode.shadow == false then
			p.CastShadow = false
		end
	end
	p.Parent = parent
	return p
end
Kit.make = make

-- A kit draws into `parent` in local coordinates: `origin` is a world CFrame and every length
-- is multiplied by `s`. Lengths and offsets are in studs at s = 1.
function Kit.new(parent, origin, s: number, mode)
	local k = { parent = parent, origin = origin, s = s, mode = mode or {} }
	local function at(x, y, z, rx, ry, rz)
		return origin * CF(x * s, y * s, z * s) * A(rx or 0, ry or 0, rz or 0)
	end
	k.at = at
	-- Block centred at (x, y, z).
	function k.box(name, sx, sy, sz, x, y, z, color, mat, rx, ry, rz)
		return make("Part", k.parent, name, V(sx * s, sy * s, sz * s), at(x, y, z, rx, ry, rz), color, mat, k.mode)
	end
	-- Wedge centred at (x, y, z): the slope rises toward -Z (Roblox WedgePart).
	function k.wedge(name, sx, sy, sz, x, y, z, color, mat, rx, ry, rz)
		return make("WedgePart", k.parent, name, V(sx * s, sy * s, sz * s), at(x, y, z, rx, ry, rz), color, mat, k.mode)
	end
	-- Vertical cylinder centred at (x, y, z), height h, diameter d (rotation applied first).
	function k.cyl(name, h, d, x, y, z, color, mat, rx, ry, rz)
		local p = make("Part", k.parent, name, V(h * s, d * s, d * s), at(x, y, z, rx, ry, rz) * A(0, 0, math.pi / 2), color, mat, k.mode)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	-- Horizontal cylinder along local X after yaw ry (wheels, logs, barrels on their side).
	function k.hcyl(name, len, d, x, y, z, color, mat, ry, rz)
		local p = make("Part", k.parent, name, V(len * s, d * s, d * s), at(x, y, z, 0, ry or 0, rz or 0), color, mat, k.mode)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	function k.ball(name, d, x, y, z, color, mat)
		local p = make("Part", k.parent, name, V(d * s, d * s, d * s), at(x, y, z), color, mat, k.mode)
		p.Shape = Enum.PartType.Ball
		return p
	end
	-- Tapered spike from its base at (x, y, z), `steps` stacked cylinders. h < 0 hangs downward.
	function k.spike(name, h, d, x, y, z, color, mat, steps, rx, rz)
		steps = steps or 3
		local dir = if h < 0 then -1 else 1
		h = math.abs(h)
		local seg = h / steps
		local base = at(x, y, z, rx, 0, rz)
		local last
		for i = 1, steps do
			local dd = d * (1 - (i - 1) / steps * 0.82)
			local c = base * CF(0, dir * (seg * (i - 0.5)) * s, 0) * A(0, 0, math.pi / 2)
			last = make("Part", k.parent, name, V(seg * 1.02 * s, dd * s, dd * s), c, color, mat, k.mode)
			last.Shape = Enum.PartType.Cylinder
		end
		return last
	end
	-- A gem: a square shaft standing on (x, y, z) with a diamond tip, tilted by rx/rz.
	function k.gem(name, w, h, x, y, z, color, mat, rx, rz, ry)
		local base = at(x, y, z, 0, ry or 0, 0) * A(rx or 0, 0, rz or 0)
		local shaft = make("Part", k.parent, name, V(w * s, h * s, w * s), base * CF(0, h / 2 * s, 0) * A(0, math.pi / 4, 0), color, mat, k.mode)
		local t = w * 0.74
		make("Part", k.parent, name, V(t * s, t * s, t * s), base * CF(0, h * s, 0) * A(math.pi / 4, math.pi / 4, math.atan(1 / math.sqrt(2))), color, mat, k.mode)
		return shaft
	end
	-- A plank between two local points (bridges, ribs, ropes).
	function k.beam(name, p0, p1, w, t, color, mat, round)
		local a, b = origin * (p0 * s), origin * (p1 * s)
		local mid = (a + b) / 2
		local len = (b - a).Magnitude
		local dir = (b - a).Unit
		-- lookAt's default up vector is +Y, which is degenerate (NaN) for vertical beams.
		local up = if math.abs(dir.Y) > 0.99 then Vector3.new(0, 0, 1) else Vector3.new(0, 1, 0)
		local c = CFrame.lookAt(mid, b, up)
		if round then
			local p = make("Part", k.parent, name, V(len, w * s, w * s), c * A(0, math.pi / 2, 0), color, mat, k.mode)
			p.Shape = Enum.PartType.Cylinder
			return p
		end
		return make("Part", k.parent, name, V(w * s, t * s, len), c, color, mat, k.mode)
	end
	function k.light(part, color, range: number, brightness: number?)
		local l = Instance.new("PointLight")
		l.Color = color
		l.Range = math.min(60, range)
		l.Brightness = brightness or 1.5
		l.Shadows = false
		l.Parent = part
		return l
	end
	-- Same drawing state, new origin/scale (sub-assemblies).
	function k.sub(o, s2)
		return Kit.new(k.parent, origin * o, s2 or s, k.mode)
	end
	return k
end

-- Move every part of a model by a world transform (Lune has no PivotTo).
function Kit.transform(inst, cf)
	for _, d in inst:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = cf * d.CFrame
		end
	end
end

-- Horizontal reach of a model's parts from its local origin (built at the identity CFrame),
-- and its height.
function Kit.extent(model, skip: string?)
	local r, top = 0, 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= skip then
			local h = d.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local p = d.CFrame * V(h.X * sx, h.Y * sy, h.Z * sz)
						r = math.max(r, math.sqrt(p.X * p.X + p.Z * p.Z))
						top = math.max(top, p.Y)
					end
				end
			end
		end
	end
	return r, top
end

return Kit
