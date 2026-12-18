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

-- Upgrades: cost(level) = BaseCost x Growth^level, then each Steeper step's Growth from its From
-- level on (Formulas.upgradeCost); the first levels cost what they always did. Bigger Ball and
-- Roll Power are also capped per zone: you can buy up to UpgradeCap.Base + UpgradeCap.PerZone x
-- (highest zone unlocked). Levels a save already has above its cap are kept (never clamped); only
-- buying more waits for the next zone. Tuned by tools/test/pacing.luau against the targets in
-- docs/research-grind-pacing.md (made grindier at the owner's request). The From-35 step went from
-- 1.54 to 1.57 when Buddies got stronger with eggs (docs/research-eggs.md section 3).
-- Icon fields name a drawn icon in src/client/Icons.luau ("kind", "kindN" or "kind:TAG"), not an emoji.
Config.Upgrades = {
	Capacity = { Name = "Bigger Ball", Icon = "ball", Desc = "Hold more snow", BaseCost = 30, Growth = 1.62, Max = 84,
		Steeper = { { From = 9, Growth = 1.93 }, { From = 35, Growth = 1.57 } } },
	Power = { Name = "Roll Power", Icon = "snow", Desc = "Gather snow faster", BaseCost = 25, Growth = 1.62, Max = 84,
		Steeper = { { From = 9, Growth = 1.93 }, { From = 35, Growth = 1.57 } } },
	Speed = { Name = "Fast Boots", Icon = "speed", Desc = "Walk faster", BaseCost = 60, Growth = 2.0, Max = 15 },
}
Config.UpgradeCap = { Base = 4, PerZone = 4, Upgrades = { Capacity = true, Power = true } }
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
}

-- Zones (laid out along +Z, ZoneLength studs each) --------------------------
Config.ZoneLength = 240
Config.ZoneWidth = 220
Config.Zones = {
	{
		Name = "Snowy Meadow", Mult = 1, Cost = 0, Color = Color3.fromRGB(240, 248, 255), PvP = false,
		Region = 1, Theme = "meadow", Tagline = "Where every snowball starts!",
		Landmark = "Village sign and the big tree", Gimmick = "Tutorial meadow",
		Boss = { Name = "Snowman", Attack = "throw" },
		Palette = { Ground = Color3.fromRGB(242, 247, 255), Accent = Color3.fromRGB(255, 216, 107), Fog = Color3.fromRGB(221, 235, 255), Sky = Color3.fromRGB(210, 239, 255), Hour = 14.3, Material = "Snow" },
		PropTiers = { { Name = "Fence", Req = 5 }, { Name = "Present", Req = 8 }, { Name = "Bush", Req = 10 }, { Name = "Bench", Req = 14 }, { Name = "Snowman", Req = 18 }, { Name = "Sled", Req = 24 }, { Name = "Lamp Post", Req = 32 } },
	},
	{
		Name = "Pine Forest", Mult = 5, Cost = 500, Color = Color3.fromRGB(120, 200, 140), PvP = false,
		Region = 1, Theme = "forest", Tagline = "Big trees, bigger snowballs",
		Landmark = "Lumber mill with a waterwheel", Gimmick = "Pinecones drop as bonus pickups",
		Boss = { Name = "Big Snowman", Attack = "throw" },
		Palette = { Ground = Color3.fromRGB(232, 242, 250), Accent = Color3.fromRGB(46, 125, 79), Fog = Color3.fromRGB(207, 227, 214), Sky = Color3.fromRGB(209, 249, 229), Hour = 16.7, Material = "Snow" },
		PropTiers = { { Name = "Small Pine", Req = 100 }, { Name = "Campfire", Req = 150 }, { Name = "Log Pile", Req = 250 }, { Name = "Pine Tree", Req = 450 }, { Name = "Big Snowman", Req = 800 }, { Name = "Giant Pine", Req = 1300 }, { Name = "Cabin", Req = 2500 } },
	},
	{
		Name = "Frozen Lake", Mult = 25, Cost = 8000, Color = Color3.fromRGB(120, 190, 255), PvP = false,
		Region = 1, Theme = "lake", Tagline = "Slide across the ice!",
		Landmark = "Lighthouse on an ice island", Gimmick = "Ice patches: slide and roll faster",
		Boss = { Name = "Ice-fisher Snowman", Attack = "throw" },
		Palette = { Ground = Color3.fromRGB(226, 238, 252), Accent = Color3.fromRGB(91, 184, 255), Fog = Color3.fromRGB(201, 228, 255), Sky = Color3.fromRGB(174, 227, 255), Hour = 12.6, Material = "Ice" },
		PropTiers = { { Name = "Rowboat", Req = 3000 }, { Name = "Ice Blocks", Req = 6000 }, { Name = "Fishing Hut", Req = 9000 }, { Name = "Frozen Pine", Req = 16_000 }, { Name = "Lighthouse", Req = 30_000 }, { Name = "Snow Fort", Req = 55_000 }, { Name = "Lake House", Req = 85_000 } },
	},
	{
		Name = "Glacier Peaks", Mult = 40, Cost = 5_200_000, Color = Color3.fromRGB(150, 230, 255), PvP = true,
		Region = 1, Theme = "glacier", Tagline = "Crystals, igloos and avalanches",
		Landmark = "Crashed plane on a ridge", Gimmick = "Cracks that open into bonus caves",
		Boss = { Name = "Frozen Yeti", Attack = "stomp" },
		Palette = { Ground = Color3.fromRGB(205, 230, 250), Accent = Color3.fromRGB(127, 224, 255), Fog = Color3.fromRGB(181, 216, 240), Sky = Color3.fromRGB(241, 183, 228), Hour = 17.3, Material = "Glacier" },
		PropTiers = { { Name = "Ice Spike", Req = 100_000 }, { Name = "Crystal Cluster", Req = 250_000 }, { Name = "Research Tent", Req = 450_000 }, { Name = "Igloo", Req = 800_000 }, { Name = "Snowcat", Req = 1_500_000 }, { Name = "Crashed Plane", Req = 4_000_000 } },
	},
	{
		Name = "Blizzard Summit", Mult = 73, Cost = 16_000_000, Color = Color3.fromRGB(200, 160, 255), PvP = true,
		Region = 1, Theme = "summit", Tagline = "The top of Frostvale",
		Landmark = "Summit observatory", Gimmick = "Whiteout gusts push the ball",
		Boss = { Name = "Yeti Chief", Attack = "stomp" },
		Palette = { Ground = Color3.fromRGB(236, 236, 252), Accent = Color3.fromRGB(183, 156, 255), Fog = Color3.fromRGB(217, 212, 245), Sky = Color3.fromRGB(141, 160, 255), Hour = 18.5, Material = "Snow" },
		PropTiers = { { Name = "Ski Lift Tower", Req = 6_000_000 }, { Name = "Summit Pine", Req = 12_000_000 }, { Name = "Ski Lodge", Req = 25_000_000 }, { Name = "Radio Tower", Req = 50_000_000 }, { Name = "Frozen Yeti", Req = 120_000_000 }, { Name = "Observatory", Req = 300_000_000 } },
	},
	{
		Name = "Icicle Caverns", Mult = 190, Cost = 82_000_000, Color = Color3.fromRGB(63, 224, 208), PvP = false, Rebirths = 1,
		Region = 2, Theme = "caverns", Tagline = "Mind the icicles!",
		Landmark = "Giant hanging icicle chandelier", Gimmick = "Glowing ore gives snow bursts",
		Boss = { Name = "Cave Troll Snowman", Attack = "stomp" },
		Palette = { Ground = Color3.fromRGB(159, 199, 232), Accent = Color3.fromRGB(63, 224, 208), Fog = Color3.fromRGB(28, 46, 74), Sky = Color3.fromRGB(42, 68, 102), Hour = 20.5, Material = "Glacier" },
		PropTiers = { { Name = "Icicle", Req = 600_000 }, { Name = "Stalagmite", Req = 1_000_000 }, { Name = "Glowing Ore", Req = 1_500_000 }, { Name = "Frozen Mine Cart", Req = 3_000_000 }, { Name = "Cave Troll Snowman", Req = 4_000_000 }, { Name = "Icicle Chandelier", Req = 6_000_000 } },
	},
	{
		Name = "Aurora Tundra", Mult = 500, Cost = 670_000_000, Color = Color3.fromRGB(88, 245, 160), PvP = false, Rebirths = 1,
		Region = 2, Theme = "aurora", Tagline = "Roll under the northern lights",
		Landmark = "Ancient stone ring under the aurora", Gimmick = "Aurora pulses: x2 snow for 60 s",
		Boss = { Name = "Aurora Wisp", Attack = "throw" },
		Palette = { Ground = Color3.fromRGB(221, 233, 245), Accent = Color3.fromRGB(88, 245, 160), Fog = Color3.fromRGB(42, 51, 96), Sky = Color3.fromRGB(58, 74, 144), Hour = 21.5, Material = "Snow" },
		PropTiers = { { Name = "Sled Cache", Req = 4_000_000 }, { Name = "Snow Lantern", Req = 6_000_000 }, { Name = "Standing Stone", Req = 10_000_000 }, { Name = "Aurora Totem", Req = 15_000_000 }, { Name = "Aurora Wisp", Req = 25_000_000 }, { Name = "Stone Ring", Req = 40_000_000 } },
	},
	{
		Name = "Frostfang Fjord", Mult = 1300, Cost = 5_500_000_000, Color = Color3.fromRGB(43, 93, 140), PvP = false, Rebirths = 1,
		Region = 2, Theme = "fjord", Tagline = "Cliffs with teeth",
		Landmark = "Longhouse on stilts between toothy cliffs", Gimmick = "Rolling waves of drift snow",
		Boss = { Name = "Walrus Warden", Attack = "throw" },
		Palette = { Ground = Color3.fromRGB(214, 228, 238), Accent = Color3.fromRGB(43, 93, 140), Fog = Color3.fromRGB(168, 192, 214), Sky = Color3.fromRGB(159, 184, 216), Hour = 16.0, Material = "Slate" },
		PropTiers = { { Name = "Barrel Stack", Req = 20_000_000 }, { Name = "Fish Rack", Req = 30_000_000 }, { Name = "Longboat", Req = 60_000_000 }, { Name = "Fang Rock", Req = 80_000_000 }, { Name = "Walrus Warden", Req = 150_000_000 }, { Name = "Longhouse", Req = 250_000_000 } },
	},
	{
		Name = "Mammoth Valley", Mult = 3400, Cost = 45_000_000_000, Color = Color3.fromRGB(160, 106, 59), PvP = true, Rebirths = 2,
		Region = 2, Theme = "mammoth", Tagline = "Home of the woolly giants",
		Landmark = "Giant frozen mammoth in a glacier wall", Gimmick = "Herd stampede event",
		Boss = { Name = "Woolly Mammoth", Attack = "stomp" },
		Palette = { Ground = Color3.fromRGB(238, 231, 218), Accent = Color3.fromRGB(160, 106, 59), Fog = Color3.fromRGB(230, 220, 203), Sky = Color3.fromRGB(242, 216, 184), Hour = 15.5, Material = "Snow" },
		PropTiers = { { Name = "Tusk", Req = 120_000_000 }, { Name = "Hide Tent", Req = 200_000_000 }, { Name = "Bone Pile", Req = 300_000_000 }, { Name = "Totem Pole", Req = 500_000_000 }, { Name = "Woolly Mammoth", Req = 800_000_000 }, { Name = "Frozen Mammoth", Req = 1_200_000_000 } },
	},
	{
		Name = "Yeti Hollow", Mult = 8700, Cost = 360_000_000_000, Color = Color3.fromRGB(123, 198, 255), PvP = true, Rebirths = 2,
		Region = 2, Theme = "yeti", Tagline = "Bow to the Yeti Elder",
		Landmark = "Yeti treehouse village", Gimmick = "Drum beat = x2 smash window",
		Boss = { Name = "Yeti Elder", Attack = "stomp" },
		Palette = { Ground = Color3.fromRGB(229, 238, 247), Accent = Color3.fromRGB(123, 198, 255), Fog = Color3.fromRGB(198, 217, 234), Sky = Color3.fromRGB(190, 214, 240), Hour = 17.0, Material = "Snow" },
		PropTiers = { { Name = "Snow Drum", Req = 800_000_000 }, { Name = "Yeti Footprint", Req = 1_200_000_000 }, { Name = "Yeti Hut", Req = 2_000_000_000 }, { Name = "Treehouse", Req = 3_000_000_000 }, { Name = "Yeti Elder", Req = 5_000_000_000 }, { Name = "Yeti Lodge", Req = 8_000_000_000 } },
	},
	{
		Name = "Prism Glacier", Mult = 23_000, Cost = 4_500_000_000_000, Color = Color3.fromRGB(255, 122, 217), PvP = false, Rebirths = 3,
		Region = 3, Theme = "prism", Tagline = "Rainbows frozen in ice",
		Landmark = "Giant crystal prism splitting light into rainbows", Gimmick = "Rainbow beams: more snow inside",
		Boss = { Name = "Crystal Golem", Attack = "stomp" },
		Palette = { Ground = Color3.fromRGB(240, 248, 255), Accent = Color3.fromRGB(255, 122, 217), Fog = Color3.fromRGB(230, 240, 255), Sky = Color3.fromRGB(200, 232, 255), Hour = 13.0, Material = "Glacier" },
		PropTiers = { { Name = "Prism Shard", Req = 4_000_000_000 }, { Name = "Light Pylon", Req = 6_000_000_000 }, { Name = "Rainbow Crystal", Req = 12_000_000_000 }, { Name = "Prism Arch", Req = 15_000_000_000 }, { Name = "Crystal Golem", Req = 30_000_000_000 }, { Name = "Great Prism", Req = 40_000_000_000 } },
	},
	{
		Name = "Sugarfrost Hills", Mult = 59_000, Cost = 37_000_000_000_000, Color = Color3.fromRGB(255, 90, 122), PvP = false, Rebirths = 3,
		Region = 3, Theme = "candy", Tagline = "Sweet snow, sticky gains",
		Landmark = "Gingerbread windmill", Gimmick = "Frosting slows, peppermint boosts",
		Boss = { Name = "Gingerbread Brute", Attack = "throw" },
		Palette = { Ground = Color3.fromRGB(255, 242, 247), Accent = Color3.fromRGB(255, 90, 122), Fog = Color3.fromRGB(255, 227, 238), Sky = Color3.fromRGB(255, 200, 222), Hour = 15.0, Material = "Snow" },
		PropTiers = { { Name = "Gumdrop", Req = 25_000_000_000 }, { Name = "Candy Cane", Req = 40_000_000_000 }, { Name = "Gumdrop Tree", Req = 60_000_000_000 }, { Name = "Cookie House", Req = 100_000_000_000 }, { Name = "Gingerbread Brute", Req = 150_000_000_000 }, { Name = "Gingerbread Windmill", Req = 250_000_000_000 } },
	},
	{
		Name = "Snowglobe Workshop", Mult = 150_000, Cost = 300_000_000_000_000, Color = Color3.fromRGB(217, 75, 59), PvP = false, Rebirths = 4,
		Region = 3, Theme = "workshop", Tagline = "Every toy is a target",
		Landmark = "Giant snowglobe factory with conveyor belts", Gimmick = "Conveyors carry your ball",
		Boss = { Name = "Clockwork Snowman", Attack = "throw" },
		Palette = { Ground = Color3.fromRGB(247, 243, 232), Accent = Color3.fromRGB(217, 75, 59), Fog = Color3.fromRGB(242, 232, 213), Sky = Color3.fromRGB(245, 217, 184), Hour = 17.0, Material = "WoodPlanks" },
		PropTiers = { { Name = "Toy Crate", Req = 150_000_000_000 }, { Name = "Gear", Req = 250_000_000_000 }, { Name = "Nutcracker", Req = 400_000_000_000 }, { Name = "Toy Train", Req = 600_000_000_000 }, { Name = "Clockwork Snowman", Req = 1_000_000_000_000 }, { Name = "Snowglobe", Req = 1_500_000_000_000 } },
	},
	{
		Name = "Iceberg Bay", Mult = 400_000, Cost = 2.5e15, Color = Color3.fromRGB(30, 111, 184), PvP = true, Rebirths = 4,
		Region = 3, Theme = "bay", Tagline = "Treasure under the ice",
		Landmark = "Frozen pirate galleon locked in an iceberg", Gimmick = "Ice floes drift and bob",
		Boss = { Name = "Penguin Captain", Attack = "throw" },
		Palette = { Ground = Color3.fromRGB(216, 238, 248), Accent = Color3.fromRGB(30, 111, 184), Fog = Color3.fromRGB(156, 199, 227), Sky = Color3.fromRGB(140, 192, 232), Hour = 14.0, Material = "Ice" },
		PropTiers = { { Name = "Anchor", Req = 800_000_000_000 }, { Name = "Cannon", Req = 1_200_000_000_000 }, { Name = "Treasure Chest", Req = 2_000_000_000_000 }, { Name = "Ship Mast", Req = 3_000_000_000_000 }, { Name = "Penguin Captain", Req = 5_000_000_000_000 }, { Name = "Frozen Galleon", Req = 8_000_000_000_000 } },
	},
	{
		Name = "Steamvent Springs", Mult = 1_000_000, Cost = 2e16, Color = Color3.fromRGB(255, 155, 90), PvP = true, Rebirths = 5,
		Region = 3, Theme = "springs", Tagline = "Hot springs, cool gains",
		Landmark = "Terraced hot-spring pools with geysers", Gimmick = "Geysers launch the ball",
		Boss = { Name = "Steam Golem", Attack = "stomp" },
		Palette = { Ground = Color3.fromRGB(232, 238, 240), Accent = Color3.fromRGB(255, 155, 90), Fog = Color3.fromRGB(207, 216, 220), Sky = Color3.fromRGB(224, 208, 200), Hour = 18.0, Material = "Slate" },
		PropTiers = { { Name = "Stone Lantern", Req = 5_000_000_000_000 }, { Name = "Bamboo Bath", Req = 8_000_000_000_000 }, { Name = "Steam Vent", Req = 12_000_000_000_000 }, { Name = "Pagoda", Req = 20_000_000_000_000 }, { Name = "Steam Golem", Req = 30_000_000_000_000 }, { Name = "Geyser Terrace", Req = 50_000_000_000_000 } },
	},
	{
		Name = "Starfall Snowfield", Mult = 2_700_000, Cost = 2.5e17, Color = Color3.fromRGB(255, 230, 128), PvP = false, Rebirths = 6,
		Region = 4, Theme = "starfall", Tagline = "Walk where the stars fell",
		Landmark = "Fallen star crater that glows", Gimmick = "Collect falling stars",
		Boss = { Name = "Star Sentinel", Attack = "throw" },
		Palette = { Ground = Color3.fromRGB(30, 36, 80), Accent = Color3.fromRGB(255, 230, 128), Fog = Color3.fromRGB(14, 18, 48), Sky = Color3.fromRGB(26, 32, 96), Hour = 23.0, Material = "Snow" },
		PropTiers = { { Name = "Star Shard", Req = 30_000_000_000_000 }, { Name = "Telescope Rig", Req = 40_000_000_000_000 }, { Name = "Meteor Rock", Req = 60_000_000_000_000 }, { Name = "Star Crater", Req = 120_000_000_000_000 }, { Name = "Star Sentinel", Req = 150_000_000_000_000 }, { Name = "Fallen Star", Req = 300_000_000_000_000 } },
	},
	{
		Name = "Skydrift Floes", Mult = 7_000_000, Cost = 2e18, Color = Color3.fromRGB(142, 201, 255), PvP = false, Rebirths = 6,
		Region = 4, Theme = "sky", Tagline = "Above the clouds",
		Landmark = "Floating ice islands linked by rope bridges", Gimmick = "Jump pads between islands",
		Boss = { Name = "Storm Owl", Attack = "throw" },
		Palette = { Ground = Color3.fromRGB(245, 250, 255), Accent = Color3.fromRGB(142, 201, 255), Fog = Color3.fromRGB(255, 255, 255), Sky = Color3.fromRGB(221, 240, 255), Hour = 12.0, Material = "Snow" },
		PropTiers = { { Name = "Cloud Puff", Req = 150_000_000_000_000 }, { Name = "Balloon Sled", Req = 250_000_000_000_000 }, { Name = "Rope Bridge", Req = 400_000_000_000_000 }, { Name = "Sky Lantern", Req = 600_000_000_000_000 }, { Name = "Storm Owl", Req = 1e15 }, { Name = "Floating Isle", Req = 1.5e15 } },
	},
	{
		Name = "Frozen Citadel", Mult = 18_000_000, Cost = 1.7e19, Color = Color3.fromRGB(91, 107, 214), PvP = false, Rebirths = 7,
		Region = 4, Theme = "citadel", Tagline = "Storm the ice palace",
		Landmark = "Ice palace with a throne hall", Gimmick = "Ice-mirror maze",
		Boss = { Name = "Frost Knight", Attack = "stomp" },
		Palette = { Ground = Color3.fromRGB(207, 216, 234), Accent = Color3.fromRGB(91, 107, 214), Fog = Color3.fromRGB(139, 147, 184), Sky = Color3.fromRGB(160, 168, 216), Hour = 19.0, Material = "Glacier" },
		PropTiers = { { Name = "Banner", Req = 1e15 }, { Name = "Ice Knight", Req = 1.5e15 }, { Name = "Chandelier", Req = 2.5e15 }, { Name = "Ice Throne", Req = 4e15 }, { Name = "Frost Knight", Req = 6e15 }, { Name = "Citadel Tower", Req = 1e16 } },
	},
	{
		Name = "Comet Crater", Mult = 47_000_000, Cost = 1.4e20, Color = Color3.fromRGB(180, 108, 255), PvP = true, Rebirths = 7,
		Region = 4, Theme = "comet", Tagline = "A comet came to stay",
		Landmark = "A comet half-buried in purple ice", Gimmick = "Low gravity: big jumps",
		Boss = { Name = "Comet Wisp", Attack = "throw" },
		Palette = { Ground = Color3.fromRGB(45, 33, 66), Accent = Color3.fromRGB(180, 108, 255), Fog = Color3.fromRGB(20, 14, 36), Sky = Color3.fromRGB(42, 26, 80), Hour = 0.5, Material = "Glacier" },
		PropTiers = { { Name = "Void Crystal", Req = 5e15 }, { Name = "Alien Geode", Req = 8e15 }, { Name = "Comet Shard", Req = 1.2e16 }, { Name = "Crater Rock", Req = 2e16 }, { Name = "Comet Wisp", Req = 3e16 }, { Name = "The Comet", Req = 6e16 } },
	},
	{
		Name = "Heart of Winter", Mult = 120_000_000, Cost = 1.1e21, Color = Color3.fromRGB(155, 231, 255), PvP = true, Rebirths = 8,
		Region = 4, Theme = "heart", Tagline = "The heart of all winter",
		Landmark = "A giant beating ice heart on a pedestal of snowflakes", Gimmick = "Blizzard cycles: x3 storms",
		Boss = { Name = "Winter Titan", Attack = "stomp" },
		Palette = { Ground = Color3.fromRGB(255, 255, 255), Accent = Color3.fromRGB(155, 231, 255), Fog = Color3.fromRGB(234, 246, 255), Sky = Color3.fromRGB(214, 242, 255), Hour = 17.8, Material = "Snow" },
		PropTiers = { { Name = "Heart Crystal", Req = 3e16 }, { Name = "Snowflake Pedestal", Req = 5e16 }, { Name = "Crown Spire", Req = 8e16 }, { Name = "Frost Heart", Req = 1.2e17 }, { Name = "Winter Titan", Req = 2e17 }, { Name = "Heart of Winter", Req = 3e17 } },
	},
}
-- Regions group the zones (docs/research-grind-pacing.md section 5); each opens behind a rebirth
-- (Config.Zones[i].Rebirths). Rebirths keep every zone.
Config.Regions = {
	{ Name = "Frostvale", First = 1, Last = 5 },
	{ Name = "The Northern Wilds", First = 6, Last = 10 },
	{ Name = "The Crystal Reaches", First = 11, Last = 15 },
	{ Name = "The Sky Frontier", First = 16, Last = 20 },
}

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
-- Rebirth N costs Costs[N] (about the price of the zone it opens; rebirths 2+ doubled when eggs made
-- Buddies stronger, docs/research-eggs.md section 3), then each one after the list costs Growth x the last. Multiplier 1 + MultPerRebirth x rebirths on snow AND coins. A rebirth
-- keeps every zone and Fast Boots; coins, snow, Bigger Ball and Roll Power reset.
Config.Rebirth = { Costs = { 72_000_000, 78_000_000_000, 7_800_000_000_000, 520_000_000_000_000, 3.6e16, 4.4e17, 3e19, 1.92e21 }, Growth = 40, MultPerRebirth = 0.5 }

-- Snowball visuals --------------------------------------------------------------
Config.Ball = { MinDiameter = 3, Scale = 3.2, Exponent = 1.35, MaxDiameter = 160 }

-- Props: respawn time after being smashed -------------------------------
Config.PropRespawn = 25
Config.PropRewardFraction = 0.5 -- reward = requirement * this * multipliers...
Config.SmashCap = 0.15 -- ...but one smash adds at most this share of a full ball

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
		-- Zone mini-bosses (Config.Zones[i].Boss) for the map to place: Big Snowman's throw or the
		-- Yeti's stomp, with their own look. Any prop model with one of these names fights back.
		["Ice-fisher Snowman"] = { Attack = "throw", Range = 46, Every = 5, WindUp = 1.1, Splash = 8, SnowLoss = 0.08, Push = 50 },
		["Yeti Chief"] = { Attack = "stomp", Range = 42, Every = 6, WindUp = 1.3, Splash = 30, SnowLoss = 0.1, Push = 70 },
		["Cave Troll Snowman"] = { Attack = "stomp", Range = 42, Every = 6, WindUp = 1.3, Splash = 30, SnowLoss = 0.1, Push = 70 },
		["Aurora Wisp"] = { Attack = "throw", Range = 46, Every = 5, WindUp = 1.1, Splash = 8, SnowLoss = 0.08, Push = 50 },
		["Walrus Warden"] = { Attack = "throw", Range = 46, Every = 5, WindUp = 1.1, Splash = 8, SnowLoss = 0.08, Push = 50 },
		["Woolly Mammoth"] = { Attack = "stomp", Range = 42, Every = 6, WindUp = 1.3, Splash = 30, SnowLoss = 0.1, Push = 70 },
		["Yeti Elder"] = { Attack = "stomp", Range = 42, Every = 6, WindUp = 1.3, Splash = 30, SnowLoss = 0.1, Push = 70 },
		["Crystal Golem"] = { Attack = "stomp", Range = 42, Every = 6, WindUp = 1.3, Splash = 30, SnowLoss = 0.1, Push = 70 },
		["Gingerbread Brute"] = { Attack = "throw", Range = 46, Every = 5, WindUp = 1.1, Splash = 8, SnowLoss = 0.08, Push = 50 },
		["Clockwork Snowman"] = { Attack = "throw", Range = 46, Every = 5, WindUp = 1.1, Splash = 8, SnowLoss = 0.08, Push = 50 },
		["Penguin Captain"] = { Attack = "throw", Range = 46, Every = 5, WindUp = 1.1, Splash = 8, SnowLoss = 0.08, Push = 50 },
		["Steam Golem"] = { Attack = "stomp", Range = 42, Every = 6, WindUp = 1.3, Splash = 30, SnowLoss = 0.1, Push = 70 },
		["Star Sentinel"] = { Attack = "throw", Range = 46, Every = 5, WindUp = 1.1, Splash = 8, SnowLoss = 0.08, Push = 50 },
		["Storm Owl"] = { Attack = "throw", Range = 46, Every = 5, WindUp = 1.1, Splash = 8, SnowLoss = 0.08, Push = 50 },
		["Frost Knight"] = { Attack = "stomp", Range = 42, Every = 6, WindUp = 1.3, Splash = 30, SnowLoss = 0.1, Push = 70 },
		["Comet Wisp"] = { Attack = "throw", Range = 46, Every = 5, WindUp = 1.1, Splash = 8, SnowLoss = 0.08, Push = 50 },
		["Winter Titan"] = { Attack = "stomp", Range = 42, Every = 6, WindUp = 1.3, Splash = 30, SnowLoss = 0.1, Push = 70 },
		-- The Raid Boss (src/server/Raid.luau): not a map prop; listed so clients animate it.
		["Raid Boss"] = { Attack = "stomp", Range = 70, Every = 4, WindUp = 1.4, Splash = 24, SnowLoss = 0.08, Push = 75 },
	},
	ThrowSpeed = 45, -- studs/second: flight time = distance / speed
	MinFlight = 0.45,
	HitGrace = 3.5, -- seconds before the same player can be hit again
	BumpPush = 45, -- bouncing off one you can't smash yet
	RewardMult = 1.5,
	-- Later regions fight harder (same wind-up, so it stays dodgeable): attacks come more often
	-- and a hit takes a little more snow. Index = Config.Zones[i].Region.
	RegionEvery = { 1, 0.9, 0.8, 0.7 },
	RegionLoss = { 0, 0.01, 0.015, 0.02 },
	MinEvery = 2, -- seconds: never closer than this between attacks, events included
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

-- Buddies come from eggs (docs/research-eggs.md). Coins buy an egg and the server rolls it at once;
-- free eggs (one per player on join, plus snow globes from old saves) wait in Buddies.Eggs until
-- opened. Each egg opens with its zone (zones need rebirths, so eggs follow rebirths too).
-- Old saves earned a free snow globe at smash FirstGlobe, then one every GlobeInterval smashes.
-- That stopped: these two only convert the globes an old save earned but never opened.
Config.FirstGlobe = 3
Config.GlobeInterval = 10
Config.BuddySlots = 3
Config.BuddyBonusCap = 50
-- Rarity order, lowest first. Luck (world events) multiplies Rare-and-up weights inside every egg.
Config.Rarities = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret" }
Config.RarityColors = {
	Common = Color3.fromRGB(189, 207, 237), Uncommon = Color3.fromRGB(126, 244, 183),
	Rare = Color3.fromRGB(122, 213, 255), Epic = Color3.fromRGB(212, 169, 255),
	Legendary = Color3.fromRGB(255, 210, 91), Mythic = Color3.fromRGB(255, 138, 175),
	Secret = Color3.fromRGB(255, 92, 92),
}
Config.AnnounceRarity = { Mythic = true, Secret = true } -- hatches the whole server hears about
-- Total = the sum of the egg's Buddy weights (Chance). Price in coins. Zone = the zone that opens it.
Config.Eggs = {
	{ Id = "Basic", Name = "Basic Egg", Price = 2500, Zone = 1, Total = 100, Color = Color3.fromRGB(150, 205, 255) },
	{ Id = "Rare", Name = "Rare Egg", Price = 2_500_000, Zone = 4, Total = 1000, Color = Color3.fromRGB(80, 170, 255) },
	{ Id = "Legendary", Name = "Legendary Egg", Price = 1_500_000_000, Zone = 8, Total = 10_000, Color = Color3.fromRGB(255, 196, 60) },
	{ Id = "Mythic", Name = "Mythic Egg", Price = 5_000_000_000_000, Zone = 12, Total = 100_000, Color = Color3.fromRGB(255, 110, 170) },
	{ Id = "Secret", Name = "Secret Egg", Price = 5e16, Zone = 16, Total = 1_000_000, Color = Color3.fromRGB(60, 40, 90) },
}
Config.EggMulti = { Count = 3, Rebirths = 1 } -- Hatch x3 unlocks at rebirth 1
Config.Buddies = {
	-- Snow and Coins are % (team capped at BuddyBonusCap). Battle is % Battle Power, Speed is flat walk speed.
	-- Chance is the weight inside its Egg (out of that egg's Total). Ids are saved: never rename one.
	-- Basic Egg: the six original Buddies, unchanged.
	{ Id = "Pip", Name = "Pip", Egg = "Basic", Rarity = "Common", Chance = 45, Snow = 2, Coins = 1, Battle = 5, Speed = 1, Color = Color3.fromRGB(255, 219, 99) },
	{ Id = "Tuck", Name = "Tuck", Egg = "Basic", Rarity = "Uncommon", Chance = 28, Snow = 1, Coins = 2, Battle = 6, Speed = 1, Color = Color3.fromRGB(131, 211, 242) },
	{ Id = "Bramble", Name = "Bramble", Egg = "Basic", Rarity = "Rare", Chance = 15, Snow = 2, Coins = 2, Battle = 8, Speed = 3, Color = Color3.fromRGB(255, 186, 212) },
	{ Id = "Sleet", Name = "Sleet", Egg = "Basic", Rarity = "Epic", Chance = 8, Snow = 3, Coins = 2, Battle = 10, Speed = 3, Color = Color3.fromRGB(255, 149, 86) },
	{ Id = "Lumi", Name = "Lumi", Egg = "Basic", Rarity = "Legendary", Chance = 3, Snow = 2, Coins = 3, Battle = 14, Speed = 2, Color = Color3.fromRGB(196, 164, 255) },
	{ Id = "Flake", Name = "Flake", Egg = "Basic", Rarity = "Mythic", Chance = 1, Snow = 3, Coins = 3, Battle = 18, Speed = 4, Color = Color3.fromRGB(239, 250, 255) },
	-- Rare Egg
	{ Id = "Mitten", Name = "Mitten", Egg = "Rare", Rarity = "Uncommon", Chance = 400, Snow = 3, Coins = 3, Battle = 8, Speed = 1, Color = Color3.fromRGB(235, 90, 90) },
	{ Id = "Snowdrop", Name = "Snowdrop", Egg = "Rare", Rarity = "Rare", Chance = 300, Snow = 4, Coins = 3, Battle = 9, Speed = 2, Color = Color3.fromRGB(240, 250, 255) },
	{ Id = "Icicle", Name = "Icicle", Egg = "Rare", Rarity = "Rare", Chance = 180, Snow = 3, Coins = 4, Battle = 10, Speed = 2, Color = Color3.fromRGB(150, 225, 255) },
	{ Id = "Cocoa", Name = "Cocoa", Egg = "Rare", Rarity = "Epic", Chance = 90, Snow = 5, Coins = 4, Battle = 12, Speed = 2, Color = Color3.fromRGB(160, 100, 70) },
	{ Id = "Glimmer", Name = "Glimmer", Egg = "Rare", Rarity = "Legendary", Chance = 25, Snow = 5, Coins = 6, Battle = 15, Speed = 3, Color = Color3.fromRGB(255, 225, 120) },
	{ Id = "Squall", Name = "Squall", Egg = "Rare", Rarity = "Mythic", Chance = 5, Snow = 7, Coins = 7, Battle = 19, Speed = 4, Color = Color3.fromRGB(110, 140, 220) },
	-- Legendary Egg
	{ Id = "Pinecone", Name = "Pinecone", Egg = "Legendary", Rarity = "Rare", Chance = 4000, Snow = 6, Coins = 5, Battle = 11, Speed = 2, Color = Color3.fromRGB(120, 175, 90) },
	{ Id = "Mallow", Name = "Mallow", Egg = "Legendary", Rarity = "Epic", Chance = 2800, Snow = 7, Coins = 6, Battle = 13, Speed = 3, Color = Color3.fromRGB(255, 205, 225) },
	{ Id = "Chillpaw", Name = "Chillpaw", Egg = "Legendary", Rarity = "Epic", Chance = 1800, Snow = 6, Coins = 7, Battle = 13, Speed = 3, Color = Color3.fromRGB(170, 200, 230) },
	{ Id = "Hailstone", Name = "Hailstone", Egg = "Legendary", Rarity = "Legendary", Chance = 1000, Snow = 8, Coins = 8, Battle = 16, Speed = 3, Color = Color3.fromRGB(200, 210, 225) },
	{ Id = "Wintergleam", Name = "Wintergleam", Egg = "Legendary", Rarity = "Legendary", Chance = 350, Snow = 9, Coins = 9, Battle = 18, Speed = 4, Color = Color3.fromRGB(140, 255, 220) },
	{ Id = "Polaris", Name = "Polaris", Egg = "Legendary", Rarity = "Mythic", Chance = 50, Snow = 11, Coins = 11, Battle = 22, Speed = 5, Color = Color3.fromRGB(70, 90, 200) },
	-- Mythic Egg
	{ Id = "Snowquill", Name = "Snowquill", Egg = "Mythic", Rarity = "Epic", Chance = 45_000, Snow = 9, Coins = 9, Battle = 14, Speed = 3, Color = Color3.fromRGB(225, 235, 255) },
	{ Id = "Frostmane", Name = "Frostmane", Egg = "Mythic", Rarity = "Legendary", Chance = 30_000, Snow = 10, Coins = 11, Battle = 17, Speed = 3, Color = Color3.fromRGB(120, 200, 255) },
	{ Id = "Crystalwing", Name = "Crystalwing", Egg = "Mythic", Rarity = "Legendary", Chance = 16_000, Snow = 11, Coins = 10, Battle = 18, Speed = 4, Color = Color3.fromRGB(190, 150, 255) },
	{ Id = "Solstice", Name = "Solstice", Egg = "Mythic", Rarity = "Mythic", Chance = 6500, Snow = 13, Coins = 13, Battle = 21, Speed = 4, Color = Color3.fromRGB(255, 170, 70) },
	{ Id = "Everfrost", Name = "Everfrost", Egg = "Mythic", Rarity = "Mythic", Chance = 2200, Snow = 14, Coins = 14, Battle = 23, Speed = 5, Color = Color3.fromRGB(90, 230, 255) },
	{ Id = "Starflurry", Name = "Starflurry", Egg = "Mythic", Rarity = "Mythic", Chance = 300, Snow = 16, Coins = 16, Battle = 26, Speed = 5, Color = Color3.fromRGB(255, 240, 150) },
	-- Secret Egg: two Secret Buddies, 1 in 100,000 and 1 in 1,000,000.
	{ Id = "Iceheart", Name = "Iceheart", Egg = "Secret", Rarity = "Legendary", Chance = 500_000, Snow = 13, Coins = 13, Battle = 17, Speed = 4, Color = Color3.fromRGB(110, 190, 255) },
	{ Id = "Rimeclaw", Name = "Rimeclaw", Egg = "Secret", Rarity = "Legendary", Chance = 300_000, Snow = 14, Coins = 14, Battle = 19, Speed = 4, Color = Color3.fromRGB(215, 235, 245) },
	{ Id = "Northwind", Name = "Northwind", Egg = "Secret", Rarity = "Mythic", Chance = 140_000, Snow = 16, Coins = 16, Battle = 22, Speed = 5, Color = Color3.fromRGB(150, 175, 210) },
	{ Id = "Glacia", Name = "Glacia", Egg = "Secret", Rarity = "Mythic", Chance = 49_000, Snow = 17, Coins = 17, Battle = 24, Speed = 5, Color = Color3.fromRGB(60, 200, 230) },
	{ Id = "Frostcrown", Name = "Frostcrown", Egg = "Secret", Rarity = "Mythic", Chance = 10_989, Snow = 19, Coins = 19, Battle = 26, Speed = 5, Color = Color3.fromRGB(255, 215, 90) },
	{ Id = "Yulelight", Name = "Yulelight", Egg = "Secret", Rarity = "Secret", Chance = 10, Snow = 25, Coins = 25, Battle = 30, Speed = 6, Color = Color3.fromRGB(255, 90, 120) },
	{ Id = "Wintermoon", Name = "Wintermoon", Egg = "Secret", Rarity = "Secret", Chance = 1, Snow = 30, Coins = 30, Battle = 34, Speed = 7, Color = Color3.fromRGB(40, 50, 120) },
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

-- Buddy mutations (docs/research-engagement-2026.md, idea 3). Every hatch can roll one, on the
-- server: When = the event that makes it possible ("Blizzard" = the Giant Snowman's blizzard, a
-- world event id, or "Always"). Mult multiplies that Buddy's Snow and Coins %, Battle its Battle
-- % (a little, so fights stay fair). Stacks with Golden/Rainbow; team caps still apply.
-- Listed worst to best: a species keeps the best one it has ever hatched (Buddies.Mutation[id],
-- saved by Id, never renamed). LuckDoubles = the chance doubles while a world-event luck boost runs.
-- Tuned against tools/test/pacing.luau (docs/research-eggs.md section 4).
Config.Mutations = {
	{ Id = "Frosted", Name = "Frosted", When = "Blizzard", Chance = 0.2, Mult = 1.5, Battle = 1.05, Color = Color3.fromRGB(130, 215, 255) },
	{ Id = "Molten", Name = "Molten", When = "LavaSnow", Chance = 0.2, Mult = 1.75, Battle = 1.1, Color = Color3.fromRGB(255, 130, 40) },
	{ Id = "Prismatic", Name = "Prismatic", When = "RainbowSnow", Chance = 0.15, Mult = 2, Battle = 1.1, Color = Color3.fromRGB(255, 120, 230) },
	{ Id = "Aurora", Name = "Aurora", When = "Always", Chance = 0.01, Mult = 3, Battle = 1.15, LuckDoubles = true, Color = Color3.fromRGB(110, 255, 180), Color2 = Color3.fromRGB(175, 110, 255) },
}
Config.AnnounceMutation = { Aurora = true } -- mutated hatches the whole server hears about

-- Egg Cart (idea 2): restocks every Every seconds on the UTC clock, so every server shows the same
-- offers and countdown (Formulas.cartAt). Each restock has Offers offers on different eggs; with
-- RareChance one of them is the Aurora egg. Kinds: Discount = Off% off the egg's price, Lucky =
-- hatches with Luck x luck, Frost = a guaranteed mutation (MutationWeights), Aurora = Aurora at
-- AuroraChance (other mutations as normal). Price = the egg's price x PriceMult. Stock = buys
-- per player per restock. Eggs are weighted (EggWeights) so early eggs show up more often.
-- Coins only (no Robux). Every offer is a random egg, so restricted players can't buy them.
Config.EggCart = {
	Every = 300,
	Offers = 3,
	RareChance = 0.02,
	EggWeights = { Basic = 30, Rare = 25, Legendary = 20, Mythic = 15, Secret = 10 },
	Kinds = {
		{ Kind = "Discount", Name = "Sale", Weight = 60, Off = { 25, 30, 35, 40 }, Stock = 3 },
		{ Kind = "Lucky", Name = "Lucky", Weight = 25, Luck = 2, PriceMult = 1.5, Stock = 2 },
		{ Kind = "Frost", Name = "Frost-touched", Weight = 15, PriceMult = 3, Stock = 1,
			MutationWeights = { Frosted = 60, Molten = 25, Prismatic = 13, Aurora = 2 } },
	},
	Rare = { Kind = "Aurora", Name = "Aurora-blessed", AuroraChance = 0.25, PriceMult = 5, Stock = 1 },
	Color = Color3.fromRGB(255, 170, 80),
}

-- Snowball fights -----------------------------------------------------------
-- Battle Power = rolling snow (diminishing returns) x rebirth multiplier x (1 + Buddy Battle %). A hit does
-- BaseDamage x (attacker / defender power) ^ RatioExponent, clamped, so stronger players win
-- faster but a weaker player is never one-shot and can still land hits.
Config.Combat = {
	-- Everyone walks at the same speed in fights: Fast Boots, the Speed pass and Buddy speed
	-- don't count there (owner feedback: speed boosts made 1v1s unfair).
	WalkSpeed = 16,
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
	Zone6 = 0, -- unlocked Icicle Caverns
	Zone7 = 0, -- unlocked Aurora Tundra
	Zone8 = 0, -- unlocked Frostfang Fjord
	Zone9 = 0, -- unlocked Mammoth Valley
	Zone10 = 0, -- unlocked Yeti Hollow
	Zone11 = 0, -- unlocked Prism Glacier
	Zone12 = 0, -- unlocked Sugarfrost Hills
	Zone13 = 0, -- unlocked Snowglobe Workshop
	Zone14 = 0, -- unlocked Iceberg Bay
	Zone15 = 0, -- unlocked Steamvent Springs
	Zone16 = 0, -- unlocked Starfall Snowfield
	Zone17 = 0, -- unlocked Skydrift Floes
	Zone18 = 0, -- unlocked Frozen Citadel
	Zone19 = 0, -- unlocked Comet Crater
	Zone20 = 0, -- unlocked Heart of Winter
	FirstRebirth = 0, -- first rebirth
	WokeSnowman = 0, -- online when the Giant Snowman awoke
	FirstDuelWin = 0, -- won a 1v1 snowball duel
	EventWin = 0, -- won a Red vs Blue Snowball Fight
	RaidWin = 0, -- helped beat a Raid Boss
}

-- Holiday events: server-wide snow multiplier between two UTC unix times (Start inclusive, End exclusive).
-- Matches the post queue: SNOWDAY drops Dec 24, NEWYEAR2027 on Dec 31. Add new rows for later events.
Config.Events = {
	{ Id = "Christmas", Name = "Christmas Snow Days", Start = 1798070400, End = 1798329600, SnowMult = 2, Color = Color3.fromRGB(220, 60, 70) }, -- Dec 24 00:00 to Dec 27 00:00 UTC
	{ Id = "NewYear", Name = "New Year Snow Party", Start = 1798740000, End = 1798848000, SnowMult = 2, Color = Color3.fromRGB(150, 95, 235) }, -- Dec 31 18:00 UTC to Jan 2 00:00 UTC
}
Config.EventTeaserHours = 48 -- show "starts in" this long before an event

-- Golden Snow Egg chase (src/server/EggChase.luau): our friendly take on "steal" games. At :05,
-- :15, :25... past every UTC hour a Golden Snow Egg lands somewhere in the busiest zone. Touch it to
-- grab it: you glow and walk SlowMult slower. Carry it to any sell pad to keep it. Anyone who rolls
-- into the carrier with their snowball knocks it loose for everyone to grab again. Only this event
-- egg can ever be knocked loose: nobody loses anything they own. It melts after Duration.
Config.EggChase = {
	Every = 600,
	Offset = 300, -- :05, :15, :25...
	Duration = 150,
	GrabRadius = 6,
	BumpRadius = 7, -- studs between a rolling player and the carrier that knock it loose
	SlowMult = 0.75,
	RegrabDelay = 3, -- seconds before whoever dropped it can grab it again
	DropDelay = 0.8, -- seconds after a drop before anyone can grab it
	GrabShield = 2, -- seconds after a grab before it can be knocked loose
	RewardBalls = 2, -- fallback reward (coins at the carrier's sell value) if no egg prize is set
	-- The real prize (Main.server.luau): one free egg, the best one the deliverer has unlocked.
	Color = Color3.fromRGB(255, 196, 40),
}

-- Boss raids (src/server/Raid.luau): at :20 and :50 past every UTC hour (the same moment in every
-- server, between world events) a Raid Boss lands in the zone where most players are. Bump it with
-- a ball at least MinFill full: each bump throws SnowCost of your carried snow at it and counts as
-- one hit. It stomps and throws back (snow only, never health). Beat it before it escapes and
-- everyone who hit it is paid HitValue full balls of coins per hit (at their own sell value, up to
-- MaxPaidHits hits) plus a BoostMinutes 2x snow boost; the top hitter gets TopBonus more.
Config.Raid = {
	Every = 1800,
	Offset = 1200, -- :20 and :50
	Duration = 180, -- seconds before it escapes
	HitsPerPlayer = 8, -- its health: this many hits per player in the server...
	MinHits = 10, -- ...but never fewer
	MinFill = 0.15,
	SnowCost = 0.5,
	HitRadius = 13, -- studs from its centre that count as a bump
	HitCooldown = 0.8,
	HitValue = 0.35,
	MaxPaidHits = 15,
	BoostMinutes = 5,
	TopBonus = 1.5,
	AttackEvery = 3.5, -- seconds between its attacks (faster in a Snowman Uprising)
	AttackRange = 70,
	Distance = 75, -- studs into the zone from its spawn
	Color = Color3.fromRGB(205, 45, 70),
	Throw = { Attack = "throw", Range = 70, Every = 4, WindUp = 1.1, Splash = 9, SnowLoss = 0.06, Push = 55 },
}

-- World events: the same event in every server worldwide, on the UTC clock. One starts at the top
-- of every hour (xx:00 UTC) and runs Duration seconds; the event picked for hour h is
-- Rotation[(h * Step) % #Rotation + 1], so all servers agree and none repeats back to back.
-- Admins can also start one with /event (add "global" to start it in every server).
-- Balance: events run 25% of the time; averaged over a day they add about 12% snow and 4% coins.
Config.World = {
	Cycle = 3600,
	Duration = 900,
	Step = 5, -- must share no factor with #Rotation
	Teaser = 600, -- show "Lava Snow in 9:59" this long before the next one
	MeltGrace = 2, -- Lava Snow: seconds you can stand still before your ball starts melting
	Rotation = { "DoubleSnow", "LavaSnow", "LuckyGlobes", "RainbowSnow", "Uprising", "GoldenSnow" },
}
-- Snow = roll rate, Coins = sell value, Smash = snow from smashes (and the per-smash cap),
-- Luck = rarer Buddy odds in every egg (Formulas.lucky), LivingRate = how much more often snowmen attack,
-- LivingReward = extra snow for smashing them, Melt = share of carried snow lost per second
-- while you stand still. Ball/BallMaterial/Rainbow recolour Classic balls; Tint colours the screen. Every multiplier is 1 when left out.
Config.WorldEvents = {
	DoubleSnow = { Name = "Double Snow", Desc = "2x snow for everyone!", Color = Color3.fromRGB(90, 170, 255), Snow = 2 },
	LavaSnow = { Name = "Lava Snow", Desc = "2.5x snow, but stand still and your ball melts!", Color = Color3.fromRGB(255, 105, 30), Snow = 2.5, Melt = 0.04, Ball = Color3.fromRGB(255, 120, 40), BallMaterial = Enum.Material.Neon, Tint = Color3.fromRGB(255, 205, 175) },
	LuckyGlobes = { Name = "2x Luck", Desc = "Rarer Buddies are 2x as likely in every egg!", Color = Color3.fromRGB(70, 200, 110), Luck = 2, Tint = Color3.fromRGB(215, 255, 220) },
	RainbowSnow = { Name = "Rainbow Snow", Desc = "2x coins on every sell!", Color = Color3.fromRGB(200, 80, 230), Coins = 2, Rainbow = true },
	Uprising = { Name = "Snowman Uprising", Desc = "Snowmen and yetis attack 2x as often, but pay 3x!", Color = Color3.fromRGB(215, 50, 60), LivingRate = 2, LivingReward = 3, Tint = Color3.fromRGB(255, 215, 215) },
	GoldenSnow = { Name = "Golden Snow", Desc = "Smashing gives 2x snow!", Color = Color3.fromRGB(240, 185, 30), Smash = 2, Ball = Color3.fromRGB(255, 215, 90), BallMaterial = Enum.Material.Foil, Tint = Color3.fromRGB(255, 240, 200) },
	MegaLuck = { Name = "3x Luck", Desc = "Rarer Buddies are 3x as likely in every egg! (admin only)", Color = Color3.fromRGB(40, 210, 160), Luck = 3, Tint = Color3.fromRGB(205, 255, 235) },
}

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
	-- Bright white (owner feedback: the textured snow looked grey-black under the lighting).
	{ Id = "Classic", Name = "Classic Snow", Color = Color3.fromRGB(255, 255, 255), Material = Enum.Material.SmoothPlastic, Rebirths = 0 },
	{ Id = "Frost", Name = "Frost Ice", Color = Color3.fromRGB(150, 220, 255), Material = Enum.Material.Ice, Daily = true },
	{ Id = "Gold", Name = "Golden", Color = Color3.fromRGB(255, 200, 60), Material = Enum.Material.Foil, Rebirths = 1 },
	{ Id = "Candy", Name = "Candy Cane", Color = Color3.fromRGB(255, 80, 90), Material = Enum.Material.SmoothPlastic, Daily = true },
	{ Id = "Lava", Name = "Lava Core", Color = Color3.fromRGB(255, 110, 30), Material = Enum.Material.Neon, Rebirths = 3 },
	{ Id = "Rainbow", Name = "Rainbow", Color = Color3.fromRGB(255, 0, 255), Material = Enum.Material.SmoothPlastic, Rebirths = 5 },
	{ Id = "Galaxy", Name = "Galaxy (VIP)", Color = Color3.fromRGB(110, 60, 220), Material = Enum.Material.Neon, Pass = "VIP" },
}

-- Monetization: paste your real IDs here. 0 = not set up yet. ---------------
Config.GamePasses = {
	DoubleSnow = { Id = 0, Price = 199, Name = "2x Snow", Desc = "Gather twice the snow forever", Icon = "snow:2x", Tag = "TOP PICK" },
	DoubleCoins = { Id = 0, Price = 249, Name = "2x Coins", Desc = "Sell snow for twice the coins", Icon = "coin:2x" },
	AutoSell = { Id = 0, Price = 149, Name = "Auto Sell", Desc = "Your ball sells itself when it's full", Icon = "coin2:AUTO" },
	Speed = { Id = 0, Price = 99, Name = "Speed Boots", Desc = "+30% walk speed", Icon = "speed" },
	VIP = { Id = 0, Price = 299, Name = "VIP", Desc = "+25% coins, Galaxy ball, sell anywhere, VIP tag", Icon = "crown" },
}
Config.PassOrder = { "DoubleSnow", "DoubleCoins", "AutoSell", "Speed", "VIP" }

-- Developer products. Coins packs scale with your capacity.
Config.Products = {
	StarterPack = { Id = 0, Price = 49, Name = "Starter Pack", Desc = "50x capacity coins + 30 min 2x boost (once)", CapacityCoins = 50, BoostMinutes = 30, Once = true, Icon = "gift", Tag = "ONE TIME" },
	CoinsSmall = { Id = 0, Price = 25, Name = "Coin Pouch", Desc = "15x capacity in coins", CapacityCoins = 15, Icon = "coin" },
	CoinsMedium = { Id = 0, Price = 75, Name = "Coin Sack", Desc = "50x capacity in coins", CapacityCoins = 50, Icon = "coin2", Tag = "POPULAR" },
	CoinsLarge = { Id = 0, Price = 199, Name = "Coin Chest", Desc = "150x capacity in coins", CapacityCoins = 150, Icon = "coin3" },
	CoinsHuge = { Id = 0, Price = 499, Name = "Coin Vault", Desc = "450x capacity in coins", CapacityCoins = 450, Icon = "coin4", Tag = "BEST VALUE" },
	InstantFill = { Id = 0, Price = 19, Name = "Instant Fill", Desc = "Fill your snowball to max right now", Fill = true, Icon = "ball:MAX" },
	ServerBlizzard = { Id = 0, Price = 59, Name = "Server Blizzard", Desc = "Start a x3 blizzard for the whole server", Blizzard = true, Icon = "snow:x3" },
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
