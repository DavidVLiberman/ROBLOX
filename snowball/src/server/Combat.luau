--!nonstrict
-- Snowball fights: the server owns every shield, throw and hit.
-- A "context" (a duel or the Red vs Blue event) decides who fights whom and what a knockout means:
--   ctx = { kind = "duel" | "event", arena = <Arenas entry>, live = boolean,
--           enemies = (a, b) -> boolean, onKO = (victim, by, how) -> () }
-- Clients only send "I threw from here, in this direction". The server re-checks the origin,
-- the cooldown and the fight state, flies the snowball itself and decides hits.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Data = require(script.Parent.Data)
local Remotes = require(script.Parent.Remotes)
local Gameplay = require(script.Parent.Gameplay)
local Arenas = require(script.Parent.Arenas)

local C = Config.Combat
local Combat = {}

type Fighter = {
	ctx: any,
	shield: number,
	power: number,
	lastThrow: number,
	out: boolean,
	lastHitBy: Player?,
	lastHitAt: number,
	frozen: boolean,
	safeUntil: number,
}
local fighters: { [Player]: Fighter } = {}
type Shot = { id: number, owner: Player, ctx: any, pos: Vector3, vel: Vector3, born: number }
local shots: { Shot } = {}
local nextId = 0
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

local function publish(player: Player, f: Fighter?)
	player:SetAttribute("Shield", if f then math.ceil(f.shield) else nil)
	player:SetAttribute("FightArena", if f then f.ctx.arena.folder.Name else nil)
	player:SetAttribute("Fight", if f then f.ctx.kind else nil)
end

function Combat.isFighting(player: Player): boolean
	return fighters[player] ~= nil
end

function Combat.fighter(player: Player): Fighter?
	return fighters[player]
end

function Combat.ready(player: Player): boolean
	local _, root, hum = Gameplay.character(player)
	return root ~= nil and hum ~= nil and hum.Health > 0
end

-- Join a fight: the rolling ball is put away and the shield is full.
function Combat.enter(player: Player, ctx: any): boolean
	local data = Data.get(player)
	if not data or fighters[player] or not Combat.ready(player) then
		return false
	end
	local f: Fighter = {
		ctx = ctx,
		shield = C.Shield,
		power = math.max(1, Gameplay.battlePower(data)),
		lastThrow = -math.huge,
		out = false,
		lastHitBy = nil,
		lastHitAt = 0,
		frozen = false,
		safeUntil = 0,
	}
	fighters[player] = f
	Gameplay.setBallHidden(player, true)
	player:SetAttribute("BattlePower", f.power)
	publish(player, f)
	Gameplay.applyWalkSpeed(player) -- fight speed: the same for everyone
	return true
end

function Combat.leave(player: Player)
	local f = fighters[player]
	if f and f.frozen then
		Combat.freeze(player, false)
	end
	fighters[player] = nil
	publish(player, nil)
	player:SetAttribute("FightSafe", nil)
	player:SetAttribute("FightFrozen", nil)
	if player.Parent then
		Gameplay.applyWalkSpeed(player) -- boosts back on
		Gameplay.setBallHidden(player, false)
		Gameplay.markDirty(player)
	end
end

-- Full shield and back in the fight (new round or respawn).
function Combat.refill(player: Player)
	local f = fighters[player]
	if f then
		f.shield = C.Shield
		f.out = false
		f.lastHitBy = nil
		publish(player, f)
	end
end

-- A moment of protection after (re)spawning in a fight.
function Combat.protect(player: Player, seconds: number)
	local f = fighters[player]
	if f then
		f.safeUntil = os.clock() + seconds
		player:SetAttribute("FightSafe", workspace:GetServerTimeNow() + seconds)
	end
end

-- Hold still during countdowns.
function Combat.freeze(player: Player, frozen: boolean)
	local f = fighters[player]
	if f then
		f.frozen = frozen
		player:SetAttribute("FightFrozen", frozen or nil)
	end
	local _, _, hum = Gameplay.character(player)
	if hum then
		if frozen then
			hum.WalkSpeed = 0
			hum.JumpHeight = 0
			hum.JumpPower = 0
		else
			hum.JumpHeight = 7.2
			hum.JumpPower = 50
			Gameplay.applyWalkSpeed(player)
		end
	end
end

function Combat.place(player: Player, cf: CFrame)
	local char = player.Character
	if char then
		char:PivotTo(cf)
		local _, hrp = Gameplay.character(player)
		if hrp then
			hrp.AssemblyLinearVelocity = Vector3.zero
			Remotes.Fight:FireClient(player, "faceArena", cf)
		end
	end
end

local function knockout(victim: Player, by: Player?, how: string)
	local f = fighters[victim]
	if not f or f.out then
		return
	end
	f.out = true
	f.shield = 0
	publish(victim, f)
	if by and (not fighters[by] or fighters[by].ctx ~= f.ctx or not f.ctx.enemies(by, victim)) then
		by = nil
	end
	if by then
		local d = Data.get(by)
		if d then
			d.Combat.KOs += 1
			Gameplay.markDirty(by)
		end
	end
	local _, hrp = Gameplay.character(victim)
	Remotes.Effect:FireAllClients("fightKO", victim, if hrp then hrp.Position else nil, how, by)
	task.spawn(f.ctx.onKO, victim, by, how)
end
Combat.knockout = knockout

local function hit(attacker: Player, victim: Player, travel: Vector3, point: Vector3)
	local fa, fv = fighters[attacker], fighters[victim]
	if not fa or not fv or fv.out or fa.out or fa.ctx ~= fv.ctx then
		return
	end
	if fv.safeUntil > os.clock() then
		Remotes.Effect:FireAllClients("fightHit", attacker, point, 0, victim) -- "safe!" puff
		return
	end
	local damage = Formulas.hitDamage(fa.power, fv.power)
	fv.shield = math.max(0, fv.shield - damage)
	fv.lastHitBy, fv.lastHitAt = attacker, os.clock()
	publish(victim, fv)
	local ratio = math.clamp((fa.power / fv.power) ^ C.RatioExponent, 0.6, 2)
	local flat = Vector3.new(travel.X, 0, travel.Z)
	local push = (if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis) * C.Knockback * ratio
	Remotes.Knockback:FireClient(victim, push + Vector3.new(0, 16, 0), "hit")
	Remotes.Effect:FireAllClients("fightHit", attacker, point, math.floor(damage + 0.5), victim)
	if fv.shield <= 0 then
		knockout(victim, attacker, "hit")
	end
end

-- Closest distance from point p to the segment a-b.
local function segDistance(p: Vector3, a: Vector3, b: Vector3): (number, number)
	local ab = b - a
	local len2 = ab:Dot(ab)
	local t = if len2 > 0 then math.clamp((p - a):Dot(ab) / len2, 0, 1) else 0
	return (a + ab * t - p).Magnitude, t
end

local function endShot(i: number, shot: Shot, pos: Vector3)
	table.remove(shots, i)
	Remotes.Effect:FireAllClients("throwEnd", shot.owner, shot.id, pos)
end

local function step(dt: number)
	local now = os.clock()
	for i = #shots, 1, -1 do
		local s = shots[i]
		local owner = fighters[s.owner]
		if not s.ctx.live or not owner or owner.ctx ~= s.ctx or owner.out then
			endShot(i, s, s.pos)
			continue
		end
		local vel = s.vel - Vector3.new(0, C.ProjectileGravity * dt, 0)
		local pos = s.pos + (s.vel + vel) * 0.5 * dt
		-- First character along the path.
		local target, targetT, targetPoint = nil, 2, nil
		for other, f in fighters do
			if other ~= s.owner and f.ctx == s.ctx and not f.out and s.ctx.enemies(s.owner, other) then
				local _, hrp = Gameplay.character(other)
				if hrp then
					local d, t = segDistance(hrp.Position, s.pos, pos)
					if d < C.HitRadius and t < targetT then
						target, targetT, targetPoint = other, t, s.pos:Lerp(pos, t)
					end
				end
			end
		end
		-- Forts and floors block snowballs.
		local seg = pos - s.pos
		local ray = if seg.Magnitude > 0 then Workspace:Raycast(s.pos, seg, rayParams) else nil
		local rayT = if ray then (ray.Position - s.pos).Magnitude / seg.Magnitude else 2
		if s.ctx.target then
			local distance, t = segDistance(s.ctx.target, s.pos, pos)
			if distance < C.HitRadius and t <= rayT then
				endShot(i, s, s.pos:Lerp(pos, t))
				s.ctx.onTarget(owner.power)
				continue
			end
		end
		if target and targetT <= rayT then
			endShot(i, s, targetPoint)
			hit(s.owner, target, s.vel, targetPoint)
		elseif ray then
			endShot(i, s, ray.Position)
		elseif now - s.born > C.MaxFlight then
			endShot(i, s, pos)
		else
			s.pos, s.vel = pos, vel
		end
	end

	-- Ring-outs and falls: off the island (or a reset) is a knockout, credited to the last hitter.
	for player, f in fighters do
		if f.out or not f.ctx.live or not f.ctx.arena then
			continue
		end
		local _, hrp, hum = Gameplay.character(player)
		local fell = not hrp or not hum or hum.Health <= 0
		if fell or not Arenas.inside(f.ctx.arena, hrp.Position) then
			local by = if f.lastHitBy and now - f.lastHitAt < 6 then f.lastHitBy else nil
			knockout(player, by, if fell then "fell" else "ringout")
		end
	end
end

local function onThrow(player: Player, origin: any, dir: any)
	local f = fighters[player]
	if not f or f.out or f.frozen or not f.ctx.live then
		return
	end
	if typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" then
		return
	end
	if not (origin.Magnitude < math.huge and dir.Magnitude >= 0.1 and dir.Magnitude < math.huge) then
		return
	end
	local now = os.clock()
	if now - f.lastThrow < C.ThrowCooldown * 0.85 then
		return -- a little slack for network jitter
	end
	local _, hrp, hum = Gameplay.character(player)
	if not hrp or not hum or hum.Health <= 0 then
		return
	end
	-- Start at the real character so even short cover cannot be bypassed with an offset.
	if not Arenas.inside(f.ctx.arena, hrp.Position) then
		return
	end
	origin = hrp.Position + Vector3.new(0, 1.5, 0)
	f.lastThrow = now
	nextId += 1
	local shot: Shot = { id = nextId, owner = player, ctx = f.ctx, pos = origin, vel = dir.Unit * C.ProjectileSpeed, born = now }
	table.insert(shots, shot)
	Remotes.Effect:FireAllClients("throw", player, origin, shot.vel, shot.id)
end

-- Coins worth `mult` x the player's ball capacity (x rebirth multiplier, like other gifts).
function Combat.reward(player: Player, mult: number): number
	local data = Data.get(player)
	if not data or mult <= 0 then
		return 0
	end
	local coins = math.floor(Formulas.capacity(data.Levels.Capacity) * mult * Formulas.rebirthMult(data.Rebirths))
	data.Coins += coins
	Gameplay.markDirty(player)
	return coins
end

function Combat.init()
	rayParams.FilterDescendantsInstances = { Arenas.folder }
	Remotes.Throw.OnServerEvent:Connect(onThrow)
	RunService.Heartbeat:Connect(step)
	Players.PlayerRemoving:Connect(function(player)
		fighters[player] = nil
	end)
end

return Combat
