-- Phone/tablet HUD: on every simulated device (tools/hud/sim.luau) nothing overlaps Roblox's
-- thumbstick or jump button, the top bar or another HUD piece, nothing is off-screen, and the
-- coverage / touch-target / text-size targets in HudLayout.TARGETS hold. Desktop is reported only.
-- Run from the game folder: lune run tools/test/hud.luau   (pictures: python3 tools/hud/coverage.py)
local process = require("@lune/process")
local Sim = require("../hud/sim")

local failed = 0
for _, r in Sim.run() do
	local fails = Sim.check(r)
	local line = string.format("%-15s %-8s cover %5.1f%%  target %3.0fpt  text %4.1fpt", r.name, r.mode, r.coverage, r.minTarget, r.minText)
	if #fails == 0 then
		print("ok  " .. line)
	else
		failed += #fails
		print("FAIL " .. line)
		for _, f in fails do
			print("       " .. f)
		end
	end
end
if failed > 0 then
	print(failed .. " HUD layout problem(s); see python3 tools/hud/coverage.py for pictures")
	process.exit(1)
end
print("HUD layout ok on every phone and tablet")
