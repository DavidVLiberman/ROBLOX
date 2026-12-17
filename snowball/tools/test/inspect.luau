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
local audit = require("./mapSafety")
local models = roblox.deserializeModel(fs.readFile("map/Map.rbxm"))
assert(#models == 1)
audit(models[1])
audit(map)
need("StarterPlayer.StarterPlayerScripts.Client.StarterTrail")
local config = require("@lune/luau").load(need("ReplicatedStorage.Shared.Config").Source, {
	environment = { Color3 = roblox.Color3, Enum = roblox.Enum },
})()
-- Zones the map has built (Spawns.Zone1..N). Config can list more: those show "Coming soon".
local spawns = need("Workspace.Map.Spawns")
local built = 0
while spawns:FindFirstChild("Zone" .. (built + 1)) do
	built += 1
end
assert(built >= 5 and built <= #config.Zones, "map zones vs Config.Zones: " .. built)
local total = 0
for k = 1, built do
	local zone = need("Workspace.Map.Props.Zone" .. k)
	local tiers = {}
	for _, tier in config.Zones[k].PropTiers do
		tiers[tier.Name .. "=" .. tier.Req] = true
	end
	local n = 0
	local target, found = config.FirstTargets[k] or config.Zones[k].PropTiers[1], false
	for _, m in zone:GetChildren() do
		assert(m:GetAttribute("Req") and m:GetAttribute("Radius") and m.PrimaryPart and m.PrimaryPart == m:FindFirstChild("Root"), "bad prop " .. m.Name)
		assert(m:GetAttribute("Req") >= target.Req, "target preview too high in zone " .. k)
		-- Every prop is one of the zone's Config.Zones[k].PropTiers (name and Req), so prices fit the economy.
		assert(tiers[m.Name .. "=" .. m:GetAttribute("Req")], ("zone %d prop %s (Req %s) is not in its PropTiers"):format(k, m.Name, tostring(m:GetAttribute("Req"))))
		if m.Name == target.Name and m:GetAttribute("Req") == target.Req then found = true end
		n += 1
		if k <= 5 then total += 1 end
	end
	assert(found, "target preview missing in zone " .. k)
	local gate = need("Workspace.Map.Gates.Gate" .. k)
	assert(gate:GetAttribute("Zone") == k)
	if k > 1 then assert(gate:FindFirstChild("Wall") and gate:FindFirstChild("PromptPart")) end
	print(("zone %d: %d props, wall=%s"):format(k, n, tostring(gate:FindFirstChild("Wall") ~= nil)))
end
print(("map has %d of %d zones"):format(built, #config.Zones))
local pads = 0
for _, d in map:GetDescendants() do
	if d.Name == "SellPad" then pads += 1 end
end
assert(total == 163 and pads >= 11, "zones 1-5 props / sell pads changed")
print("sell pads:", pads)
print("script classes:", need("ServerScriptService.Server.Main").ClassName, need("StarterPlayer.StarterPlayerScripts.Client.Main").ClassName, need("ServerScriptService.Server.Data").ClassName)
-- Legacy chat throws a ChatScript error per player and ignores the VIP prefix (OnIncomingMessage).
assert(tostring(game:GetService("TextChatService").ChatVersion) == "Enum.ChatVersion.TextChatService", "TextChatService must be the chat version")
print("OK")
