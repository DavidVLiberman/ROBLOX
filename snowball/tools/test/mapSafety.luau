-- Only static geometry and the existing signs, prompts and lights are allowed.
local allowed = {
	Folder=true, Model=true, Part=true, WedgePart=true, SpawnLocation=true,
	MeshPart=true, SurfaceGui=true, TextLabel=true, PointLight=true, ProximityPrompt=true,
}
-- MeshContent -> TextureContent. Comments identify the reviewed Creator Store listings.
local reviewed = {
	["14315360405"]="14315360463", -- pine 14315360533
	["110820643820185"]="103448181310997", -- cabin 102622214045075
	["1239333924"]="", -- fence 1239333934
	["2557003083"]="", -- rock 2557003106
	["3251267544"]="3251267581", -- snowman 3251267607
	["6889249624"]="", -- lamp 6889249663
}
return function(map)
	assert(map.ClassName == "Model" and map.Name == "Map")
	local count, seen = 0, {}
	for _, p in map:GetDescendants() do
		assert(allowed[p.ClassName], "Unexpected map class: " .. p.ClassName .. " " .. p.Name)
		if p:IsA("MeshPart") then
			local id = p.MeshContent.Uri:match("^rbxassetid://(%d+)$")
			local texture = assert(reviewed[id], "Unreviewed mesh " .. tostring(id))
			assert((p.TextureContent.Uri or "") == (texture == "" and "" or "rbxassetid://" .. texture), "Unreviewed texture on " .. p.Name)
			assert(p.Anchored and not p.CanTouch and not p.CanCollide and #p:GetChildren() == 0, "Unexpected mesh behavior")
			assert(next(p:GetAttributes()) == nil and #p:GetTags() == 0, "Unexpected mesh metadata")
			seen[id] = true
			count += 1
		end
	end
	for id in reviewed do assert(seen[id], "Missing mesh " .. id) end
	print("Reviewed static meshes:", count)
end
