-- Golden Snow Egg chase: grab, slow carrier, knock loose by rolling into them, deliver at a pad,
-- melt on time, and the :05/:15/... schedule. Only the event egg ever changes hands.
-- Run from the game folder: lune run tools/test/eggchase.luau
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local function load(path, env)
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local env = { Color3 = roblox.Color3, Enum = roblox.Enum, math = math, string = string, table = table, tostring = tostring, tonumber = tonumber, setmetatable = setmetatable, pcall = pcall, type = type }
local Config = load("src/shared/Config.luau", env)
local fenv = setmetatable({ require = function() return Config end, script = { Parent = { Config = true } } }, { __index = env })
local Formulas = load("src/shared/Formulas.luau", fenv)
local function check(cond, msg)
	if not cond then
		error("FAIL: " .. msg)
	end
	print("ok  " .. msg)
end
local E = Config.EggChase
local V, CF = roblox.Vector3, roblox.CFrame

check(E.SlowMult > 0.5 and E.SlowMult < 1, "carrying slows you a bit, not a lot")
check(E.Duration < E.Every, "an egg melts before the next one lands")
check(E.Offset % 600 ~= 0, "eggs land between the hour marks (not on top of world event starts)")

local clock, now = 1000, 0
local people, saved, notes = {}, {}, {}
local function person(name, x, z)
	local attrs = {}
	local p = { Name = name, DisplayName = name, Parent = true }
	function p:GetAttribute(k) return attrs[k] end
	function p:SetAttribute(k, v) attrs[k] = v end
	p.hrp = { CFrame = CF.new(x, 3, z), Position = V.new(x, 3, z), AssemblyLinearVelocity = V.zero }
	p.Character = roblox.Instance.new("Model")
	saved[p] = { Snow = 0, Coins = 0, Rebirths = 0, Levels = {}, Zones = { ["1"] = true } }
	table.insert(people, p)
	return p
end
local speedCalls = 0
local Gameplay = {
	character = function(p) return p.Character, p.hrp, { Health = 100 } end,
	capacity = function() return 1000 end,
	hasPass = function() return false end,
	hasBall = function() return true end,
	markDirty = function() end,
	notify = function(p, t) table.insert(notes, { p, t }) end,
	applyWalkSpeed = function() speedCalls += 1 end,
	spawnCFrame = function(zone) return CF.new(0, 4, 20 + 240 * (zone - 1)) end,
}
local parent = {
	Data = { get = function(p) return saved[p] end }, Gameplay = Gameplay,
	Buddies = { bonus = function() return 0 end },
	Remotes = { Effect = { FireAllClients = function() end }, Knockback = { FireClient = function() end } },
}
local rs = roblox.Instance.new("Folder")
local shared = { Config = Config, Formulas = Formulas, Format = { short = tostring } }
local cenv = setmetatable({
	game = { GetService = function(_, name)
		if name == "Players" then
			return { GetPlayers = function() return people end }
		end
		return setmetatable({ Shared = shared }, { __index = function(_, k) return function(_, ...) return rs[k](rs, ...) end end })
	end },
	script = { Parent = parent },
	require = function(m) return m end,
	workspace = roblox.Instance.new("Folder"),
	Instance = { new = function(class)
		if class == "WeldConstraint" then -- the stand-in root isn't a real part
			return { Destroy = function() end }
		end
		return roblox.Instance.new(class)
	end }, UDim2 = roblox.UDim2, Vector3 = V, CFrame = CF, RaycastParams = {},
	os = { time = function() return now end, clock = function() return clock end },
	task = { spawn = function() end, wait = function() end },
	warn = function() end, math = math, Color3 = roblox.Color3, Enum = roblox.Enum, string = string, table = table,
}, { __index = env })
local Chase = load("src/server/EggChase.luau", cenv)
Chase.setPads({ V.new(0, 3, 200) })

-- The loop: one pass per step().
local step
cenv.task.spawn = function(f) step = f end
Chase.init()
Chase.setPads({ V.new(0, 3, 200) })
local waits = 0
cenv.task.wait = function()
	waits += 1
	if waits % 2 == 0 then
		error("stop")
	end
end
local loop = step
step = function()
	waits = 0
	pcall(loop)
end

-- Velocity: Gameplay-free check reads AssemblyLinearVelocity off the root part.
local function moveTo(p, x, z, rolling)
	p.hrp.CFrame = CF.new(x, 3, z)
	p.hrp.Position = V.new(x, 3, z)
	p.hrp.AssemblyLinearVelocity = if rolling then V.new(10, 0, 0) else V.zero
end

local a, b = person("A", 50, 50), person("B", -50, 50)
check(Chase.spawn(1), "an egg lands")
check(not Chase.spawn(1), "only one at a time")
local folder = cenv.workspace:FindFirstChild("EggChase")
local part = folder:FindFirstChild("GoldenSnowEgg")
local at = part.CFrame.Position
check(at.Z >= 0 and at.Z <= 240 and math.abs(at.X) <= 70, "it lands inside zone 1")

clock += E.DropDelay + 0.1
moveTo(a, at.X + 2, at.Z, false)
step()
check(Chase.carrier() == a and a:GetAttribute("CarryingEgg") == true and speedCalls >= 1, "touching it grabs it, and the carrier is slowed")
check(rs:GetAttribute("EggChaseCarrier") == "A", "everyone can see who has it")

-- B rolls into A right away: the grab shield protects A for a moment.
moveTo(b, at.X + 4, at.Z, true)
step()
check(Chase.carrier() == a, "a fresh grab can't be knocked loose instantly")
clock += E.GrabShield + 0.1
moveTo(b, at.X + 30, at.Z, false)
step()
check(Chase.carrier() == a, "standing far away does nothing")
moveTo(b, at.X + 4, at.Z, false)
step()
check(Chase.carrier() == a, "standing still next to the carrier does nothing (you have to roll into them)")
moveTo(b, at.X + 4, at.Z, true)
step()
check(Chase.carrier() == nil and a:GetAttribute("CarryingEgg") == nil, "rolling into the carrier knocks it loose")
check(saved[a].Coins == 0 and saved[a].Snow == 0, "the carrier loses nothing of their own")

-- Nobody can grab it for DropDelay; A can't regrab for RegrabDelay; B can.
local loose = cenv.workspace.EggChase.GoldenSnowEgg.CFrame.Position
moveTo(a, loose.X, loose.Z, false)
moveTo(b, loose.X + 1, loose.Z, false)
step()
check(Chase.carrier() == nil, "nobody grabs it in the first moment after a drop")
clock += E.DropDelay + 0.1
moveTo(b, loose.X + 30, loose.Z, false)
step()
check(Chase.carrier() == nil, "the dropper can't grab it straight back")
moveTo(b, loose.X + 1, loose.Z, false)
step()
check(Chase.carrier() == b, "someone else can")

-- Deliver at a sell pad.
moveTo(b, 0, 200, false)
step()
check(Chase.carrier() == nil and cenv.workspace.EggChase:FindFirstChild("GoldenSnowEgg") == nil, "walking it onto a sell pad delivers it")
check(saved[b].Coins == Chase.reward(b, saved[b]) and saved[b].Coins > 0, "the deliverer is paid " .. E.RewardBalls .. " balls of coins")
check(rs:GetAttribute("EggChaseZone") == 0, "the chase is over for everyone")

-- An egg nobody delivers melts.
Chase.spawn(1)
now += E.Duration + 1
step()
check(rs:GetAttribute("EggChaseZone") == 0, "an undelivered egg melts after " .. E.Duration .. "s")

-- A carrier who leaves the zone's rules (a fight) drops it where they stood.
now = 0
Chase.spawn(1)
local p2 = cenv.workspace.EggChase.GoldenSnowEgg.CFrame.Position
clock += E.DropDelay + 0.1
moveTo(a, p2.X, p2.Z, false)
clock += E.RegrabDelay
step()
check(Chase.carrier() == a, "grabbed again")
a:SetAttribute("Fight", "duel")
step()
check(Chase.carrier() == nil and a:GetAttribute("CarryingEgg") == nil, "joining a fight drops it")
a:SetAttribute("Fight", nil)
Chase.stop()

-- Schedule: :05, :15, :25... and never late on a server that just started.
now = 3600 * 700 + E.Offset - 60
cenv.task.spawn = function(f) step = f end
Chase.init()
loop = step
step = function()
	waits = 0
	pcall(loop)
end
step()
check(rs:GetAttribute("EggChaseZone") == 0, "nothing a minute before :05")
now += 61
step()
check(rs:GetAttribute("EggChaseZone") == 1, "an egg lands at :05")
Chase.stop()
now += 120
step()
check(rs:GetAttribute("EggChaseZone") == 0, "and not again until :15")
now = 3600 * 700 + E.Offset + E.Every + 3
step()
check(rs:GetAttribute("EggChaseZone") == 1, "the next one lands at :15")
print("egg chase: all passed")
