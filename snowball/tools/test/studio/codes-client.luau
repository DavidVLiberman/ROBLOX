-- Client, one fresh unpublished local Play only. Uses real Action to verify code rewards.
assert(game.PlaceId==0 and game.GameId==0 and game:GetService("RunService"):IsRunning() and game:GetService("RunService"):IsClient())
local p=game.Players.LocalPlayer
assert(p:GetAttribute("Loaded"))
local f=game.ReplicatedStorage.Remotes.Action
local results={}
for _,code in {" flake ","FLAKE","smash","SMASH"} do
    local ok,msg=f:InvokeServer("redeem",code)
    table.insert(results,{ok,msg})
end
assert(results[1][1] and results[3][1] and results[1][2]==results[3][2])
assert(not results[2][1] and not results[4][1] and results[2][2]=="Already redeemed" and results[4][2]=="Already redeemed")
return game.HttpService:JSONEncode(results)
