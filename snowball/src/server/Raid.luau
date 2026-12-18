--!nonstrict
-- Boss raids (Config.Raid): twice an hour, at the same moment in every server, a Raid Boss lands in
-- the zone where most players are. Everyone bumps it with a ball at least MinFill full: each bump
-- throws half your carried snow at it and counts as one hit, so new and veteran players help the
-- same. It stomps and throws back through Living's rules (snow only, never health). Beat it before
-- it escapes and everyone who hit it is paid in coins at their own sell value, plus a snow boost.
--
-- Clients read ReplicatedStorage attributes RaidZone, RaidEnd, RaidHP and RaidMax.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Format = require(ReplicatedStorage.Shared.Format)
local Data = require(script.Parent.Data)
local Gameplay = require(script.Parent.Gameplay)
local Buddies = require(script.Parent.Buddies)
local Badges = require(script.Parent.Badges)
local Remotes = require(script.Parent.Remotes)
local Living = require(script.Parent.Living)
local WorldEvent = require(script.Parent.WorldEvent)

local Raid = {}
local R = Config.Raid
local STOMP = Config.Living.Kinds["Raid Boss"]

type Boss = {
	model: Model,
	pos: Vector3,
	zone: number,
	hp: number,
	max: number,
	finish: number,
	hits: { [Player]: number },
	lastHit: { [Player]: number },
	warned: { [Player]: number },
	nextAttack: number,
	bar: Frame,
	label: TextLabel,
}
local boss: Boss? = nil
local lastSlot = -1

-- Pay for `hits` hits: HitValue full balls each, at this player's own sell value.
function Raid.reward(player: Player, data: any, hits: number, top: boolean): number
	local snow = Gameplay.capacity(data) * R.HitValue * math.min(hits, R.MaxPaidHits)
	local coins = Formulas.sellValue(snow, Gameplay.hasPass(player, "DoubleCoins"), Gameplay.hasPass(player, "VIP"), Buddies.bonus(data, "Coins"), data.Rebirths)
	if top then
		coins = math.floor(coins * R.TopBonus)
	end
	return coins
end

-- Where to land: the zone with the most players in it (ties go to the lower zone, which more
-- players have unlocked). Zone 1 when everyone is in the hub.
function Raid.pickZone(): number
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

local function publish()
	ReplicatedStorage:SetAttribute("RaidZone", if boss then boss.zone else 0)
	ReplicatedStorage:SetAttribute("RaidEnd", if boss then boss.finish else 0)
	ReplicatedStorage:SetAttribute("RaidHP", if boss then boss.hp else 0)
	ReplicatedStorage:SetAttribute("RaidMax", if boss then boss.max else 0)
	if boss then
		boss.bar.Size = UDim2.fromScale(math.clamp(boss.hp / boss.max, 0, 1), 1)
		boss.label.Text = "RAID BOSS  " .. boss.hp .. " / " .. boss.max
	end
end

local function notifyAll(text: string, kind: string)
	for _, player in Players:GetPlayers() do
		Gameplay.notify(player, text, kind)
	end
end

-- A giant snowman built from parts, rooted on the ground like the map's mini-bosses
-- (an invisible "Root" at its feet; parts named "Arm" swing in the client animations).
local function build(ground: Vector3): (Model, Frame, TextLabel)
	local model = Instance.new("Model")
	model.Name = "Raid Boss"
	model:SetAttribute("Req", 0)
	local function part(name, shape, size, offset, color, material)
		local p = Instance.new("Part")
		p.Name = name
		p.Shape = shape
		p.Size = size
		p.CFrame = CFrame.new(ground + offset)
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CastShadow = true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = model
		return p
	end
	local white = Color3.fromRGB(240, 248, 255)
	local root = part("Root", Enum.PartType.Block, Vector3.new(2, 1, 2), Vector3.new(0, 0.5, 0), white)
	root.Transparency = 1
	model.PrimaryPart = root
	part("Body", Enum.PartType.Ball, Vector3.new(18, 18, 18), Vector3.new(0, 9, 0), white)
	part("Chest", Enum.PartType.Ball, Vector3.new(13, 13, 13), Vector3.new(0, 22, 0), white)
	local head = part("Head", Enum.PartType.Ball, Vector3.new(9.5, 9.5, 9.5), Vector3.new(0, 32, 0), white)
	part("Eye", Enum.PartType.Ball, Vector3.new(1.8, 1.8, 1.8), Vector3.new(-1.9, 33, -4.2), Color3.fromRGB(255, 60, 60), Enum.Material.Neon)
	part("Eye", Enum.PartType.Ball, Vector3.new(1.8, 1.8, 1.8), Vector3.new(1.9, 33, -4.2), Color3.fromRGB(255, 60, 60), Enum.Material.Neon)
	part("Nose", Enum.PartType.Block, Vector3.new(1.2, 1.2, 3.5), Vector3.new(0, 31.5, -5.6), Color3.fromRGB(255, 140, 40))
	part("Brim", Enum.PartType.Cylinder, Vector3.new(0.8, 12, 12), Vector3.new(0, 36.5, 0), Color3.fromRGB(35, 35, 45)).CFrame = CFrame.new(ground + Vector3.new(0, 36.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
	part("Hat", Enum.PartType.Cylinder, Vector3.new(7, 8, 8), Vector3.new(0, 40, 0), Color3.fromRGB(35, 35, 45)).CFrame = CFrame.new(ground + Vector3.new(0, 40, 0)) * CFrame.Angles(0, 0, math.rad(90))
	part("Crown", Enum.PartType.Block, Vector3.new(8.4, 1.2, 8.4), Vector3.new(0, 38, 0), R.Color, Enum.Material.Neon)
	for _, side in { -1, 1 } do
		local arm = part("Arm", Enum.PartType.Block, Vector3.new(12, 1.4, 1.4), Vector3.new(side * 11.5, 24, 0), Color3.fromRGB(110, 70, 40), Enum.Material.Wood)
		arm.CFrame = CFrame.new(ground + Vector3.new(side * 11.5, 24, 0)) * CFrame.Angles(0, 0, math.rad(side * 25))
	end

	local gui = Instance.new("BillboardGui")
	gui.Name = "RaidBar"
	gui.Size = UDim2.fromOffset(260, 52)
	gui.StudsOffset = Vector3.new(0, 14, 0)
	gui.MaxDistance = 400
	gui.LightInfluence = 0
	gui.Adornee = head
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(25, 30, 50)
	bg.BorderSizePixel = 0
	Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 12)
	local stroke = Instance.new("UIStroke", bg)
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(15, 20, 35)
	bg.Parent = gui
	local bar = Instance.new("Frame")
	bar.Size = UDim2.fromScale(1, 1)
	bar.BackgroundColor3 = R.Color
	bar.BorderSizePixel = 0
	Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 12)
	bar.Parent = bg
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Text = "RAID BOSS"
	label.ZIndex = 2
	label.Parent = bg
	gui.Parent = head
	return model, bar, label
end

local function despawn(delay: number?)
	local b = boss
	if not b then
		return
	end
	boss = nil
	Living.forget(b)
	publish()
	task.delay(delay or 0, function()
		b.model:Destroy()
	end)
end

-- Land a Raid Boss now. zone = nil picks the busiest zone. False if one is already up.
function Raid.spawn(zone: number?): boolean
	if boss then
		return false
	end
	zone = math.clamp(math.floor(zone or Raid.pickZone()), 1, Formulas.builtZones)
	local at = Gameplay.spawnCFrame(zone).Position + Vector3.new(0, 0, R.Distance)
	-- Stand on the zone's ground (the spawn pad sits a little above it in some zones).
	local ground = Vector3.new(at.X, at.Y - 4, at.Z)
	local map = workspace:FindFirstChild("Map")
	if map then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { map:FindFirstChild("Environment") or map }
		local hit = workspace:Raycast(at + Vector3.new(0, 40, 0), Vector3.new(0, -120, 0), params)
		if hit and math.abs(hit.Position.Y - ground.Y) < 12 then -- not a tree top or a cliff
			ground = hit.Position
		end
	end
	local model, bar, label = build(ground)
	local folder = workspace:FindFirstChild("Raid") or Instance.new("Folder")
	folder.Name = "Raid"
	folder.Parent = workspace
	model.Parent = folder
	local hp = math.max(R.MinHits, R.HitsPerPlayer * #Players:GetPlayers())
	boss = {
		model = model,
		pos = ground,
		zone = zone,
		hp = hp,
		max = hp,
		finish = os.time() + R.Duration,
		hits = {},
		lastHit = {},
		warned = {},
		nextAttack = os.clock() + 3,
		bar = bar,
		label = label,
	}
	publish()
	local name = Config.Zones[zone].Name
	notifyAll("A RAID BOSS landed in " .. name .. "! Bump it with a ball at least " .. math.floor(R.MinFill * 100) .. "% full. Tap the red bar at the top to go there.", "event")
	return true
end

local function defeat()
	local b = boss :: Boss
	local top, topN = nil, 0
	local helpers = 0
	for player, n in b.hits do
		helpers += 1
		if n > topN then
			top, topN = player, n
		end
	end
	for player, n in b.hits do
		local data = Data.get(player)
		if data and player.Parent then
			local isTop = player == top and helpers > 1
			local coins = Raid.reward(player, data, n, isTop)
			data.Coins += coins
			Gameplay.addBoost(data, R.BoostMinutes)
			Gameplay.markDirty(player)
			Badges.award(player, "RaidWin")
			Gameplay.notify(player, ("Raid Boss defeated! You hit it %d times: +%s coins and %d min 2x snow!%s"):format(
				n, Format.short(coins), R.BoostMinutes, if isTop then " Top hitter bonus!" else ""), "good")
		end
	end
	Remotes.Effect:FireAllClients("raidDown", nil, b.model)
	for _, player in Players:GetPlayers() do
		if not b.hits[player] then
			Gameplay.notify(player, "The Raid Boss was defeated! Join the next one for coins and a snow boost.", "info")
		end
	end
	despawn(2.5)
end

local function bump(player: Player, hrp: BasePart)
	local b = boss :: Boss
	local now = os.clock()
	if now - (b.lastHit[player] or 0) < R.HitCooldown then
		return
	end
	b.lastHit[player] = now
	local push = (hrp.Position - b.pos) * Vector3.new(1, 0, 1)
	push = if push.Magnitude > 0.1 then push.Unit else Vector3.new(0, 0, -1)
	Remotes.Knockback:FireClient(player, push * 45 + Vector3.new(0, 22, 0), "bump")
	local data = Data.get(player)
	if not data then
		return
	end
	local cap = Gameplay.capacity(data)
	if data.Snow < cap * R.MinFill then
		if now - (b.warned[player] or 0) > 4 then
			b.warned[player] = now
			Gameplay.notify(player, "Fill your ball to " .. math.floor(R.MinFill * 100) .. "% to hit the Raid Boss!", "warn")
		end
		return
	end
	data.Snow -= data.Snow * R.SnowCost
	Gameplay.refreshBall(player)
	Gameplay.markDirty(player)
	b.hits[player] = (b.hits[player] or 0) + 1
	b.hp -= 1
	Remotes.Effect:FireAllClients("livingBump", player, b.model, hrp.Position)
	publish()
	if b.hp <= 0 then
		defeat()
	end
end

local function step()
	local b = boss
	if not b then
		local t = os.time() - R.Offset
		local slot = math.floor(t / R.Every)
		if slot ~= lastSlot and t % R.Every < 30 and #Players:GetPlayers() > 0 then
			lastSlot = slot
			Raid.spawn()
		end
		return
	end
	if os.time() >= b.finish then
		notifyAll("The Raid Boss escaped! The next one lands at :20 or :50.", "info")
		despawn(0)
		return
	end
	local targets = {}
	for _, player in Players:GetPlayers() do
		local data = Data.get(player)
		local _, hrp, hum = Gameplay.character(player)
		if data and hrp and hum and hum.Health > 0 and player:GetAttribute("Fight") == nil and data.Zones[tostring(b.zone)] then
			local d = (hrp.Position - b.pos) * Vector3.new(1, 0, 1)
			if d.Magnitude < R.HitRadius and math.abs(hrp.Position.Y - b.pos.Y) < 30 and Gameplay.hasBall(player) then
				bump(player, hrp)
				if not boss then
					return
				end
			end
			if d.Magnitude < R.AttackRange then
				table.insert(targets, { player = player, dist = d.Magnitude })
			end
		end
	end
	if #targets > 0 and os.clock() >= b.nextAttack then
		local pick = targets[math.random(1, #targets)]
		-- Close players get stomped (jump!), far ones get a snowball (keep moving!).
		local kind = if pick.dist < STOMP.Splash * 1.2 then STOMP else R.Throw
		Living.strike(b, kind, pick.player)
		b.nextAttack = os.clock() + kind.WindUp + R.AttackEvery / WorldEvent.mult("LivingRate")
	end
end

function Raid.active(): boolean
	return boss ~= nil
end

function Raid.stop()
	if boss then
		notifyAll("The Raid Boss left.", "info")
		despawn(0)
	end
end

function Raid.init()
	lastSlot = math.floor((os.time() - R.Offset) / R.Every) -- don't land late on a server that just started
	publish()
	Players.PlayerRemoving:Connect(function(player)
		if boss then
			boss.lastHit[player] = nil
			boss.warned[player] = nil
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.1)
			local ok, err = pcall(step)
			if not ok then
				warn("[Raid] " .. tostring(err))
			end
		end
	end)
end

return Raid
