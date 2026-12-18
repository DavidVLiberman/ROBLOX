--!nonstrict
-- The Golden Snow Egg chase (Config.EggChase): our friendly take on "steal" games.
-- Every 10 minutes, at the same moment in every server, a Golden Snow Egg lands in the busiest zone.
-- Touch it to grab it; the carrier glows and walks slower. Carry it to any sell pad to keep it.
-- Anyone who rolls into the carrier knocks it loose for everyone to grab again. Kid-safe: only this
-- event egg can change hands. Nobody ever loses anything they own or bought.
--
-- Clients read ReplicatedStorage attributes EggChaseZone, EggChaseEnd and EggChaseCarrier.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Format = require(ReplicatedStorage.Shared.Format)
local Data = require(script.Parent.Data)
local Gameplay = require(script.Parent.Gameplay)
local Buddies = require(script.Parent.Buddies)
local Remotes = require(script.Parent.Remotes)

local EggChase = {}
local E = Config.EggChase

type Egg = {
	part: BasePart,
	zone: number,
	finish: number,
	carrier: Player?,
	weld: WeldConstraint?,
	glow: Highlight?,
	grabbedAt: number,
	droppedAt: number,
	dropper: Player?,
	lastPos: Vector3,
}
local egg: Egg? = nil
local lastSlot = -1
local pads: { Vector3 } = {}

-- Set by Main once the egg system exists: give the deliverer an egg instead of coins.
EggChase.grantPrize = nil :: ((player: Player, data: any) -> string?)?

function EggChase.reward(player: Player, data: any): number
	local snow = Gameplay.capacity(data) * E.RewardBalls
	return Formulas.sellValue(snow, Gameplay.hasPass(player, "DoubleCoins"), Gameplay.hasPass(player, "VIP"), Buddies.bonus(data, "Coins"), data.Rebirths)
end

local function publish()
	ReplicatedStorage:SetAttribute("EggChaseZone", if egg then egg.zone else 0)
	ReplicatedStorage:SetAttribute("EggChaseEnd", if egg then egg.finish else 0)
	ReplicatedStorage:SetAttribute("EggChaseCarrier", if egg and egg.carrier then egg.carrier.DisplayName else "")
end

local function notifyAll(text: string, kind: string)
	for _, player in Players:GetPlayers() do
		Gameplay.notify(player, text, kind)
	end
end

-- The busiest zone (same rule as raids): ties go to the lower zone, zone 1 if everyone's in the hub.
function EggChase.pickZone(): number
	local count = {}
	for _, player in Players:GetPlayers() do
		local _, hrp = Gameplay.character(player)
		if hrp then
			local z = Formulas.zoneAt(hrp.Position.Z)
			if z >= 1 then
				count[z] = (count[z] or 0) + 1
			end
		end
	end
	local best, bestN = 1, 0
	for z, n in count do
		if n > bestN or (n == bestN and z < best) then
			best, bestN = z, n
		end
	end
	return best
end

local function groundAt(pos: Vector3): Vector3
	local map = workspace:FindFirstChild("Map")
	if map then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { map:FindFirstChild("Environment") or map }
		local hit = workspace:Raycast(pos + Vector3.new(0, 40, 0), Vector3.new(0, -120, 0), params)
		if hit and math.abs(hit.Position.Y - pos.Y) < 14 then
			return hit.Position
		end
	end
	return pos
end

local function makeEgg(at: Vector3): BasePart
	local part = Instance.new("Part")
	part.Name = "GoldenSnowEgg"
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(3, 3.8, 3)
	part.Color = E.Color
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Massless = true
	part.CFrame = CFrame.new(at + Vector3.new(0, 2.2, 0))
	local light = Instance.new("PointLight")
	light.Color = E.Color
	light.Range = 14
	light.Brightness = 2
	light.Parent = part
	-- A tall glowing pillar so it can be seen from across the zone (only while it's on the ground).
	local pillar = Instance.new("Part")
	pillar.Name = "Pillar"
	pillar.Shape = Enum.PartType.Cylinder
	pillar.Size = Vector3.new(80, 2.4, 2.4)
	pillar.CFrame = CFrame.new(at + Vector3.new(0, 40, 0)) * CFrame.Angles(0, 0, math.rad(90))
	pillar.Color = E.Color
	pillar.Material = Enum.Material.Neon
	pillar.Transparency = 0.55
	pillar.Anchored = true
	pillar.CanCollide = false
	pillar.CanQuery = false
	pillar.CastShadow = false
	pillar.Parent = part
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 40)
	gui.StudsOffset = Vector3.new(0, 4, 0)
	gui.MaxDistance = 250
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = E.Color
	label.TextStrokeTransparency = 0
	label.Text = "GOLDEN SNOW EGG"
	label.Parent = gui
	gui.Parent = part
	return part
end

local function setPillar(visible: boolean)
	local pillar = egg and egg.part:FindFirstChild("Pillar") :: BasePart?
	if pillar then
		pillar.Transparency = if visible then 0.55 else 1
	end
end

local function clearCarrier()
	local e = egg :: Egg
	local carrier = e.carrier
	if e.weld then
		e.weld:Destroy()
		e.weld = nil
	end
	if e.glow then
		e.glow:Destroy()
		e.glow = nil
	end
	e.carrier = nil
	if carrier then
		carrier:SetAttribute("CarryingEgg", nil)
		Gameplay.applyWalkSpeed(carrier)
	end
end

-- Put it back on the ground at pos (knocked loose, or the carrier left).
local function drop(pos: Vector3)
	local e = egg :: Egg
	e.dropper = e.carrier
	clearCarrier()
	local at = groundAt(pos)
	e.part.Anchored = true
	e.part.CFrame = CFrame.new(at + Vector3.new(0, 2.2, 0))
	local pillar = e.part:FindFirstChild("Pillar") :: BasePart?
	if pillar then
		pillar.CFrame = CFrame.new(at + Vector3.new(0, 40, 0)) * CFrame.Angles(0, 0, math.rad(90))
	end
	setPillar(true)
	e.lastPos = at
	e.droppedAt = os.clock()
	publish()
end

local function grab(player: Player, hrp: BasePart)
	local e = egg :: Egg
	e.carrier = player
	e.grabbedAt = os.clock()
	e.part.Anchored = false
	e.part.CFrame = hrp.CFrame + Vector3.new(0, 4.5, 0)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hrp
	weld.Part1 = e.part
	weld.Parent = e.part
	e.weld = weld
	local char = player.Character
	if char then
		local glow = Instance.new("Highlight")
		glow.FillColor = E.Color
		glow.OutlineColor = Color3.new(1, 1, 1)
		glow.FillTransparency = 0.6
		glow.Parent = char
		e.glow = glow
	end
	setPillar(false)
	player:SetAttribute("CarryingEgg", true)
	Gameplay.applyWalkSpeed(player)
	publish()
	Gameplay.notify(player, "You grabbed the Golden Snow Egg! Carry it to a sell pad. Others can knock it loose!", "event")
	for _, other in Players:GetPlayers() do
		if other ~= player then
			Gameplay.notify(other, player.DisplayName .. " grabbed the Golden Snow Egg! Roll into them to knock it loose!", "info")
		end
	end
end

local function remove()
	local e = egg
	if not e then
		return
	end
	clearCarrier()
	e.part:Destroy()
	egg = nil
	publish()
end

local function deliver(player: Player)
	local data = Data.get(player)
	remove()
	if not data then
		return
	end
	local prize = EggChase.grantPrize and EggChase.grantPrize(player, data)
	if not prize then
		local coins = EggChase.reward(player, data)
		data.Coins += coins
		prize = "+" .. Format.short(coins) .. " coins"
	end
	Gameplay.markDirty(player)
	Gameplay.notify(player, "You delivered the Golden Snow Egg! " .. prize, "good")
	for _, other in Players:GetPlayers() do
		if other ~= player then
			Gameplay.notify(other, player.DisplayName .. " delivered the Golden Snow Egg! Next one in a few minutes.", "info")
		end
	end
end

-- Land a Golden Snow Egg now (zone = nil picks the busiest zone). False if one is already out.
function EggChase.spawn(zone: number?): boolean
	if egg then
		return false
	end
	zone = math.clamp(math.floor(zone or EggChase.pickZone()), 1, Formulas.builtZones)
	local start = (zone - 1) * Config.ZoneLength
	local guess = Vector3.new(math.random(-70, 70), Gameplay.spawnCFrame(zone).Position.Y - 4, start + math.random(60, Config.ZoneLength - 40))
	local at = groundAt(guess)
	local part = makeEgg(at)
	local folder = workspace:FindFirstChild("EggChase") or Instance.new("Folder")
	folder.Name = "EggChase"
	folder.Parent = workspace
	part.Parent = folder
	egg = { part = part, zone = zone, finish = os.time() + E.Duration, grabbedAt = 0, droppedAt = os.clock(), lastPos = at }
	publish()
	notifyAll("A GOLDEN SNOW EGG landed in " .. Config.Zones[zone].Name .. "! Grab it and carry it to a sell pad. Tap the gold bar at the top to go there.", "event")
	return true
end

function EggChase.stop()
	remove()
end

function EggChase.carrier(): Player?
	return if egg then egg.carrier else nil
end

local function onPad(pos: Vector3): boolean
	for _, p in pads do
		local dx, dz = p.X - pos.X, p.Z - pos.Z
		if dx * dx + dz * dz < 64 and math.abs(p.Y - pos.Y) < 12 then
			return true
		end
	end
	return false
end

local function canPlay(player: Player, zone: number): (boolean, BasePart?)
	local data = Data.get(player)
	local _, hrp, hum = Gameplay.character(player)
	if not data or not hrp or not hum or hum.Health <= 0 or player:GetAttribute("Fight") ~= nil then
		return false, nil
	end
	return data.Zones[tostring(zone)] == true, hrp
end

local function step()
	local e = egg
	if not e then
		local t = os.time() - E.Offset
		local slot = math.floor(t / E.Every)
		if slot ~= lastSlot and t % E.Every < 30 and #Players:GetPlayers() > 0 then
			lastSlot = slot
			EggChase.spawn()
		end
		return
	end
	if os.time() >= e.finish then
		notifyAll("The Golden Snow Egg melted! Another one lands in a few minutes.", "info")
		remove()
		return
	end
	local now = os.clock()
	local carrier = e.carrier
	if carrier then
		local ok, hrp = canPlay(carrier, e.zone)
		if not carrier.Parent or not hrp or not ok then
			drop(e.lastPos) -- left, reset or went into a fight: it falls where they last stood
			return
		end
		e.lastPos = hrp.Position
		if onPad(hrp.Position) then
			deliver(carrier)
			return
		end
		if now - e.grabbedAt < E.GrabShield then
			return
		end
		-- Anyone rolling into the carrier knocks it loose.
		for _, player in Players:GetPlayers() do
			if player ~= carrier and Gameplay.hasBall(player) then
				local ok2, other = canPlay(player, e.zone)
				if ok2 and other then
					local d = (other.Position - hrp.Position) * Vector3.new(1, 0, 1)
					local v = other.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
					if d.Magnitude < E.BumpRadius and v.Magnitude > Config.MinRollSpeed then
						local away = if d.Magnitude > 0.1 then -d.Unit else Vector3.new(0, 0, 1)
						Remotes.Knockback:FireClient(carrier, away * 40 + Vector3.new(0, 20, 0), "bump")
						drop(hrp.Position + away * 6)
						Gameplay.notify(carrier, player.DisplayName .. " knocked the egg loose! Grab it back!", "warn")
						Gameplay.notify(player, "You knocked the Golden Snow Egg loose! Grab it!", "good")
						return
					end
				end
			end
		end
		return
	end
	-- On the ground: the first player to touch it takes it.
	if now - e.droppedAt < E.DropDelay then
		return
	end
	for _, player in Players:GetPlayers() do
		if not (player == e.dropper and now - e.droppedAt < E.RegrabDelay) then
			local ok, hrp = canPlay(player, e.zone)
			if ok and hrp then
				local d = (hrp.Position - e.lastPos) * Vector3.new(1, 0, 1)
				if d.Magnitude < E.GrabRadius and math.abs(hrp.Position.Y - e.lastPos.Y) < 10 then
					grab(player, hrp)
					return
				end
			end
		end
	end
end

function EggChase.init()
	local map = workspace:FindFirstChild("Map")
	if map then
		for _, d in map:GetDescendants() do
			if d:IsA("BasePart") and d.Name == "SellPad" then
				table.insert(pads, d.Position)
			end
		end
	end
	lastSlot = math.floor((os.time() - E.Offset) / E.Every) -- don't land late on a server that just started
	publish()
	task.spawn(function()
		while true do
			task.wait(0.1)
			local ok, err = pcall(step)
			if not ok then
				warn("[EggChase] " .. tostring(err))
			end
		end
	end)
end

-- For tests: where sell pads are.
function EggChase.setPads(list: { Vector3 })
	pads = list
end

return EggChase
