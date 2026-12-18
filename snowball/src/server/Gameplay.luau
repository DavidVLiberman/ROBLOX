--!nonstrict
-- Core loop: snowballs, rolling, selling, smashing props, avalanche (PvP) and zone gates.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Format = require(Shared.Format)
local Data = require(script.Parent.Data)
local Buddies = require(script.Parent.Buddies)
local Quests = require(script.Parent.Quests)
local Badges = require(script.Parent.Badges)
local Remotes = require(script.Parent.Remotes)
local Event = require(script.Parent.Event)
local WorldEvent = require(script.Parent.WorldEvent)

local Gameplay = {}

type Ball = { part: Part, weld: Weld, diameter: number, rootToGround: number }
type Prop = {
	model: Model,
	pos: Vector3,
	radius: number,
	req: number,
	zone: number,
}

local balls: { [Player]: Ball } = {}
local dirty: { [Player]: boolean } = {}
local lastSell: { [Player]: number } = {}
local protectedUntil: { [Player]: number } = {}
-- Props are crushed per player (audit B5): one huge ball can't empty a zone for everyone else.
-- Only the smasher's client hides the prop; everyone else just sees the burst.
local crushedBy: { [Player]: { [Prop]: number } } = {}
local ballHidden: { [Player]: boolean } = {}
local warned: { [Player]: { [any]: number } } = {}
local gateWarned: { [Player]: number } = {}
local stillFor: { [Player]: number } = {} -- Lava Snow: seconds standing still with snow
local props: { Prop } = {}
local sellPads: { { pos: Vector3, radius: number } } = {}

local ballFolder = Instance.new("Folder")
ballFolder.Name = "Snowballs"
ballFolder.Parent = workspace

local function map(): Instance
	return workspace:WaitForChild("Map")
end

local function hasPass(player: Player, name: string): boolean
	return player:GetAttribute("Pass_" .. name) == true
end
Gameplay.hasPass = hasPass

function Gameplay.markDirty(player: Player)
	dirty[player] = true
end

function Gameplay.notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind or "info")
end

function Gameplay.capacity(data: any): number
	return Formulas.capacity(data.Levels.Capacity)
end

function Gameplay.isBoosted(data: any): boolean
	return (data.BoostEnds or 0) > os.time()
end

function Gameplay.addBoost(data: any, minutes: number)
	data.BoostEnds = math.max(data.BoostEnds or 0, os.time()) + math.floor(minutes * 60)
end

function Gameplay.friendMult(player: Player): number
	local n = math.min(player:GetAttribute("FriendsHere") or 0, Config.Friends.MaxFriends)
	return 1 + n * Config.Friends.BoostPerFriend
end

function Gameplay.battlePower(data: any): number
	return Formulas.battlePower(math.clamp(data.Snow, 0, Gameplay.capacity(data)), data.Rebirths, Buddies.bonus(data, "Battle"))
end

function Gameplay.rate(player: Player, data: any, zone: number): number
	local bonus = 1 + Buddies.bonus(data, "Snow") / 100
	if data.BestSell == 0 then
		bonus *= Config.FirstFillBoost
	end
	if data.PvP and Config.Zones[zone] and Config.Zones[zone].PvP then
		bonus *= 1 + Config.PvP.OptInBonus
	end
	local holiday = Formulas.eventAt(os.time())
	if holiday then
		bonus *= holiday.SnowMult
	end
	bonus *= WorldEvent.mult("Snow") -- Double Snow, Lava Snow...
	return bonus * Gameplay.friendMult(player) * Formulas.rollRate(
		data.Levels.Power,
		zone,
		data.Rebirths,
		hasPass(player, "DoubleSnow"),
		Gameplay.isBoosted(data),
		Event.active()
	)
end

local function character(player: Player): (Model?, BasePart?, Humanoid?)
	local char = player.Character
	if not char then
		return nil, nil, nil
	end
	local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char:FindFirstChildOfClass("Humanoid")
	return char, hrp, hum
end

function Gameplay.applyWalkSpeed(player: Player)
	local data = Data.get(player)
	local _, _, hum = character(player)
	if data and hum then
		-- Purchases and Buddy changes can land mid-round: keep a countdown freeze, and never
		-- let speed boosts into duels or fights (same speed for everyone).
		if player:GetAttribute("FightFrozen") then
			hum.WalkSpeed = 0
			return
		elseif player:GetAttribute("Fight") ~= nil then
			hum.WalkSpeed = Config.Combat.WalkSpeed
			return
		end
		hum.WalkSpeed = Formulas.walkSpeed(data.Levels.Speed, hasPass(player, "Speed")) + Buddies.bonus(data, "Speed")
		if player:GetAttribute("CarryingEgg") then -- the Golden Snow Egg is heavy
			hum.WalkSpeed *= Config.EggChase.SlowMult
		end
	end
end

local function skinById(id: string): any
	for _, s in Config.Skins do
		if s.Id == id then
			return s
		end
	end
	return Config.Skins[1]
end

function Gameplay.applySkin(player: Player)
	local data = Data.get(player)
	local b = balls[player]
	if not data or not b then
		return
	end
	local skin = skinById(data.Skin)
	b.part.Color = skin.Color
	b.part.Material = skin.Material
	b.part.MaterialVariant = ""
	b.part.Transparency = if skin.Id == "Frost" then 0.15 else 0
	b.part:SetAttribute("Skin", skin.Id)
end

local function updateBall(player: Player, force: boolean?)
	local b = balls[player]
	local data = Data.get(player)
	if not b or not data then
		return
	end
	local d = Formulas.diameter(data.Snow)
	if force or math.abs(d - b.diameter) > 0.08 then
		b.diameter = d
		b.part.Size = Vector3.new(d, d, d)
		b.weld.C0 = CFrame.new(0, d / 2 - b.rootToGround, -(d / 2 + 1.2))
		b.part:SetAttribute("Diameter", d)
	end
end

local function removeBall(player: Player)
	local b = balls[player]
	if b then
		b.part:Destroy()
		balls[player] = nil
	end
end

local function makeBall(player: Player, char: Model)
	removeBall(player)
	local hrp = char:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
	if not hrp or not hum or not Data.get(player) or player.Character ~= char or ballHidden[player] then
		return
	end
	removeBall(player) -- another makeBall may have finished while we waited

	local part = Instance.new("Part")
	part.Name = player.Name
	part.Shape = Enum.PartType.Ball
	part.Massless = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = Vector3.new(3, 3, 3)
	part.CFrame = hrp.CFrame
	part:SetAttribute("Owner", player.UserId)
	local weld = Instance.new("Weld")
	weld.Name = "BallWeld"
	weld.Part0 = hrp
	weld.Part1 = part
	weld.Parent = part
	part.Parent = ballFolder
	balls[player] = { part = part, weld = weld, diameter = 0, rootToGround = hum.HipHeight + hrp.Size.Y / 2 }
	Gameplay.applySkin(player)
	updateBall(player, true)
	Gameplay.applyWalkSpeed(player)
	protectedUntil[player] = os.clock() + Config.PvP.SpawnShield
end

function Gameplay.spawnCFrame(zone: number): CFrame
	local spawns = map():FindFirstChild("Spawns")
	local name = if zone <= 0 then "Hub" else "Zone" .. zone
	local p = spawns and spawns:FindFirstChild(name) :: BasePart?
	if p then
		return p.CFrame + Vector3.new(0, 4, 0)
	end
	return CFrame.new(0, 6, -90)
end

function Gameplay.shield(player: Player)
	protectedUntil[player] = math.max(protectedUntil[player] or 0, os.clock() + Config.PvP.SpawnShield)
end

function Gameplay.teleport(player: Player, zone: number)
	local char = player.Character
	if char then
		char:PivotTo(Gameplay.spawnCFrame(zone))
		Gameplay.shield(player)
	end
end

local function inSafeStrip(z: number): boolean
	return z >= 0 and z % Config.ZoneLength < Config.PvP.SafeStrip
end

local function trainBuddies(player, data, amount)
	local message = Buddies.train(player, data, amount)
	if message then
		Gameplay.applyWalkSpeed(player)
		Gameplay.notify(player, "Level up! " .. message, "good")
	end
end

function Gameplay.sell(player: Player): boolean
	local data = Data.get(player)
	if not data or data.Snow < 1 then
		return false
	end
	local now = os.clock()
	if now - (lastSell[player] or 0) < 0.6 then
		return false
	end
	lastSell[player] = now
	local fullish = data.Snow >= Gameplay.capacity(data) * 0.5
	local coins = Formulas.sellValue(data.Snow, hasPass(player, "DoubleCoins"), hasPass(player, "VIP"), Buddies.bonus(data, "Coins"), data.Rebirths)
	coins = math.floor(coins * WorldEvent.mult("Coins")) -- Rainbow Snow
	data.Coins += coins
	data.BestSell = math.max(data.BestSell, coins)
	data.Snow = 0
	updateBall(player)
	Gameplay.markDirty(player)
	if fullish then -- only real sells (half a ball or more) feed the Giant Snowman
		trainBuddies(player, data, 2)
		Event.add(Config.Snowman.SellPoints, player)
		if Quests.add(data, "Sell", 1) then
			Gameplay.notify(player, "Quest done! Claim it in Rewards", "good")
		end
	end
	local _, hrp = character(player)
	Remotes.Effect:FireAllClients("sell", player, coins, hrp and hrp.Position)
	if data.Tutorial < 2 then
		data.Tutorial = 2
	end
	return true
end

local function addSnow(player: Player, data: any, amount: number): number
	local cap = Gameplay.capacity(data)
	local before = data.Snow
	data.Snow = math.min(cap, data.Snow + amount)
	local added = data.Snow - before
	if added > 0 then
		data.TotalSnow += added
		Gameplay.markDirty(player)
	end
	return added
end
Gameplay.addSnow = addSnow

local function smash(player: Player, data: any, prop: Prop)
	local mine = crushedBy[player]
	if not mine then
		return
	end
	local deadline = os.clock() + Config.PropRespawn
	mine[prop] = deadline
	Remotes.Effect:FireClient(player, "crush", nil, prop.model, true)
	local reward = prop.req * Config.PropRewardFraction * Formulas.rebirthMult(data.Rebirths)
	if hasPass(player, "DoubleSnow") then
		reward *= 2
	end
	if Config.Living.Kinds[prop.model.Name] then
		reward *= Config.Living.RewardMult * WorldEvent.mult("LivingReward") -- they fight back, so they pay more
	end
	local smashMult = WorldEvent.mult("Smash") -- Golden Snow
	reward *= Gameplay.friendMult(player) * smashMult
	-- One smash adds at most Config.SmashCap of a full ball, so chaining big props can't fill a
	-- ball in a few bumps (docs/research-grind-pacing.md: the main reason 30M took 30 minutes).
	reward = math.min(reward, Gameplay.capacity(data) * Config.SmashCap * smashMult)
	local added = addSnow(player, data, reward)
	data.Smashed += 1
	trainBuddies(player, data, 1)
	Badges.award(player, "FirstSmash")
	if Quests.add(data, "Smash", 1) then
		Gameplay.notify(player, "Quest done! Claim it in Rewards", "good")
	end
	Gameplay.markDirty(player) -- Full-ball smashes still count (Smashed, quests, Buddy XP).
	Event.add(Config.Snowman.SmashPoints, player)
	-- popup shows what actually went into the ball (0 when it's full)
	Remotes.Effect:FireAllClients("smash", player, prop.pos, prop.radius, math.floor(added))
	task.delay(Config.PropRespawn, function()
		if crushedBy[player] == mine and mine[prop] == deadline and player.Parent then
			mine[prop] = nil
			Remotes.Effect:FireClient(player, "crush", nil, prop.model, false)
			Remotes.Effect:FireClient(player, "respawn", nil, prop.pos, prop.radius)
		end
	end)
end

local function checkProps(player: Player, data: any, zone: number)
	local b = balls[player]
	if not b then
		return
	end
	local center = b.part.Position
	local r = b.diameter / 2
	local now = os.clock()
	local mine = crushedBy[player] or {}
	for _, prop in props do
		if (mine[prop] or 0) <= now and prop.zone == zone and data.Zones[tostring(zone)] then
			local dx = prop.pos.X - center.X
			local dz = prop.pos.Z - center.Z
			local reach = r + prop.radius * 0.55
			if dx * dx + dz * dz < reach * reach then
				if data.Snow >= prop.req then
					smash(player, data, prop)
				else
					if Config.Living.Kinds[prop.model.Name] and Gameplay.onLivingBump then
						Gameplay.onLivingBump(player, prop)
					end
					local w = warned[player]
					if w and now - (w[prop] or 0) > 4 then
						w[prop] = now
						Gameplay.notify(player, "Need " .. Format.short(prop.req) .. " snow in your ball to smash that!", "warn")
					end
				end
			end
		end
	end
end

local function checkAvalanche(attacker: Player, data: any, zone: number)
	if not data.PvP or not Config.Zones[zone] or not Config.Zones[zone].PvP or data.Snow <= 0 then
		return
	end
	local b = balls[attacker]
	if not b then
		return
	end
	local center = b.part.Position
	local _, root = character(attacker)
	-- A protected player cannot use a large ball to reach out of a safe strip.
	if not root or inSafeStrip(root.Position.Z) or inSafeStrip(center.Z)
		or Formulas.zoneAt(center.Z) ~= zone or (protectedUntil[attacker] or 0) >= os.clock() then
		return
	end
	local r = b.diameter / 2
	local now = os.clock()
	for victim, vb in balls do
		if victim ~= attacker and (protectedUntil[victim] or 0) < now then
			local vdata = Data.get(victim)
			local _, vhrp = character(victim)
			if vdata and vdata.PvP and vhrp and vdata.Snow > 0 and data.Snow >= vdata.Snow * Config.PvP.SizeRatio then
				local vzone = Formulas.zoneAt(vhrp.Position.Z)
				if vzone == zone and not inSafeStrip(vhrp.Position.Z) and not inSafeStrip(vb.part.Position.Z) and (vhrp.Position - center).Magnitude < r + vb.diameter * 0.3 then
					local tiny = vdata.Snow < data.Snow * Config.PvP.MinKnockbackFraction
					local steal = vdata.Snow * Config.PvP.StealFraction
					vdata.Snow -= steal
					local gained = addSnow(attacker, data, steal)
					protectedUntil[victim] = now + Config.PvP.VictimCooldown
					updateBall(victim)
					Gameplay.markDirty(victim)
					local push = (vhrp.Position - center) * Vector3.new(1, 0, 1)
					push = if push.Magnitude > 0.1 then push.Unit else Vector3.new(0, 0, 1)
					if not tiny then
						Remotes.Knockback:FireClient(victim, push * 90 + Vector3.new(0, 60, 0))
					end
					Remotes.Effect:FireAllClients("smash", attacker, vhrp.Position, 6, math.floor(gained))
					Gameplay.notify(attacker, "AVALANCHE! You flattened " .. victim.DisplayName .. " (+" .. Format.short(gained) .. " snow)", "good")
					Gameplay.notify(victim, attacker.DisplayName .. "'s snowball flattened you! (-" .. Format.short(steal) .. " snow)", "warn")
				end
			end
		end
	end
end

local function tick(dt: number)
	for player, _ in balls do
		local data = Data.get(player)
		local _, hrp, hum = character(player)
		if data and hrp and hum and hum.Health > 0 then
			local pos = hrp.Position
			local zone = Formulas.zoneAt(pos.Z)

			-- Gate enforcement: a locked zone sends you back.
			-- (An admin teleport gives a visit up to AdminVisit for this session.)
			if zone >= 1 and not data.Zones[tostring(zone)] and zone > (player:GetAttribute("AdminVisit") or 0) then
				local back = zone - 1
				while back >= 1 and not data.Zones[tostring(back)] do
					back -= 1
				end
				Gameplay.teleport(player, back)
				if os.clock() - (gateWarned[player] or 0) > 3 then
					gateWarned[player] = os.clock()
					Gameplay.notify(player, Config.Zones[zone].Name .. " is locked. Open Zones to unlock it!", "warn")
				end
				continue
			end

			-- Rolling gathers snow.
			local v = hrp.AssemblyLinearVelocity
			local speed = Vector3.new(v.X, 0, v.Z).Magnitude
			if zone >= 1 and speed > Config.MinRollSpeed and hum.FloorMaterial ~= Enum.Material.Air then
				local rolled = addSnow(player, data, Gameplay.rate(player, data, zone) * dt)
				if Quests.add(data, "Roll", rolled) then
					Gameplay.notify(player, "Quest done! Claim it in Rewards", "good")
				end
				if data.Tutorial < 1 and data.Snow >= 10 then
					data.Tutorial = 1
				end
			end

			-- Lava Snow: stand still in a zone and your ball melts (never below zero, never health).
			local melt = WorldEvent.mods().Melt
			if melt and zone >= 1 and data.Snow > 0 and player:GetAttribute("Fight") == nil then
				if speed > Config.MinRollSpeed then
					stillFor[player] = 0
				else
					stillFor[player] = (stillFor[player] or 0) + dt
					if stillFor[player] > Config.World.MeltGrace then
						data.Snow = math.max(0, data.Snow - math.max(1, data.Snow * melt) * dt)
						Gameplay.markDirty(player)
						if os.clock() - (gateWarned[player] or 0) > 6 then
							gateWarned[player] = os.clock()
							Gameplay.notify(player, "Your ball is melting! Keep rolling!", "warn")
						end
					end
				end
			else
				stillFor[player] = nil
			end

			if data.Snow >= Gameplay.capacity(data) and hasPass(player, "AutoSell") then
				Gameplay.sell(player)
			end

			-- Sell pads.
			for _, pad in sellPads do
				local dx, dz = pad.pos.X - pos.X, pad.pos.Z - pos.Z
				if dx * dx + dz * dz < pad.radius * pad.radius and math.abs(pad.pos.Y - pos.Y) < 12 then
					Gameplay.sell(player)
					break
				end
			end

			checkProps(player, data, zone)
			checkAvalanche(player, data, zone)
			updateBall(player)
		end
	end
end

local function leaderstats(player: Player)
	local data = Data.get(player)
	local ls = player:FindFirstChild("leaderstats")
	if not data or not ls then
		return
	end
	local coins = ls:FindFirstChild("Coins") :: StringValue?
	local reb = ls:FindFirstChild("Rebirths") :: IntValue?
	if coins then
		coins.Value = Format.short(data.Coins)
	end
	if reb then
		reb.Value = data.Rebirths
	end
end

local function snapshot(player: Player, data: any)
	return {
		Coins = data.Coins,
		Snow = data.Snow,
		Levels = data.Levels,
		Zones = data.Zones,
		Rebirths = data.Rebirths,
		TotalSnow = data.TotalSnow,
		BestSell = data.BestSell,
		Smashed = data.Smashed,
		Buddies = Buddies.snapshot(data),
		BattlePower = Gameplay.battlePower(data),
		Combat = data.Combat,
		Quests = Quests.snapshot(data),
		Skin = data.Skin,
		Skins = data.Skins,
		DailyDay = data.DailyDay,
		LastDaily = data.LastDaily,
		BoostEnds = data.BoostEnds,
		Tutorial = data.Tutorial,
		BoughtOnce = data.BoughtOnce,
		Settings = data.Settings,
		PvP = data.PvP,
		ServerTime = os.time(),
	}
end

function Gameplay.onPlayer(player: Player)
	Buddies.onPlayer(player, Data.get(player))
	warned[player] = {}
	crushedBy[player] = {}
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local coins = Instance.new("StringValue")
	coins.Name = "Coins"
	coins.Parent = ls
	local reb = Instance.new("IntValue")
	reb.Name = "Rebirths"
	reb.Parent = ls
	ls.Parent = player

	player.CharacterAdded:Connect(function(char)
		if not ballHidden[player] then
			makeBall(player, char)
		end
	end)
	player.CharacterRemoving:Connect(function()
		removeBall(player)
	end)
	if player.Character then
		task.spawn(makeBall, player, player.Character)
	end
	Gameplay.markDirty(player)
end

-- Snowball fights put the rolling ball away (no rolling, smashing or selling in the arenas)
-- and bring it back afterwards, at the same size.
function Gameplay.setBallHidden(player: Player, hidden: boolean)
	ballHidden[player] = hidden or nil
	if hidden then
		removeBall(player)
	elseif player.Character and not balls[player] then
		task.spawn(makeBall, player, player.Character)
	end
end

function Gameplay.character(player: Player): (Model?, BasePart?, Humanoid?)
	return character(player)
end

function Gameplay.onLeave(player: Player)
	removeBall(player)
	dirty[player] = nil
	lastSell[player] = nil
	protectedUntil[player] = nil
	warned[player] = nil
	gateWarned[player] = nil
	stillFor[player] = nil
	crushedBy[player] = nil
	ballHidden[player] = nil
end

-- For Living.luau (snowmen that fight back).
function Gameplay.props(): { Prop }
	return props
end

function Gameplay.aliveFor(player: Player, prop: Prop): boolean
	local mine = crushedBy[player]
	return mine ~= nil and (mine[prop] or 0) <= os.clock()
end

function Gameplay.hasBall(player: Player): boolean
	return balls[player] ~= nil
end

function Gameplay.refreshBall(player: Player)
	updateBall(player)
end

Gameplay.onLivingBump = nil :: ((player: Player, prop: Prop) -> ())?

local function indexMap()
	local m = map()
	local propsFolder = m:WaitForChild("Props")
	for _, model in propsFolder:GetDescendants() do
		if model:IsA("Model") and model:GetAttribute("Req") then
			local pivot = model:GetPivot().Position
			table.insert(props, {
				model = model,
				pos = pivot,
				radius = (model:GetAttribute("Radius") :: number?) or 4,
				req = model:GetAttribute("Req") :: number,
				zone = Formulas.zoneAt(pivot.Z),
			})
		end
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "SellPad" then
			table.insert(sellPads, { pos = d.Position, radius = math.max(d.Size.Y, d.Size.Z) / 2 + 1 })
		end
	end
	print(("[Gameplay] %d props, %d sell pads"):format(#props, #sellPads))
end

function Gameplay.init()
	-- Config may list zones the map hasn't built yet: they can't be entered or unlocked.
	local built = Formulas.setBuiltZones(map())
	ReplicatedStorage:SetAttribute("BuiltZones", built)
	if built < #Config.Zones then
		print(("[Gameplay] map has %d of %d zones; the rest show as coming soon"):format(built, #Config.Zones))
	end
	indexMap()
	-- Send new goals at midnight even when the player is standing still.
	task.spawn(function()
		while true do
			task.wait(86400 - os.time() % 86400)
			for player in warned do
				Gameplay.markDirty(player)
			end
		end
	end)
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(Config.TickRate)
			local now = os.clock()
			tick(math.min(now - last, 1))
			last = now
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.15)
			for player in dirty do
				dirty[player] = nil
				local data = Data.get(player)
				if data and player.Parent then
					Remotes.State:FireClient(player, snapshot(player, data))
					leaderstats(player)
					-- Public, for the Duels list and challenge cards. Frozen while fighting (Combat sets it).
					if player:GetAttribute("Fight") == nil then
						player:SetAttribute("BattlePower", Gameplay.battlePower(data))
					end
					player:SetAttribute("DuelsOff", if data.Settings and data.Settings.Duels == false then true else nil)
				end
			end
		end
	end)
end

return Gameplay
