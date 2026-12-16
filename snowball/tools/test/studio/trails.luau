-- Run in the local Play client, after the HUD loads, using a temporary LocalScript.
assert(game.PlaceId == 0 and game:GetService("RunService"):IsClient())
local player=game.Players.LocalPlayer
local b=require(player.PlayerScripts.Client.Balls)
local list={}
local original = require(player.PlayerScripts.Client.Effects).quality < 1
local camera=workspace.CurrentCamera
for i=1,24 do
 local r=Instance.new("Part")
 r.Anchored=true r.Transparency=1 r.CanCollide=false
 r.Position=camera.CFrame.Position+Vector3.new(i,0,if i<=12 then 20 else 350)
 r.Parent=workspace
 local ball=r:Clone() ball.Anchored=false ball.Name="TrailTest"..i ball.Parent=workspace.Snowballs
 local weld=Instance.new("Weld") weld.Part0=r weld.Part1=ball weld.Name="BallWeld" weld.Parent=ball
 r.AssemblyLinearVelocity=Vector3.new(0,0,24)
 list[i]={r,ball}
end
local function verify(low)
 b.setLowGraphics(low)
 task.wait(.6)
 local n=0
 for i,a in list do
  local t=a[2]:FindFirstChildWhichIsA("ParticleEmitter",true)
  local rate=t and t.Rate or 0
  if rate>0 then n+=1 end
  assert(rate==(if not low and i<=12 then 12 else 0),"trail "..i.." rate "..rate)
 end
 print("QA PASS remote trails",low,n)
end
verify(false) verify(true)
b.setLowGraphics(original)
for _,a in list do a[1]:Destroy() a[2]:Destroy() end
