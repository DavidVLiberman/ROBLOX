-- Rojo can package a script that exceeds the Luau local register limit.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local function check(dir)
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then
			check(path)
		elseif name:match("%.luau$") then
			luau.load(fs.readFile(path), { debugName = path })
		end
	end
end
check("src")
print("Luau sources compiled")
