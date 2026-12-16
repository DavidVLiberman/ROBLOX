--!nonstrict
-- 1v1 snowball duels. Always opt-in: a challenge is only a request, the other player must accept,
-- and anyone can turn requests off in Settings. Best of 3 rounds in a sky arena; a round ends on a
-- knockout (shield empty, pushed off the island, or a fall) or on time (more shield left wins).
-- Nothing is wagered: both players get coins from the game, the winner more.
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

local D = Config.Duel
local Duels = {}

type Match = { a: Player, b: Player, arena: any, ctx: any, wins: { [Player]: number }, round: number, over: boolean }
local matches: { [Player]: Match } = {}
local requests: { [Player]: { from: Player, expires: number } } = {} -- keyed by the challenged player
local lastAsk: { [Player]: { [Player]: number } } = {}

local function other(m: Match, p: Player): Player
	return if p == m.a then m.b else m.a
end

local function send(m: Match, kind: string, payloadFor: (Player) -> any)
	for _, p in { m.a, m.b } do
		if p.Parent then
			Remotes.Fight:FireClient(p, kind, payloadFor(p))
		end
	end
end

function Duels.inMatch(player: Player): boolean
	return matches[player] ~= nil
end

local function busy(p: Player): string?
	if matches[p] or Combat.isFighting(p) then
		return p.DisplayName .. " is already in a snowball fight"
	end
	return nil
end

local startRound: (Match) -> ()

local function finish(m: Match, winner: Player, forfeit: boolean)
	if m.over then
		return
	end
	m.over = true
	m.ctx.live = false
	local loser = other(m, winner)
	local wd, ld = Data.get(winner), Data.get(loser)
	local wonCoins, lostCoins, streak = 0, 0, 0
	if wd then
		local c = wd.Combat
		c.Wins += 1
		c.Streak += 1
		c.BestStreak = math.max(c.BestStreak, c.Streak)
		streak = c.Streak
		local bonus = math.min((c.Streak - 1) * D.StreakBonus, D.StreakBonusMax)
		wonCoins = Combat.reward(winner, D.WinReward * (1 + bonus))
		Badges.award(winner, "FirstDuelWin")
	end
	if ld and loser.Parent then
		ld.Combat.Losses += 1
		ld.Combat.Streak = 0
		Gameplay.markDirty(loser)
		if not forfeit then
			lostCoins = Combat.reward(loser, D.LoseReward)
		end
	end
	send(m, "duelEnd", function(p)
		return {
			won = p == winner,
			forfeit = forfeit,
			coins = if p == winner then wonCoins else lostCoins,
			streak = if p == winner then streak else 0,
			wins = { m.wins[p] or 0, m.wins[other(m, p)] or 0 },
		}
	end)
	-- Bragging rights for the whole server (no names of anyone who didn't take part).
	for _, p in Players:GetPlayers() do
		if p ~= winner and p ~= loser then
			Remotes.Notify:FireClient(p, "⚔️ " .. winner.DisplayName .. " won a snowball duel against " .. loser.DisplayName .. (if streak >= 3 then " (🔥 " .. streak .. " win streak!)" else "!"), "event")
		end
	end
	task.delay(if forfeit then 0.5 else 4, function()
		for _, p in { m.a, m.b } do
			if matches[p] == m then
				matches[p] = nil
			end
			if p.Parent then
				Combat.leave(p)
				Gameplay.teleport(p, 0)
			end
		end
		m.arena.busy = false
	end)
end

local function roundOver(m: Match, winner: Player?)
	if m.over or not m.ctx.live then
		return
	end
	m.ctx.live = false
	if winner then
		m.wins[winner] += 1
	end
	send(m, "roundEnd", function(p)
		return { won = winner == p, draw = winner == nil, wins = { m.wins[p], m.wins[other(m, p)] } }
	end)
	if winner and m.wins[winner] >= D.WinsNeeded then
		task.delay(2, finish, m, winner, false)
	elseif m.round >= 7 then
		-- Endless draws: the player with more round wins (or the challenged player) takes it.
		task.delay(2, finish, m, if m.wins[m.a] > m.wins[m.b] then m.a else m.b, false)
	else
		task.delay(2.5, startRound, m)
	end
end

startRound = function(m: Match)
	if m.over then
		return
	end
	m.round += 1
	local round = m.round
	m.ctx.live = false
	for i, p in { m.a, m.b } do
		Combat.refill(p)
		Combat.place(p, m.arena.spawns[i])
		Combat.freeze(p, true)
	end
	send(m, "round", function(p)
		return { round = round, countdown = D.Countdown, wins = { m.wins[p], m.wins[other(m, p)] } }
	end)
	task.wait(D.Countdown)
	if m.over or m.round ~= round then
		return
	end
	for _, p in { m.a, m.b } do
		Combat.freeze(p, false)
	end
	m.ctx.live = true
	send(m, "go", function()
		return { time = D.RoundTime }
	end)
	task.delay(D.RoundTime, function()
		if m.over or m.round ~= round or not m.ctx.live then
			return
		end
		-- Time: more shield left wins the round; equal is a draw (replayed).
		local fa, fb = Combat.fighter(m.a), Combat.fighter(m.b)
		local sa, sb = if fa then fa.shield else 0, if fb then fb.shield else 0
		roundOver(m, if sa > sb then m.a elseif sb > sa then m.b else nil)
	end)
end

local function start(a: Player, b: Player, arena: any)
	arena.busy = true
	local m: Match = { a = a, b = b, arena = arena, ctx = nil :: any, wins = { [a] = 0, [b] = 0 }, round = 0, over = false }
	m.ctx = {
		kind = "duel",
		arena = arena,
		live = false,
		enemies = function(x, y)
			return x ~= y
		end,
		onKO = function(victim)
			roundOver(m, other(m, victim))
		end,
	}
	matches[a], matches[b] = m, m
	if not (Combat.enter(a, m.ctx) and Combat.enter(b, m.ctx)) then
		Combat.leave(a)
		Combat.leave(b)
		matches[a], matches[b] = nil, nil
		arena.busy = false
		return
	end
	send(m, "duelStart", function(p)
		local o = other(m, p)
		local f = Combat.fighter(o)
		return { opponent = o.UserId, name = o.DisplayName, power = if f then f.power else 0 }
	end)
	task.spawn(startRound, m)
end

-- Actions -------------------------------------------------------------------------------------

local function challenge(player: Player, data: any, userId: any): (boolean, string?)
	local target = Players:GetPlayerByUserId(tonumber(userId) or 0)
	if not target or target == player or not Data.get(target) then
		return false, "That player isn't here"
	end
	local why = busy(player) or busy(target)
	if why then
		return false, why
	end
	local tdata = Data.get(target)
	if tdata.Settings.Duels == false then
		return false, target.DisplayName .. " isn't taking duel requests right now"
	end
	local now = os.clock()
	local mine = lastAsk[player]
	if not mine then
		mine = {}
		lastAsk[player] = mine
	end
	local wait = D.RequestCooldown - (now - (mine[target] or -math.huge))
	if wait > 0 then
		return false, "You can challenge " .. target.DisplayName .. " again in " .. math.ceil(wait) .. "s"
	end
	local pending = requests[target]
	if pending and pending.expires > now and pending.from ~= player then
		return false, target.DisplayName .. " is answering another challenge"
	end
	mine[target] = now
	requests[target] = { from = player, expires = now + D.RequestTimeout }
	Remotes.Fight:FireClient(target, "request", {
		from = player.UserId,
		name = player.DisplayName,
		power = Gameplay.battlePower(data),
		timeout = D.RequestTimeout,
	})
	return true, "⚔️ Challenge sent to " .. target.DisplayName .. "!"
end

local function respond(player: Player, _data: any, arg: any): (boolean, string?)
	if type(arg) ~= "table" then
		return false
	end
	local req = requests[player]
	if not req or req.from.UserId ~= tonumber(arg.from) then
		return false, "That challenge is gone"
	end
	requests[player] = nil
	local from = req.from
	if req.expires < os.clock() or not from.Parent then
		return false, "That challenge expired"
	end
	if arg.accept ~= true then
		Remotes.Notify:FireClient(from, "🙅 " .. player.DisplayName .. " said no thanks to a duel", "warn")
		return true
	end
	local why = busy(player) or busy(from)
	if why then
		return false, why
	end
	local arena = Arenas.freeDuel()
	if not arena then
		Remotes.Notify:FireClient(from, "All duel arenas are busy. Try again in a moment!", "warn")
		return false, "All duel arenas are busy. Try again in a moment!"
	end
	start(from, player, arena)
	return true
end

local function setRequests(player: Player, data: any, on: any): (boolean, string?)
	if type(on) ~= "boolean" then
		return false
	end
	data.Settings.Duels = on
	Gameplay.markDirty(player)
	return true
end

function Duels.init()
	Shop.register("challenge", challenge)
	Shop.register("duelRespond", respond)
	Shop.register("duelRequests", setRequests)
	Players.PlayerRemoving:Connect(function(player)
		requests[player] = nil
		lastAsk[player] = nil
		for _, ask in lastAsk do
			ask[player] = nil
		end
		for target, req in requests do
			if req.from == player then
				requests[target] = nil
			end
		end
		local m = matches[player]
		if m and not m.over then
			finish(m, other(m, player), true)
		end
		matches[player] = nil
	end)
end

return Duels
