--!nonstrict
-- Server-only redeem codes. Kept out of ReplicatedStorage so exploiters can't
-- read codes before they are announced. Add or retire codes here, then rebuild.
-- Codes (case-insensitive). Coins are multiplied by capacity so they stay useful.
local Codes = {
	RELEASE = { Coins = 5 },
	SNOWDAY = { BoostMinutes = 15 },
	MERRYSMASH = { Coins = 8, BoostMinutes = 10 },
	["1KLIKES"] = { BoostMinutes = 30 },
	["500FAVS"] = { Coins = 10 },
	["10KVISITS"] = { Coins = 15, BoostMinutes = 15 },
	SNOWMANAWAKE = { BoostMinutes = 20 },
	NEWYEAR2027 = { Coins = 25, BoostMinutes = 30 },
}

return Codes
