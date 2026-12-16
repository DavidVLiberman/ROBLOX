-- From snowball/: lune run tools/test/fights.luau
-- Companion to combat.luau, which covers the shared formulas and configuration.
-- Loads real Arenas, Combat, Shop, Duels and FightEvent modules for each case.
-- No Studio, data store, network or wall clock. The only geometry
-- proxy is the static ray hit. The game computes all player hits and arena bounds.
local fs, luau, r = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local V = r.Vector3
local function load(path, env)
	return luau.load(fs.readFile("src/" .. path .. ".luau"), {
		environment = env, debugName = path, injectGlobals = true,
	})()
end
local function resolve(mod) return assert(mod, "missing dependency") end
local Config = load("shared/Config", {Color3 = r.Color3, Enum = r.Enum})
local Shared = {Config = Config, Format = {}}
local F = load("shared/Formulas", {require = resolve, script = {Parent = Shared}})
Shared.Formulas = F
local D, E, C = Config.Duel, Config.FightEvent, Config.Combat
local function signal()
	local s = {}
	function s:Connect(fn) table.insert(self, fn) end
	function s:fire(...) for _, f in ipairs(self) do f(...) end end
	return s
end

-- Advance countdowns and scheduled callbacks in chronological order. A test
-- steps the Heartbeat separately so a 20 minute schedule needs no real wait.
local function clock(w)
	local q = {}
	local function schedule(dt, co, ...)
		table.insert(q, {at = w.now + dt, co = co, args = table.pack(...)})
	end
	local function run(co, ...)
		local ok, dt = coroutine.resume(co, ...)
		if not ok then error(debug.traceback(co, tostring(dt))) end
		if coroutine.status(co) ~= "dead" then schedule(dt, co, dt) end
	end
	function w:advance(dt)
		local finish = self.now + dt
		local steps = 0
		while true do
			steps += 1
			assert(steps < 10000, "timer loop did not yield")
			local first
			for i, job in q do
				if job.at <= finish and (not first or job.at < q[first].at) then first = i end
			end
			if not first then self.now = finish return end
			local job = table.remove(q, first)
			self.now = job.at
			run(job.co, table.unpack(job.args, 1, job.args.n))
		end
	end
	return {
		wait = function(dt) return coroutine.yield(dt or 1 / 60) end,
		delay = function(dt, f, ...) schedule(dt, coroutine.create(f), ...) end,
		spawn = function(f, ...) run(coroutine.create(f), ...) end,
	}
end

-- Each case gets fresh player profiles, attributes, remotes and module state.
local function world(count)
	local w = {now = 12000, people = {}, logs = {}, records = {}}
	local function attrs(obj)
		obj.attrs = {}
		function obj:SetAttribute(k, v) self.attrs[k] = v end
		function obj:GetAttribute(k) return self.attrs[k] end
		return obj
	end
	local players = {PlayerRemoving = signal(), PlayerAdded = signal()}
	function players:GetPlayers()
		local list = {}
		for _, p in w.people do if p.Parent then table.insert(list, p) end end
		return list
	end
	function players:GetPlayerByUserId(id)
		local p = w.people[id]
		return p and p.Parent and p or nil
	end
	local rs = attrs({Shared = Shared})
	local heartbeat = signal()
	local ws = {
		GetServerTimeNow = function() return w.now end,
		Raycast = function(_, start, delta)
			if w.blocked then return {Position = start + delta * 0.1} end
			return nil
		end,
	}
	local services = {Workspace = ws, ReplicatedStorage = rs, Players = players,
		RunService = {IsStudio = function() return true end, Heartbeat = heartbeat}}
	local function log(channel, person, kind, ...)
		table.insert(w.logs, {channel = channel, p = person, kind = kind, args = {...}})
	end
	local remotes = {Throw = {OnServerEvent = signal()}, Action = {}}
	for _, k in {"Notify", "Fight", "Effect", "Knockback"} do
		remotes[k] = {
			FireClient = function(_, p, kind, ...) log(k, p, kind, ...) end,
			FireAllClients = function(_, kind, ...) log(k, nil, kind, ...) end,
		}
	end
	local s = {
		Remotes = remotes, Buddies = {}, Quests = {}, Codes = {},
		Data = {get = function(p) return w.records[p] end},
		Badges = {award = function(p, k) log("Badge", p, k) end},
		Gameplay = {
			character = function(p) return p.Character, p.Character and p.root, p.Character and p.hum end,
			battlePower = function(d) return F.battlePower(d.Snow, d.Rebirths, 0) end,
			applyWalkSpeed = function(p) p.hum.WalkSpeed = 16 end,
			markDirty = function(p) p.dirty = true end,
			teleport = function(p, z) p.zone = z end,
			setBallHidden = function(p, v) p.hidden = v end,
		},
	}
	local fixedMath = table.clone(math)
	fixedMath.random = function(lo, hi) return if hi then lo else 1 end
	local env = {
		require = resolve, script = {Parent = s}, workspace = ws, os = {clock = function() return w.now end, time = function() return math.floor(w.now) end},
		task = clock(w), game = {GetService = function(_, k) return assert(services[k], k) end},
		Vector3 = V, CFrame = r.CFrame, Color3 = r.Color3, Enum = r.Enum, math = fixedMath,
		RaycastParams = {new = function() return {} end}, Instance = {new = function() return {}end},
		warn = function(...) error(table.concat({...}, " ")) end,
	}
	for _, name in {"Arenas", "Shop", "Combat", "Duels", "FightEvent"} do
		s[name] = load("server/" .. name, env)
	end
	s.Arenas.build()
	s.Shop.init()
	s.Combat.init()
	s.Shop.isFighting = s.Combat.isFighting
	s.Duels.init()
	s.FightEvent.init()
	w.server = s
	w.combat = s.Combat
	w.rs = rs.attrs
	for i = 1, count or 2 do
		local p = attrs({Name = "P" .. i, DisplayName = "P" .. i, UserId = i, Parent = players,
			root = {Position = V.zero}, hum = {Health = 100, WalkSpeed = 16}, Character = {}, CharacterAdded = signal()})
		function p.Character:PivotTo(cf) p.root.Position = cf.Position end
		w.people[i] = p
		p.d = {Levels = {Capacity = 0}, Rebirths = 0, Snow = 0, Coins = 0, Settings = {Duels = true},
			Combat = {Wins = 0, Losses = 0, Streak = 0, BestStreak = 0, KOs = 0, EventWins = 0}}
		w.records[p] = p.d
		s.Shop.onPlayer(p)
	end
	function w:remove(p)
		players.PlayerRemoving:fire(p)
		s.Shop.onLeave(p)
		self.records[p] = nil
		p.Parent = nil
	end
	function w:fire(p, action, arg) return remotes.Action.OnServerInvoke(p, action, arg) end
	function w:events(kind, p)
		local n, last = 0, nil
		for _, msg in self.logs do
			if msg.kind == kind and msg.p == p then n += 1 last = msg.args end
		end
		return n, last
	end
	function w:last(kind, p)
		local n, args = self:events(kind, p)
		assert(n > 0, "did not receive " .. kind)
		return args[1]
	end
	function w:duel(a, b)
		assert(self:fire(a, "challenge", b.UserId))
		assert(self:fire(b, "duelRespond", {from = a.UserId, accept = true}))
	end
	function w:event()
		s.FightEvent.openNow()
		for _, p in self.people do assert(self:fire(p, "fightJoin")) end
		self:advance(E.JoinWindow)
		assert(self.rs.FightState == "live")
	end
	function w:step(dt)
		self:advance(dt)
		heartbeat:fire(dt)
	end
	function w:throw(p, origin, dir)
		remotes.Throw.OnServerEvent:fire(p, origin or p.root.Position, dir or V.xAxis)
	end
	function w:align(a, b)
		local c = self.combat.fighter(a).ctx.arena.center + V.new(0, 4, 0)
		a.root.Position = c
		b.root.Position = c + V.new(10, 0, 0)
	end
	function w:out(p)
		p.root.Position = V.zero
		self:step(0.01)
	end
	return w, table.unpack(w.people)
end
local totals = {passed = 0, failed = 0}

local function test(name, fn)
	local ok, err = pcall(fn)
	if ok then totals.passed += 1 print("PASS", name)
	else totals.failed += 1 print("FAIL", name, err) end
end

local function eq(a, b)
	if a ~= b then error("expected " .. tostring(b) .. ", got " .. tostring(a), 2) end
end

-- Request state belongs to the intended target and expires without starting.
test("decline, cooldown, expiry, opt-out and sender identity", function()
	local w, a, b, c = world(3)
	assert(not w:fire(a, "challenge", a.UserId))
	assert(w:fire(a, "challenge", b.UserId))
	eq(w:last("request", b).from, a.UserId)
	assert(not w:fire(c, "challenge", b.UserId))
	assert(not w:fire(b, "duelRespond", {from = c.UserId, accept = true}))
	assert(w:fire(b, "duelRespond", {from = a.UserId, accept = false}))
	assert(not w:fire(b, "duelRespond", {from = a.UserId, accept = true}))
	assert(not w:fire(a, "challenge", b.UserId))
	w:advance(D.RequestCooldown + 1)
	assert(w:fire(a, "challenge", b.UserId))
	w:advance(D.RequestTimeout + 0.1)
	assert(not w:fire(b, "duelRespond", {from = a.UserId, accept = true}))
	assert(w:fire(b, "duelRequests", false))
	assert(not w:fire(c, "challenge", b.UserId))
	eq(w:events("duelStart", a), 0)
end)

-- Accept only once and block the rolling game until the match ends.
test("accept, countdown, reentry and blocked actions", function()
	local w, a, b, c = world(3)
	w:duel(a, b)
	eq(a.attrs.Fight, "duel")
	eq(a.attrs.Shield, 100)
	eq(a.hum.WalkSpeed, 0)
	assert(a.hidden and b.hidden)
	assert(not w:fire(c, "challenge", b.UserId))
	assert(not w:fire(b, "duelRespond", {from = a.UserId, accept = true}))
	for _, k in {"sell", "hatch", "rebirth", "teleport", "unlockZone"} do
		local ok, msg = w:fire(a, k)
		assert(not ok and msg:find("Finish"))
	end
	w:throw(a)
	eq(w:events("throw"), 0)
	w:advance(D.Countdown)
	eq(w:events("go", a), 1)
	eq(a.hum.WalkSpeed, 16)
end)

-- Match capacity is limited by arena count, and occupied arenas are not reused.
test("reject match when all arenas are busy", function()
	local n = Config.Arena.DuelCount * 2
	local w = world(n + 2)
	for i = 1, n, 2 do w:duel(w.people[i], w.people[i + 1]) end
	local a, b = w.people[n + 1], w.people[n + 2]
	assert(w:fire(a, "challenge", b.UserId))
	assert(not w:fire(b, "duelRespond", {from = a.UserId, accept = true}))
	assert(not w.combat.isFighting(a) and not w.combat.isFighting(b))
	eq(w:events("duelStart", a), 0)
end)

-- Follow two scored rounds through cleanup, allowing all outstanding timers to run.
test("best of three, rewards, streak, badge and arena release", function()
	local w, a, b = world()
	a.d.Combat.Streak = 2
	b.d.Combat.Streak = 4
	w:duel(a, b)
	w:advance(D.Countdown)
	w:out(b)
	eq(w:last("roundEnd", a).wins[1], 1)
	w:advance(2.5 + D.Countdown)
	w:out(b)
	w:advance(100)
	eq(w:events("duelEnd", a), 1)
	eq(w:events("FirstDuelWin", a), 1)
	eq(a.d.Combat.Wins, 1)
	eq(a.d.Combat.BestStreak, 3)
	eq(a.d.Coins, 48)
	eq(b.d.Coins, 14)
	eq(b.d.Combat.Streak, 0)
	eq(b.d.Combat.Losses, 1)
	eq(a.zone, 0)
	eq(a.attrs.Fight, nil)
	assert(not w.server.Arenas.duels[1].busy and not a.hidden and not b.hidden)
end)

-- Draws do not score. Time-out resolves by remaining shield.
test("round timeout and equal-shield draw", function()
	local w, a, b = world()
	w:duel(a, b)
	w:advance(D.Countdown + D.RoundTime)
	eq(w:last("roundEnd", a).draw, true)
	w:advance(2.5 + D.Countdown)
	w:align(a, b)
	w:throw(a)
	w:step(0.1)
	w:advance(D.RoundTime - 0.1 + 0.01)
	eq(w:last("roundEnd", a).wins[1], 1)
	eq(w:last("roundEnd", b).won, false)
end)

-- A duel reaching 1-1 still requires a final win and does not award early.
test("split rounds play a decider, winning streak bonus is capped", function()
	local w, a, b = world()
	a.d.Combat.Streak = 50
	w:duel(a, b)
	w:advance(D.Countdown)
	w:out(b)
	w:advance(2.5 + D.Countdown)
	w:out(a)
	eq(w:events("duelEnd", a), 0)
	eq(a.d.Coins, 0)
	eq(b.d.Coins, 0)
	w:advance(2.5 + D.Countdown)
	w:out(b)
	w:advance(100)
	eq(w:last("duelEnd", a).wins[1], 2)
	eq(w:last("duelEnd", a).wins[2], 1)
	eq(a.d.Coins, 80)
	eq(b.d.Coins, 14)
end)

-- Disconnect before a decisive point awards one forfeit.
test("forfeit once, no delayed duplicate payout", function()
	local w, a, b = world()
	w:duel(a, b)
	w:remove(b)
	w:advance(100)
	eq(w:last("duelEnd", a).forfeit, true)
	eq(w:events("duelEnd", a), 1)
	eq(a.d.Coins, 40)
	eq(b.d.Coins, 0)
	eq(a.zone, 0)
end)

-- Disconnect after the final point cannot change who won.
test("winner leaving after second point retains win", function()
	local w, a, b = world()
	w:duel(a, b)
	w:advance(D.Countdown)
	w:out(b)
	w:advance(2.5 + D.Countdown)
	w:out(b)
	eq(w:last("roundEnd", a).wins[1], 2)
	w:remove(a)
	w:advance(100)
	eq(a.d.Coins, 40)
	eq(b.d.Coins, 14)
	eq(b.d.Combat.Wins, 0)
	eq(w:events("duelEnd", b), 1)
end)

-- The schedule only opens on the advertised slot. A single queued player is sent home.
test("UTC slot, duplicate join, leave and minimum players", function()
	local w, a, b = world()
	eq(w.rs.FightNext, w.now + 1200)
	assert(not w:fire(a, "fightJoin"))
	w:advance(1200)
	eq(w.rs.FightState, "joining")
	assert(w:fire(a, "fightJoin"))
	w:fire(a, "fightJoin")
	eq(w.rs.FightQueued, 1)
	assert(w:fire(b, "fightJoin"))
	assert(w:fire(b, "fightLeave"))
	eq(w.rs.FightQueued, 1)
	w:advance(E.JoinWindow)
	eq(w.rs.FightState, "idle")
	eq(w:events("eventCancel", a), 1)
	eq(a.d.Coins, 0)
end)

-- Replicated queue count should update immediately on a disconnect.
test("disconnect updates visible queue size", function()
	local w, a, b = world()
	w.server.FightEvent.openNow()
	assert(w:fire(a, "fightJoin") and w:fire(b, "fightJoin"))
	w:remove(b)
	eq(w.rs.FightQueued, 1)
end)

-- Strongest and weakest pair together for four distinct powers.
test("power-balanced teams, no friendly fire, frozen power", function()
	local w, a, b, c, d = world(4)
	a.d.Snow = 40
	b.d.Snow = 25
	c.d.Snow = 15
	w:event()
	eq(a.attrs.Team, d.attrs.Team)
	eq(b.attrs.Team, c.attrs.Team)
	assert(a.attrs.Team ~= b.attrs.Team)
	local power = w.combat.fighter(a).power
	a.d.Snow = 0
	eq(w.combat.fighter(a).power, power)
	w:advance(2.1)
	w:align(a, d)
	w:throw(a)
	w:step(0.1)
	eq(d.attrs.Shield, 100)
	eq(w:events("fightHit"), 0)
end)

-- Aim through a deterministic gap. Protection absorbs one snowball. A credited
-- ring-out scores once, then normal respawn restores protection and shield.
test("protection, KO, respawn, MVP payout, cleanup", function()
	local w, a, b = world()
	w:event()
	local side = a.attrs.Team
	w:align(a, b)
	w:throw(a)
	w:step(0.1)
	eq(b.attrs.Shield, 100)
	w:advance(2.1)
	w:throw(a)
	w:step(0.1)
	eq(b.attrs.Shield, 90)
	w:out(b)
	eq(a.d.Combat.KOs, 1)
	eq(b.attrs.Shield, 0)
	eq(w.rs["Fight" .. side], 1)
	w:step(1)
	eq(w.rs["Fight" .. side], 1)
	w:advance(E.RespawnDelay - 1)
	eq(b.attrs.Shield, 100)
	w:align(a, b)
	w:throw(a)
	w:step(0.1)
	eq(b.attrs.Shield, 100)
	w:advance(E.Duration)
	eq(w:last("eventEnd", a).mvp, a.DisplayName)
	eq(w:last("eventEnd", a).mvpKOs, 1)
	eq(a.d.Coins, 140)
	eq(a.d.Combat.EventWins, 1)
	eq(w:events("EventWin", a), 1)
	eq(b.d.Coins, 20)
	eq(w.rs.FightState, "idle")
	eq(a.attrs.Team, nil)
	eq(b.attrs.Fight, nil)
	eq(b.zone, 0)
end)

-- Team members that leave or disconnect cannot collect a second reward later.
test("event leave after knockout and disconnect do not duplicate rewards", function()
	local w, a, b, c, d = world(4)
	w:event()
	-- Equal-power team order can vary. Remove one player from each side.
	if b.attrs.Team == c.attrs.Team then c, d = d, c end
	w:advance(2.1)
	w:out(b)
	assert(w:fire(b, "fightLeave"))
	assert(not w:fire(b, "fightLeave"))
	w:remove(c)
	w:advance(E.Duration + 10)
	eq(w:events("eventEnd", b), 0)
	eq(w:events("eventEnd", c), 0)
	eq(w:events("eventEnd", a), 1)
	eq(w:events("eventEnd", d), 1)
	eq(b.d.Coins, 0)
	eq(c.d.Coins, 0)
	eq(b.attrs.Team, nil)
	eq(b.attrs.Shield, nil)
	eq(b.zone, 0)
end)

test("empty team cancels, returns players and suppresses the stale payout timer", function()
	local w, a, b = world()
	w:event()
	w:remove(b)
	eq(w:events("eventCancel", a), 1)
	eq(w.rs.FightState, "idle")
	eq(a.attrs.Fight, nil)
	eq(a.zone, 0)
	w:advance(E.Duration + 5)
	eq(w:events("eventEnd", a), 0)
	eq(a.d.Coins, 0)
end)

test("queue prevents a duel, turning off requests closes a pending one", function()
	local w, a, b = world()
	w.server.FightEvent.openNow()
	assert(w:fire(a, "fightJoin"))
	assert(not w:fire(a, "challenge", b.UserId))
	assert(w:fire(a, "fightLeave"))
	assert(w:fire(a, "challenge", b.UserId))
	assert(w:fire(b, "duelRequests", false))
	eq(w:events("requestClosed", b), 1)
	assert(not w:fire(b, "duelRespond", {from = a.UserId, accept = true}))
end)

-- No winner and no MVP when nobody scored.
test("draw pays only the participation reward", function()
	local w, a, b = world()
	w:event()
	w:advance(E.Duration + 5)
	eq(a.d.Coins, 20)
	eq(b.d.Coins, 20)
	eq(w:last("eventEnd", a).winner, nil)
	eq(w:last("eventEnd", a).mvp, nil)
end)

-- Simulated resets should not let the same missing avatar score repeatedly.
test("absent avatar cannot give away repeat event points", function()
	local w, a, b = world()
	w:event()
	w:advance(2.1)
	local avatar = b.Character
	b.Character = nil
	w:step(0.1)
	w:advance(E.RespawnDelay)
	w:step(0.1)
	eq(w.rs["Fight" .. a.attrs.Team], 1)
	b.Character = avatar
	b.CharacterAdded:fire(avatar)
	w:advance(1)
	w:step(0.01)
	eq(b.attrs.Shield, 100)
	eq(w.rs["Fight" .. a.attrs.Team], 1)
end)

-- Shield breaks after ten legal throws. Invalid requests and repeats do not count.
test("server throw, cover, cooldown, shield knockout", function()
	local w, a, b = world()
	w:duel(a, b)
	w:advance(D.Countdown)
	w:align(a, b)
	w:throw(a, V.zero, V.zero)
	w:throw(a, "x", V.xAxis)
	eq(w:events("throw"), 0)
	w.blocked = true
	w:throw(a)
	w:step(0.1)
	eq(b.attrs.Shield, 100)
	w.blocked = false
	for i = 1, 10 do
		w:advance(C.ThrowCooldown)
		w:throw(a)
		w:throw(a)
		w:step(0.1)
		eq(b.attrs.Shield, 100 - i * 10)
	end
	eq(w:events("throw"), 11)
	eq(w:events("throwEnd"), 11)
	eq(w:events("fightKO"), 1)
	eq(a.d.Combat.KOs, 1)
	eq(w:last("roundEnd", a).wins[1], 1)
end)

-- An old hit does not grant credit for an unrelated later fall.
test("fall after credit expires", function()
	local w, a, b = world()
	w:duel(a, b)
	w:advance(D.Countdown)
	w:align(a, b)
	w:throw(a)
	w:step(0.1)
	w:advance(6.1)
	b.hum.Health = 0
	w:step(0.1)
	eq(a.d.Combat.KOs, 0)
	eq(w:last("roundEnd", a).wins[1], 1)
end)

-- Only actors in the current duel are eligible, even if positions overlap.
test("simultaneous duel isolation", function()
	local w, a, b, c, d = world(4)
	w:duel(a, b)
	w:duel(c, d)
	w:advance(D.Countdown)
	w:align(a, b)
	c.root.Position = a.root.Position + V.new(5, 0, 0)
	w:throw(a)
	w:step(0.1)
	eq(b.attrs.Shield, 90)
	eq(c.d.Combat.KOs, 0)
	local _, args = w:events("fightHit")
	eq(args[4], b)
end)

-- All broadcast snowball coordinates must be finite; rejecting or sanitizing is fine.
for _, case in {
	{"non-finite origin", V.new(0, 0 / 0, 0), V.xAxis},
	{"non-finite direction", nil, V.new(math.huge, 0, 0)},
} do
	test(case[1], function()
		local w, a, b = world()
		w:duel(a, b)
		w:advance(D.Countdown)
		w:throw(a, case[2], case[3])
		local _, args = w:events("throw")
		if args then
			assert(args[2].Magnitude < math.huge and args[3].Magnitude < math.huge, "invalid vector sent to clients")
		end
	end)
end

print(string.format("Fights %d passed, %d failed", totals.passed, totals.failed))
assert(totals.failed == 0, "check failures above")
