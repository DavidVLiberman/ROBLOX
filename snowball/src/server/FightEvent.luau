--!nonstrict
-- The server-wide Snowball Fight: every Config.FightEvent.Every seconds a Red vs Blue battle opens.
-- Joining is a button (never automatic). Teams are balanced by Battle Power. Every knockout
-- scores a point for the other team; knocked-out players are back in a few seconds.
-- Everyone who takes part gets coins; the winning team and the top scorer get more.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)
local Remotes = require(script.Parent.Remotes)
local Gameplay = require(script.Parent.Gameplay)
local Arenas = require(script.Parent.Arenas)
local Combat = require(script.Parent.Combat)
local Shop = require(script.Parent.Shop)
local Badges = require(script.Parent.Badges)

local E = Config.FightEvent
local FightEvent = {}

local state = "idle" -- "idle" | "joining" | "live"
local queued: { [Player]: boolean } = {}
local team: { [Player]: string } = {}
local kos: { [Player]: number } = {}
local score = { Red = 0, Blue = 0 }
local ctx: any = nil

local function publish(endsAt: number?)
	ReplicatedStorage:SetAttribute("FightState", state)
	ReplicatedStorage:SetAttribute("FightEnds", endsAt or 0)
	ReplicatedStorage:SetAttribute("FightRed", score.Red)
	ReplicatedStorage:SetAttribute("FightBlue", score.Blue)
	local n = 0
	for _ in queued do
		n += 1
	end
	ReplicatedStorage:SetAttribute("FightQueued", n)
end

local function spawnPoint(side: string): CFrame
	local list = Arenas.event.spawns[side]
	return list[math.random(1, #list)]
end

local function onKO(victim: Player, by: Player?)
	local side = team[victim]
	if not side or state ~= "live" then
		return
	end
	local enemy = if side == "Red" then "Blue" else "Red"
	score[enemy] += 1
	if by and team[by] then
		kos[by] = (kos[by] or 0) + 1
	end
	publish(ReplicatedStorage:GetAttribute("FightEnds"))
	local current = ctx
	task.delay(E.RespawnDelay, function()
		while current.live and ctx == current and team[victim] == side and victim.Parent do
			if Combat.ready(victim) then
				Combat.place(victim, spawnPoint(side))
				Combat.refill(victim)
				Combat.protect(victim, 2)
				return
			end
			task.wait(0.25)
		end
	end)
end

local function finish(current)
	if current ~= ctx or not current.live then
		return
	end
	current.live = false
	state = "results"
	local winner = if score.Red > score.Blue then "Red" elseif score.Blue > score.Red then "Blue" else nil
	local mvp, best = nil, 0
	for p, n in kos do
		if team[p] and n > best then
			mvp, best = p, n
		end
	end
	for p, side in team do
		if not p.Parent then
			continue
		end
		local coins = Combat.reward(p, E.JoinReward)
		local won = winner == side
		if won then
			coins += Combat.reward(p, E.WinReward)
			local d = Data.get(p)
			if d then
				d.Combat.EventWins += 1
			end
			Badges.award(p, "EventWin")
		end
		if p == mvp then
			coins += Combat.reward(p, E.TopReward)
		end
		Remotes.Fight:FireClient(p, "eventEnd", {
			winner = winner,
			team = side,
			won = won,
			red = score.Red,
			blue = score.Blue,
			coins = coins,
			kos = kos[p] or 0,
			mvp = if mvp then mvp.DisplayName else nil,
			mvpKOs = best,
		})
	end
	publish()
	task.delay(4, function()
		for p in team do
			if p.Parent and Combat.fighter(p) and Combat.fighter(p).ctx == ctx then
				Combat.leave(p)
				p:SetAttribute("Team", nil)
				Gameplay.teleport(p, 0)
			end
		end
		table.clear(team)
		table.clear(kos)
		state = "idle"
		publish()
	end)
end

local function start()
	-- Balance: strongest first, each to the team with less total power so far.
	local list = {}
	for p in queued do
		p:SetAttribute("FightQueued", nil)
		if p.Parent and Data.get(p) and not Combat.isFighting(p) and Combat.ready(p) then
			table.insert(list, { p = p, power = Gameplay.battlePower(Data.get(p)) })
		end
	end
	table.clear(queued)
	if #list < E.MinPlayers then
		state = "idle"
		publish()
		for _, row in list do
			Remotes.Fight:FireClient(row.p, "eventCancel", { reason = "Not enough players joined this time" })
		end
		return
	end
	table.sort(list, function(x, y)
		return x.power > y.power
	end)
	local total, count = { Red = 0, Blue = 0 }, { Red = 0, Blue = 0 }
	score.Red, score.Blue = 0, 0
	ctx = {
		kind = "event",
		arena = Arenas.event,
		live = true,
		enemies = function(a, b)
			return team[a] ~= nil and team[b] ~= nil and team[a] ~= team[b]
		end,
		onKO = onKO,
	}
	state = "live"
	local endsAt = workspace:GetServerTimeNow() + E.Duration
	for _, row in list do
		-- Keep team sizes within one, then balance power.
		local side
		if count.Red ~= count.Blue then
			side = if count.Red < count.Blue then "Red" else "Blue"
		else
			side = if total.Red <= total.Blue then "Red" else "Blue"
		end
		count[side] += 1
		total[side] += row.power
		if Combat.enter(row.p, ctx) then
			team[row.p] = side
			kos[row.p] = 0
			row.p:SetAttribute("Team", side)
			Combat.place(row.p, spawnPoint(side))
			Combat.protect(row.p, 2)
			Remotes.Fight:FireClient(row.p, "eventStart", { team = side, ends = endsAt })
		end
	end
	publish(endsAt)
	task.delay(E.Duration, finish, ctx)
end

local function open()
	if #Players:GetPlayers() < E.MinPlayers then
		return
	end
	state = "joining"
	table.clear(queued)
	local endsAt = workspace:GetServerTimeNow() + E.JoinWindow
	publish(endsAt)
	Remotes.Fight:FireAllClients("eventOpen", { ends = endsAt })
	task.delay(E.JoinWindow, start)
end

local function join(player: Player): (boolean, string?)
	if state ~= "joining" then
		return false, "The Snowball Fight isn't open right now"
	end
	if Combat.isFighting(player) then
		return false, "Finish your duel first!"
	end
	queued[player] = true
	player:SetAttribute("FightQueued", true)
	publish(ReplicatedStorage:GetAttribute("FightEnds"))
	return true, "You're in! The fight starts soon"
end

local function drop(player: Player)
	if queued[player] then
		queued[player] = nil
		player:SetAttribute("FightQueued", nil)
		publish(ReplicatedStorage:GetAttribute("FightEnds"))
	end
	if not team[player] then return end
	team[player], kos[player] = nil, nil
	player:SetAttribute("Team", nil)
	if state == "live" then
		local remaining = {}
		for _, side in team do remaining[side] = true end
		if not (remaining.Red and remaining.Blue) then
			-- No opponents left. End without paying out for arranged walkouts.
			ctx.live = false
			for p in team do
				p:SetAttribute("Team", nil)
				Combat.leave(p)
				Gameplay.teleport(p, 0)
				Remotes.Fight:FireClient(p, "eventCancel", { reason = "The other team left the fight" })
			end
			table.clear(team)
			table.clear(kos)
			state = "idle"
			publish()
		end
	end
end

local function leave(player: Player): (boolean, string?)
	if queued[player] then
		drop(player)
		return true, "You left the Snowball Fight queue"
	end
	if team[player] and state == "live" then
		drop(player)
		Combat.leave(player)
		Gameplay.teleport(player, 0)
		return true, "You left the Snowball Fight"
	end
	return false
end

-- Start a fight now: Studio testing, or the owner's /fight admin command (force).
function FightEvent.openNow(force: boolean?): boolean
	if state == "idle" and (force or game:GetService("RunService"):IsStudio()) then
		task.spawn(open)
		return true
	end
	return false
end

function FightEvent.init()
	Shop.register("fightJoin", function(player)
		return join(player)
	end)
	Shop.register("fightLeave", function(player)
		return leave(player)
	end)
	Players.PlayerRemoving:Connect(drop)
	publish()
	-- On the UTC clock (every :00, :20, :40), so every server fights at the same time and players
	-- learn when to come back. A server younger than FirstAfter skips that slot.
	local started = os.time()
	task.spawn(function()
		while true do
			local now = os.time()
			local nextAt = (now // E.Every + 1) * E.Every
			if nextAt - started < E.FirstAfter then
				nextAt += E.Every
			end
			ReplicatedStorage:SetAttribute("FightNext", nextAt)
			task.wait(nextAt - now)
			if state == "idle" then
				open()
			end
			task.wait(1)
		end
	end)
end

return FightEvent
