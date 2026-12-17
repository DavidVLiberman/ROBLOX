-- Living props (snowmen and yetis that fight back): numbers, dodging, and their spots on the map.
-- Run from the game folder after a build: lune run tools/test/living.luau
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local function load(path, env)
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local env = { Color3 = roblox.Color3, Enum = roblox.Enum, math = math, string = string, table = table, tostring = tostring, setmetatable = setmetatable }
local Config = load("src/shared/Config.luau", env)
local fenv = setmetatable({ require = function() return Config end, script = { Parent = { Config = true } } }, { __index = env })
local Formulas = load("src/shared/Formulas.luau", fenv)
local function check(cond, msg)
	if not cond then
		error("FAIL: " .. msg)
	end
	print("ok  " .. msg)
end
local L = Config.Living

for name, k in L.Kinds do
	check(k.Attack == "throw" or k.Attack == "stomp", name .. ": attack is throw or stomp")
	check(k.SnowLoss > 0 and k.SnowLoss <= 0.12, name .. ": a hit costs at most 12% of carried snow")
	check(k.WindUp >= 0.8, name .. ": wind-up of 0.8s+ gives time to react")
	check(k.Every >= 4, name .. ": waits 4s+ between attacks")
	check(k.Splash < k.Range, name .. ": the hit ring is smaller than its reach")
	if k.Attack == "throw" then
		-- At max range you can always run out of the ring before it lands (walk speed 16).
		local time = k.WindUp + Formulas.livingFlight(k.Range)
		check(time * 16 > k.Splash + 2, name .. ": a throw can be outrun")
		check(Formulas.livingCatches(k, k.Splash, 0, true), name .. ": standing on the ring edge is a hit")
		check(not Formulas.livingCatches(k, k.Splash + 3, 0, true), name .. ": outside the ring is safe")
		check(Formulas.livingCatches(k, 0, 0, false), name .. ": jumping does not dodge a snowball")
	else
		check(Formulas.livingCatches(k, 0, k.Splash * 0.9, true), name .. ": stomp hits players on the ground")
		check(not Formulas.livingCatches(k, 0, 0, false), name .. ": jumping dodges a stomp")
	end
	check(Formulas.livingLoss(k, 0) == 0 and Formulas.livingLoss(k, -5) == 0, name .. ": no snow, nothing to lose")
	check(Formulas.livingLoss(k, 1000) == math.floor(1000 * k.SnowLoss), name .. ": loss is a share of carried snow")
end
check(Formulas.livingFlight(0) == L.MinFlight, "point-blank throws still take a moment to land")
check(L.HitGrace > L.Kinds.Snowman.WindUp, "after a hit you get a breather")
check(L.RewardMult > 1, "fighters pay more than scenery")
check(L.MinTutorial >= 1, "brand-new players are left alone")
check(L.StompDodgeWindow >= 0.2 and L.StompDodgeWindow <= 0.5, "a jump just after the slam still dodges, but not long after")

-- Map: every living prop is a real prop, and none sits inside a safe spot (sell pads, spawns),
-- where the server never lets it attack.
local game = roblox.deserializePlace(fs.readFile("SnowballSmash.rbxl"))
local map = game:GetService("Workspace"):FindFirstChild("Map")
local spots = {}
for _, d in map:GetDescendants() do
	if d:IsA("BasePart") and (d.Name == "SellPad" or (d.Parent and d.Parent.Name == "Spawns")) then
		table.insert(spots, d)
	end
end
check(#spots > 0, "found spawns and sell pads")
local living = 0
for _, m in map:FindFirstChild("Props"):GetDescendants() do
	local k = m:IsA("Model") and L.Kinds[m.Name]
	if k then
		living += 1
		check(m:GetAttribute("Req") ~= nil, m:GetFullName() .. " is smashable")
		local root = m:FindFirstChild("Root")
		check(root ~= nil, m:GetFullName() .. " has a Root")
		local p = root.CFrame.Position
		for _, s in spots do
			local sp = s.CFrame.Position
			local d = math.sqrt((sp.X - p.X) ^ 2 + (sp.Z - p.Z) ^ 2)
			if d < L.SafeRadius + 4 then
				error(("FAIL: %s at %s is %d studs from %s"):format(m:GetFullName(), tostring(p), d, s:GetFullName()))
			end
		end
	end
end
check(living >= 10, living .. " living props on the map")
