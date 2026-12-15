--!nonstrict
-- Free, session-only Auto-roll (docs/mechanics-v2.md §2). The character walks a small circle
-- inside the current zone with Humanoid:MoveTo. It only asks to move: the server still decides
-- how much snow you get, exactly like walking by hand. Any input, a jump, death, a zone change,
-- a full ball (without Auto Sell), a teleport or getting stuck turns it off.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))

local player = Players.LocalPlayer
local AutoRoll = {}
AutoRoll.active = false
AutoRoll.onChange = nil :: ((on: boolean, why: string?) -> ())?
AutoRoll.getState = nil :: (() -> any)?
AutoRoll.hasPass = nil :: ((name: string) -> boolean)?

local controls: any = nil
local function moveInput(): Vector3
	if not controls then
		local ok, pm = pcall(function()
			return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule") :: ModuleScript)
		end)
		if ok and pm then
			controls = pm:GetControls()
		end
	end
	if controls then
		local ok, v = pcall(controls.GetMoveVector, controls)
		if ok and typeof(v) == "Vector3" then
			return v
		end
	end
	return Vector3.zero
end

local function parts(): (BasePart?, Humanoid?)
	local char = player.Character
	if not char then
		return nil, nil
	end
	return char:FindFirstChild("HumanoidRootPart") :: BasePart?, char:FindFirstChildOfClass("Humanoid")
end

local function sellPads(): { BasePart }
	local list = {}
	local map = Workspace:FindFirstChild("Map")
	if map then
		for _, d in map:GetDescendants() do
			if d:IsA("BasePart") and d.Name == "SellPad" then
				table.insert(list, d)
			end
		end
	end
	return list
end

-- Why Auto-roll can't run here, or nil if it can.
local function blocked(pos: Vector3): string?
	local zone = Formulas.zoneAt(pos.Z)
	if zone < 1 then
		return "Walk into a snow zone first, then turn on Auto-roll"
	end
	local s = AutoRoll.getState and AutoRoll.getState()
	if Config.Zones[zone].PvP and s and s.PvP then
		return "Auto-roll is off while Avalanche mode is ON. Steer yourself here!"
	end
	return nil
end

local conn: RBXScriptConnection? = nil
local center = Vector3.zero
local angle = 0
local zone = 0
local lastPos = Vector3.zero
local stallFor = 0
local graceFor = 0
local reissue = 0

function AutoRoll.stop(why: string?)
	if not AutoRoll.active then
		return
	end
	AutoRoll.active = false
	if conn then
		conn:Disconnect()
		conn = nil
	end
	local hrp, hum = parts()
	if hrp and hum then
		hum:MoveTo(hrp.Position) -- cancel the pending walk target
	end
	if AutoRoll.onChange then
		AutoRoll.onChange(false, why)
	end
end

local function full(): boolean
	local s = AutoRoll.getState and AutoRoll.getState()
	if not s then
		return false
	end
	if AutoRoll.hasPass and AutoRoll.hasPass("AutoSell") then
		return false -- the server sells for you, so keep rolling
	end
	return s.Snow >= Formulas.capacity(s.Levels.Capacity)
end

local function step(dt: number)
	local hrp, hum = parts()
	if not hrp or not hum or hum.Health <= 0 then
		AutoRoll.stop()
		return
	end
	local pos = hrp.Position
	if moveInput().Magnitude > 0.15 then
		AutoRoll.stop("Auto-roll off: you took control")
		return
	end
	local state = hum:GetState()
	if hum.Jump or state == Enum.HumanoidStateType.Jumping then
		AutoRoll.stop("Auto-roll off")
		return
	end
	if Formulas.zoneAt(pos.Z) ~= zone or (pos - lastPos).Magnitude > 40 then
		AutoRoll.stop("Auto-roll off: new area")
		return
	end
	if full() then
		AutoRoll.stop("Ball full! Go sell 💰")
		return
	end
	local v = hrp.AssemblyLinearVelocity
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	graceFor -= dt
	if speed < 2 and graceFor <= 0 then
		stallFor += dt
		if stallFor > Config.AutoRoll.StallSeconds then
			AutoRoll.stop("Auto-roll off: stuck")
			return
		end
	else
		stallFor = 0
	end
	lastPos = pos

	-- Advance the target around the circle at about walking pace, a little ahead of us.
	local r = Config.AutoRoll.Radius
	angle += (math.max(hum.WalkSpeed, 8) / r) * dt
	reissue -= dt
	if reissue <= 0 then
		reissue = 0.25
		local a = angle + 0.7
		hum:MoveTo(Vector3.new(center.X + math.cos(a) * r, pos.Y, center.Z + math.sin(a) * r))
	end
end

function AutoRoll.start(): (boolean, string?)
	if AutoRoll.active then
		return true
	end
	local hrp, hum = parts()
	if not hrp or not hum or hum.Health <= 0 then
		return false, "Wait for your character to spawn"
	end
	local pos = hrp.Position
	local why = blocked(pos)
	if why then
		return false, why
	end
	if full() then
		return false, "Your ball is full! Sell first 💰"
	end
	zone = Formulas.zoneAt(pos.Z)
	local r, m = Config.AutoRoll.Radius, Config.AutoRoll.Margin
	-- Keep the whole circle inside this zone (away from both gates) and inside the side walls.
	local zMin = (zone - 1) * Config.ZoneLength + r + m
	local zMax = zone * Config.ZoneLength - r - m
	local xMax = Config.ZoneWidth / 2 - r - m
	local c = Vector3.new(math.clamp(pos.X, -xMax, xMax), pos.Y, math.clamp(pos.Z, zMin, zMax))
	-- Stay off sell pads (they'd sell every lap).
	for _, pad in sellPads() do
		local d = Vector3.new(c.X - pad.Position.X, 0, c.Z - pad.Position.Z)
		local clear = r + math.max(pad.Size.Y, pad.Size.Z) / 2 + 6 -- pads are cylinders
		if d.Magnitude < clear then
			local dir = if d.Magnitude > 0.1 then d.Unit else Vector3.new(0, 0, 1)
			c = Vector3.new(pad.Position.X, c.Y, pad.Position.Z) + dir * clear
			c = Vector3.new(math.clamp(c.X, -xMax, xMax), c.Y, math.clamp(c.Z, zMin, zMax))
		end
	end
	center = c
	-- Start on the circle at the point nearest to us.
	local off = Vector3.new(pos.X - c.X, 0, pos.Z - c.Z)
	angle = if off.Magnitude > 0.5 then math.atan2(off.Z, off.X) else 0
	lastPos = pos
	stallFor, graceFor, reissue = 0, 1.5, 0
	AutoRoll.active = true
	conn = RunService.Heartbeat:Connect(step)
	if AutoRoll.onChange then
		AutoRoll.onChange(true)
	end
	return true
end

function AutoRoll.toggle(): (boolean, string?)
	if AutoRoll.active then
		AutoRoll.stop()
		return true
	end
	return AutoRoll.start()
end

player.CharacterRemoving:Connect(function()
	AutoRoll.stop()
end)

return AutoRoll
