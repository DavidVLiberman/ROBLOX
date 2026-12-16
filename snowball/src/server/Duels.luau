--!nonstrict
-- 1v1 snowball duels. Always opt-in: a challenge is only a request, the other player must accept,
-- and anyone can turn requests off in Settings. Best of 3 rounds in a sky arena; a round ends on a
-- knockout (shield empty, pushed off the island, or a fall) or on time (more shield left wins).
-- Nothing is wagered: both players get coins from the game, the winner more.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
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
	if p:GetAttribute("FightQueued") then
		return p.DisplayName .. " is queued for Red vs Blue"
	end
	if not Combat.ready(p) then
		return "Wait for both players to spawn"
	end
	if matches[p] or Combat.isFighting(p) then
		return p.DisplayName .. " is already in a snowball fight"
	end
	return nil
end

local function closeRequests(player: Player)
	for target, req in requests do
		if target == player or req.from == player then
			requests[target] = nil
			if target.Parent then Remotes.Fight:FireClient(target, "requestClosed", {}) end
		end
	end
end

local startRound: (Match) -> ()

local function finish(m: Match, winner: Player, forfeit: boolean, draw: boolean?)
	if m.over then
		return
	end
	m.over = true
	m.ctx.live = false
	local loser = other(m, winner)
	local wd, ld = Data.get(winner), Data.get(loser)
	local wonCoins, lostCoins, streak = 0, 0, 0
	if wd and not draw then
		local c = wd.Combat
		c.Wins += 1
		c.Streak += 1
		c.BestStreak = math.max(c.BestStreak, c.Streak)
		streak = c.Streak
		local bonus = math.min((c.Streak - 1) * D.StreakBonus, D.StreakBonusMax)
		wonCoins = Combat.reward(winner, D.WinReward * (1 + bonus))
		Badges.award(winner, "FirstDuelWin")
	end
	if not draw and ld and loser.Parent then
		ld.Combat.Losses += 1
		ld.Combat.Streak = 0
		Gameplay.markDirty(loser)
		if not forfeit then
			lostCoins = Combat.reward(loser, D.LoseReward)
		end
	end
	task.delay(if forfeit then 0 else 2, send, m, "duelEnd", function(p)
		return {
			won = not draw and p == winner,
			draw = draw == true,
			forfeit = forfeit,
			coins = if p == winner then wonCoins else lostCoins,
			streak = if p == winner then streak else 0,
			wins = { m.wins[p] or 0, m.wins[other(m, p)] or 0 },
		}
	end)
	-- Bragging rights for the whole server (no names of anyone who didn't take part).
	for _, p in Players:GetPlayers() do
		if not draw and p ~= winner and p ~= loser then
			Remotes.Notify:FireClient(p, "⚔️ " .. winner.DisplayName .. " won a snowball duel against " .. loser.DisplayName .. (if streak >= 3 then " (🔥 " .. streak .. " win streak!)" else "!"), "event")
		end
	end
	task.delay(if forfeit then 0.5 else 6, function()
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
		finish(m, winner, false)
	elseif m.round >= 7 then
		-- Cap replayed ties without awarding a win based on who sent the request.
		finish(m, if m.wins[m.a] > m.wins[m.b] then m.a else m.b, false, m.wins[m.a] == m.wins[m.b])
	else
		task.delay(2.5, startRound, m)
	end
end

startRound = function(m: Match)
	if m.over then
		return
	end
	local deadline = os.clock() + 15
	while not Combat.ready(m.a) or not Combat.ready(m.b) do
		if m.over then return end
		if os.clock() >= deadline then
			finish(m, m.a, false, true)
			return
		end
		task.wait(0.25)
	end
	if m.over then return end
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
	closeRequests(a)
	closeRequests(b)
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
	local pendingCount = 0
	for _, req in requests do
		if req.from == player and req.expires > now then pendingCount += 1 end
	end
	if pendingCount >= 3 then return false, "Wait for your challenges to expire" end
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
	if _data.Settings.Duels == false or req.expires <= os.clock() or not from.Parent then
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
	player:SetAttribute("DuelsOff", not on or nil)
	if not on then closeRequests(player) end
	Gameplay.markDirty(player)
	return true
end

-- Practice runs the same throw, cover and damage simulation, with no payouts or PvP stats.
local drills = {}
local function stopPractice(player: Player, ctx, disconnecting: boolean?)
	if not ctx or drills[player] ~= ctx then return false end
	drills[player] = nil
	ctx.live = false
	ctx.model:Destroy()
	ctx.arena.busy = false
	if not disconnecting and player.Parent then
		Combat.leave(player)
		Gameplay.teleport(player, 0)
		Remotes.Fight:FireClient(player, "practiceEnd", { hits = ctx.hits, kos = ctx.kos })
	end
	return true
end

local function practice(player: Player)
	local why = busy(player)
	if why then return false, why end
	local arena = Arenas.freeDuel()
	if not arena then return false, "All arenas are in use. Try again shortly!" end
	local ctx = { kind = "practice", arena = arena, live = false, hits = 0, kos = 0 }
	if not Combat.enter(player, ctx) then return false, "Wait for your character to spawn" end
	closeRequests(player)
	arena.busy = true
	drills[player] = ctx
	ctx.model, ctx.target = Arenas.target(arena)
	local shield = Config.Combat.Shield
	ctx.enemies = function() return false end
	ctx.onKO = function() stopPractice(player, ctx) end
	ctx.onTarget = function(power)
		local damage = Formulas.hitDamage(power, Config.BaseCapacity)
		shield = math.max(0, shield - damage)
		ctx.hits += 1
		if shield <= 0 then
			ctx.kos += 1
			shield = Config.Combat.Shield
		end
		Remotes.Fight:FireClient(player, "practiceHit", {
			damage = damage, shield = shield, hits = ctx.hits, kos = ctx.kos,
		})
	end
	local spawn = arena.center + Vector3.new(-10, 4, -18)
	Combat.place(player, CFrame.lookAt(spawn, spawn + Vector3.zAxis))
	ctx.live = true
	local duration = Config.Combat.PracticeTime
	Remotes.Fight:FireClient(player, "practiceStart", {
		pos = ctx.target, power = Combat.fighter(player).power, ends = workspace:GetServerTimeNow() + duration,
	})
	task.delay(duration, stopPractice, player, ctx)
	return true
end

function Duels.init()
	Shop.register("practice", practice)
	Shop.register("practiceEnd", function(player)
		return stopPractice(player, drills[player])
	end)
	Shop.register("challenge", challenge)
	Shop.register("duelRespond", respond)
	Shop.register("duelRequests", setRequests)
	Players.PlayerRemoving:Connect(function(player)
		stopPractice(player, drills[player], true)
		closeRequests(player)
		lastAsk[player] = nil
		for _, ask in lastAsk do
			ask[player] = nil
		end
		local m = matches[player]
		if m and not m.over then
			finish(m, other(m, player), true)
		end
		matches[player] = nil
	end)
end

return Duels
