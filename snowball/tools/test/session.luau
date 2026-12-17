local fs=require("@lune/fs")
local lua=require("@lune/luau")
local r=require("@lune/roblox")
r.implementMethod("Instance", "WaitForChild", function(self,name) return self:FindFirstChild(name) end)
local s,shared={Remotes={Name="Remotes"},Event={Name="Event"},WorldEvent={Name="WorldEvent"}},{}
for _,name in {"Data","Shop","Social","Monetization","Main","Gameplay","Codes","Buddies","Quests","Badges"} do
    local path="src/server/"..name..(name=="Main" and ".server" or "")..".luau"
    if fs.isFile(path) then
        s[name]={Name=name,Source=fs.readFile(path),Parent=s}
    end
end
s.FindFirstChild=function(self,name)return self[name]end
for _,name in {"Config","Format","Formulas"} do
    shared[name]={Name=name,Source=fs.readFile("src/shared/"..name..".luau"),Parent=shared}
end
local function instance(class,parent)
    local p=r.Instance.new(class)
    if parent then p.Parent=parent end
    return p
end
local storage=instance("Folder")
local game={
    PlaceId=0,GameId=0,GetService=function(_,name)
        if name=="ServerStorage" then return storage end
        return {IsRunning=function()return true end,IsServer=function()return true end}
    end,
    ServerScriptService={Server=s},ReplicatedStorage={Shared=shared},HttpService={JSONEncode=function(_,v)return v end}
}
local function comp(src,env)
    return lua.load(src,{environment=env,debugName="QA",injectGlobals=true})()
end
local function main(src,mod)
    return comp(src,{
        game=game,script=mod,Enum=r.Enum,Color3=r.Color3,Vector3=r.Vector3,CFrame=r.CFrame,
        UDim=r.UDim,UDim2=r.UDim2,Instance={new=instance},Random={new=function()return {}end},
        require=function(m) return main(m.Source,m) end})
end
local cmd=fs.readFile("tools/test/studio/server-command.luau")
local out=main(cmd,{})
print(#out.passed,"passed",out.count,"total")
for _,v in out.failures do print(v) end

assert(#out.failures == 0 and out.count >= 19, "Studio server checks failed")
