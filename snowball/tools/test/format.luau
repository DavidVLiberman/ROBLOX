-- Number suffixes: every magnitude the economy reaches gets a short suffix, never "1e+21".
-- Run from snowball/: lune run tools/test/format.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Format = luau.load(fs.readFile("src/shared/Format.luau"), { debugName = "Format" })()
local function eq(n, want)
	local got = Format.short(n)
	assert(got == want, ("Format.short(%s) = %q, want %q"):format(tostring(n), got, want))
end
eq(0, "0")
eq(999, "999")
eq(1000, "1K")
eq(1500, "1.5K")
eq(180000, "180K")
eq(2.5e6, "2.5M")
eq(1e9, "1B")
eq(1e12, "1T")
eq(1e15, "1Qa")
eq(2.5e18, "2.5Qi")
eq(1e21, "1Sx")
eq(1e24, "1Sp")
eq(1e27, "1Oc")
eq(1e30, "1No")
eq(1e33, "1Dc")
eq(4.2e36, "4.2UDc")
eq(1e39, "1DDc")
eq(1e60, "1NoDc")
eq(1e63, "1Vg")
eq(1e66, "1UVg")
eq(1e93, "1Tg")
eq(1e300, "1NoNog")
eq(1e303, "1Ce")
eq(-2.5e21, "-2.5Sx")
eq(math.huge, "∞")
eq(0 / 0, "0")
-- Walk every power of ten up to the double limit: always a suffix, never exponent text.
for e = 0, 308 do
	for _, m in { 1, 3.3, 9.99 } do
		local n = m * 10 ^ e
		if n < math.huge then
			local s = Format.short(n)
			assert(not s:find("e", 1, true) or s:find("Ce", 1, true), "exponent text for 1e" .. e .. ": " .. s)
			assert(#s <= 10, "too long for 1e" .. e .. ": " .. s)
		end
	end
end
assert(#Format.SUFFIXES == 102, "suffixes up to 1e303")
local seen = {}
for _, s in Format.SUFFIXES do
	assert(not seen[s], "duplicate suffix " .. s)
	seen[s] = true
end
assert(Format.time(3725) == "1:02:05" and Format.time(65) == "1:05", "time")
print("Format OK")
