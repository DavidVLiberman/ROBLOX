-- Dumps the map's parts between two Z values as JSON for tools/map/render_zones.py.
--   lune run tools/map/export_parts.luau <zmin> <zmax> <out.json>
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local luau = require("@lune/luau")

local zmin, zmax, out = tonumber(process.args[1]) or -200, tonumber(process.args[2]) or 5000, process.args[3] or "parts.json"
local map = roblox.deserializeModel(fs.readFile("map/Map.rbxm"))[1]
local meshKind = {
	["14315360405"] = "pine", ["110820643820185"] = "cabin", ["1239333924"] = "fence",
	["2557003083"] = "rock", ["3251267544"] = "snowman", ["6889249624"] = "lamp",
}
local list = {}
for _, d in map:GetDescendants() do
	if d:IsA("BasePart") then
		local p = d.CFrame.Position
		local far = d.Size.Magnitude > 600
		if far or (p.Z >= zmin and p.Z <= zmax) then
			local shape = "Block"
			if d:IsA("WedgePart") then
				shape = "Wedge"
			elseif d:IsA("MeshPart") then
				shape = "Mesh:" .. (meshKind[d.MeshContent.Uri:match("(%d+)$") or ""] or "?")
			elseif d:IsA("Part") then
				shape = string.match(tostring(d.Shape), "%.(%w+)$") or "Block"
			end
			local top = d
			while top.Parent and top.Parent ~= map do
				top = top.Parent
			end
			local living = d.Parent and d.Parent:IsA("Model") and d.Parent:GetAttribute("Req") ~= nil
			table.insert(list, {
				name = d.Name,
				group = top.Name,
				model = if d.Parent and d.Parent:IsA("Model") then d.Parent.Name else "",
				prop = living,
				shape = shape,
				size = { d.Size.X, d.Size.Y, d.Size.Z },
				cf = { d.CFrame:GetComponents() },
				color = { d.Color.R, d.Color.G, d.Color.B },
				t = d.Transparency,
				mat = string.match(tostring(d.Material), "%.(%w+)$"),
				light = d:FindFirstChildOfClass("PointLight") ~= nil,
			})
		end
	end
end
-- Zone moods for the renderer (sky colour and time of day).
local Config = luau.load(fs.readFile("src/shared/Config.luau"), {
	environment = { Color3 = roblox.Color3, Enum = roblox.Enum, math = math, string = string, table = table, tostring = tostring, setmetatable = setmetatable },
})()
local zones = {}
for i, z in Config.Zones do
	local p = z.Palette
	zones[i] = { name = z.Name, sky = { p.Sky.R, p.Sky.G, p.Sky.B }, fog = { p.Fog.R, p.Fog.G, p.Fog.B }, hour = p.Hour }
end
fs.writeFile(out, serde.encode("json", { parts = list, zones = zones, length = Config.ZoneLength }))
print(("exported %d parts (z %d..%d) to %s"):format(#list, zmin, zmax, out))
