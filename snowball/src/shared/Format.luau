--!strict
local Format = {}

-- K, M, B, T, then the usual simulator short scale: Qa Qi Sx Sp Oc No Dc, then UDc DDc ... NoDc,
-- Vg UVg ... (vigintillion), Tg (trigintillion) ... up to Ng (nonagintillion) and Ce (10^303).
-- Every finite double gets a suffix, so no "1e+21" text ever reaches the screen.
local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No" }
do
	local units = { "", "U", "D", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No" }
	local tens = { "Dc", "Vg", "Tg", "Qag", "Qig", "Sxg", "Spg", "Ocg", "Nog" }
	for _, ten in tens do
		for _, unit in units do
			table.insert(SUFFIXES, unit .. ten)
		end
	end
	table.insert(SUFFIXES, "Ce") -- 10^303, the last power of 1000 below the double limit
end
Format.SUFFIXES = SUFFIXES

function Format.short(n: number): string
	if n ~= n then
		return "0"
	end
	local neg = n < 0
	n = math.abs(n)
	if n == math.huge then
		return if neg then "-∞" else "∞"
	end
	if n < 1000 then
		local s = tostring(math.floor(n))
		return if neg then "-" .. s else s
	end
	-- Nudge up by a hair: dividing by 1000 eleven times turns 1e33 into 999.99..., which must
	-- read "1Dc", not "999No".
	n *= 1 + 1e-12
	local i = 1
	while n >= 1000 and i < #SUFFIXES do
		n /= 1000
		i += 1
	end
	local s
	if n >= 100 then
		s = string.format("%d", math.floor(n))
	elseif n >= 10 then
		s = string.format("%.1f", math.floor(n * 10) / 10)
	else
		s = string.format("%.2f", math.floor(n * 100) / 100)
	end
	-- Trim trailing zeros only after a decimal point ("1.50" -> "1.5", "2.00" -> "2"),
	-- never from whole numbers ("180" must stay "180", not "18").
	if s:find(".", 1, true) then
		s = (s:gsub("0+$", ""))
		s = (s:gsub("%.$", ""))
	end
	s ..= SUFFIXES[i]
	return if neg then "-" .. s else s
end

function Format.time(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local h = seconds // 3600
	local m = (seconds % 3600) // 60
	local s = seconds % 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, s)
	end
	return string.format("%d:%02d", m, s)
end

return Format
