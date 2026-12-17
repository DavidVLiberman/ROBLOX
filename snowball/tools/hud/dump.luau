-- Prints the simulator's results as JSON (read by tools/hud/coverage.py).
-- Run from the game folder: lune run tools/hud/dump.luau [plan-module.luau]
-- The optional module returns a plan(vpX, vpY, touch, areaW, areaH) to compare with.
local serde = require("@lune/serde")
local process = require("@lune/process")
local Sim = require("./sim")

local planFn = nil
if process.args[1] then
	planFn = Sim.loadModule(process.args[1]).plan
end
local results = Sim.run(planFn)
for _, r in results do
	r.fails = Sim.check(r)
	r.warnings = Sim.warnings(r)
	for _, k in { "minTarget", "plusTarget", "minText", "minTextAll", "minCaption" } do
		if r[k] == math.huge then
			r[k] = nil
		end
	end
end
print(serde.encode("json", { targets = Sim.HudLayout.TARGETS, results = results }))
