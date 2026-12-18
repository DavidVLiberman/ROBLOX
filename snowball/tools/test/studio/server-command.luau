-- Execute directly with MCP execute_luau(Server) in unpublished Play only.
-- Compile current modules with fake services, players and a memory-only DataStore.
assert(game.PlaceId == 0 and game.GameId == 0 and game:GetService("RunService"):IsRunning() and game:GetService("RunService"):IsServer())
local s = game.ServerScriptService.Server
local storage = game:GetService("ServerStorage")
assert(not storage:FindFirstChild("SnowballSessionProbe"))
local box = Instance.new("Folder")
box.Name = "SnowballSessionProbe"
box.Parent = storage
local function run()
local wrappers = {}
local function wrap(name, src)
    local m = Instance.new("ModuleScript")
    m.Name = name
    m.Source = "return function(game,script,require,task,os,warn,workspace)\n" .. src .. "\nend"
    m.Parent = box
    wrappers[name] = require(m)
end
for _, name in {"Data","Social","Monetization","Buddies","Quests","Shop"} do
    if s:FindFirstChild(name) then wrap(name,s[name].Source) end
end
local gameplay,n=s.Gameplay.Source:gsub("return Gameplay%s*$", "return Gameplay,makeBall,checkAvalanche,protectedUntil,balls")
assert(n == 1, "Gameplay source mismatch")
wrap("Gameplay",gameplay)
local added=assert(s.Main.Source:match("(local function onPlayerAdded.-)Players%.PlayerAdded:Connect"))
wrap("Main", "local Data = require(script.Parent.Data)\n" .. added .. "\nreturn onPlayerAdded")
local shared = game.ReplicatedStorage.Shared
local function copy(t)
    if type(t) ~= "table" then return t end
    local c = {}
    for k,v in t do c[k]=copy(v) end
    return c
end
local conf = require(shared.Config)
local no = function() end
local function signal()
    local f = {}
    function f:Connect(handler) self.h = handler end
    return f
end
local function user(id)
    local p={Name="Dummy"..id,DisplayName="Dummy"..id,Parent=true,UserId=id,attrs={},CharacterAdded=signal(),CharacterRemoving=signal()}
    function p:Kick(reason) self.kicked=reason end
    function p:GetAttribute(k) return self.attrs[k] end
    function p:SetAttribute(k,v) self.attrs[k]=v end
    function p:IsFriendsWithAsync(other) return other~=99 and self.UserId~=99 end
    function p:GetJoinData() return {LaunchData=self.launch} end
    return p
end
local function world()
    local w={now=1000000,players={},pushes=0,calls=0,data={},serial=0,deps={},cfg=copy(conf)}
    local fx={FireClient=no,FireAllClients=no}
    w.deps.Remotes={Notify=fx,Effect=fx,Knockback={FireClient=function() w.pushes+=1 end},Action={}}
    w.deps.Event={active=function()return false end,add=no}
    w.deps.WorldEvent={mult=function()return 1 end,mods=function()return {} end}
    w.deps.Codes=require(s.Codes)
    w.deps.Badges={award=no,onLeave=no} -- badge IDs are 0 until the owner creates them
    local function dep(mod)
        assert(mod,"unresolved dependency")
        if mod==shared.Config then return w.cfg end
        if mod==shared.Formulas or mod==shared.Format then return require(mod) end
        return assert(w.deps[mod.Name],mod.Name)
    end
    local info={GetUserIds=function()return {1}end,GetMetadata=function()return {test=true}end}
    local store={}
    function store:UpdateAsync(key,fn)
        w.calls+=1
        if w.offline then error("simulated outage") end
        if w.conflict then fn(copy(w.data[key]),info) w.data[key]=w.conflict w.conflict=nil end
        local result,ids,metadata=fn(copy(w.data[key]),if w.data[key] then info else nil)
        if result==nil then return nil end
        w.ids,w.metadata=ids,metadata
        w.data[key]=copy(result)
        return copy(result)
    end
    local ws=Instance.new("Folder",box)
    local providers={
        Players={GetPlayers=function()return w.players end},
        DataStoreService={GetDataStore=function() if w.missing then error("no storage") end return store end},
        HttpService={GenerateGUID=function() w.serial+=1 return "qa_"..w.serial end},
        ReplicatedStorage={Shared=shared},
        RunService={IsStudio=function()return false end},
        MaterialService=ws,
        MarketplaceService={UserOwnsGamePassAsync=function() w.passCalls=(w.passCalls or 0)+1 if w.passCalls<3 then error("temporary failure") end return true end},
    }
    local gameDouble={JobId="this-server",GetService=function(_,key) return assert(providers[key],key) end,BindToClose=function(_,fn) w.close=fn end}
    local osDouble={clock=function()return w.now end,time=function()return w.now end}
    local function sync(fn,...) return fn(...) end
    local taskDouble={wait=function(dt) w.now+=dt or 0.01 end,spawn=sync,delay=function(_,fn,...)return fn(...)end,defer=sync}
    function w:module(name)
        local args=if name=="Data" then {spawn=no,wait=taskDouble.wait} else taskDouble
        local mod,make,check,shields,balls=wrappers[name](gameDouble,s[name],dep,args,osDouble,no,ws)
        if name=="Gameplay" then w.make,w.check,w.shields,w.balls=make,check,shields,balls end
        w.deps[name]=mod
        return mod
    end
    function w:actor(id)
        local p=user(id)
        table.insert(self.players,p)
        local m=Instance.new("Model",box)
        local head=Instance.new("Part",m) head.Name="Head"
        local root=Instance.new("Part",m) root.Name="HumanoidRootPart" m.PrimaryPart=root
        local hum=Instance.new("Humanoid",m) hum.Name="Humanoid"
        p.Character=m
        local d=assert(self.deps.Data.load(p))
        return p,d
    end
    function w:init()
        self:module("Data")
        if wrappers.Buddies then self:module("Buddies") end
        if wrappers.Quests then self:module("Quests") end
        return self:module("Gameplay")
    end
    return w
end
local passed,failures={},{}
local function test(name,fn)
    local ok,err=pcall(fn)
    if ok then table.insert(passed,name) else table.insert(failures,name.." "..tostring(err)) end
end
test("reconcile and release",function()
    local w=world() local d=w:module("Data") local p=user(1)
    w.data.p_1={Coins=56,Settings={Sfx=false}}
    local a=assert(d.load(p))
    assert(a.Coins==56 and a.Settings.LowGfx==false and a.Settings.Sfx==false)
    if wrappers.Buddies then assert(a.Buddies.Hatched==0 and a.Quests.Day==-1) end
    -- New egg keys reach old saves (one-time flags start false; Buddies.onPlayer acts on them).
    assert(type(a.Buddies.Eggs)=="table" and a.Buddies.FreeEgg==false and a.Buddies.GlobesConverted==false and a.Settings.SkipHatch==false)
    a.Coins=101 assert(d.save(p) and w.data.p_1.Coins==101 and w.data.p_1._lock)
    assert(w.metadata.test and w.ids[1]==1)
    d.release(p)
    assert(w.data.p_1._lock==nil and d.get(p)==nil and not d.save(p))
    assert(d.load(user(1)).Coins==101)
end)
test("fresh lock blocks final retry",function()
    local w=world() local d=w:module("Data") local p=user(1)
    w.data.p_1={Coins=55,_lock={job="prior",t=w.now}}
    assert(not d.load(p) and not d.get(p) and w.calls==6 and w.data.p_1._lock.job=="prior")
end)
test("same-server quick rejoin",function()
    local w=world() local d=w:module("Data")
    assert(d.load(user(1)) and not d.load(user(1)))
end)
test("take stale lock and fence older autosave and release",function()
    local w=world() local d=w:module("Data") local prior=user(1) local nextPlayer=user(1)
    local a=assert(d.load(prior)) a.Coins=999 w.now+=121
    local b=assert(d.load(nextPlayer)) b.Coins=100
    assert(d.save(nextPlayer) and not d.save(prior))
    d.release(prior)
    assert(w.data.p_1.Coins==100 and w.data.p_1._lock~=nil)
end)
test("UpdateAsync conflict rechecks lock",function()
    local w=world() local d=w:module("Data") local p=user(1)
    assert(d.load(p))
    w.conflict={Coins=101,_lock={job="other",session="different",t=w.now}}
    assert(not d.save(p) and w.data.p_1.Coins==101)
end)
test("load outage kicks dummy before spawning",function()
    local w=world() w.offline=true local d=w:module("Data") local p=user(1)
    w:module("Main")(p)
    assert(w.calls==6 and p.kicked and p.kicked:find("rejoin") and not d.get(p) and not p:GetAttribute("Loaded"))
end)
test("missing live store fails closed",function()
    local w=world() w.missing=true local d=w:module("Data")
    assert(not d.load(user(1)))
end)
test("friend cap, leave and non-friends",function()
    local w=world() local g=w:init() local p,a=w:actor(1) local base=g.rate(p,a,1)
    local social=w:module("Social")
    w.players={p,user(2),user(3),user(4),user(5),user(99)}
    social.onPlayer(p)
    assert(p:GetAttribute("FriendsHere")==4 and math.abs(g.rate(p,a,1)/base-1.3)<1e-6)
    w.players={p,user(2),user(99)}
    social.onLeave(user(3))
    assert(p:GetAttribute("FriendsHere")==1 and math.abs(g.rate(p,a,1)/base-1.1)<1e-6)
end)
test("Share Link once across rejoin",function()
    local w=world() w:init() local p,a=w:actor(1) local social=w:module("Social")
    p.launch="" social.onPlayer(p) assert(not a.WelcomeBoost)
    p.launch="share_smash" social.onPlayer(p) assert(a.WelcomeBoost and a.BoostEnds==w.now+300)
    w.deps.Data.release(p) w.now+=20
    local q,b=w:actor(1) q.launch="different" social.onPlayer(q)
    assert(b.WelcomeBoost and b.BoostEnds==a.BoostEnds)
end)
test("VIP pass retry, single tag, respawn",function()
    local w=world() w:init() local p=w:actor(1)
    w.cfg.GamePasses={VIP={Id=1}}
    local vip=w:module("Monetization")
    vip.onPlayer(p) vip.vipTag(p)
    assert(w.passCalls==3 and p:GetAttribute("VIP") and p:GetAttribute("Pass_VIP"))
    assert(#p.Character.Head:GetChildren()==1 and p.Character.Head.VipTag.TextLabel.Text=="VIP")
    local other=w:actor(2)
    p.CharacterAdded.h(other.Character)
    assert(other.Character.Head.VipTag.TextLabel.Text=="VIP")
end)
test("Shop codes award once, reject invalid",function()
    local w=world() w:init() local p,d=w:actor(1) local shop=w:module("Shop")
    shop.init() shop.onPlayer(p)
    local f=w.deps.Remotes.Action.OnServerInvoke
    assert(f(p,"redeem"," flake ") and d.Coins==200 and not f(p,"redeem","FLAKE"))
    assert(f(p,"redeem","SMASH") and d.Coins==400 and not f(p,"redeem","smash"))
    assert(not f(p,"redeem",{}) and not f(p,"redeem","NOPE") and d.Coins==400)
end)
local function collide(aOpt,vOpt,aZ,vZ,centerZ,elapsed,hit,attackerShield)
    local w=world() local g=w:init()
    local a,ad=w:actor(1) local v,vd=w:actor(2)
    ad.Zones["4"]=true vd.Zones["4"]=true
    ad.PvP=aOpt vd.PvP=vOpt
    ad.Snow=28 vd.Snow=10
    w.make(a,a.Character) w.make(v,v.Character)
    assert(w.shields[v]==w.now+8 and w.shields[a]==w.now+8)
    local function at(z) return Vector3.new(0,4,720+z) end
    a.Character.HumanoidRootPart.Position=at(aZ)
    v.Character.HumanoidRootPart.Position=at(vZ)
    w.balls[a].part.Position=at(centerZ)
    w.balls[v].part.Position=at(vZ+4)
    w.now+=elapsed
    if attackerShield then g.shield(a) end
    w.check(a,ad,4)
    if hit then
        assert(vd.Snow==7 and ad.Snow==31 and w.pushes==1)
        w.check(a,ad,4)
        assert(vd.Snow==7 and w.pushes==1)
    else
        assert(vd.Snow==10 and ad.Snow==28 and w.pushes==0)
    end
end
test("spawn shield",function() collide(true,true,70,75,75,7.9,false) end)
test("attacker still shielded",function() collide(true,true,70,75,75,9,false,true) end)
test("victim safe strip",function() collide(true,true,54,49,51,9,false) end)
test("attacker safe strip",function() collide(true,true,49,54,54,9,false) end)
test("ball safe strip",function() collide(true,true,54,51,49,9,false) end)
test("attacker opted out",function() collide(false,true,70,75,75,9,false) end)
test("victim opted out",function() collide(true,false,70,75,75,9,false) end)
test("both opted in after shield, then cooldown",function() collide(true,true,70,75,75,9,true) end)
return {passed=passed,failures=failures,count=#passed+#failures}
end
local ok,result=pcall(run)
box:Destroy()
assert(ok,tostring(result))
return game.HttpService:JSONEncode(result)
