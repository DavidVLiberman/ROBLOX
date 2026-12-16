-- Temporary LocalScript for a fresh local Play session. Start in the village.
-- Heading toward a platform or taking manual control can interrupt this route.
assert(game.PlaceId == 0 and game:GetService("RunService"):IsClient())
local p=game.Players.LocalPlayer
local h=p.Character:FindFirstChildOfClass("Humanoid")
local start=os.clock()
local location=p.Character:GetPivot().Position
print("QA spawn",location)
for _,v in {{0,-58},{-22.5,3},{-22.5,82},{-22.5,133},{-65,186},{-80,200}} do
 h:MoveTo(Vector3.new(v[1],3,v[2]))
 if not h.MoveToFinished:Wait() then print("missed point",v[2],p.Character:GetPivot().Position) end
end
local elapsed=os.clock()-start
task.wait(.5)
print("QA route",elapsed,p.Character:GetPivot().Position,p.leaderstats.Coins.Value)
