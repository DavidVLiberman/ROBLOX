--!nonstrict
-- Living props: snowmen and frozen yetis fight back.
-- A living prop picks the nearest player it can see (alive for them, same zone, rolling a ball),
-- winds up so everyone sees it coming, then lobs a snowball at where that player stood ("throw")
-- or slams the ground around itself ("stomp"). Anyone still in the ring when it lands loses a
-- little carried snow and gets shoved. Kid-safe: no health damage, short grace after each hit.
-- Clients animate it all from the "living*" Effect events (src/client/Living.luau).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Format = require(ReplicatedStorage.Shared.Format)
local Data = require(script.Parent.Data)
local Gameplay = require(script.Parent.Gameplay)
local Remotes = require(script.Parent.Remotes)
local WorldEvent = require(script.Parent.WorldEvent)

local Living = {}
local L = Config.Living

local nextAttack: { [any]: number } = {} -- prop -> os.clock() of its next possible attack
local graceUntil: { [Player]: number } = {}
local lastBump: { [Player]: number } = {}
local safeSpots: { Vector3 } = {} -- sell pads and spawns: nothing attacks you there

local function inSafeSpot(pos: Vector3): boolean
	for _, s in safeSpots do
		local dx, dz = s.X - pos.X, s.Z - pos.Z
		if dx * dx + dz * dz < L.SafeRadius * L.SafeRadius then
			return true
		end
	end
	return false
end

local function rootOf(player: Player): (BasePart?, Humanoid?)
	local _, hrp, hum = Gameplay.character(player)
	return hrp, hum
end

-- Can this prop pick on this player right now?
local function eligible(player: Player, prop: any): boolean
	if not player.Parent or player:GetAttribute("Fight") ~= nil or not Gameplay.hasBall(player) then
		return false
	end
	if (graceUntil[player] or 0) > os.clock() then
		return false
	end
	local _, hrp = Gameplay.character(player)
	if not hrp or inSafeSpot(hrp.Position) then
		return false
	end
	local data = Data.get(player)
	if not data or (data.Tutorial or 0) < L.MinTutorial or not data.Zones[tostring(prop.zone)] then
		return false
	end
	return Gameplay.aliveFor(player, prop)
end

local function hit(player: Player, kind: any, prop: any, from: Vector3)
	local data = Data.get(player)
	local hrp = rootOf(player)
	if not data or not hrp then
		return
	end
	graceUntil[player] = os.clock() + L.HitGrace
	local loss = Formulas.livingLoss(kind, data.Snow, Formulas.zoneAt(prop.pos.Z))
	if loss > 0 then
		data.Snow -= loss
		Gameplay.refreshBall(player)
		Gameplay.markDirty(player)
	end
	-- Shove away from the snowman/yeti itself: a thrown snowball lands right under the player,
	-- so "away from the landing spot" pointed in a random direction (playtest bug).
	local push = (hrp.Position - prop.pos) * Vector3.new(1, 0, 1)
	push = if push.Magnitude > 0.1 then push.Unit else Vector3.new(0, 0, 1)
	Remotes.Knockback:FireClient(player, push * kind.Push + Vector3.new(0, 28, 0), "living")
	Remotes.Effect:FireAllClients("livingHit", player, hrp.Position, loss, prop.model)
	local what = if kind.Attack == "stomp" then "stomp" else "snowball"
	local tip = if kind.Attack == "stomp" then "Jump to dodge the next one!" else "Keep moving to dodge!"
	local lost = if loss > 0 then " -" .. Format.short(loss) .. " snow." else ""
	Gameplay.notify(player, ("The %s's %s got you!%s %s"):format(prop.model.Name, what, lost, tip), "warn")
end

local function attack(prop: any, kind: any, target: Player, now: number)
	local hrp = rootOf(target)
	if not hrp then
		return
	end
	local ground = Vector3.new(hrp.Position.X, prop.pos.Y, hrp.Position.Z)
	local landAt = if kind.Attack == "stomp" then prop.pos else ground
	local flight = if kind.Attack == "stomp" then 0 else Formulas.livingFlight((ground - prop.pos).Magnitude)
	local total = kind.WindUp + flight
	-- Later regions and a Snowman Uprising attack more often; the wind-up never shrinks.
	nextAttack[prop] = now + total + Formulas.livingEvery(kind, Formulas.zoneAt(prop.pos.Z), WorldEvent.mult("LivingRate"))
	Remotes.Effect:FireAllClients("livingAttack", target, prop.model, landAt, {
		attack = kind.Attack,
		windUp = kind.WindUp,
		flight = flight,
		splash = kind.Splash,
	})
	local stomp = kind.Attack == "stomp"
	-- A stomp lands when clients show the slam (wind-up + 0.1s drop). Players jump when they see
	-- it, and the jump reaches the server a little later, so being in the air at any of a few
	-- samples just after the slam counts as a dodge (playtest: jumps at the slam didn't count).
	task.delay(if stomp then total + 0.1 else total, function()
		if not prop.model.Parent then
			return
		end
		local airborne: { [Player]: boolean } = {}
		local function sample()
			for _, player in Players:GetPlayers() do
				local p, hum = rootOf(player)
				if p and hum and (hum.FloorMaterial == Enum.Material.Air or p.AssemblyLinearVelocity.Y > 2) then
					airborne[player] = true
				end
			end
		end
		if stomp then
			for _ = 1, L.StompDodgeSamples do
				sample()
				task.wait(L.StompDodgeWindow / L.StompDodgeSamples)
			end
		end
		sample()
		for _, player in Players:GetPlayers() do
			-- Players the prop is smashed for don't see it, so it can't hit them.
			local p, hum = rootOf(player)
			if p and hum and hum.Health > 0 and eligible(player, prop) then
				local d = p.Position - landAt
				if Formulas.livingCatches(kind, d.X, d.Z, not airborne[player]) then
					hit(player, kind, prop, landAt)
				end
			end
		end
	end)
end

local function step()
	local now = os.clock()
	for _, prop in Gameplay.props() do
		local kind = L.Kinds[prop.model.Name]
		if kind and (nextAttack[prop] or 0) <= now then
			local best, bestD = nil, kind.Range
			for _, player in Players:GetPlayers() do
				local hrp, hum = rootOf(player)
				if hrp and hum and hum.Health > 0 then
					local d = (hrp.Position - prop.pos) * Vector3.new(1, 0, 1)
					local dist = d.Magnitude
					if dist < bestD and math.abs(hrp.Position.Y - prop.pos.Y) < 40 and eligible(player, prop) then
						best, bestD = player, dist
					end
				end
			end
			if best then
				attack(prop, kind, best, now)
			end
		end
	end
end

-- Bumping into one you can't smash yet: it wobbles and bounces you back.
local function bump(player: Player, prop: any)
	local now = os.clock()
	if now - (lastBump[player] or 0) < 0.8 then
		return
	end
	lastBump[player] = now
	local hrp = rootOf(player)
	if not hrp then
		return
	end
	local push = (hrp.Position - prop.pos) * Vector3.new(1, 0, 1)
	push = if push.Magnitude > 0.1 then push.Unit else Vector3.new(0, 0, 1)
	Remotes.Knockback:FireClient(player, push * L.BumpPush + Vector3.new(0, 20, 0), "bump")
	Remotes.Effect:FireAllClients("livingBump", player, prop.model, hrp.Position)
end

-- Raid.luau's boss attacks through the same wind-up, telegraph, dodge and hit rules.
-- prop is { model, pos, zone }; kind is a Config.Living.Kinds-style row.
function Living.strike(prop: any, kind: any, target: Player)
	attack(prop, kind, target, os.clock())
end

function Living.forget(prop: any)
	nextAttack[prop] = nil
end

function Living.init()
	Gameplay.onLivingBump = bump
	local map = workspace:WaitForChild("Map")
	for _, d in map:GetDescendants() do
		if d:IsA("BasePart") and (d.Name == "SellPad" or (d.Parent and d.Parent.Name == "Spawns")) then
			table.insert(safeSpots, d.Position)
		end
	end
	Players.PlayerRemoving:Connect(function(player)
		graceUntil[player] = nil
		lastBump[player] = nil
	end)
	task.spawn(function()
		-- Stagger first attacks so a field of snowmen doesn't fire in unison.
		for _, prop in Gameplay.props() do
			nextAttack[prop] = os.clock() + math.random() * 4
		end
		while true do
			task.wait(0.25)
			step()
		end
	end)
end

return Living
