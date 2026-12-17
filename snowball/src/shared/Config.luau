--!nonstrict
-- Snowball Smash Simulator: every tunable number lives here.
-- Monetization IDs are 0 until you create the passes/products on the Creator Hub
-- (Creator Hub > your experience > Monetization) and paste the IDs in.

local Config = {}

Config.GameName = "Snowball Smash Simulator"
Config.DataStoreName = "SnowballSmash_v1"
Config.LeaderboardStoreName = "SnowballSmash_BestSell_v1"

-- Rolling --------------------------------------------------------------------
Config.BaseRollRate = 2 -- snow per second while moving, before multipliers
Config.MinRollSpeed = 3 -- studs/sec of horizontal movement needed to gather snow
Config.TickRate = 0.2 -- seconds between server gameplay ticks

-- Keep the original first five purchases. Later, each Bigger Ball or Roll Power
-- level costs more full sales until the ratio reaches a stable ceiling.
Config.UpgradeRamp = { Start = 4, Growth = 1.12 }
Config.Upgrades = {
	Capacity = { Name = "Bigger Ball", Icon = "⚪", Desc = "Hold more snow", BaseCost = 30, Growth = 1.62, Max = 90, MaxSales = 7 },
	Power = { Name = "Roll Power", Icon = "💪", Desc = "Gather snow faster", BaseCost = 25, Growth = 1.62, Max = 90, MaxSales = 6 },
	Speed = { Name = "Fast Boots", Icon = "👟", Desc = "Walk faster", BaseCost = 60, Growth = 2.0, Max = 15 },
}
Config.UpgradeOrder = { "Capacity", "Power", "Speed" }
Config.BaseCapacity = 40
Config.CapacityGrowth = 1.55
Config.PowerGrowth = 1.3 -- each Roll Power level multiplies snow/sec by this
Config.BaseWalkSpeed = 16
Config.SpeedPerLevel = 1.6

-- The build verifies these against the authored props, including distant zones.
Config.FirstTargets = {
	{ Name = "Fence", Req = 5 },
	{ Name = "Small Pine", Req = 100 },
	{ Name = "Rowboat", Req = 3000 },
	{ Name = "Ice Spike", Req = 100000 },
	{ Name = "Ski Lift Tower", Req = 6000000 },
	{ Name = "Lollipop", Req = 40_000_000 },
	{ Name = "Lantern", Req = 500_000_000 },
	{ Name = "Coal Cart", Req = 6_000_000_000 },
	{ Name = "Snow Blossom", Req = 75_000_000_000 },
	{ Name = "Gear", Req = 1_000_000_000_000 },
	{ Name = "Moon Stone", Req = 12_000_000_000_000 },
	{ Name = "Pearl", Req = 150_000_000_000_000 },
	{ Name = "Dragon Egg", Req = 2_000_000_000_000_000 },
	{ Name = "Star Shard", Req = 25_000_000_000_000_000 },
	{ Name = "Ice Crown", Req = 250_000_000_000_000_000 },
}

-- Zones (laid out along +Z, ZoneLength studs each) --------------------------
Config.ZoneLength = 240
Config.ZoneWidth = 220
Config.Zones = {
	{ Name = "Snowy Meadow", Mult = 1, Cost = 0, Color = Color3.fromRGB(240, 248, 255), PvP = false },
	{ Name = "Pine Forest", Mult = 5, Cost = 500, Color = Color3.fromRGB(120, 200, 140), PvP = false },
	{ Name = "Frozen Lake", Mult = 25, Cost = 8000, Color = Color3.fromRGB(120, 190, 255), PvP = false },
	{ Name = "Glacier Peaks", Mult = 120, Cost = 120000, Color = Color3.fromRGB(150, 230, 255), PvP = true },
	{ Name = "Blizzard Summit", Mult = 600, Cost = 2500000, Color = Color3.fromRGB(200, 160, 255), PvP = true },
	{ Name = "Candy Canyon", Mult = 1_000, Cost = 300_000_000, Color = Color3.fromRGB(255, 156, 211), PvP = false },
	{ Name = "Aurora Fjord", Mult = 3_000, Cost = 4_000_000_000, Color = Color3.fromRGB(89, 244, 211), PvP = true },
	{ Name = "Ember Ridge", Mult = 9_000, Cost = 50_000_000_000, Color = Color3.fromRGB(255, 159, 92), PvP = true },
	{ Name = "Bloom Valley", Mult = 25_000, Cost = 600_000_000_000, Color = Color3.fromRGB(255, 196, 160), PvP = false },
	{ Name = "Clockwork Pass", Mult = 70_000, Cost = 8_000_000_000_000, Color = Color3.fromRGB(248, 201, 114), PvP = true },
	{ Name = "Moonlit Ruins", Mult = 200_000, Cost = 100_000_000_000_000, Color = Color3.fromRGB(212, 173, 255), PvP = true },
	{ Name = "Coral Glacier", Mult = 560_000, Cost = 1_200_000_000_000_000, Color = Color3.fromRGB(98, 232, 255), PvP = false },
	{ Name = "Dragon Summit", Mult = 1_500_000, Cost = 15_000_000_000_000_000, Color = Color3.fromRGB(255, 120, 130), PvP = true },
	{ Name = "Starlight Sea", Mult = 4_000_000, Cost = 200_000_000_000_000_000, Color = Color3.fromRGB(137, 181, 255), PvP = true },
	{ Name = "Crown of Winter", Mult = 11_000_000, Cost = 2_500_000_000_000_000_000, Color = Color3.fromRGB(255, 219, 91), PvP = false },
}
Config.ZonesKeptOnRebirth = 2

-- Avalanche (PvP) rules, only inside zones with PvP = true -------------------
Config.PvP = {
	SizeRatio = 1.5, -- your snow must be at least this many times theirs
	StealFraction = 0.3, -- you take 30%, they keep 70%
	VictimCooldown = 8, -- seconds a squashed player is protected
	SpawnShield = 8, -- seconds of protection after spawning or teleporting
	SafeStrip = 50, -- studs at the start of each PvP zone where avalanches can't happen
	MinKnockbackFraction = 0.02, -- victims smaller than this share of the attacker's snow lose snow but aren't launched
	-- Avalanche is opt-in (Settings). Only players who opted in can flatten or be flattened,
	-- and they roll this much extra snow inside Avalanche zones as the reward for the risk.
	OptInBonus = 0.15,
	ToggleCooldown = 30, -- seconds between switching it on/off (no dodging a hit at the last second)
}

-- Playing with friends (Roblox ranks co-play highly) -----------------------
Config.Friends = {
	BoostPerFriend = 0.10, -- +10% snow per friend in the same server
	MaxFriends = 3, -- capped at +30%
	WelcomeBoostMinutes = 5, -- 2x snow for players who join from a Share Link / invite
}

-- Rebirth ----------------------------------------------------------------
Config.Rebirth = { BaseCost = 30000000, Growth = 6, MultPerRebirth = 0.5 }

-- Snowball visuals --------------------------------------------------------------
Config.Ball = { MinDiameter = 3, Scale = 3.2, Exponent = 1.35, MaxDiameter = 160 }

-- Props: respawn time after being smashed -------------------------------
Config.PropRespawn = 25
Config.PropRewardFraction = 0.5 -- reward = requirement * this * multipliers

-- Admin chat commands (src/server/Admin.luau): the game's owner always has them, and so does
-- everyone in a Studio playtest. Add other UserIds here to give them admin too.
Config.Admin = {
	UserIds = {} :: { number },
	GroupRank = 255, -- if a group owns the game: this rank and above
}

-- Living props: snowmen and yetis fight back --------------------------------
-- They wind up (a ring shows where the hit lands), then throw a snowball or stomp. Kid-safe:
-- a hit knocks a little carried snow off your ball and gives a shove; it never hurts health.
-- Bumping one without enough snow bounces you off; smashing one pays RewardMult x.
Config.Living = {
	Kinds = {
		-- Attack "throw": lob a snowball at where you stand (move to dodge). "stomp": shockwave around itself (jump to dodge).
		Snowman = { Attack = "throw", Range = 32, Every = 5, WindUp = 1.0, Splash = 5, SnowLoss = 0.05, Push = 38 },
		["Big Snowman"] = { Attack = "throw", Range = 46, Every = 5, WindUp = 1.1, Splash = 8, SnowLoss = 0.08, Push = 50 },
		["Frozen Yeti"] = { Attack = "stomp", Range = 42, Every = 6, WindUp = 1.3, Splash = 30, SnowLoss = 0.1, Push = 70 },
	},
	ThrowSpeed = 45, -- studs/second: flight time = distance / speed
	MinFlight = 0.45,
	HitGrace = 3.5, -- seconds before the same player can be hit again
	BumpPush = 45, -- bouncing off one you can't smash yet
	RewardMult = 1.5,
	MinTutorial = 2, -- leave brand-new players alone until they've sold their first ball
	SafeRadius = 20, -- studs around sell pads and spawns where nothing attacks you
	StompDodgeWindow = 0.5, -- seconds after a yeti slam in which a jump still dodges it (lag)
	StompDodgeSamples = 5,
}

-- Giant Snowman server event --------------------------------------------
Config.Snowman = {
	BaseGoal = 30,
	GoalPerPlayer = 8,
	SellPoints = 1,
	SmashPoints = 0.2,
	BlizzardDuration = 90,
	BlizzardMult = 3,
	GiftCapacityFraction = 2, -- coins gift = capacity * this
}

-- Daily streak (missed days pause, never reset). Coins = capacity * factor ----
Config.Daily = {
	CooldownHours = 20,
	Rewards = {
		{ Coins = 2 },
		{ Coins = 3 },
		{ Coins = 4, BoostMinutes = 10 },
		{ Coins = 5 },
		{ Coins = 6, Skin = "Frost" },
		{ Coins = 8 },
		{ Coins = 12, BoostMinutes = 30, Skin = "Candy" },
	},
}

-- Playtime gifts (minutes in this session) ---------------------------------
Config.PlaytimeGifts = {
	{ Minutes = 5, Coins = 3 },
	{ Minutes = 10, BoostMinutes = 5 },
	{ Minutes = 15, Coins = 6 },
	{ Minutes = 25, Coins = 10 },
	{ Minutes = 40, BoostMinutes = 15, Coins = 15 },
}

-- Redeem codes live in src/server/Codes.luau (server-only, so players can't read
-- unannounced codes out of ReplicatedStorage).

-- Free snow globes are earned from confirmed prop smashes. Percentages are whole numbers.
Config.FirstGlobe = 3
Config.GlobeInterval = 10
Config.BuddySlots = 3
Config.BuddyBonusCap = 6
Config.Buddies = {
	-- Snow and Coins are % (team capped at BuddyBonusCap). Battle is % Battle Power, Speed is flat walk speed.
	{ Id = "Pip", Name = "Pip", Rarity = "Common", Chance = 45, Snow = 2, Coins = 1, Battle = 5, Speed = 1, Color = Color3.fromRGB(255, 219, 99) },
	{ Id = "Tuck", Name = "Tuck", Rarity = "Uncommon", Chance = 28, Snow = 1, Coins = 2, Battle = 6, Speed = 1, Color = Color3.fromRGB(131, 211, 242) },
	{ Id = "Bramble", Name = "Bramble", Rarity = "Rare", Chance = 15, Snow = 2, Coins = 2, Battle = 8, Speed = 3, Color = Color3.fromRGB(255, 186, 212) },
	{ Id = "Sleet", Name = "Sleet", Rarity = "Epic", Chance = 8, Snow = 3, Coins = 2, Battle = 10, Speed = 3, Color = Color3.fromRGB(255, 149, 86) },
	{ Id = "Lumi", Name = "Lumi", Rarity = "Legendary", Chance = 3, Snow = 2, Coins = 3, Battle = 14, Speed = 2, Color = Color3.fromRGB(196, 164, 255) },
	{ Id = "Flake", Name = "Flake", Rarity = "Mythic", Chance = 1, Snow = 3, Coins = 3, Battle = 18, Speed = 4, Color = Color3.fromRGB(239, 250, 255) },
}
-- Feed duplicates to upgrade a species for good: Normal -> Golden -> Rainbow. The tier multiplies
-- Battle and Speed (Snow and Coins stay as they are, so the economy pacing doesn't change).
Config.BuddyTiers = {
	{ Name = "Normal", Mult = 1, Cost = 0 },
	{ Name = "Golden", Mult = 1.5, Cost = 4 }, -- 4 duplicates (5 copies in total)
	{ Name = "Rainbow", Mult = 2, Cost = 8 }, -- 8 more duplicates
}
-- Lifetime XP per species, independent of duplicate count and crafting tier.
Config.BuddyXP = { 0, 5, 14, 27, 44, 65, 90, 119, 152, 189 }
Config.BuddyBattleCap = 40 -- % Battle Power from a full team
Config.BuddySpeedCap = 10 -- walk speed from a full team (16 -> 26 at most)

-- Snowball fights -----------------------------------------------------------
-- Battle Power = rolling snow (diminishing returns) x rebirth multiplier x (1 + Buddy Battle %). A hit does
-- BaseDamage x (attacker / defender power) ^ RatioExponent, clamped, so stronger players win
-- faster but a weaker player is never one-shot and can still land hits.
Config.Combat = {
	Shield = 100, -- snow shield (health). 0 = knocked out (a puff of snow, never "dead")
	-- Research (docs/research-combat-pets.md): sqrt of the power ratio, clamped, so a knockout
	-- takes 6 to 17 hits whoever you fight: being stronger matters, nobody is one-shot.
	BaseDamage = 10,
	RatioExponent = 0.5,
	MinMult = 0.6,
	MaxMult = 1.8,
	UnevenRatio = 2, -- duel requests show "Uneven match" past 2x Battle Power either way
	ThrowCooldown = 0.6, -- seconds between throws
	ProjectileSpeed = 110, -- studs/s
	ProjectileGravity = 60, -- studs/s^2: a readable arc (Roblox gravity is 196)
	MaxFlight = 1.4, -- seconds before a snowball melts
	HitRadius = 2.6, -- studs from the snowball centre to a character
	Knockback = 38, -- base push on a hit, scaled by the same power ratio
	PracticeTime = 30, -- solo target drill, seconds
}
Config.Duel = {
	WinsNeeded = 2, -- best of 3
	RoundTime = 60,
	Countdown = 3,
	RequestTimeout = 15,
	RequestCooldown = 30, -- seconds before you can challenge the same player again
	WinReward = 1, -- x ball capacity in coins
	LoseReward = 0.35, -- losers are paid too (about a third of a win)
	StreakBonus = 0.1, -- +10% win reward per streak step...
	StreakBonusMax = 1, -- ...up to +100%
}
Config.FightEvent = {
	FirstAfter = 240, -- a brand-new server skips a slot closer than this
	Every = 1200, -- one Red vs Blue fight every 20 minutes, on the UTC clock (:00, :20, :40)
	JoinWindow = 45,
	Duration = 150,
	MinPlayers = 2,
	RespawnDelay = 3,
	WinReward = 2, -- x capacity, for each player on the winning team
	JoinReward = 0.5, -- x capacity, for everyone who took part
	TopReward = 1, -- x capacity, extra for the most knockouts
}
-- Sky arenas, far from the zones (Z < 0 is outside every snow zone, so no rolling or gates).
Config.Arena = {
	Origin = { X = 0, Y = 300, Z = -1400 }, -- plain numbers so Config loads in Lune tests
	DuelRadius = 36,
	DuelCount = 4,
	DuelSpacing = 130,
	EventRadius = 70,
}

-- Badges: create each in Creator Hub (Engagement → Badges), then paste its numeric ID here. 0 = off.
Config.Badges = {
	Welcome = 0, -- joined the game
	FirstSmash = 0, -- smashed a prop
	FirstBuddy = 0, -- hatched a Snow Buddy
	Zone2 = 0, -- unlocked Pine Forest
	Zone3 = 0, -- unlocked Frozen Lake
	Zone4 = 0, -- unlocked Glacier Peaks
	Zone5 = 0, -- unlocked Blizzard Summit
	Zone6 = 0, -- unlocked Candy Canyon
	Zone7 = 0, -- unlocked Aurora Fjord
	Zone8 = 0, -- unlocked Ember Ridge
	Zone9 = 0, -- unlocked Bloom Valley
	Zone10 = 0, -- unlocked Clockwork Pass
	Zone11 = 0, -- unlocked Moonlit Ruins
	Zone12 = 0, -- unlocked Coral Glacier
	Zone13 = 0, -- unlocked Dragon Summit
	Zone14 = 0, -- unlocked Starlight Sea
	Zone15 = 0, -- unlocked Crown of Winter
	FirstRebirth = 0, -- first rebirth
	WokeSnowman = 0, -- online when the Giant Snowman awoke
	FirstDuelWin = 0, -- won a 1v1 snowball duel
	EventWin = 0, -- won a Red vs Blue Snowball Fight
}

-- Holiday events: server-wide snow multiplier between two UTC unix times (Start inclusive, End exclusive).
-- Matches the post queue: SNOWDAY drops Dec 24, NEWYEAR2027 on Dec 31. Add new rows for later events.
Config.Events = {
	{ Id = "Christmas", Name = "Christmas Snow Days", Start = 1798070400, End = 1798329600, SnowMult = 2, Color = Color3.fromRGB(220, 60, 70) }, -- Dec 24 00:00 to Dec 27 00:00 UTC
	{ Id = "NewYear", Name = "New Year Snow Party", Start = 1798740000, End = 1798848000, SnowMult = 2, Color = Color3.fromRGB(150, 95, 235) }, -- Dec 31 18:00 UTC to Jan 2 00:00 UTC
}
Config.EventTeaserHours = 48 -- show "starts in" this long before an event

-- Daily quests (same three for everyone, reset at UTC midnight). Goals alternate by day.
-- Each claim pays QuestReward x ball capacity in coins, rounded down.
-- A brand-new player's first ball fills 20% faster (until their first sell). See docs/mechanics-v2.md.
Config.FirstFillBoost = 1.2
Config.QuestReward = 0.5
Config.Quests = {
	{ Id = "Roll", Kind = "Roll", Text = "Roll %d snow", Even = 120, Odd = 160 },
	{ Id = "Smash", Kind = "Smash", Text = "Smash %d props", Even = 8, Odd = 10 },
	{ Id = "Sell", Kind = "Sell", Text = "Sell a half-full ball %d times", Even = 4, Odd = 5 },
}

-- Auto-roll (free, session only): circles inside the current zone; any input stops it.
Config.AutoRoll = { Radius = 16, Margin = 14, StallSeconds = 2.5 }

-- Ball skins -------------------------------------------------------------
Config.Skins = {
	{ Id = "Classic", Name = "Classic Snow", Color = Color3.fromRGB(248, 252, 255), Material = Enum.Material.Snow, Rebirths = 0 },
	{ Id = "Frost", Name = "Frost Ice", Color = Color3.fromRGB(150, 220, 255), Material = Enum.Material.Ice, Daily = true },
	{ Id = "Gold", Name = "Golden", Color = Color3.fromRGB(255, 200, 60), Material = Enum.Material.Foil, Rebirths = 1 },
	{ Id = "Candy", Name = "Candy Cane", Color = Color3.fromRGB(255, 80, 90), Material = Enum.Material.SmoothPlastic, Daily = true },
	{ Id = "Lava", Name = "Lava Core", Color = Color3.fromRGB(255, 110, 30), Material = Enum.Material.Neon, Rebirths = 3 },
	{ Id = "Rainbow", Name = "Rainbow", Color = Color3.fromRGB(255, 0, 255), Material = Enum.Material.SmoothPlastic, Rebirths = 5 },
	{ Id = "Galaxy", Name = "Galaxy (VIP)", Color = Color3.fromRGB(110, 60, 220), Material = Enum.Material.Neon, Pass = "VIP" },
}

-- Monetization: paste your real IDs here. 0 = not set up yet. ---------------
Config.GamePasses = {
	DoubleSnow = { Id = 0, Price = 199, Name = "2x Snow", Desc = "Gather twice the snow forever", Icon = "❄️", Tag = "TOP PICK" },
	DoubleCoins = { Id = 0, Price = 249, Name = "2x Coins", Desc = "Sell snow for twice the coins", Icon = "💰" },
	AutoSell = { Id = 0, Price = 149, Name = "Auto Sell", Desc = "Your ball sells itself when it's full", Icon = "🤖" },
	Speed = { Id = 0, Price = 99, Name = "Speed Boots", Desc = "+30% walk speed", Icon = "👟" },
	VIP = { Id = 0, Price = 299, Name = "VIP", Desc = "+25% coins, Galaxy ball, sell anywhere, VIP tag", Icon = "👑" },
}
Config.PassOrder = { "DoubleSnow", "DoubleCoins", "AutoSell", "Speed", "VIP" }

-- Developer products. Coins packs scale with your capacity.
Config.Products = {
	StarterPack = { Id = 0, Price = 49, Name = "Starter Pack", Desc = "50x capacity coins + 30 min 2x boost (once)", CapacityCoins = 50, BoostMinutes = 30, Once = true, Icon = "⭐", Tag = "ONE TIME" },
	CoinsSmall = { Id = 0, Price = 25, Name = "Coin Pouch", Desc = "15x capacity in coins", CapacityCoins = 15, Icon = "💰" },
	CoinsMedium = { Id = 0, Price = 75, Name = "Coin Sack", Desc = "50x capacity in coins", CapacityCoins = 50, Icon = "💰", Tag = "POPULAR" },
	CoinsLarge = { Id = 0, Price = 199, Name = "Coin Chest", Desc = "150x capacity in coins", CapacityCoins = 150, Icon = "💰" },
	CoinsHuge = { Id = 0, Price = 499, Name = "Coin Vault", Desc = "450x capacity in coins", CapacityCoins = 450, Icon = "💰", Tag = "BEST VALUE" },
	InstantFill = { Id = 0, Price = 19, Name = "Instant Fill", Desc = "Fill your snowball to max right now", Fill = true, Icon = "❄️" },
	ServerBlizzard = { Id = 0, Price = 59, Name = "Server Blizzard", Desc = "Start a x3 blizzard for the whole server", Blizzard = true, Icon = "🌨️" },
}
Config.ProductOrder = { "StarterPack", "CoinsSmall", "CoinsMedium", "CoinsLarge", "CoinsHuge", "InstantFill", "ServerBlizzard" }

-- Client UI tunables (src/client/UI.luau, src/client/Balls.luau) --------------
Config.UI = {
	PropLabelRange = 120, -- studs: requirement labels exist only for props this close to you
	PropLabelMaxDistance = 70, -- studs: BillboardGui draw distance
	PropLabelMaxDistanceLow = 45, -- same, on Low graphics
	DailyPopDelay = 2.5, -- seconds after join before a ready daily reward opens itself
	StarterOfferMinSession = 180, -- seconds: the starter pack offer never pops before this
	StarterOfferZone = 2, -- pop the offer after unlocking this zone...
	StarterOfferCantTaps = 2, -- ...or after this many taps on an unaffordable zone button
	SnowmanAlmostAwake = 0.8, -- spirit fraction that triggers the "almost awake" banner
	RebirthConfirmSeconds = 3,
}

-- Audio ------------------------------------------------------------------------
-- Every sound lives in ONE file: assets/SnowballSmashAudio.ogg (made by tools/sfx/make_sfx.py).
-- Upload it once (Creator Hub > Development Items > Audio, or tools/upload_audio.py)
-- and paste its number here, e.g. "rbxassetid://1234567890". Empty = no sound.
Config.SoundSpriteId = "rbxassetid://123337968264188"
Config.SoundVolumes = {
	Click = 0.35,
	Pop = 0.35,
	Sell = 0.6,
	Smash = 0.55,
	BigSmash = 0.7,
	Upgrade = 0.55,
	Fanfare = 0.6,
	Error = 0.35,
	Whoosh = 0.5,
	Gift = 0.55,
	Blizzard = 0.6,
	RollLoop = 0.45, -- scaled by how fast you roll
	WindLoop = 0.22,
	Music = 0.2,
}

return Config
