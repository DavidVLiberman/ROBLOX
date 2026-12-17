# Snowball Smash: grind, pacing and zone research

Research for the economy redesign. The owner's report was that a friend reached 30M coins in under 30 minutes. They asked for a much longer grind, numbers into the quintillions and beyond, many more zones that each feel distinct, and cooler maps.

This document has no code changes. The numbers in section 6 come from a scratch pacing model, `/tmp/claude-0/s/415262264311/scratchpad/sim/` (`model.luau`, `tune.luau`, `final.luau`). It uses the same player policy as `tools/test/pacing.luau`: greedy cheapest upgrade, saves for a goal once it is within 4 sells, 12 s sell trip, no smashing, no purchases.

---

## 0. Where we are today (measured)

`lune run tools/test/pacing.luau` (current `Config.luau`):

| Milestone | Time |
|---|---|
| First sell | 0.5 min |
| Pine Forest (500) | 5.8 min |
| Frozen Lake (8K) | 11.9 min |
| Glacier Peaks (120K) | 19.2 min |
| Blizzard Summit (2.5M) | 27.2 min |
| **Rebirth 1 (30M)** | **34.6 min** |
| Rebirth 2 | 67 min |
| Rebirth 3 | 106 min |

My replica of the model also logs lifetime coins earned: **1M at 21 min, 30M at 29 min, 1B at 89 min, 1T at 4.7 h.** That matches the friend's "30M in under 30 minutes" with no smashing at all. After that there is no content left, only repeating 5 zones with rebirths.

### Why the current game is short: three root causes

1. **Upgrades pay for themselves in minutes, even at max level.**
   - Capacity costs ×1.62 per level and gives ×1.55 per level. Its price relative to income therefore only grows ×1.045 per level.
   - Payback time ≈ 9 s × 1.045^L: about 1 minute at level 40 and about 2 minutes at level 60.
   - Income therefore grows exponentially, with a coin doubling time of about 1.5 to 3 minutes. The model goes from 1M to 30M in 8 minutes.
   - The idle-game rule is that costs must grow exponentially while output grows linearly or polynomially. When "exponential growth will eventually catch and far exceed any polynomial growth", the player hits walls; ours never does ([Pecorella, Math of Idle Games I](https://gamedeveloper.com/design/the-math-of-idle-games-part-i)).
   - **Amplification rule:** with per-level effect `e` and cost growth `g`, each ×M jump in income from a zone or rebirth lets the player buy more upgrades. That ends as a ×M^(ln e / ln(g/e)) jump in income. Today this is M^9.9 for Capacity, so any multiplier snowballs. It drops below M^1 only when `g > e²`; for Capacity that means cost growth above about 2.4. Per-zone level caps (section 6) avoid this without touching the early game.
2. **Only 5 zones, at ×5 to ×21 cost steps.** Once Blizzard Summit opens there is nothing new to buy except a rebirth.
3. **Smashing makes ball filling roughly logarithmic.**
   - `Gameplay.smash` adds `req × 0.5 × rebirthMult` snow whenever `Snow ≥ req`.
   - In a zone whose props span 6M to 300M, a player can chain smashes: each one grows the ball by about ×1.3 to ×1.5. That fills a 300M ball in about ten bumps, whatever the Roll Power.
   - This is the most likely reason a real player beats even the no-smash sim.
   - Recommendation: **cap each smash at ~10 to 15% of current capacity**, or pay smashes in coins rather than snow. Also re-band prop requirements per zone (table in 6.4).

---

## 1. Pacing benchmarks from top simulators

Hard "minutes to milestone" data for Roblox simulators is scarce: wikis list costs, not times. Below is what is citable, followed by the design guidance it supports.

| Game | Structure / milestone data | Source |
|---|---|---|
| Pet Simulator 99 | Rebirths sit at fixed areas: R1 at area 25 (Tiki), R2 at 50, R3 at 75, R4 at 100, R5 at 125 (Fantasy World), R6 at 150, R7 at 180, R8 at 219 (Void). A guide estimates recovery after each rebirth: R1 ~30 min, R2 ~45 min, R3 ~60 min, R5 ~90 min, R6 ~2 h, R8 ~4 h. Its example player spent "three hours" grinding before R1, and a fresh account needs ~45 min to reach area 10. (Third-party guide, not verified.) | [Dungeon Path, PS99 rebirth math](https://dungeonpath.com/posts/pet-simulator-99/rebirth-math-guide/), [Dungeon Path, rebirth guide](https://dungeonpath.com/posts/pet-simulator-99/rebirth-prestige-guide/) |
| Pet Simulator 99 | First rebirth needs area 25, which costs 750K. R1 rewards are Teleport, +75% pet strength and 10K diamonds. | [Pro Game Guides](https://progameguides.com/roblox/how-to-get-rebirth-in-pet-simulator-99/) (search summary) |
| Pet Simulator 99 | Super Rebirth (Update 87, 2026) unlocks after R6 as a parallel track that drops you into a tougher biome. | [Dungeon Path](https://dungeonpath.com/posts/pet-simulator-99/rebirth-prestige-guide/) |
| Clicker Simulator | First rebirth costs only 750 clicks (seconds in). Islands then cost 1.25M, 75M, …, 2.5T, 333T, 750Qa and 25Qi clicks. | [allthings.how](https://allthings.how/roblox-clicker-simulator-how-to-play-from-first-click-to-first-rebirth/) |
| Muscle Legends | First rebirth at 10,000 Strength, at +5% to all training per rebirth. | [Driffle](https://driffle.com/blog/muscle-legends-rebirth-guide-costs-gains-losses/) (search summary; page blocked) |
| Lift a Rock for Eggs (lifting genre) | Rebirths need 1K, 1.8K, 3.1K, 5.4K, 9.4K and 16.4K Strength (×1.75 each) for ×1.5, ×2, ×2.5, ×3, ×3.5 and ×4 money (+0.5 each). | [allthings.how](https://allthings.how/lift-a-rock-for-eggs-explained-zones-rebirths-and-secret-pets-roblox/) |
| Steal a Superpower | Rebirths at Level 10, 20 and 30 for ×1.5, ×2 and ×2.5 cash and power. | [allthings.how](https://allthings.how/steal-a-superpower-rebirth-guide-level-requirements-and-multipliers/) |
| Snow Shoveling Simulator (closest theme) | The Roblox listing says players clear 11 zones "from Santa's house to the runway", with tools from a broom to a flamethrower, bigger backpacks and vehicles (snowmobile, sleigh, tractor, groomer). Bags step 45 → 90 → 1,700 → 4,000 → unlimited, and plows hold 7.5K to 10K. Areas include Snow Village, Snow Mountain and an Ice Mountain expansion with an Ice Crystal Cave and an "Ice" currency. Released 2017, 141M+ visits. | [Sportskeeda search summary](https://www.sportskeeda.com/roblox-news/roblox-snow-shoveling-simulator-codes), [AllRoblox](https://allroblox.com/en/game/snow-shoveling-simulator/) |
| Mining Simulator 2 | A third main area arrived in update 9, and a rebirth costs 400M coins. | [Pro Game Guides](https://progameguides.com/roblox/how-to-rebirth-fast-in-roblox-mining-simulator-2/) (search summary) |
| Saber Sim, Strongman, Race Clicker, Weight Lifting | No reliable zone, time or cost tables found: wiki pages are blocked and guides cover codes only. Nothing here is invented for them. | n/a |

### Session and retention data (GameAnalytics 2025 Roblox report)

Source: [GameAnalytics 2025 Roblox report](https://www.gameanalytics.com/reports/2025-roblox-report).

- **Session length across the platform:** median 6.6 min, 75th percentile 14.5 min, 90th percentile 26.4 min. "Core users" average 37 min.
- **"Hits emerge at 19+ minutes."**
  - Games with 19 to 24 minute sessions have a median D1 of 11.5% and D7 of 1.6%.
  - At the 95th percentile those games reach D1 23.6% and D7 7.9%.
  - 25+ minutes "is essentially the plateau".
- **Benchmarks in Creator Analytics:** Roblox shows your genre's percentile band there. Its example D1 band runs from 12.4% (50th percentile) to 24.1% (90th) ([DevForum](https://devforum.roblox.com/t/analytics-view-retention-by-acquisition-source-and-select-your-benchmark-set/4010157)).
- **Roblox's guidance:** for D7, "focus on your game's progression system" ([Roblox docs](https://create.roblox.com/docs/production/analytics/retention)).

### What this means for pacing (synthesis)

- **First 10 minutes: fast and dense.** First sell under 30 s, first upgrade under 1 min, first new zone around 5 to 6 min, second new zone around 12 min. We already hit this; keep it exactly as it is.
- **First session (about 20 to 40 min):** reach 3 to 4 zones and see the rebirth goal on screen, but do not reach it. Ending a ~20 to 25 minute session just short of the next goal is what the 19 to 24 min "hit" bucket rewards.
- **Session 2 to 3 (about 1.5 to 2.5 h in total):** first rebirth. This compares with PS99's R1 behind 25 areas and hours of grinding, and with SSS-style games where your first big tool or bag takes a few sessions.
- **After that,** each new zone should take 1 to 3 sessions, and the coin doubling time should grow from about 2 minutes to 1 to 2 hours. Rebirths should land every 2 to 3 zones, as in PS99's rebirth every 25 of its 99 home areas, scaled to our 20 zones.
- **Long tail (D30+):** endless rebirths plus a Super Rebirth, as PS99 added after R6, and later new worlds by update.

---

## 2. Zone counts and structure

| Game | Zones | Cost step per zone | Gating |
|---|---|---|---|
| Pet Simulator 99 | 99 areas in the Home World by Update 5. 200+ across worlds now; Hacker World areas are numbered #210 to #214. ([Nerd Stash](https://thenerdstash.com/how-many-areas-are-in-pet-simulator-99-answered), [Sportskeeda](https://www.sportskeeda.com/roblox-news/news-pet-simulator-99-update-14-hacker-world-new-huge-pets)) | Areas 2 to 8 cost 900, 2.5K, 8K, 20K, 60K, 150K, 400K: **×2.2 to ×3.2 per area**. The currency then switches every 8 to 17 areas (Coins, Gold Bars from area 9, Platinum Coins from 26, Platinum Bars from 43), and costs keep growing ×2 to ×2.5 inside each currency. ([Nerd Stash table](https://thenerdstash.com/all-biomes-in-pet-simulator-99-how-to-unlock-them/)) | Coins per area, a rebirth every 25 areas, and whole worlds behind rebirths 5 and 8 |
| Clicker Simulator | About 9 islands, each with its own eggs, rebirth buttons and upgrades | 1.25M → 75M (×60) → … → 2.5T → 333T (×133) → 750Qa (×2,250) → 25Qi (×33). **Island jumps are ×30 to ×2,000.** | Clicks |
| +1 Speed Escape Giant | 4 worlds | 1K → 3M → 1B → 300B wins: **×300 to ×3,000 per world** ([allthings.how](https://allthings.how/1-speed-to-escape-giant-how-to-unlock-every-world-roblox/)) | Lifetime wins |
| Lift a Rock for Eggs | 7 zones | 70 → 50K → 200K → 1.6M → 20M → 250M → 1.4B: **×4 to ×12.5 after the first** | Strength |
| Bubble Gum Sim INFINITY | World 1 has 6 islands by height (Twilight 6,850 m, Zen 15,960 m). World 2 costs 10B coins, and more worlds have come by update. Rifts are temporary 10-minute islands with ×5 to ×25 luck. ([Nerd Stash](https://thenerdstash.com/?p=745017), [Sportskeeda](https://www.sportskeeda.com/roblox-news/bubble-gum-simulator-infinity-world-2-guide), [Bloxodes](https://bloxodes.com/wiki/bubble-gum-simulator-infinity)) | Height, then a 10B world gate | Upgrades, then coins |
| Snow Shoveling Simulator | 11 zones | n/a | Tools, bags, vehicles |
| **Snowball Smash today** | **5** | ×16, ×15, ×21 | Coins only; rebirth needs all 5 |

**Patterns**

- **Two tiers of cost steps.** Zones inside a world step ×2.5 to ×15. World boundaries step ×30 to ×3,000, often with a currency or rebirth gate.
- **Income vs. cost.** Each zone's income multiplier is smaller than its cost multiplier: PS99 coin drops rise slower than area prices, and ours today run ×5 income for ×15 to ×20 cost. Combined with upgrade saturation, that is what makes each zone take longer than the last.
- **Rebirth gates arrive every few zones** (PS99 every 25 areas, +1 games and Arm Wrestle "worlds"). Whole worlds or biomes are locked behind a rebirth count, not coins.
- **Temporary or bonus islands** (BGSI rifts) add variety without adding cost steps.

---

## 3. Number scaling

- **How high the top games go.** Clicker Simulator gates its last island at 25Qi (2.5e19). PS99 avoids huge numbers by switching currency (coins, gold bars, platinum). Many newer "+1" games go to Sx and beyond.
- **Suffix list.** The short-scale list used on the DevForum runs K, M, B, T, Qa, Qi, Sx, Sp, Oc, No, Dc, then Ud, Dd, Td, Qad, Qid, Sxd, Spd, Ocd, Nod, then Vg, Uvg… ([Abhi's Number Abbreviation System](https://devforum.roblox.com/t/abhis-number-abbreviation-system/698058), [FormatNumber](https://devforum.roblox.com/t/310-formatnumber-a-module-for-formatting-numbers/527979)).
  - **Our `Format.luau` stops at Dc (1e33).** Endless rebirths will pass that.
  - Add `Ud, Dd, Td, Qad, Qid, Sxd, Spd, Ocd, Nod, Vg` (up to 1e63), then switch to `1.23e64` notation.
- **Limits of Luau numbers.**
  - Numbers are doubles and become `inf` around 1.8e308 ([DevForum](https://devforum.roblox.com/t/after-1e308-leaderstat-game-breaks/3740242)). Big-number modules exist (InfiniteMath, BigNumber, AlephNum), but they are slow, and the community advice is to rebalance rather than go past 1e308 ([InfiniteMath](https://devforum.roblox.com/t/infinitemath-go-above-103081e308/2182434), [BigNumber](https://devforum.roblox.com/t/bignumber-scalable-math-system-for-huge-numbers-in-roblox/4039476)). Our proposal tops out around 1e21 at zone 20, and around 1e60 after 30 more rebirths.
  - The leaderboard already stores huge values log-scaled (`Leaderboard.luau`), and Coins is a StringValue, so nothing overflows below about 1e300.
  - Avoid `IntValue` for any coin or snow value: it is int64, about 9.2e18.
- **Growth rates.**
  - The idle-game reference rate is a cost growth of 1.07 per unit, with linear production plus ×2 milestones at 25 and 50 owned ([Pecorella I](https://gamedeveloper.com/design/the-math-of-idle-games-part-i)).
  - Roblox simulators use far steeper per-level growth (×1.15 to ×2) with fewer levels.
  - Ours is ×1.62 cost against ×1.55 Capacity effect and ×1.3 Power effect. That is fine early on but runs away (section 0).
  - For a grind, cost growth must outpace effect growth, or level caps must hold the effect back.
- **Upgrade level caps.** Today Capacity and Power stop at 60 (about 1e14) and Speed at 15. To get prices into the quintillions, Capacity and Power need about 80 to 90 levels: cost at level 87 is 30 × 1.62^87 ≈ 5e19 = 50Qi.

---

## 4. Rebirth design

- **How the cost scales.**
  - Prestige currency is usually a fractional power of earnings: square root in AdVenture Capitalist and Realm Grinder (doubling needs 3 to 4× the earnings), cube root in Cookie Clicker (8×), about 1/7 in Egg, Inc. (128×) ([Pecorella III](https://www.gamedeveloper.com/design/the-math-of-idle-games-part-iii)).
  - Roblox sims use a fixed price per rebirth that grows ×1.75 (Lift a Rock) up to ×6 (us), or a level threshold (Steal a Superpower: 10, 20, 30).
- **Multipliers.** Most often +0.5 per rebirth, additive: ×1.5, ×2, ×2.5… Muscle Legends gives +5%, and PS99 gives utilities (pet slots, teleport, +10% damage) rather than big multipliers.
- **Tiers.**
  - PS99 added Super Rebirth after R6.
  - The arm-wrestle and +1 genres also have super rebirths, with requirements that scale by rebirth count ([+1 Muscle to Arm Wrestle](https://muscle-to-arm-wrestle.pages.dev/worlds/unlock-requirements/)).
  - The DevForum consensus is that "each rebirth generally costs more than the previous one" ([DevForum](https://devforum.roblox.com/t/how-do-clicker-simulator-games-work/286665)).
- **When players rebirth.** At a hard gate: PS99 places one every 25 areas, and the next world requires R5 or R8. PS99 guides tell players to rebirth when a "10-area sprint" (getting back to area 10) takes under 5 minutes, i.e. when catching up is fast.
- **For us.**
  - Rebirths should be the gate into each new zone group.
  - Each one should cost about as much as the zone it unlocks.
  - Rebirths should keep all zones (reset coins and Capacity/Power levels only), so catching up takes minutes rather than an hour.
  - The multiplier should also apply to coins, not only to the roll rate. Once a ball fills in seconds, only Capacity × coin multiplier matters.

---

## 5. Making each zone feel distinct

Top sims make zones feel different through these levers, ranked by impact per hour of work:

1. **Entry banner and sting.** A full-width title card on crossing the gate (name, ×multiplier, a one-line flavour), a short music sting, and a colour wash.
2. **Palette and lighting per zone.** Ground colour, fog colour and density, `Atmosphere`, `ColorCorrection` tint, time of day. Switch them with a TweenService blend when the player crosses the zone border.
3. **A hero landmark** visible from the zone's gate, so players see where they are going.
4. **2 to 4 unique smashables** with their own break effect (ice shatter, candy crunch, sparks). Reuse our builder functions with new colours and materials.
5. **A living mini-boss per zone**, reusing `Config.Living` (throw or stomp) with a unique look and a ×3 payout. Our Snowman, Big Snowman and Frozen Yeti already prove the system.
6. **A zone gimmick or boost** that is cheap to build: ice patches (slide faster, +roll), deep powder (slower, +snow), wind gusts that push the ball, aurora pulses (+20% for 30 s), geysers that launch the ball.
7. **Ambient music layer** per region (4 tracks, not 20) plus one-shot ambience per zone (wind, crackle, chimes).
8. **A zone event** every 10 to 15 minutes in that zone, e.g. "Snowfall Surge", "Meteor Shower" or "Aurora Night". These work like BGSI's temporary rifts: they cost nothing in pacing and bring players back.

### 20 zones in 4 regions (15 new, original names)

The first five are ours. Names were checked so none copies PS99, BGSI or SSS area names. Palette = ground / accent / fog.

| # | Zone | Palette (hex) | Landmark | Unique smashables | Mini-boss / event | Gimmick |
|---|---|---|---|---|---|---|
| **Region 1: Frostvale** (no gate) | | | | | | |
| 1 | Snowy Meadow | F2F7FF / FFD86B / DDEBFF | Village sign and the big tree | fences, presents, benches | Snowman | none (tutorial) |
| 2 | Pine Forest | E8F2FA / 2E7D4F / CFE3D6 | Lumber mill with a waterwheel | log piles, campfires, cabins | Big Snowman | pinecones drop as bonus pickups |
| 3 | Frozen Lake | E2EEFC / 5BB8FF / C9E4FF | Lighthouse on an ice island | rowboats, ice-fishing huts | Ice-fisher Snowman | ice patches: slide and roll faster |
| 4 | Glacier Peaks | CDE6FA / 7FE0FF / B5D8F0 | Crashed plane on a ridge | crystal clusters, research tents | Frozen Yeti | cracks that open into bonus caves |
| 5 | Blizzard Summit | ECECFC / B79CFF / D9D4F5 | Summit observatory | ski-lift towers, radio towers | Yeti Chief | whiteout gusts push the ball |
| **Region 2: The Northern Wilds** (needs Rebirth 1) | | | | | | |
| 6 | Icicle Caverns | 9FC7E8 / 3FE0D0 / 1C2E4A, dark | Giant hanging icicle chandelier | stalagmites, frozen mine carts | Cave Troll Snowman (stomp) | glowing ore gives +snow bursts |
| 7 | Aurora Tundra | DDE9F5 / 58F5A0 + C07BFF / 2A3360, night | Ancient stone ring under the aurora | standing stones, sled caches | "Aurora Night" event, ×2 for 60 s | aurora pulses |
| 8 | Frostfang Fjord | D6E4EE / 2B5D8C / A8C0D6 | Viking-style longhouse on stilts, toothy cliffs | longboats, barrel stacks | Walrus Warden (throw) | rolling waves of drift snow |
| 9 | Mammoth Valley | EEE7DA / A06A3B / E6DCCB, warm | Giant frozen mammoth in a glacier wall | tusks, hide tents, totem poles | Woolly Mammoth (stomp) | herd stampede event |
| 10 | Yeti Hollow | E5EEF7 / 7BC6FF / C6D9EA | Yeti treehouse village | yeti huts, snow drums | Yeti Elder (end of region) | drum beat = ×2 smash window |
| **Region 3: The Crystal Reaches** (needs Rebirth 3) | | | | | | |
| 11 | Prism Glacier | F0F8FF / FF7AD9 + 7AF0FF / E6F0FF, sparkly | A giant crystal prism splitting light into rainbows | prism shards, light pylons | Crystal Golem (stomp) | rainbow beams: +roll while inside |
| 12 | Sugarfrost Hills | FFF2F7 / FF5A7A + 6EE7B7 / FFE3EE | Gingerbread windmill | candy canes, gumdrop trees, cookie houses | Gingerbread Brute (throw) | sticky frosting slows, peppermint boosts |
| 13 | Snowglobe Workshop | F7F3E8 / D94B3B + E8B84A / F2E8D5, warm indoor | A giant snowglobe factory with conveyor belts | toy crates, nutcrackers, gears | Clockwork Snowman | conveyors carry your ball |
| 14 | Iceberg Bay | D8EEF8 / 1E6FB8 / 9CC7E3 | Frozen pirate galleon locked in an iceberg | cannons, treasure chests, anchors | Penguin Captain (throw) | ice floes drift and bob |
| 15 | Steamvent Springs | E8EEF0 / FF9B5A + 4FD1C5 / CFD8DC, steamy | Terraced hot-spring pools with geysers | stone lanterns, bamboo baths | Steam Golem (end of region) | geysers launch the ball for a big landing smash |
| **Region 4: The Sky Frontier** (needs Rebirth 6) | | | | | | |
| 16 | Starfall Snowfield | 1E2450 ground glow / FFE680 / 0E1230, night | Fallen star crater that glows | star shards, telescope rigs | Meteor shower event | collect falling stars |
| 17 | Skydrift Floes | F5FAFF / 8EC9FF / FFFFFF, high-key | Floating ice islands linked by rope bridges | cloud puffs, balloon sleds | Storm Owl (throw) | jump pads between islands |
| 18 | Frozen Citadel | CFD8EA / 5B6BD6 + C0C9FF / 8B93B8 | An ice palace with a throne hall | ice knights, banners, chandeliers | Frost Knight (stomp) | ice-mirror maze |
| 19 | Comet Crater | 2D2142 / B46CFF + 63F5FF / 140E24 | A comet half-buried in purple ice | void crystals, alien-ish geodes | Comet Wisp swarm | low gravity: big jumps |
| 20 | Heart of Winter | FFFFFF / 9BE7FF + FFD86B / EAF6FF | A giant beating ice heart on a pedestal of snowflakes | heart crystals, crown spires | Winter Titan (final boss, server-wide) | blizzard cycles: ×3 storms |

Spare themes for later worlds or events: Penguin Point, Moonlit Pines, Snowquake Canyon, Glowshroom Grotto (frozen), Avalanche Run (downhill race zone), Northern Lights Lagoon, Polar Express Depot (trains), Snow Dragon's Roost.

Map notes:

- Zones are 240 studs long today, so 20 zones laid in a line would make a 4,800-stud strip. Group each region on its own island or "level" instead, with a portal or teleporter hub (PS99 and BGSI both do this).
- Teleport unlocks at Rebirth 1, as in PS99 after rebirth 2.
- Keep a sell pad near every gate.

---

## 6. Recommendation for Snowball Smash

### 6.1 Design summary

- **20 zones in 4 regions of 5.** Rebirth gates sit at zones 6, 9, 11, 13, 15, 16, 18 and 20 (needing R1 to R8). Rebirths are every 2 to 3 zones, and each costs about as much as the zone it opens.
- **Keep the first 12 minutes exactly as today.** Zones 1 to 3 cost 500 and 8K, upgrade costs and effects are unchanged, and the first sale still takes under 30 s.
- **Upgrade level cap per zone:** `Max = 8 + 4 × (highest unlocked zone)`, giving 12 in zone 1 and 88 in zone 20. This one change stops the runaway: income can only grow about ×9 per zone from upgrades. Cost formula stays `base × 1.62^L`, so prices reach **~50Qi at zone 20**.
- **Zone snow multiplier chosen so a max-level ball fills in ~25 s.** This keeps rolling meaningful (today a late ball fills almost instantly). Formula: `Mult ≈ 20 × (1.55/1.3)^Lmax / 25 / (1 + 0.5 × rebirthsNeeded)`, and at least ×1.3 the previous zone.
- **Rebirth:**
  - Multiplier `1 + 0.5 × rebirths`, applied to **both snow and coins**.
  - Keeps all zones; resets coins and Capacity/Power levels.
  - After R8, each further rebirth costs ×40.
  - Super Rebirth at R10: resets rebirths to 0, keeps zones, gives a permanent ×2 snow and coins plus a Super skin.
- **Smash reward cap:** a smash adds at most 15% of capacity. Prop requirements follow the per-zone band in 6.4.
- **Format suffixes:** extend past Dc to Vg (1e63).

### 6.2 Target time-to-milestone table

Active player, no purchases. These are the verified outputs of `final.luau` with the rounded config in 6.3. The last two columns are the same config with ×2 roll rate (heavy smashing or the 2x Snow pass), and with 2x Snow + 2x Coins + VIP.

| Milestone | Today | **Target (proposal)** | ×2 rate | All passes |
|---|---|---|---|---|
| First sell | 0.5 min | 0.5 min | n/a | n/a |
| Zone 2 Pine Forest | 5.8 min | 5.8 min | n/a | n/a |
| Zone 3 Frozen Lake | 11.9 min | 11.9 min | n/a | n/a |
| 1M coins earned | 21 min | 22 min | n/a | n/a |
| Zone 4 Glacier Peaks | 19 min | 29 min | n/a | n/a |
| **30M coins earned** | **29 min** | **43 min** | n/a | n/a |
| Zone 5 Blizzard Summit | 27 min | 1.0 h | 0.7 h | 0.3 h |
| **First rebirth** | **35 min** | **2.0 h** | 1.4 h | 0.6 h |
| 1B coins earned | 1.5 h | 2.3 h | n/a | n/a |
| Zone 6 Icicle Caverns | n/a | 2.7 h | n/a | n/a |
| Zone 7 / 8 | n/a | 3.6 h / 4.7 h | n/a | n/a |
| Rebirth 2 | 1.1 h | 6.1 h | n/a | n/a |
| Zone 9 | n/a | 7.3 h | n/a | n/a |
| 1T coins earned | 4.7 h | 7.5 h | n/a | n/a |
| Zone 10 (end of Region 2) | n/a | 8.8 h | 6.1 h | 2.5 h |
| Rebirth 3 → Zone 11 | 1.8 h (R3) | 10.9 h → 12.7 h | n/a | n/a |
| Zone 12 | n/a | 14.8 h | n/a | n/a |
| **1Qa coins earned** | n/a | **16.7 h** | 11.4 h | 4.7 h |
| Rebirth 4 → Zone 13 | n/a | 17.2 h → 19.8 h | n/a | n/a |
| Zone 14 | n/a | 23.2 h | n/a | n/a |
| Rebirth 5 → Zone 15 (end of Region 3) | n/a | 27.2 h → 31.2 h | 21.5 h | 8.7 h |
| Rebirth 6 → Zone 16 | n/a | 35.2 h → 39.6 h | n/a | n/a |
| **1Qi coins earned** | n/a | **38.3 h** | 26.4 h | 10.7 h |
| Zone 17 | n/a | 45.5 h | n/a | n/a |
| Rebirth 7 → Zone 18 | n/a | 51.3 h → 57.3 h | n/a | n/a |
| Zone 19 | n/a | 65.2 h | n/a | n/a |
| 1Sx coins earned | n/a | 69.5 h | n/a | n/a |
| **Rebirth 8 → Zone 20 Heart of Winter** | n/a | **73.2 h → 81.3 h** | 55.5 h | 22.5 h |
| After that | n/a | Endless rebirths (×40 each) and Super Rebirth | n/a | n/a |

The gap between zones grows from 6 minutes, to about 1 h (zones 6 to 10), about 2 to 4 h (zones 11 to 15), and about 6 to 8 h (zones 16 to 20). At ~37 min a day (GameAnalytics "core user") that is about 4 months to zone 20. At 1.5 h a day it is about 2 months.

Note on "30M": the friend's 30M will now come at ~43 min. That is no longer the end of the game; it is about 1% of the journey. The real length comes from zones 6 to 20.

### 6.3 Suggested zone / rebirth config (rounded, verified in the sim)

```lua
-- Cost, snow multiplier, rebirths needed. Upgrade Max for Capacity and Power = 8 + 4 * highestZone.
-- Rebirth mult = 1 + 0.5 * r, on snow AND coins. Rebirth keeps every zone.
Zones = {
  { Name = "Snowy Meadow",       Cost = 0,      Mult = 1,      Reb = 0 }, -- max lvl 12
  { Name = "Pine Forest",        Cost = 500,    Mult = 5,      Reb = 0 }, -- 16
  { Name = "Frozen Lake",        Cost = 8e3,    Mult = 25,     Reb = 0 }, -- 20
  { Name = "Glacier Peaks",      Cost = 2.5e6,  Mult = 55,     Reb = 0 }, -- 24  (was 120K)
  { Name = "Blizzard Summit",    Cost = 6e7,    Mult = 110,    Reb = 0 }, -- 28  (was 2.5M)
  { Name = "Icicle Caverns",     Cost = 6e8,    Mult = 150,    Reb = 1 }, -- 32
  { Name = "Aurora Tundra",      Cost = 6e9,    Mult = 300,    Reb = 1 },
  { Name = "Frostfang Fjord",    Cost = 4e10,   Mult = 600,    Reb = 1 },
  { Name = "Mammoth Valley",     Cost = 3.25e11,Mult = 900,    Reb = 2 },
  { Name = "Yeti Hollow",        Cost = 2.5e12, Mult = 1800,   Reb = 2 }, -- 48
  { Name = "Prism Glacier",      Cost = 2e13,   Mult = 3e3,    Reb = 3 },
  { Name = "Sugarfrost Hills",   Cost = 1.5e14, Mult = 6e3,    Reb = 3 },
  { Name = "Snowglobe Workshop", Cost = 1.2e15, Mult = 1e4,    Reb = 4 },
  { Name = "Iceberg Bay",        Cost = 1e16,   Mult = 2e4,    Reb = 4 },
  { Name = "Steamvent Springs",  Cost = 7.5e16, Mult = 3.6e4,  Reb = 5 }, -- 68
  { Name = "Starfall Snowfield", Cost = 5.5e17, Mult = 6.3e4,  Reb = 6 },
  { Name = "Skydrift Floes",     Cost = 4.5e18, Mult = 1.28e5, Reb = 6 },
  { Name = "Frozen Citadel",     Cost = 2.8e19, Mult = 2.3e5,  Reb = 7 },
  { Name = "Comet Crater",       Cost = 2.25e20,Mult = 4.6e5,  Reb = 7 },
  { Name = "Heart of Winter",    Cost = 1.4e21, Mult = 8.5e5,  Reb = 8 }, -- 88
}
RebirthCosts = { 7.5e8, 3e11, 2e13, 1e15, 6.5e16, 4.5e17, 2.5e19, 1.3e21 } -- then x40 each
```

Ratios:

- Zone cost steps are ×300 (zone 4, the old 120K was ×15), then ×24, ×10, ×10, ×7, ×8, ×8, ×8, ×7.5, ×8, ×7, ×8 and so on, about ×6 to ×10 per zone.
- Each zone's income gain is about ×5 to ×6 at max level: ×1.55^4 from the 4 extra levels, times the rebirth bonus.
- Because the cost step is always larger than the income step, every zone takes longer than the last.
- Rebirth N costs 0.8 to 1.2× the zone it gates.

### 6.4 Upgrades and props

- **Capacity:** keep `40 × 1.55^L` and cost `30 × 1.62^L`. Replace `Max = 60` with `8 + 4 × highestZone` (12 to 88). At zone 20, the last level costs ~5e19 (50Qi) and capacity reaches 2.2e18.
- **Roll Power:** keep `1.3^L` and cost `25 × 1.62^L`, with the same per-zone max.
- **Fast Boots:** max 15 is fine. It mainly shortens the 12 s sell trip. Optionally raise it to 20 with zone 10.
- **Per-zone reference values (from `final.luau`).** Capacity at max level is also the top of the prop requirement band; prop requirements should run from about 0.3 × capacity 6 levels below max up to that capacity.

| Zone | Max level | Capacity at max | Fill at max (s) | Last capacity level price | Prop requirements |
|---|---|---|---|---|---|
| 1 | 12 | 7.7K | 165 | 6K | 170 to 7.7K |
| 3 | 20 | 256K | 27 | 287K | 5.5K to 256K |
| 5 | 28 | 8.5M | 25 | 13.6M | 180K to 8.5M |
| 8 | 40 | 1.6B | 25 | 4.5B | 36M to 1.6B |
| 10 | 48 | 55B | 26 | 211B | 1.2B to 55B |
| 12 | 56 | 1.8T | 25 | 10T | 39B to 1.8T |
| 15 | 68 | 350T | 25 | 3.3Qa | 7.6T to 350T |
| 18 | 80 | 67Qa | 25 | 1.1Qi | 1.5Qa to 67Qa |
| 20 | 88 | 2.2Qi | 25 | 51Qi | 49Qa to 2.2Qi |

- **Existing zone-1 to zone-3 props** (5 to 2.5K and 3K to 85K) already fit these bands. Zone 4 and 5 props (100K to 4M, 6M to 300M) should be stretched to about 32K to 1.5M and 180K to 8.5M.
- **Other values that scale with capacity:** daily rewards, quests, duel pay and coin packs are already priced in capacity multiples, so they scale automatically.
- **Avalanche steal and `battlePower`** use ratios and logs, so they are unaffected.

### 6.5 Re-check before shipping

- Update the `tools/test/pacing.luau` assertions: Pine at 4 to 6 min, first rebirth at 2 h ± 15 min, and zone 10 at 7.5 to 10 h.
- Run the sim with a ×2 rate (smash) variant to make sure smashing helps but does not halve the game.
- Existing saves: players at max today (cap level 60) will sit above the zone 5 cap of 28. Either grandfather them by clamping their levels to the new cap and refunding the difference, or let the cap never lower existing levels.
