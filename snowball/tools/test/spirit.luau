-- A second player leaving lowers the goal. Simulate the clock so both delayed
-- end callbacks can run, without waiting for two real Blizzards.
local luau = require("@lune/luau")
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local config = luau.load(fs.readFile("src/shared/Config.luau"), {
	environment = { Color3=roblox.Color3, Enum=roblox.Enum }, injectGlobals=true,
})()
local function signal()
	return { Connect = function(self, fn) self.fire = fn end }
end
local function entity()
	return { SetAttribute = function(self, key, value) self[key] = value end }
end
local a,b = entity(),entity()
local players = { PlayerAdded=signal(), PlayerRemoving=signal(), list={a,b} }
function players:GetPlayers() return self.list end
local rs = entity()
rs.Shared = {Config=config}
local now, queue, gifts = 1000, {}, 0
local gameDouble = { Players=players, ReplicatedStorage=rs, GetService=function(self,k) return self[k] end }
local model = { GetChildren=function() return {} end, SetAttribute=entity().SetAttribute }
local world = {GetServerTimeNow=function() return now end}
function world:FindFirstChild(key)
	if key=="GiantSnowman" then return model end
	return self
end
local tasks = {
	delay=function(delay,fn) table.insert(queue, { at=now+delay, fn=fn }) end,
	defer=function(fn) fn() end,
	spawn=function(fn,...) fn(...) end,
}
local event = luau.load(fs.readFile("src/server/Event.luau"), {
	environment={game=gameDouble,workspace=world,task=tasks,require=function(m) return m end},
	injectGlobals=true,
})()
event.onStart=function() gifts+=1 end
event.init()
assert(rs.SpiritGoal==46)
for _=1,5 do event.add(.2,a) end
for _=1,37 do event.add(1,b) end
assert(a.SpiritMine==1 and b.SpiritMine==37 and rs.SpiritPoints==38 and not event.active())
players.list={a}
players.PlayerRemoving.fire(b)
assert(event.active() and model.Awake and rs.SpiritGoal==38 and rs.SpiritPoints==0)
assert(gifts==1 and a.SpiritMine==0)
event.add(1,a)
assert(rs.SpiritPoints==0 and gifts==1)
local firstEnd=rs.BlizzardEnd
now+=10
event.start(30)
assert(rs.BlizzardEnd==firstEnd+30)
now=queue[1].at
queue[1].fn()
assert(event.active() and model.Awake)
now=queue[2].at
queue[2].fn()
assert(not event.active() and not model.Awake and rs.BlizzardEnd==0)
print("Spirit passed with two simulated players, departure, one goal, extension and sleep")
