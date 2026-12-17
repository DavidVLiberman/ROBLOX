-- MCP execute_luau(Client) in local Play. No real purchases or messages.
-- Test callbacks from a copy of the client module with local responses, measure the real HUD too.
assert(game.PlaceId==0 and game.GameId==0 and game:GetService("RunService"):IsRunning() and game:GetService("RunService"):IsClient())
local p=game.Players.LocalPlayer
local client=assert(p.PlayerScripts:FindFirstChild("Client"))
local pg=p.PlayerGui
local hud=assert(pg:FindFirstChild("SnowballHUD"),"HUD not ready")
local report={viewport=tostring(workspace.CurrentCamera.ViewportSize),insets=tostring(hud.ScreenInsets),liveButtons=0,liveLabels=0}
for _,o in hud:GetDescendants() do
    if o:IsA("TextButton") and o.Name=="Face" then
        assert(o.Parent:FindFirstChild("Lip"),"missing candy lip")
        report.liveButtons+=1
    end
end
for _,o in workspace.Map.Props:GetDescendants() do
    if o.Name=="ReqLabel" and o:IsA("BillboardGui") and o.Enabled then report.liveLabels+=1 end
end
assert(report.liveButtons>=8)
local function temp(name,source)
    assert(not client:FindFirstChild(name))
    local m=Instance.new("ModuleScript")
    m.Name=name
    m.Source=source
    m.Parent=client
    local ok,r=pcall(require,m)
    m:Destroy()
    assert(ok,tostring(r))
    return r
end
local setChat=temp("TestVipPrefix","return function(game)\n"..client.VipChat.Source.."\nend")
local vip=false
local chat={}
setChat({GetService=function(_,name)
    if name=="TextChatService" then return chat end
    assert(name=="Players")
    return {GetPlayerByUserId=function(_,id)
        if id==100 then return {GetAttribute=function(_,k) return k=="VIP" and vip end} end
    end}
end})
local msg={TextSource={UserId=100}, PrefixText="Test"}
local plain=chat.OnIncomingMessage(msg).PrefixText
vip=true
local gold=chat.OnIncomingMessage(msg).PrefixText
local system=chat.OnIncomingMessage({PrefixText=""}).PrefixText
assert(not plain:find("VIP") and gold:find("%[VIP%]") and gold:find("Test") and not system:find("VIP"))
report.prefix=gold
local source=client.UI.Source
local function replace(pattern,repl)
    local count
    source,count=source:gsub(pattern,function()return repl end)
    assert(count==1,"expected one match for "..pattern)
end
replace("local Action = remotes[^\n]+",[[
local Action={calls=0,InvokeServer=function(self,key)
    if key=="giftTimes" then return true,13,{} end
    if key=="redeem" then return true,"Code redeemed: +200 coins" end
    assert(key=="rebirth")
    self.calls+=1
    return false
end}
UI.taps={}
UI.press={}
]])
replace('local Config = require%(Shared:WaitForChild%("Config"%)%)',[[
local Config=table.clone(require(Shared.Config))
Config.Products=table.clone(Config.Products)
Config.Products.StarterPack=table.clone(Config.Products.StarterPack)
]])
for _,name in {"Balls","Buddies","Effects","Audio","AutoRoll","Quests"} do
    source=source:gsub("local "..name.." = require%(script%.Parent%."..name.."%)","local "..name.." = setmetatable({quality=1,propKinds=function()return {}end},{__index=function()return function()end end})")
end
replace('player:GetAttributeChangedSignal%("FriendsHere"%):Connect%(refreshInviteTile%)','')
replace('b%.Activated:Connect%(function%(%)','UI.press[b]=press\n UI.taps[b]=function()')
replace('onClick%(%)%s*end%)%s*if o%.cost','onClick()\n end\n if o.cost')
replace('return UI%s*$', [=[
function UI.exercise(results)
    gui.Name="SnowballQA"
    gui.DisplayOrder=100
    gui.Parent=player.PlayerGui
    state={Coins=30000000,Snow=0,DailyDay=0,LastDaily=0,BoostEnds=0,Levels={Capacity=0,Power=0,Speed=0},Rebirths=0,Tutorial=4,Zones={["1"]=true},BoughtOnce={},Skins={Classic=true}}
    rescale()
    frame()
    task.wait(0.2)
    local function face(text)
        for _,b in content:GetDescendants() do
            if b:IsA("TextButton") and b.Text==text then return b end
        end
        error("missing button "..text)
    end
    local function within(panel)
        local p,z=panel.AbsolutePosition-gui.AbsolutePosition,panel.AbsoluteSize
        return p.X>=-1 and p.Y>=-1 and p.X+z.X<=gui.AbsoluteSize.X+1 and p.Y+z.Y<=gui.AbsoluteSize.Y+1
    end
    results.rail={rail.Gift.sub.Text,rail.Daily.sub.Text,rail.Invite.sub.Text,rail.Starter.holder.Visible}
    assert(rail.Gift.sub.Text~="" and rail.Daily.sub.Text=="READY!" and rail.Invite.sub.Text~="")
    assert(rail.Starter.holder.Visible==(Config.Products.StarterPack.Id~=0))
    UI.taps[rail.Daily.face]()
    task.wait(.4)
    assert(openName=="Rewards" and window.Visible)
    results.menuFits=within(window)
    results.menuSize=tostring(window.AbsoluteSize)
    local first=rewardsRefs.daily
    updateRewardsTimers()
    assert(first.Parent and rewardsRefs.daily==first)
    UI.press[first](true)
    task.wait(.12)
    assert(first.Position.Y.Offset>0)
    UI.press[first](false)
    task.wait(.17)
    assert(first.Position.Y.Offset==0)
    results.candy=true
    UI.taps[rail.Gift.face]()
    assert(openName=="Rewards")
    openWindow("Store")
    for _,tab in STORE_TABS do
        UI.taps[face(tab[2])]()
        assert(storeTab==tab[1])
        results[tab[1]]=#storeItems(tab[1])
    end
    assert(results.Passes==5 and results.Coins+results.Boosts==7)
    openWindow("Rebirth")
    UI.taps[face("REBIRTH!")]()
    assert(Action.calls==0)
    UI.taps[face("TAP AGAIN TO REBIRTH")]()
    assert(Action.calls==1)
    results.rebirthRequests=Action.calls
    closeWindow()
    assert(act("redeem","dummy"))
    task.wait(.4)
    assert(rewardCard.Visible and rewardCurrent.amount==200 and rewardDim.Visible)
    results.reward=rewardTitle.Text
    results.rewardFits=within(rewardCard)
    UI.taps[_awesomeFace]()
    task.wait(.36)
    results.coinsInFlight=0
    for _,c in coinPool do
        if c.busy and c.frame.Visible then results.coinsInFlight+=1 end
    end
    assert(results.coinsInFlight>0)
    Config.Products.StarterPack.Id=123
    frame()
    assert(rail.Starter.holder.Visible)
    UI.taps[rail.Starter.face]()
    task.wait(.45)
    assert(buyHolder.Visible and laterBtn.Visible and rewardCard.Visible)
    results.starterFits=within(rewardCard)
    results.starter=buyFace.Text
    closeReward()
    task.wait(.7)
    for _,c in coinPool do assert(not c.busy and not c.frame.Visible) end
    UI.banner("TEST",C.purple,.45)
    task.wait(.42)
    assert(banner.Visible and bannerText.Text=="TEST")
    task.wait(.9)
    assert(not banner.Visible)
    results.banner=true
end
function UI.cleanup()
    if blur then blur:Destroy() end
    gui:Destroy()
end
return UI
]=])
local ui=temp("TestScreens",source)
local before=hud.Enabled
hud.Enabled=false
local ok,err=pcall(ui.exercise,report)
hud.Enabled=before
ui.cleanup()
if not ok then report.error=tostring(err) end
return game.HttpService:JSONEncode(report)
