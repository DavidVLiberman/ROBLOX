-- HUD coverage simulator. Places every HUD rectangle on a device screen the way Roblox does
-- (AnchorPoint, Position scale + offset, Size, all offsets times the ScreenGui's UIScale), using
-- the same HudLayout.plan() that UI.luau's rescale() applies, then measures it.
--
-- The plan says where each HUD piece goes. What is INSIDE each piece (pill and label offsets,
-- button lips and paddings) mirrors the element definitions in src/client/UI.luau and
-- src/client/Fight.luau: if you change one of those, change the matching line here.
local fs = require("@lune/fs")
local luau = require("@lune/luau")

local Sim = {}

local function loadModule(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = { math = math, string = string, table = table } })()
end
Sim.loadModule = loadModule
Sim.HudLayout = loadModule("src/client/HudLayout.luau")

-- Landscape screens in Roblox points. inset = device safe area (notch / home bar) that
-- CoreUISafeInsets keeps the HUD out of, on top of Roblox's 58pt top bar.
Sim.DEVICES = {
	{ id = "iphone-se", name = "iPhone SE", w = 667, h = 375, touch = true, inset = { l = 0, r = 0, b = 0 } },
	{ id = "iphone-14", name = "iPhone 14", w = 844, h = 390, touch = true, inset = { l = 47, r = 47, b = 21 } },
	{ id = "iphone-pro-max", name = "iPhone Pro Max", w = 932, h = 430, touch = true, inset = { l = 59, r = 59, b = 21 } },
	{ id = "android-20x9", name = "Android 20:9", w = 800, h = 360, touch = true, inset = { l = 0, r = 0, b = 0 } },
	{ id = "android-small", name = "Small Android", w = 640, h = 360, touch = true, inset = { l = 0, r = 0, b = 0 } },
	{ id = "ipad", name = "iPad", w = 1024, h = 768, touch = true, inset = { l = 0, r = 0, b = 0 } },
	{ id = "android-tablet", name = "Android tablet", w = 1280, h = 800, touch = true, inset = { l = 0, r = 0, b = 0 } },
	{ id = "desktop", name = "Desktop 1080p", w = 1920, h = 1080, touch = false, inset = { l = 0, r = 0, b = 0 } },
}

local LIP = 5 -- UI.luau button(): the face is the holder minus a 5u lip

type Rect = { x0: number, y0: number, x1: number, y1: number }
local function rect(x0: number, y0: number, w: number, h: number): Rect
	return { x0 = x0, y0 = y0, x1 = x0 + w, y1 = y0 + h }
end
local function wh(r: Rect): (number, number)
	return r.x1 - r.x0, r.y1 - r.y0
end
-- A child placed in a parent rect: AnchorPoint, Position (scale, offset), Size (scale, offset).
local function place(p: Rect, s: number, ax, ay, sx, ox, sy, oy, ws, wo, hs, ho): Rect
	local pw, ph = wh(p)
	local w, h = ws * pw + wo * s, hs * ph + ho * s
	return rect(p.x0 + sx * pw + ox * s - ax * w, p.y0 + sy * ph + oy * s - ay * h, w, h)
end
local function placeEl(p: Rect, s: number, e: any): Rect
	return place(p, s, e.ax, e.ay, e.sx, e.ox, e.sy, e.oy, 0, e.w, 0, e.h)
end
local function inter(a: Rect, b: Rect): number
	local w = math.min(a.x1, b.x1) - math.max(a.x0, b.x0)
	local h = math.min(a.y1, b.y1) - math.max(a.y0, b.y0)
	return if w > 0 and h > 0 then w * h else 0
end

-- Text width in ems for Fredoka One (TextScaled): narrow punctuation, wide emoji.
local function ems(text: string): number
	local n = 0
	for _, c in utf8.codes(text) do
		if c == 0xFE0F or c == 0x200D then
			continue -- emoji variation selector / joiner
		elseif c == 32 or c == 183 or c == 46 or c == 44 or c == 58 or c == 33 or c == 39 then
			n += 0.3
		elseif c > 0x2000 then
			n += if c == 0x2014 then 0.9 else 1.15
		elseif c >= 65 and c <= 90 then
			n += 0.64
		else
			n += 0.55
		end
	end
	return n
end
-- TextScaled size for a sample string in a box, allowing up to `lines` wrapped lines.
local function textSize(box: Rect, sample: string, lines: number?): number
	local w, h = wh(box)
	local e = ems(sample)
	local best = 0
	for n = 1, lines or 1 do
		best = math.max(best, math.min(h / n, w * n / e))
	end
	return best
end

function Sim.measure(dev: any, plan: any, mode: string): any
	local s = plan.scale
	local screen = rect(0, 0, dev.w, dev.h)
	local topBar = Sim.HudLayout.ROBLOX.topBar
	local area = rect(dev.inset.l, topBar, dev.w - dev.inset.l - dev.inset.r, dev.h - topBar - dev.inset.b)
	local items = {}
	local function add(group: string, name: string, r: Rect, kind: string, core: boolean, extra: any?): any
		local it = { group = group, name = name, rect = r, kind = kind, core = core }
		if extra then
			for k, v in extra do
				it[k] = v
			end
		end
		table.insert(items, it)
		return it
	end
	-- A text label: its box, its estimated text height, and (for labels on a transparent
	-- background) the area the letters actually cover.
	local function text(group, name, box: Rect, sample: string, core: boolean, align: string?, lines: number?, ink: boolean?, caption: boolean?)
		local size = textSize(box, sample, lines)
		local inkW = math.min(box.x1 - box.x0, size * ems(sample))
		local bw, bh = wh(box)
		local x0 = if align == "left" then box.x0 else box.x0 + (bw - inkW) / 2
		local inkRect = rect(x0, box.y0 + (bh - size) / 2, inkW, size)
		add(group, name, if ink then inkRect else box, if ink then "ink" else "text", core, { textPt = size, sample = sample, caption = caption })
	end
	-- UI.luau button(): holder -> face (minus the lip) with UIPadding; the face is the touch target.
	local function button(group, name, holder: Rect, core: boolean, caption: string?, padTB: number?, secondary: boolean?, hitExtra: number?): Rect
		local hw, hh = wh(holder)
		local face = rect(holder.x0, holder.y0, hw, hh - LIP * s)
		local target = math.min(hw, hh - LIP * s)
		if hitExtra and hitExtra > 0 then
			-- UI.luau button({hit = true}): an invisible "Hit" TextButton, holder + extra, centred.
			local e = hitExtra * s
			local hit = rect(holder.x0 - e / 2, holder.y0 - e / 2, hw + e, hh + e)
			add(group, name .. " hit", hit, "hit", core)
			target = math.max(target, math.min(hw + e, hh + e))
		end
		add(group, name, face, "button", core, { targetPt = target, secondary = secondary })
		if caption then
			local fw, fh = wh(face)
			local pad = (padTB or 0.12) * fh
			text(group, name .. " text", rect(face.x0 + 6 * s, face.y0 + pad, fw - 12 * s, fh - 2 * pad), caption, core)
		end
		return face
	end

	-- Stats (UI.luau "Top-left stats"): coin pill 58u, coin icon, "+", rebirth and boost pills.
	local stats = placeEl(area, s, plan.stats)
	local coinPill = place(stats, s, 0, 0, 0, 0, 0, 0, 1, 0, 0, 58)
	add("stats", "coin pill", coinPill, "panel", true)
	add("stats", "coin icon", place(coinPill, s, 0, 0.5, 0, -6, 0.5, 0, 0, 66, 0, 66), "icon", true)
	text("stats", "coins", place(coinPill, s, 0, 0, 0, 70, 0, 6, 1, -118, 1, -12), "1.25M", true, "left")
	button("stats", "+", place(coinPill, s, 1, 0.5, 1, -6, 0.5, 0, 0, 38, 0, 39), true, nil, nil, true)
	local rebirth = place(stats, s, 0, 0, 0, 18, 0, 64, 0, 230, 0, 30)
	add("stats", "rebirth pill", rebirth, "panel", true)
	text("stats", "rebirth", place(rebirth, s, 0, 0, 0, 12, 0, 3, 1, -24, 1, -6), if plan.compactText then "♻️ 3 (x2)  ⚔️ 1.2K" else "Rebirth 3 (x2)   Power 1.2K", true, "left")
	if mode == "rolling" then -- hidden during fights (UI.luau frame())
		local boost = place(stats, s, 0, 0, 0, plan.boost.x, 0, plan.boost.y, 0, plan.boost.w, 0, 30)
		add("stats", "boost pill", boost, "panel", false)
		text("stats", "boost", place(boost, s, 0, 0, 0, 12, 0, 3, 1, -24, 1, -6), "2x Snow: 4:59", false, "left")
	end

	local toastPos = plan.toast.y
	if mode == "rolling" then
		-- Spirit bar + event pill.
		local spirit = placeEl(area, s, plan.spirit)
		add("spirit", "spirit", spirit, "panel", true)
		local sb = plan.spiritBar
		if sb.title then
			text("spirit", "spirit title", place(spirit, s, 0, 0, 0, 10, 0, 4, 1, -20, 0, 26), "Team Spirit · sell half +2 · smash +1", true)
		end
		local sbar = place(spirit, s, 0, 0, 0, sb.x, 0, sb.y, 1, sb.wo, 0, sb.h)
		text("spirit", "spirit count", sbar, (if sb.title then "" else "Spirit ") .. "12.5 / 40  ·  you +2.5", true)
		local ev = place(spirit, s, 0.5, 0, 0.5, 0, 1, 6, 0.9, 0, 0, 30)
		add("event", "event pill", ev, "panel", false)
		text("event", "event", place(ev, s, 0, 0, 0, 10, 0, 3, 1, -20, 1, -6), "Winter Fest · 2x SNOW · 1d 4h", false)

		-- Right rail: Gift, Daily, (Starter), Invite.
		local rail = placeEl(area, s, plan.rail)
		local t, g = plan.railTile * s, plan.railGap * s
		local tiles = { { "Gift", true }, { "Daily", true }, { "Starter", false }, { "Invite", true } }
		for i, tt in tiles do
			local holder
			local total = 4 * t + 3 * g
			if plan.railRow then
				holder = rect(rail.x1 - total + (i - 1) * (t + g), rail.y0, t, t)
			else
				local _, rh = wh(rail)
				local y0 = if plan.railTop then rail.y0 else rail.y0 + (rh - total) / 2
				holder = rect(rail.x1 - t, y0 + (i - 1) * (t + g), t, t)
			end
			local face = button("rail", tt[1], holder, tt[2], nil, nil, nil, plan.hitExtra)
			local fw, fh = wh(face)
			local content = rect(face.x0 + 6 * s, face.y0 + 2 * s, fw - 12 * s, fh - 4 * s)
			local cp = plan.caption.rail
			text("rail", tt[1] .. " label", place(content, s, 0, 0, 0, cp.x, cp.y, 0, 1, cp.wo, cp.h, 0), "CLAIM!", tt[2], nil, nil, nil, true)
		end

		-- Menu grid: 10 tiles, icon + name.
		local menu = placeEl(area, s, plan.menu)
		local c, mg = plan.menuCell * s, plan.menuGap * s
		-- UI.luau MENU order; with plan.menuShow only those + "More" stay, the rest go to the flyout.
		local names = { "Upgrades", "Zones", "Rebirth", "Skins", "Rewards", "Codes", "Store", "Settings", "Buddies", "Duels" }
		local inMenu, inFly = {}, {}
		local show = {}
		for _, k in plan.menuShow or {} do
			show[k] = true
		end
		for _, nm in names do
			table.insert(if plan.menuShow and not show[nm] then inFly else inMenu, nm)
		end
		if plan.menuShow then
			table.insert(inMenu, "More")
		end
		local function grid(group, list, frame: Rect, cols: number, core: boolean)
			for i, nm in list do
				local col, row = (i - 1) % cols, (i - 1) // cols
				local face = button(group, nm, rect(frame.x0 + col * (c + mg), frame.y0 + row * (c + mg), c, c), core, nil, nil, nil, plan.hitExtra)
				local fw, fh = wh(face)
				local content = rect(face.x0 + 6 * s, face.y0 + 0.12 * fh, fw - 12 * s, fh * 0.76)
				local cp = plan.caption.menu
				text(group, nm .. " label", place(content, s, 0, 0, 0, cp.x, cp.y, 0, 1, cp.wo, cp.h, 0), nm, core, nil, nil, nil, true)
			end
		end
		grid("menu", inMenu, menu, plan.menuCols, true)
		if plan.flyout and #inFly > 0 then
			grid("more", inFly, placeEl(area, s, plan.flyout), plan.flyoutCols, false)
		end

		-- Snow bar group: hint, zone name, bar, AUTO / SELL, next-goal button.
		local bottom = placeEl(area, s, plan.bottom)
		text("bottom", "hint", place(bottom, s, 0, 0, 0, 0, 0, 0, 1, 0, 0, 30), "Fill your ball, then sell it for coins!", false, nil, 1, true)
		text("bottom", "zone name", place(bottom, s, 0, 0, 0, 0, 0, 32, 1, 0, 0, 24), if plan.compactText then "Blizzard Summit  x600  ⚔️ off" else "Blizzard Summit  x600 snow  Avalanche off", true, nil, 1, true)
		local bar = place(bottom, s, 0, 0, 0, 0, 0, 62, 1, 0, 0, 50)
		add("bottom", "snow bar", bar, "panel", true)
		add("bottom", "bar icon", place(bar, s, 0.5, 0.5, 0, 4, 0.5, 0, 0, 64, 0, 64), "icon", true)
		text("bottom", "bar text", place(bar, s, 0, 0, 0, 40, 0, 6, 1, -60, 1, -12), "FULL!  1.2K / 2.5K", true)
		local sw, sh = plan.side.w, plan.side.h
		local a, b = plan.autoPos, plan.sellPos
		button("bottom", "AUTO", place(bottom, s, a.ax, a.ay, a.sx, a.ox, a.sy, a.oy, 0, sw, 0, sh), true, "AUTO ON")
		button("bottom", "SELL", place(bottom, s, b.ax, b.ay, b.sx, b.ox, b.sy, b.oy, 0, sw, 0, sh), false, "SELL")
		button("bottom", "next goal", place(bottom, s, 0.5, 1, 0.5, 0, 0, 29, 0.94, 0, 0, 49), false)

		-- Snowball Fight JOIN card (shown while a fight is filling up).
		local join = placeEl(area, s, plan.join)
		add("join", "join card", join, "panel", false)
		text("join", "join text", place(join, s, 0, 0, 0, 12, 0, 6, 1, -160, 1, -12), "Snowball Fight in 12s 3 joined", false, "left", 2)
		button("join", "JOIN", place(join, s, 1, 0.5, 1, -10, 0.5, 0, 0, 136, 0, 56), false, "LEAVE")
	else
		-- Fight HUD (Fight.luau): scoreboard, shield, THROW (touch) or hint (PC), Leave.
		local f = plan.fight
		local top = placeEl(area, s, f.top)
		add("fight top", "scoreboard", top, "panel", true)
		text("fight top", "round", place(top, s, 0, 0, 0, 10, 0, 4, 1, -20, 0, 30), "SNOWBALL FIGHT  ·  2:59  ·  you're BLUE", true)
		text("fight top", "score", place(top, s, 0, 0, 0, 10, 0, 38, 1, -20, 0, 32), "RED 12   —   9 BLUE", true)
		local shield = placeEl(area, s, f.shield)
		add("shield", "shield", shield, "panel", true)
		text("shield", "shield text", place(shield, s, 0, 0, 0, 10, 0, 6, 1, -20, 1, -12), "Shield 100 / 100   ·   Power 1.2M", true)
		if dev.touch then
			button("throw", "THROW", placeEl(area, s, f.throw), true, "THROW")
		else
			text("hint", "throw hint", place(area, s, 0.5, 1, 0.5, 0, 1, -88, 0, 520, 0, 26), "Hold click or F to throw · aim with the mouse", true, nil, 1, true)
		end
		button("leave", "Leave", placeEl(area, s, f.leave), true, "End practice")
		toastPos = plan.toast.y
	end
	-- Toasts: up to 3 (4 on PC) stacked under the top bar.
	local holder = place(area, s, 0.5, 0, 0.5, 0, 0, toastPos, 0, plan.toast.w, 0, 300)
	local th = if dev.touch then 46 else 40
	for i = 1, plan.toast.max do
		local tr = place(holder, s, 0.5, 0, 0.5, 0, 0, (i - 1) * (th + 6), 1, -20, 0, th)
		add("toast", "toast " .. i, tr, "toast", false)
		text("toast", "toast text " .. i, place(tr, s, 0, 0, 0, 8, 0, 4, 1, -16, 1, -8), "Auto-roll ON · move or jump to stop", false, nil, 2)
	end

	-- Measurements ------------------------------------------------------------------------
	local res: any = { device = dev.id, name = dev.name, w = dev.w, h = dev.h, mode = mode, kind = plan.kind, scale = s, problems = {}, items = items, area = area }
	local zones = Sim.HudLayout.zones(dev.w, dev.h, area.x0, area.y0, area.x1 - area.x0, area.y1 - area.y0)
	res.zones = if dev.touch then zones else nil
	local function problem(msg: string)
		table.insert(res.problems, msg)
	end
	-- Coverage: union of everything always on screen, 1pt grid.
	local grid = buffer.create(dev.w * dev.h)
	for _, it in items do
		if it.core and it.kind ~= "text" and it.kind ~= "hit" then
			local r = it.rect
			for y = math.max(0, math.floor(r.y0)), math.min(dev.h, math.ceil(r.y1)) - 1 do
				buffer.fill(grid, y * dev.w + math.max(0, math.floor(r.x0)), 1, math.max(0, math.min(dev.w, math.ceil(r.x1)) - math.max(0, math.floor(r.x0))))
			end
		end
	end
	local covered = 0
	for i = 0, dev.w * dev.h - 1 do
		covered += buffer.readu8(grid, i)
	end
	res.coverage = covered / (dev.w * dev.h) * 100
	-- Touch targets and text.
	res.minTarget, res.plusTarget, res.minText, res.minTextAll = math.huge, math.huge, math.huge, math.huge
	for _, it in items do
		if it.targetPt and it.core then
			if it.secondary then
				res.plusTarget = math.min(res.plusTarget, it.targetPt)
			else
				if it.targetPt < res.minTarget then
					res.minTarget, res.minTargetName = it.targetPt, it.name
				end
			end
		end
		if it.textPt then
			if it.caption then
				if it.core and it.textPt < (res.minCaption or math.huge) then
					res.minCaption, res.minCaptionName = it.textPt, it.name
				end
			elseif it.core and it.textPt < res.minText then
				res.minText, res.minTextName = it.textPt, it.name
			end
			res.minTextAll = math.min(res.minTextAll, it.textPt)
		end
	end
	-- Off-screen, under the top bar / notches, on Roblox's touch controls.
	local eps = 0.5
	for _, it in items do
		if it.kind ~= "text" and it.kind ~= "ink" or it.name == "zone name" or it.name == "hint" then
			local r = it.rect
			if r.x0 < -eps or r.y0 < -eps or r.x1 > dev.w + eps or r.y1 > dev.h + eps then
				problem(it.name .. " is off-screen")
			elseif r.y0 < topBar - eps then
				problem(it.name .. " is under the top bar")
			elseif r.x0 < area.x0 - eps or r.x1 > area.x1 + eps or r.y1 > area.y1 + eps then
				problem(it.name .. " is under the notch / home bar")
			end
			if dev.touch then
				if it.core and it.kind ~= "toast" and inter(r, zones.centre) > 0 then
					problem(it.name .. " is in the clear centre")
				end
				if inter(r, zones.thumb) > 0 then
					problem(it.name .. " overlaps the thumbstick")
				end
				if inter(r, zones.jump) > 0 then
					problem(it.name .. " overlaps the jump button")
				end
			end
		end
	end
	-- Pieces of different groups overlapping each other. The event pill and the two toast
	-- positions never show together with the "wrong" neighbour.
	local skip = { ["event|toast"] = mode == "rolling" and plan.toast.yEvent ~= nil }
	local seen = {}
	for i, a in items do
		for j = i + 1, #items do
			local b = items[j]
			if a.group ~= b.group and a.kind ~= "text" and b.kind ~= "text" then
				local key = if a.group < b.group then a.group .. "|" .. b.group else b.group .. "|" .. a.group
				if not skip[key] and a.group ~= "more" and b.group ~= "more" and inter(a.rect, b.rect) > 1 and not seen[a.name .. "/" .. b.name] then
					seen[a.name .. "/" .. b.name] = true
					problem(a.name .. " overlaps " .. b.name)
				end
			end
		end
	end
	-- With the event pill showing, toasts move down to toast.yEvent: check that position too.
	if mode == "rolling" and plan.toast.yEvent then
		local ev
		for _, it in items do
			if it.name == "event pill" then
				ev = it.rect
			end
		end
		local h2 = place(area, s, 0.5, 0, 0.5, 0, 0, plan.toast.yEvent, 0, plan.toast.w, 0, 300)
		local first = place(h2, s, 0.5, 0, 0.5, 0, 0, 0, 1, -20, 0, th)
		if inter(first, ev) > 1 then
			problem("toasts overlap the event pill")
		end
	end
	return res
end

-- Every device in both HUD modes. planFn defaults to HudLayout.plan.
function Sim.run(planFn: any?): { any }
	local out = {}
	for _, dev in Sim.DEVICES do
		local area = { w = dev.w - dev.inset.l - dev.inset.r, h = dev.h - Sim.HudLayout.ROBLOX.topBar - dev.inset.b }
		local plan = (planFn or Sim.HudLayout.plan)(dev.w, dev.h, dev.touch, area.w, area.h)
		for _, mode in { "rolling", "fight" } do
			table.insert(out, Sim.measure(dev, plan, mode))
		end
	end
	return out
end

-- Thresholds from HudLayout.TARGETS for a result; returns a list of failures.
function Sim.check(res: any): { string }
	local fails = {}
	local T = Sim.HudLayout.TARGETS and Sim.HudLayout.TARGETS[res.kind]
	if res.kind == "desktop" or not T then
		return fails
	end
	for _, p in res.problems do
		table.insert(fails, p)
	end
	if res.coverage > T.coverageCap then
		table.insert(fails, string.format("coverage %.1f%% > %.1f%% cap", res.coverage, T.coverageCap))
	end
	if res.minTarget < T.minHit then
		table.insert(fails, string.format("touch target %s %.0fpt < %dpt", res.minTargetName, res.minTarget, T.minHit))
	end
	if res.minText < T.minText then
		table.insert(fails, string.format("text %s %.1fpt < %dpt", res.minTextName, res.minText, T.minText))
	end
	if res.minCaption and res.minCaption < T.minCaption then
		table.insert(fails, string.format("caption %s %.1fpt < %dpt", res.minCaptionName, res.minCaption, T.minCaption))
	end
	return fails
end

-- Soft targets (reported, not enforced): coverage above the competitor-based target.
function Sim.warnings(res: any): { string }
	local T = Sim.HudLayout.TARGETS and Sim.HudLayout.TARGETS[res.kind]
	if res.kind == "desktop" or not T or res.coverage <= T.coverage then
		return {}
	end
	return { string.format("coverage %.1f%% above the %.0f%% target", res.coverage, T.coverage) }
end

return Sim
