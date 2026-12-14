-- Opens the built place and checks the pieces the scripts depend on.
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local game = roblox.deserializePlace(fs.readFile("SnowballSmash.rbxl"))
local ws = game:GetService("Workspace")
local map = ws:FindFirstChild("Map")
assert(map, "Map missing")
local function need(path)
	local cur = game
	for name in string.gmatch(path, "[^%.]+") do
		cur = cur:FindFirstChild(name)
		assert(cur, "missing " .. path)
	end
	return cur
end
for _, p in { "Workspace.Map.Hub.GiantSnowman.Head", "Workspace.Map.Hub.Leaderboard.Board", "Workspace.Map.Spawns.Hub",
	"Workspace.Map.Hub.SpawnLocation", "ServerScriptService.Server.Main", "ServerScriptService.Server.Gameplay",
	"ReplicatedStorage.Shared.Config", "StarterPlayer.StarterPlayerScripts.Client.Main", "StarterPlayer.StarterPlayerScripts.Client.UI" } do
	need(p)
end
for k = 1, 5 do
	need("Workspace.Map.Spawns.Zone" .. k)
	local zone = need("Workspace.Map.Props.Zone" .. k)
	local n = 0
	for _, m in zone:GetChildren() do
		assert(m:GetAttribute("Req") and m:GetAttribute("Radius") and m.PrimaryPart, "bad prop " .. m.Name)
		n += 1
	end
	local gate = need("Workspace.Map.Gates.Gate" .. k)
	assert(gate:GetAttribute("Zone") == k)
	print(("zone %d: %d props, wall=%s"):format(k, n, tostring(gate:FindFirstChild("Wall") ~= nil)))
end
local pads = 0
for _, d in map:GetDescendants() do
	if d.Name == "SellPad" then pads += 1 end
end
print("sell pads:", pads)
print("script classes:", need("ServerScriptService.Server.Main").ClassName, need("StarterPlayer.StarterPlayerScripts.Client.Main").ClassName, need("ServerScriptService.Server.Data").ClassName)
print("OK")
