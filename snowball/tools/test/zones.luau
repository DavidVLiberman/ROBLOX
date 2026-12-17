-- All 20 zones are on the map: gates, spawns, sell pads, a prop for every PropTiers entry,
-- mini-bosses clear of the safe spots, everything inside its own zone, and part counts that
-- phones can carry. Zones 6-20 come from tools/map/build_zones.luau.
-- Run from the game folder after a build: lune run tools/test/zones.luau
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")

local env = { Color3 = roblox.Color3, Enum = roblox.Enum, math = math, string = string, table = table, tostring = tostring, setmetatable = setmetatable }
local function load(path)
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local Config = load("src/shared/Config.luau")
local Format = load("src/shared/Format.luau")
local LEN, SAFE = Config.ZoneLength, Config.Living.SafeRadius + 4
local BUDGET = 600 -- parts per generated zone (ground, sides, landmark, props, gate, pads)

local failures = 0
local function check(cond, msg)
	if cond then
		print("ok  " .. msg)
	else
		failures += 1
		print("FAIL " .. msg)
	end
end

local game = roblox.deserializePlace(fs.readFile("SnowballSmash.rbxl"))
local map = game:GetService("Workspace"):FindFirstChild("Map")
local Env, Props, Gates, Spawns, Pads = map.Environment, map.Props, map.Gates, map.Spawns, map.SellPads

local function parts(inst): number
	local n = 0
	if inst then
		for _, d in inst:GetDescendants() do
			if d:IsA("BasePart") then
				n += 1
			end
		end
	end
	return n
end

local pads, safe = {}, {}
for _, d in map:GetDescendants() do
	if d:IsA("BasePart") and d.Name == "SellPad" then
		table.insert(pads, d.CFrame.Position)
		table.insert(safe, d.CFrame.Position)
	end
end
for _, s in Spawns:GetChildren() do
	table.insert(safe, s.CFrame.Position)
end

for i, zone in Config.Zones do
	local z0, z1 = (i - 1) * LEN, i * LEN
	local tag = ("zone %d %s"):format(i, zone.Name)
	local spawn = Spawns:FindFirstChild("Zone" .. i)
	local gate = Gates:FindFirstChild("Gate" .. i)
	local props = Props:FindFirstChild("Zone" .. i)
	check(spawn ~= nil and gate ~= nil and props ~= nil, tag .. ": spawn, gate and prop folder exist")
	if not (spawn and gate and props) then
		continue
	end
	local sz = spawn.CFrame.Position.Z
	check(sz > z0 and sz < z1, tag .. ": spawn is inside the zone")
	check(gate:GetAttribute("Zone") == i, tag .. ": gate's Zone attribute")
	if i > 1 then
		local wall = gate:FindFirstChild("Wall")
		check(wall ~= nil and gate:FindFirstChild("PromptPart") ~= nil, tag .. ": gate has a wall and an unlock prompt")
		local text = ""
		for _, d in wall:GetDescendants() do
			if d:IsA("TextLabel") then
				text = d.Text
			end
		end
		check(string.find(text, Format.short(zone.Cost), 1, true) ~= nil, tag .. ": gate sign shows the price from Config")
		check(math.abs(wall.CFrame.Position.Z - z0) < 1, tag .. ": gate stands on the zone's start line")
	end
	local padsHere = 0
	for _, p in pads do
		if p.Z >= z0 and p.Z < z1 then
			padsHere += 1
		end
	end
	check(padsHere >= 1, tag .. ": has a sell pad (" .. padsHere .. ")")

	-- Every tier has props, every prop is a tier, and sits in its own zone.
	local tiers, count = {}, {}
	for _, t in zone.PropTiers do
		tiers[t.Name] = t.Req
		count[t.Name] = 0
	end
	local inside, placed, roots = true, 0, {}
	for _, m in props:GetChildren() do
		local root = m:FindFirstChild("Root")
		if root and m.PrimaryPart == root and tiers[m.Name] == m:GetAttribute("Req") and (m:GetAttribute("Radius") or 0) > 0 then
			count[m.Name] += 1
			placed += 1
			local p = root.CFrame.Position
			if p.Z < z0 or p.Z >= z1 or math.abs(p.X) > 110 then
				inside = false
				print("     " .. m.Name .. " at " .. tostring(p))
			end
			table.insert(roots, { m = m, p = p, r = m:GetAttribute("Radius") })
			if Config.Living.Kinds[m.Name] then
				local near = math.huge
				for _, s in safe do
					near = math.min(near, math.sqrt((s.X - p.X) ^ 2 + (s.Z - p.Z) ^ 2))
				end
				check(near >= SAFE, ("%s: mini-boss %s is %d studs from a pad/spawn (needs %d)"):format(tag, m.Name, near, SAFE))
			end
		else
			check(false, tag .. ": prop " .. m.Name .. " has a Root, Req from PropTiers and a Radius")
		end
	end
	for name, n in count do
		check(n >= 1, ("%s: %s x%d"):format(tag, name, n))
	end
	check(inside, tag .. ": every prop is inside the zone")
	if i >= 6 then
		check(placed >= 25 and placed <= 40, tag .. ": " .. placed .. " props (25-40)")
		local boss = zone.Boss and zone.Boss.Name
		check(boss ~= nil and count[boss] ~= nil and count[boss] >= 1 and Config.Living.Kinds[boss] ~= nil, tag .. ": mini-boss " .. tostring(boss) .. " is placed and fights back")
		-- Props don't sit inside one another.
		local overlap = 0
		for a = 1, #roots do
			for b = a + 1, #roots do
				local A, B = roots[a], roots[b]
				local d = math.sqrt((A.p.X - B.p.X) ^ 2 + (A.p.Z - B.p.Z) ^ 2)
				if d < (A.r + B.r) * 0.9 then
					overlap += 1
				end
			end
		end
		check(overlap == 0, tag .. ": props don't overlap")
		-- Generated scenery stays in its own stretch of the corridor.
		local gen = Env:FindFirstChild("GenZone" .. i)
		check(gen ~= nil, tag .. ": generated scenery folder")
		local stray = 0
		for _, d in gen:GetDescendants() do
			if d:IsA("BasePart") then
				local p = d.CFrame.Position
				if p.Z < z0 - 30 or p.Z > z1 + 30 then
					stray += 1
				end
			end
		end
		check(stray == 0, tag .. ": scenery stays within its zone")
		local n = parts(gen) + parts(props) + parts(gate) + parts(Pads:FindFirstChild("GenZone" .. i)) + 1
		check(n <= BUDGET, ("%s: %d parts (budget %d)"):format(tag, n, BUDGET))
	end
end

-- The world edge follows the last zone.
local last = #Config.Zones * LEN
local farWall
for _, c in Env:GetChildren() do
	if c.Name == "Boundary" and c.Size.X > 100 and c.CFrame.Position.Z > 0 then
		farWall = c
	end
end
check(farWall ~= nil and math.abs(farWall.CFrame.Position.Z - (last + 4)) < 1, "the far boundary sits after the last zone")
for _, c in Env:GetChildren() do
	if c.Name == "Boundary" and c.Size.X < 10 then
		local p, h = c.CFrame.Position, c.Size.Z / 2
		check(p.Z - h <= -170 and p.Z + h >= last, "side boundary covers every zone")
	end
end

-- Every part has a finite CFrame and size (a NaN CFrame makes a part vanish or misbehave in game).
local broken = {}
for _, d in map:GetDescendants() do
	if d:IsA("BasePart") then
		local ok = true
		for _, v in { d.CFrame:GetComponents() } do
			ok = ok and v == v and math.abs(v) < 1e7
		end
		local sz = d.Size
		ok = ok and sz.X == sz.X and sz.Y == sz.Y and sz.Z == sz.Z
		if not ok then
			table.insert(broken, d:GetFullName())
		end
	end
end
check(#broken == 0, "every part has a finite CFrame and size" .. (if #broken > 0 then " (bad: " .. table.concat(broken, ", ", 1, math.min(#broken, 5)) .. ")" else ""))

if failures > 0 then
	error(failures .. " zone check(s) failed")
end
print("zones ok: " .. #Config.Zones .. " zones built")
