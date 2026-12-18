# ❄️ Snowball Smash Simulator

An original Roblox winter simulator. You roll a tiny snowball into a mountain, smash everything smaller than
you, sell the snow for coins, unlock five zones, and rebirth for permanent multipliers. The whole server
also works together to wake the **Giant Snowman**, which triggers a ×3 Blizzard for everyone.

- **Play-ready place file:** [`SnowballSmash.rbxl`](SnowballSmash.rbxl). Download it and double-click to open it in Roblox Studio.
- **Game plan and research:** [`docs/game-plan.md`](docs/game-plan.md), [`docs/research-market.md`](docs/research-market.md)
- **Social media launch kit:** [`docs/social-media-kit.md`](docs/social-media-kit.md)

The [first-route map comparison](docs/map-research.md) explains the blue boot tracks, the globe at spawn and the zone previews. The shortest tested introduction follows the tracks through the fence, present and bush in Snowy Meadow. Hatch from the HUD, then follow the gold tracks to sell.

## Open it in Roblox Studio (5 minutes)

1. Download `SnowballSmash.rbxl` from this folder on GitHub (branch `claude/compassionate-turing-k39ouh`):
   open the file, then click **Download raw file**.
2. Double-click it. Studio opens with the map, scripts and UI already in place.
3. Press **Play** (F5) to test. You spawn in the village. Walk forward through the arch into the Meadow and your
   snowball starts growing.
4. An unpublished local place runs without persistent saves. For persistence tests use a separate published test experience with a separate DataStore. See [mechanics checks](docs/mechanics-checks.md) for local tests.

## Turn on the sound (one upload)

Every sound (coin chimes, snow crunches, smash booms, fanfares, the rolling-snow loop, wind and a cozy
music-box track) is synthesized by `tools/sfx/make_sfx.py` into **one file**: `assets/SnowballSmashAudio.ogg`.
The game plays each sound from its slice of that file, so you only upload once. You can preview each sound in `assets/preview/`.

**Option A, Creator Hub (no code):** open [create.roblox.com](https://create.roblox.com) → **Creations → Development
Items → Audio → Upload Asset**, then pick `SnowballSmashAudio.ogg`. Copy the new asset ID. In Studio, open
`ReplicatedStorage → Shared → Config` and set `Config.SoundSpriteId = "rbxassetid://YOUR_ID"`.

**Option B, script:** `python3 tools/upload_audio.py --api-key YOUR_OPEN_CLOUD_KEY --user-id YOUR_USER_ID`
uploads it and writes the ID into `Config.luau` for you. The key needs the **Assets** API with Read and Write.

Until the ID is set, the game runs silently and prints a reminder in the output window. Players can turn
music and sound effects on or off, and switch to low graphics, in the ⚙️ Settings menu (saved per player).

## Publish it

1. **File → Publish to Roblox**, create a new experience, and name it `Snowball Smash Simulator`.
2. In **Game Settings**, set **Avatar type: R15**, and in **Permissions** make the experience **Public**.
3. On the [Creator Hub](https://create.roblox.com/dashboard/creations), open the experience. Add the icon and
   thumbnails (briefs are in `docs/social-media-kit.md` §9), the description (§8), genre and the maturity questionnaire.
4. **Monetization:** create these under *Monetization → Passes / Developer Products*, then paste each ID into
   `src/shared/Config.luau` (`Config.GamePasses` and `Config.Products`). Until you do, the Store shows "not for sale yet":

   | Game pass | Robux | Developer product | Robux |
   |---|---|---|---|
   | 2x Snow | 199 | Starter Pack (one purchase only) | 49 |
   | 2x Coins | 249 | Coin Pouch / Sack / Chest / Vault | 25 / 75 / 199 / 499 |
   | Auto Sell | 149 | Instant Fill | 19 |
   | Speed Boots | 99 | Server Blizzard | 59 |
   | VIP | 299 | | |

## Live sync with Rojo (optional)

All game code lives in `src/` as plain `.luau` files, so you (or Claude) can edit it and sync it into Studio:

1. Install the **Rojo** plugin in Studio (Plugins → Manage Plugins → search "Rojo").
2. Install Rojo 7.6 on your computer (`brew install rojo`, or download it from github.com/rojo-rbx/rojo/releases).
3. In this folder, run `rojo serve`, then in Studio click **Rojo → Connect**.

Run `SKIP_SFX=1 tools/build.sh` to rebuild with existing audio. The authoritative Studio export is `map/Map.rbxm`. Export Workspace.Map as that model before rebuilding. The old `tools/buildmap.luau` produces only the original layout in `map/OriginalLayout.rbxm`.

The build checks the source map and rebuilt place against `tools/test/mapSafety.luau`. Only six reviewed mesh and texture combinations are accepted. Inspect future imports in isolation, discard their wrappers, check every descendant and update the allowlist only after review. Preserve the invisible PrimaryPart named Root and the original Req and Radius on each smashable.

## Performance notes

- Physical snow shards use a fixed pool. Low graphics turns them off and reduces snowfall, burst counts and local trail emission.
- Nearby remote snowballs use half the normal trail rate. Distant trails and all remote trails on Low stop emitting.
- Lighting uses Realistic with quality priority and a per-zone atmosphere. The build also sets legacy Future lighting.
- The HUD refreshes at 10 Hz. Companions cache their models and cull distant teams.
- The server tracks personal prop cooldowns. Only the player who smashed the prop hides it for 25 seconds.

## How the game works

| System | Where | What it does |
|---|---|---|
| Rolling | `server/Gameplay.luau` | The server credits grounded movement in an unlocked zone. The first fill earns 20% extra snow until the first sale. |
| Snow Buddies | `server/Buddies.luau` | Every player gets one free Basic egg. Coins buy five eggs (Basic, Rare, Legendary, Mythic, Secret), each opened by a zone, with odds shown for every egg ([docs/research-eggs.md](docs/research-eggs.md)). 31 Buddies; equip up to three distinct companions. Equipped species earn XP for smashing and selling. Levels 1–10 and crafting tiers survive rebirth. Snow and coin bonuses each cap at 50%. Hatch x3 from rebirth 1. Old unopened snow globes became Basic eggs. Hatches can roll a mutation (Frosted in blizzards, Molten in Lava Snow, Prismatic in Rainbow Snow, Aurora any time) that multiplies Snow and Coins. The Egg Cart restocks every 5 minutes, the same in every server: sale, Lucky, Frost-touched and rare Aurora-blessed eggs. |
| Auto-roll | `client/AutoRoll.luau` | Steer a circle inside a snow zone. Move or jump to cancel. Filling the ball, selling, getting stuck, changing zones or enabling Avalanche in a PvP area ends the lap. |
| Daily quests | `server/Quests.luau` | Rewards shows three daily objectives. Each pays half the current capacity rounded down. They reset at midnight UTC independently of the streak. |
| Next goal | `client/UI.luau` | Tap the active goal to inspect the collection, view the next zone or preview a rebirth. Spending requires a separate action. |
| Selling | `Gameplay.sell` | Step on any glowing **SELL** pad (2 per zone + the Snow Factory) and your snow becomes coins. |
| Smashing | `Gameplay.checkProps` | Roll into a prop when your ball holds enough snow: it explodes, gives snow, and respawns after 25 s. There are 163 props across 5 zones (fences → cabins → crashed plane → observatory). |
| Avalanche (PvP) | `checkAvalanche` | Opt in from Settings in Glacier and Summit. Both players must opt in. Collect 15% more rolling snow in those zones. A ball holding at least 1.5× your snow can take 30%. The first 50 studs of each zone are safe and shields last 8 seconds. |
| Zones | `Config.Zones` | Meadow (free) → Pine Forest 500 → Frozen Lake 8K → Glacier 120K → Summit 2.5M. Ice gates block locked zones, and the server pushes back anyone who slips past. |
| Upgrades | `server/Shop.luau` | Bigger Ball (capacity), Roll Power, Fast Boots. |
| Rebirth | `actions.rebirth` | Costs 30M (×6 each time) and gives +50% snow forever. Keeps the first two zones, skins and codes. |
| Giant Snowman | `server/Event.luau` | Sell at least half a ball for one point or smash for 0.2. When it's full, the snowman's eyes glow and a ×3 Blizzard runs for 90 s, plus a coin gift for everyone. |
| Retention | `Shop.luau` | 7-day daily streak (missed days pause it, never reset it), playtime gifts at 5/10/15/25/40 min, codes, a global "Biggest Sell" leaderboard. |
| Skins | `Config.Skins` | Classic, Frost and Candy (daily streak), Gold, Lava and Rainbow (rebirths 1/3/5), Galaxy (VIP). |
| Snowball fights | `server/Combat.luau`, `Duels.luau`, `FightEvent.luau`, `client/Fight.luau` | Train on the snowman in Duels → Practice, challenge a friend to 1v1 duels (best of 3, never wagered) and a Red vs Blue Snowball Fight every 20 min on the UTC clock. Ball size becomes Battle Power. See [docs/snowball-fight.md](docs/snowball-fight.md). |
| Best battle | Snow Buddies → Best battle | Selects a team by Battle Power and then walk speed, including levels and tiers. Bonuses cap at +40% power and +10 speed. |
| Golden/Rainbow Buddies | `Buddies.craft` | Feed duplicates to upgrade a Buddy's ⚔️ Battle % and 👟 speed (1.5× / 2×). Upgraded pets get new looks. |
| Saving | `server/Data.luau` | DataStore with retries, autosave every 90 s, and a save on leave and on shutdown. |

All numbers are in `src/shared/Config.luau`. `tools/test/pacing.luau` simulates a player so you can check
pacing after changing them (`lune run tools/test/pacing.luau`). The baseline reaches the first sell in 29 s,
Pine Forest at about 6 min, Summit at about 27 min, first rebirth at about 35 min.

## Codes built in

`RELEASE`, `SNOWDAY`, `MERRYSMASH`, `1KLIKES`, `500FAVS`, `10KVISITS`, `SNOWMANAWAKE`, `NEWYEAR2027`.
Add or remove codes in `src/server/Codes.luau`. Announce each one when its milestone is hit (see the social kit).
