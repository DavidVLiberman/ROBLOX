--!nonstrict
-- Builds the snowball-fight arenas at server start: a row of small 1v1 rings and one big
-- Red vs Blue arena, floating high above the village (Config.Arena). Made of plain parts so the
-- map file stays untouched; a Studio artist can later swap the looks and keep the names.
local Workspace = game:GetService("Workspace")
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local Arenas = {}
Arenas.duels = {} :: { any }
Arenas.event = nil :: any

local rgb = Color3.fromRGB
local SNOW, ICE, WOOD = rgb(246, 250, 255), rgb(150, 205, 245), rgb(120, 82, 56)
local RED, BLUE = rgb(235, 70, 80), rgb(70, 140, 255)

local function part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = true
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

-- A flat disc (a cylinder lying on its side).
local function disc(parent: Instance, name: string, center: Vector3, radius: number, thick: number, color: Color3, material: Enum.Material): Part
	return part(parent, {
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(thick, radius * 2, radius * 2),
		CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Material = material,
	})
end

-- A rounded snow fort for cover: a packed block with a rounded top.
local function fort(parent: Instance, cf: CFrame, width: number)
	local f = Instance.new("Model")
	f.Name = "Fort"
	part(f, { Name = "Wall", Size = Vector3.new(width, 4.5, 3), CFrame = cf * CFrame.new(0, 2.25, 0), Color = SNOW, Material = Enum.Material.Snow })
	part(f, {
		Name = "Cap",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(width, 3, 3),
		CFrame = cf * CFrame.new(0, 4.5, 0),
		Color = SNOW,
		Material = Enum.Material.Snow,
	})
	for i = -1, 1, 2 do
		part(f, {
			Name = "Snowball",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.6, 1.6, 1.6),
			CFrame = cf * CFrame.new(i * (width / 2 - 1), 0.8, -2.2),
			Color = SNOW,
			Material = Enum.Material.Snow,
			CanCollide = false,
		})
	end
	f.Parent = parent
end

local function lamp(parent: Instance, pos: Vector3, color: Color3)
	part(parent, { Name = "Post", Size = Vector3.new(0.8, 9, 0.8), CFrame = CFrame.new(pos + Vector3.new(0, 4.5, 0)), Color = WOOD, Material = Enum.Material.Wood })
	local bulb = part(parent, {
		Name = "Lamp",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(2, 2, 2),
		CFrame = CFrame.new(pos + Vector3.new(0, 9.6, 0)),
		Color = color,
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 18
	light.Brightness = 1.4
	light.Parent = bulb
end

local function flag(parent: Instance, pos: Vector3, color: Color3)
	part(parent, { Name = "Pole", Size = Vector3.new(0.6, 14, 0.6), CFrame = CFrame.new(pos + Vector3.new(0, 7, 0)), Color = rgb(230, 230, 235), Material = Enum.Material.Metal })
	part(parent, { Name = "Banner", Size = Vector3.new(0.2, 4, 6), CFrame = CFrame.new(pos + Vector3.new(0, 11.5, 3)), Color = color, Material = Enum.Material.Fabric, CanCollide = false })
end

local function spawnPad(parent: Instance, pos: Vector3, color: Color3, facing: Vector3): CFrame
	local pad = disc(parent, "Spawn", pos + Vector3.new(0, 0.15, 0), 3.5, 0.3, color, Enum.Material.Neon)
	pad.CanCollide = false
	pad.Transparency = 0.25
	return CFrame.lookAt(pos + Vector3.new(0, 4, 0), Vector3.new(facing.X, pos.Y + 4, facing.Z))
end

local function ring(folder: Instance, center: Vector3, radius: number, walls: boolean)
	disc(folder, "Floor", center - Vector3.new(0, 2, 0), radius, 4, SNOW, Enum.Material.Snow)
	disc(folder, "Rim", center - Vector3.new(0, 2.6, 0), radius + 3, 4, ICE, Enum.Material.Ice)
	-- An icy underside so the island reads from below.
	part(folder, {
		Name = "Underside",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(radius * 1.9, radius * 0.9, radius * 1.9),
		CFrame = CFrame.new(center - Vector3.new(0, radius * 0.42, 0)),
		Color = ICE,
		Material = Enum.Material.Glacier,
		CanCollide = false,
	})
	local lamps = if radius > 50 then 10 else 6
	for i = 1, lamps do
		local a = (i / lamps) * math.pi * 2
		lamp(folder, center + Vector3.new(math.cos(a) * (radius - 1.5), 0, math.sin(a) * (radius - 1.5)), rgb(255, 214, 150))
	end
	if walls then
		-- Low snow banks with gaps, so you can still be pushed out between them.
		local banks = 16
		for i = 1, banks, 2 do
			local a = (i / banks) * math.pi * 2
			local p = center + Vector3.new(math.cos(a) * (radius + 1), 1.2, math.sin(a) * (radius + 1))
			part(folder, {
				Name = "Bank",
				Size = Vector3.new(2.5, 2.4, radius * 2 * math.pi / banks),
				CFrame = CFrame.lookAt(p, center + Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, math.rad(90), 0),
				Color = SNOW,
				Material = Enum.Material.Snow,
			})
		end
	end
end

function Arenas.build()
	local o = Config.Arena.Origin
	local origin = Vector3.new(o.X, o.Y, o.Z)
	local root = Instance.new("Folder")
	root.Name = "Arenas"

	-- 1v1 rings in a row along X.
	local n, r = Config.Arena.DuelCount, Config.Arena.DuelRadius
	for i = 1, n do
		local center = origin + Vector3.new((i - (n + 1) / 2) * Config.Arena.DuelSpacing, 0, 0)
		local folder = Instance.new("Folder")
		folder.Name = "Duel" .. i
		ring(folder, center, r, false)
		fort(folder, CFrame.new(center + Vector3.new(0, 0, -10)), 9)
		fort(folder, CFrame.new(center + Vector3.new(0, 0, 10)) * CFrame.Angles(0, math.pi, 0), 9)
		fort(folder, CFrame.new(center + Vector3.new(-16, 0, 0)) * CFrame.Angles(0, math.rad(90), 0), 7)
		fort(folder, CFrame.new(center + Vector3.new(16, 0, 0)) * CFrame.Angles(0, math.rad(-90), 0), 7)
		local a = spawnPad(folder, center + Vector3.new(0, 0, -(r - 7)), RED, center)
		local b = spawnPad(folder, center + Vector3.new(0, 0, r - 7), BLUE, center)
		folder.Parent = root
		table.insert(Arenas.duels, { index = i, center = center, radius = r, spawns = { a, b }, folder = folder, busy = false })
	end

	-- The big Red vs Blue arena, further back.
	local er = Config.Arena.EventRadius
	local ec = origin + Vector3.new(0, 0, -(er + r + 70))
	local ev = Instance.new("Folder")
	ev.Name = "FightArena"
	ring(ev, ec, er, true)
	for i = 1, 8 do
		local a = (i / 8) * math.pi * 2 + math.pi / 8
		local d = if i % 2 == 0 then er * 0.32 else er * 0.58
		fort(ev, CFrame.lookAt(ec + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d), ec), 10)
	end
	local spawns = { Red = {}, Blue = {} }
	for i = -2, 2 do
		table.insert(spawns.Red, spawnPad(ev, ec + Vector3.new(i * 7, 0, -(er - 9)), RED, ec))
		table.insert(spawns.Blue, spawnPad(ev, ec + Vector3.new(i * 7, 0, er - 9), BLUE, ec))
	end
	flag(ev, ec + Vector3.new(-12, 0, -(er - 4)), RED)
	flag(ev, ec + Vector3.new(12, 0, -(er - 4)), RED)
	flag(ev, ec + Vector3.new(-12, 0, er - 4), BLUE)
	flag(ev, ec + Vector3.new(12, 0, er - 4), BLUE)
	ev.Parent = root
	Arenas.event = { center = ec, radius = er, spawns = spawns, folder = ev }

	root.Parent = Workspace
	Arenas.folder = root
	return root
end

-- Inside an arena's fighting area? (Used for ring-outs.)
-- A fixed, friendly target. Its parts are cosmetic. Combat handles the hit volume.
function Arenas.target(arena)
	local model = Instance.new("Model")
	model.Name = "PracticeSnowman"
	local base = arena.center + Vector3.new(-10, 0, 12)
	local function piece(name, size, offset, color)
		local p = part(model, {
			Name = name, Size = Vector3.one, CFrame = CFrame.new(base + offset), Color = color,
			Material = Enum.Material.SmoothPlastic, CanCollide = false, CanQuery = false, CanTouch = false,
		})
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Scale = size
		mesh.Parent = p
	end
	local v, navy, coral = Vector3.new, rgb(31, 43, 93), rgb(248, 63, 87)
	piece("Body", v(5, 5, 5), v(0, 2.3, 0), SNOW)
	piece("Head", v(3.9, 3.9, 3.9), v(0, 5.35, 0), SNOW)
	piece("Scarf", v(4.4, 1, 4.4), v(0, 4, 0), coral)
	piece("Beanie", v(4.15, 2.5, 4.15), v(0, 6.9, 0), navy)
	piece("Pom", v(1.3, 1.3, 1.3), v(0, 8.4, 0), rgb(255, 194, 60))
	for _, side in { -1, 1 } do
		piece("Eye", v(.42, .54, .4), v(.74 * side, 5.55, -1.78), navy)
		piece("Mittens", v(1.4, 1.6, 1.4), v(2.65 * side, 3.55, 0), coral)
	end
	piece("Nose", v(.56, .56, 1.5), v(0, 5.1, -2.23), rgb(255, 137, 29))
	for i, color in { coral, SNOW, coral } do
		local d = 4.22 - i * 1.1
		piece("Bullseye", v(d, d, .66), v(0, 2.32, -2.31 - i * .15), color)
	end
	model.Parent = arena.folder
	return model, base + v(0, 3, 0)
end

function Arenas.inside(arena: any, pos: Vector3): boolean
	local d = Vector3.new(pos.X - arena.center.X, 0, pos.Z - arena.center.Z).Magnitude
	return d <= arena.radius + 2.5 and pos.Y > arena.center.Y - 12
end

function Arenas.freeDuel(): any
	for _, a in Arenas.duels do
		if not a.busy then
			return a
		end
	end
	return nil
end

return Arenas
