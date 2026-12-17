--!strict
-- Where the always-visible HUD sits on each kind of screen. Pure numbers, no Instances:
-- UI.luau's rescale() and Fight.layout() apply the plan, and tools/hud (the coverage simulator
-- and tools/test/hud.luau) run the very same plan() to check it on phone-sized screens.
--
-- Units: plan() returns UDim2-style numbers in HUD design units. The ScreenGui's UIScale
-- multiplies every offset by plan.scale, so on screen 1 unit = plan.scale points.
local HudLayout = {}

-- Phones (short side < 600pt): sizes copied from the phone HUDs of top Roblox simulators
-- (docs/research-mobile-ui.md, medians over Pet Simulator 99, Bee Swarm, Grow a Garden, Steal a
-- Brainrot, Blade Ball, BGSI, Muscle Legends, PSX). Every size is a FRACTION OF THE SCREEN
-- HEIGHT H (vp.Y) unless it says pt or u (design units), so the HUD takes the same share of
-- the screen on every phone. uiScale stays clamp(min(vp.X / scaleW, vp.Y / scaleH)), which is
-- vp.Y / 700 on every phone, so the fixed-design panels are fixed fractions too: coin pill
-- 58u = 8.3%H, rebirth pill 30u, fight scoreboard 78u = 11%H.
HudLayout.PHONE = {
	scaleW = 1200, scaleH = 700, minScale = 0.5, maxScale = 0.95,
	edge = 0.02, -- gap from the safe-area edges
	gap = 0.015, -- gap between HUD pieces
	minHit = 44, -- pt: every tap target (an invisible hit frame grows small icons to this)
	boostBeside = true, -- boost / VIP pill beside the rebirth pill, so the menu fits above the thumbstick
	-- Menu: a 2-column stack on the left, top edge about 26%H, bottom edge at most 66%H
	-- (median 1 column; PS99 3x3, BGSI 4x2), icons 8.5%H on a 10%H pitch. Only the most-used
	-- tiles show; "More" pops the rest out (median: about 6-8 buttons visible in total).
	menu = { icon = 0.085, pitch = 0.10, cols = 2, top = 0.26, bottom = 0.66, show = { "Upgrades", "Rebirth", "Store" } },
	-- Rail (gift, daily, starter, invite): a column on the right edge from about 20%H, ending
	-- at least 7%H above Roblox's jump button. The top-right corner stays for Roblox's menu.
	rail = { icon = 0.085, pitch = 0.10, top = 0.20, bottom = 0.60, jumpGap = 0.07 },
	spirit = { w = 0.47, h = 0.06 }, -- top centre, one row (top bars: BSS 5.2%H, Muscle 11%H)
	bar = { w = 0.62, bottom = 0.02 }, -- snow bar, bottom centre, between the thumbstick and jump zones
	side = { w = 0.17, h = 0.12 }, -- AUTO / SELL, stacked right of the bar (primary actions: 10-12%H)
	toast = { w = 380, max = 2 }, -- u wide, how many stack
	fight = {
		throw = 0.17, -- THROW, above the jump button (action buttons: 14-17%H)
		throwGap = 0.04,
		leave = { w = 0.3, h = 0.12 }, -- top-right
	},
}

-- Tablets (touch, short side >= 600pt): the full 10-tile menu in 2 columns, the same rules.
HudLayout.TABLET = {
	scaleW = 1200, scaleH = 700, minScale = 0.5, maxScale = 0.95,
	edge = 0.016,
	gap = 0.012,
	minHit = 44,
	menu = { icon = 0.062, pitch = 0.08, cols = 2, top = 0.22, bottom = 0.66 },
	rail = { icon = 0.062, pitch = 0.08, top = 0.2, bottom = 0.6, jumpGap = 0.05 },
	spirit = { w = 0.43, h = 0.055 },
	bar = { w = 0.42, bottom = 0.02 },
	side = { w = 0.11, h = 0.075 },
	toast = { w = 480, max = 3 },
	fight = { throw = 0.14, throwGap = 0.03, leave = { w = 0.2, h = 0.085 } },
}

-- What tools/test/hud.luau (and coverage.py --check) enforce on every simulated phone and
-- tablet. coverage: % of the screen the always-visible HUD covers (competitor median 13.5%;
-- target 12% on phones and 10% on tablets, hard cap 15%). minHit: smallest tap target in pt
-- (Apple 44pt). minText: smallest HUD text in pt; icon captions (the small names under menu
-- and rail icons, 2.2%H in the top games) only need minCaption. On top of these, nothing may
-- overlap Roblox's thumbstick / jump zones, the top bar, the clear centre or each other.
HudLayout.TARGETS = {
	phone = { coverage = 12, coverageCap = 15, minHit = 44, minText = 11, minCaption = 6 },
	tablet = { coverage = 10, coverageCap = 15, minHit = 44, minText = 11, minCaption = 8 },
}

-- Roblox's own touch controls and the areas the top games keep clear. TouchGui uses the default
-- (safe-area) insets, so the jump button sits in the same area as our ScreenGui, which uses
-- CoreUISafeInsets: everything is already below the 58pt top bar and inside notches.
--  * jump: 70pt at UDim2.new(1, -95, 1, -90) when min(area) <= 500, else 120pt at (1, -170, 1, -210)
--  * thumbstick: the bottom 32%H of the left 40% of the width
--  * centre: the middle third of the width from 30%H to 78%H stays free for the game (top-centre
--    bars like BSS's honey bar or Muscle Legends' 11%H pills sit above it)
HudLayout.ROBLOX = { topBar = 58, thumbW = 0.4, thumbH = 0.32, centreTop = 0.3, centreBottom = 0.78 }

export type Rect = { x0: number, y0: number, x1: number, y1: number }
-- Screen rects. left/top/areaW/areaH: the safe area the ScreenGui (and TouchGui) fill.
function HudLayout.zones(vpX: number, vpY: number, left: number?, top: number?, areaW: number?, areaH: number?): { thumb: Rect, jump: Rect, centre: Rect }
	local R = HudLayout.ROBLOX
	local l, t = left or 0, top or R.topBar
	local aw, ah = areaW or vpX, areaH or vpY - t
	local thumb = { x0 = 0, y0 = vpY * (1 - R.thumbH), x1 = l + aw * R.thumbW, y1 = vpY }
	local jump
	if math.min(aw, ah) <= 500 then
		jump = { x0 = l + aw - 95, y0 = t + ah - 90, x1 = l + aw - 25, y1 = t + ah - 20 }
	else
		jump = { x0 = l + aw - 170, y0 = t + ah - 210, x1 = l + aw - 50, y1 = t + ah - 90 }
	end
	local centre = { x0 = vpX / 3, y0 = vpY * R.centreTop, x1 = vpX * 2 / 3, y1 = vpY * R.centreBottom }
	return { thumb = thumb, jump = jump, centre = centre }
end

-- One placed element: AnchorPoint (ax, ay), Position (sx, ox, sy, oy), Size offsets (w, h).
export type El = { ax: number, ay: number, sx: number, ox: number, sy: number, oy: number, w: number, h: number }
local function el(ax: number, ay: number, sx: number, ox: number, sy: number, oy: number, w: number, h: number): El
	return { ax = ax, ay = ay, sx = sx, ox = ox, sy = sy, oy = oy, w = w, h = h }
end
HudLayout.el = el

function HudLayout.kind(vpX: number, vpY: number, touch: boolean): string
	if not touch then
		return "desktop"
	end
	return if math.min(vpX, vpY) >= 600 then "tablet" else "phone"
end

-- Desktop: exactly the layout the game shipped with before phones got their own numbers.
local function desktop(vpX: number, vpY: number): any
	local tile = 78
	return {
		kind = "desktop",
		scale = math.clamp(math.min(vpX / 1280, vpY / 800), 0.55, 1.15),
		windowBase = 1,
		stats = el(0, 0, 0, 12, 0, 12, 270, 130),
		boost = { x = 18, y = 98, w = 230 },
		caption = { menu = { x = -2, wo = 4, y = 0.66, h = 0.3 }, rail = { x = -2, wo = 4, y = 0.64, h = 0.32 } },
		spirit = el(0.5, 0, 0.5, 0, 0, 12, 420, 70),
		spiritBar = { title = true, x = 14, y = 36, wo = -28, h = 24 },
		bottom = el(0.5, 1, 0.5, 0, 1, -18, 480, 120),
		side = { w = 130, h = 69 },
		autoPos = { ax = 1, ay = 0, sx = 0, ox = -46, sy = 0, oy = 54 },
		sellPos = { ax = 0, ay = 0, sx = 1, ox = 14, sy = 0, oy = 54 },
		menu = el(0, 0.5, 0, 12, 0.5, 20, 172, 430),
		menuCell = 78,
		menuGap = 10,
		menuCols = 2,
		menuShow = nil, -- every tile, no "More"
		hitExtra = 0,
		rail = el(1, 0.5, 1, -12, 0.5, -40, tile + 6, 4 * tile + 3 * 10 + 6),
		railTile = tile,
		railGap = 10,
		railRow = false,
		railTop = false,
		toast = { w = 560, y = 92, yEvent = 128, max = 4 },
		join = el(0.5, 1, 0.5, 0, 1, -150, 360, 74),
		fight = {
			top = el(0.5, 0, 0.5, 0, 0, 12, 440, 78),
			shield = el(0.5, 1, 0.5, 0, 1, -24, 420, 56),
			throw = el(1, 1, 1, -30, 1, -175, 112, 112),
			leave = el(1, 0, 1, -18, 0, 15, 156, 66),
		},
	}
end

-- Phones and tablets. areaW/areaH: the ScreenGui's size (screen minus top bar and notches).
local function touchPlan(vpX: number, vpY: number, areaW: number, areaH: number, L: any, kind: string): any
	local H = vpY
	local s = math.clamp(math.min(vpX / L.scaleW, vpY / L.scaleH), L.minScale, L.maxScale)
	local function u(pts: number): number -- points -> design units
		return math.floor(pts / s + 0.5)
	end
	-- Where the gui area sits on the screen (CoreUISafeInsets: top bar, notches, home bar).
	local left = (vpX - areaW) / 2
	local top = math.min(HudLayout.ROBLOX.topBar, vpY - areaH)
	local z = HudLayout.zones(vpX, vpY, left, top, areaW, areaH)
	local edge, gap = L.edge * H, L.gap * H
	local lip = 5 * s -- button() draws a 5u lip under each face

	local p: any = { kind = kind, scale = s, compactText = true } -- UI.luau shortens the rebirth / zone text on touch screens
	-- Coin / rebirth pills, top-left (fixed design: 270u wide, pills 94u tall). The boost / VIP
	-- pill goes beside the rebirth pill so the menu can start right under the coin pills.
	p.stats = el(0, 0, 0, u(edge), 0, u(edge), 270, 130)
	p.boost = if L.boostBeside then { x = 254, y = 64, w = 170 } else { x = 18, y = 98, w = 230 }
	local statsRight = left + edge + (p.boost.x + p.boost.w) * s -- screen x
	local statsBottom = top + edge + (p.boost.y + 30) * s -- screen y

	-- Spirit bar, top centre, one row: the bar fills the panel, the title goes into its text.
	local spiritH = u(L.spirit.h * H)
	p.spirit = el(0.5, 0, 0.5, 0, 0, u(edge), u(L.spirit.w * H), spiritH)
	p.spiritBar = { title = false, x = 5, y = 5, wo = -10, h = spiritH - 10 }

	-- Icons and their invisible hit frames: the icon is icon*H, the hit frame at least minHit.
	local function tiles(T: any)
		local icon = T.icon * H
		local hit = math.max(icon + lip, L.minHit + 1) -- (+lip: the face is the icon minus its lip)
		local pitch = math.max(T.pitch * H, hit)
		return u(icon), u(pitch) - u(icon), u(hit) - u(icon), (hit - icon) / 2
	end

	-- Menu: columns on the left under the coin pills.
	local cell, mgap, extra, overhang = tiles(L.menu)
	-- Icon captions: wider than the icon (into the hit frame) so they stay readable.
	local cap = { x = -math.floor(4 + extra / 2), wo = 8 + extra, y = 0.6, h = 0.4 }
	p.caption = { menu = cap, rail = cap }
	local cols = L.menu.cols
	local count = if L.menu.show then #L.menu.show + 1 else 10
	local rows = math.ceil(count / cols)
	p.menuCell, p.menuGap, p.menuCols, p.menuShow, p.hitExtra = cell, mgap, cols, L.menu.show, extra
	local mx = u(math.max(edge, overhang + 1))
	local mTop = math.max(L.menu.top * H, statsBottom + overhang + 2) - top
	p.menu = el(0, 0, 0, mx, 0, u(mTop), cols * cell + (cols - 1) * mgap, rows * cell + (rows - 1) * mgap)
	-- "More" flyout: the other tiles, 4 per row, to the right of the menu.
	p.flyout = el(0, 0, 0, mx + p.menu.w + mgap, 0, u(mTop), 4 * cell + 3 * mgap, 2 * cell + mgap)
	p.flyoutCols = 4

	-- Rail: a column on the right edge, from rail.top*H, ending jumpGap*H above the jump button
	-- (moved up if four tiles would not fit).
	local rcell, rgap, _, rover = tiles(L.rail)
	p.railTile, p.railGap, p.railRow, p.railTop = rcell, rgap, false, true
	local railH = (4 * rcell + 3 * rgap) * s
	local limit = z.jump.y0 - L.rail.jumpGap * H - rover
	local rTop = math.max(top + edge + rover, math.min(L.rail.top * H, limit - railH)) - top
	p.rail = el(1, 0, 1, -u(math.max(edge, rover + 1)), 0, u(rTop), rcell, 4 * rcell + 3 * rgap)

	-- Snow bar + AUTO/SELL (stacked right of the bar, nearest the free right thumb): centred,
	-- but kept inside the gap between the thumbstick and the jump button.
	local sideW = math.max(L.side.w * H, L.minHit + 1)
	local sideH = math.max(L.side.h * H, L.minHit + 1 + lip)
	local lo = z.thumb.x1 - left + gap + 28 * s -- gui x where the free gap starts (the bar's snowflake sticks out 28u)
	local hi = z.jump.x0 - left - gap
	local barPts = math.min(L.bar.w * H, hi - lo - sideW - gap)
	local groupW = barPts + gap + sideW
	local groupX = math.clamp(areaW / 2 - groupW / 2, lo, math.max(lo, hi - groupW))
	local barCentre = groupX + barPts / 2
	p.bottom = el(0.5, 1, 0, u(barCentre), 1, -u(L.bar.bottom * H), u(barPts), 120)
	p.side = { w = u(sideW), h = u(sideH) }
	p.autoPos = { ax = 0, ay = 0, sx = 1, ox = u(gap), sy = 0, oy = 118 - p.side.h }
	p.sellPos = { ax = 0, ay = 0, sx = 1, ox = u(gap), sy = 0, oy = 118 - 2 * p.side.h - u(gap) }

	-- Toasts: under the spirit bar (and the fight scoreboard, which takes its place).
	local below = u(edge) + math.max(spiritH, 78) + u(gap)
	p.toast = { w = math.min(L.toast.w, u(2 * (vpX / 2 - statsRight - gap))), y = below, yEvent = u(edge) + spiritH + 36 + u(gap), max = L.toast.max }
	p.toast.yEvent = math.max(p.toast.yEvent, below)
	-- Snowball Fight JOIN card: just above the snow bar.
	p.join = el(0.5, 1, 0, u(barCentre), 1, -u(L.bar.bottom * H) - 140 - u(gap), 360, 74) -- 140: above the next-goal button too
	-- Windows (Store, Upgrades...) keep their readable size even though the HUD shrank:
	-- scale them back up, as far as the screen's height allows.
	local fit = (vpY - 40) / (460 * s)
	p.windowBase = if kind == "phone" then math.max(1, math.min(fit, 0.64 / s)) else 1

	-- Fight HUD: scoreboard top centre, shield where the snow bar was, THROW above the jump
	-- button, Leave in the top-right corner.
	local throw = math.max(L.fight.throw * H, L.minHit + 1 + lip)
	local jumpCx = (z.jump.x0 + z.jump.x1) / 2 - left
	local throwX = math.min(jumpCx, areaW - edge - throw / 2)
	local shieldPts = math.min(420 * s, hi - lo)
	local shieldX = math.clamp(areaW / 2, lo + shieldPts / 2, math.max(lo + shieldPts / 2, hi - shieldPts / 2))
	p.fight = {
		top = el(0.5, 0, 0.5, 0, 0, u(edge), 440, 78),
		shield = el(0.5, 1, 0, u(shieldX), 1, -u(L.bar.bottom * H), u(shieldPts), 56),
		throw = el(0.5, 1, 0, u(throwX), 0, u(z.jump.y0 - top - L.fight.throwGap * H), u(throw), u(throw)),
		leave = el(1, 0, 1, -u(edge), 0, u(edge), u(math.max(L.fight.leave.w * H, L.minHit + 1)), u(math.max(L.fight.leave.h * H, L.minHit + 1 + lip))),
	}
	return p
end

-- areaW/areaH: the ScreenGui's AbsoluteSize (pass nil to assume only the top bar is inset).
function HudLayout.plan(vpX: number, vpY: number, touch: boolean, areaW: number?, areaH: number?, layouts: any?): any
	local kind = HudLayout.kind(vpX, vpY, touch)
	if kind == "desktop" then
		return desktop(vpX, vpY)
	end
	local aw = if areaW and areaW > 0 then areaW else vpX
	local ah = if areaH and areaH > 0 then areaH else vpY - HudLayout.ROBLOX.topBar
	local L = (layouts or HudLayout)[if kind == "tablet" then "TABLET" else "PHONE"]
	return touchPlan(vpX, vpY, aw, ah, L, kind)
end

return HudLayout
