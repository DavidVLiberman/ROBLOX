# ❄️ Snowball Smash Simulator

An original Roblox winter simulator. You roll a tiny snowball into a mountain, smash everything smaller than
you, sell the snow for coins, unlock five zones, and rebirth for permanent multipliers. The whole server
also works together to wake the **Giant Snowman**, which triggers a ×3 Blizzard for everyone.

- **Play-ready place file:** [`SnowballSmash.rbxl`](SnowballSmash.rbxl). Download it and double-click to open it in Roblox Studio.
- **Game plan and research:** [`docs/game-plan.md`](docs/game-plan.md), [`docs/research-market.md`](docs/research-market.md)
- **Social media launch kit:** [`docs/social-media-kit.md`](docs/social-media-kit.md)

## Open it in Roblox Studio (5 minutes)

1. Download `SnowballSmash.rbxl` from this folder on GitHub (branch `claude/compassionate-turing-k39ouh`):
   open the file, then click **Download raw file**.
2. Double-click it. Studio opens with the map, scripts and UI already in place.
3. Press **Play** (F5) to test. You spawn in the village. Walk forward through the arch into the Meadow and your
   snowball starts growing.
4. To save player data while testing in Studio, go to **File → Game Settings → Security** and turn on
   **Enable Studio Access to API Services**. Without it, the game still runs; it just won't save.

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

- Smash effects, confetti and snowfall are pooled particle emitters, not physics parts.
- Lighting is baked into the place: **ShadowMap**, with shadows only on parts 14 studs or bigger. Touch events are off on every map part.
- The HUD refreshes 10 times a second; only small pulse animations run every frame.
- Smashed props replicate as one attribute, and each client hides the parts itself.
- Snowfall drops to about 30% on 🥔 Low graphics, and particle bursts to 40%.

## How the game works

| System | Where | What it does |
|---|---|---|
| Rolling | `server/Gameplay.luau` | Moving on snow fills your ball: `2 × 1.3^RollPower × zone × rebirth × boosts` snow/sec, up to your capacity. The server is fully in charge of this, so there are no exploitable remotes. |
| Selling | `Gameplay.sell` | Step on any glowing **SELL** pad (2 per zone + the Snow Factory) and your snow becomes coins. |
| Smashing | `Gameplay.checkProps` | Roll into a prop when your ball holds enough snow: it explodes, gives snow, and respawns after 25 s. There are about 160 props across 5 zones (fences → cabins → crashed plane → observatory). |
| Avalanche (PvP) | `checkAvalanche` | Only in Glacier and Summit. A ball at least 1.5× bigger flattens yours and takes 30% of your snow (you keep 70% and get 4 s of protection). |
| Zones | `Config.Zones` | Meadow (free) → Pine Forest 500 → Frozen Lake 8K → Glacier 120K → Summit 2.5M. Ice gates block locked zones, and the server pushes back anyone who slips past. |
| Upgrades | `server/Shop.luau` | Bigger Ball (capacity), Roll Power, Fast Boots. |
| Rebirth | `actions.rebirth` | Costs 30M (×6 each time) and gives +50% snow forever. Keeps the first two zones, skins and codes. |
| Giant Snowman | `server/Event.luau` | Every sell fills the server meter. When it's full, the snowman's eyes glow and a ×3 Blizzard runs for 90 s, plus a coin gift for everyone. |
| Retention | `Shop.luau` | 7-day daily streak (missed days pause it, never reset it), playtime gifts at 5/10/15/25/40 min, codes, a global "Biggest Sell" leaderboard. |
| Skins | `Config.Skins` | Classic, Frost and Candy (daily streak), Gold, Lava and Rainbow (rebirths 1/3/5), Galaxy (VIP). |
| Saving | `server/Data.luau` | DataStore with retries, autosave every 90 s, and a save on leave and on shutdown. |

All numbers are in `src/shared/Config.luau`. `tools/test/pacing.luau` simulates a player so you can check
pacing after changing them (`lune run tools/test/pacing.luau`). The current result: first sell at 30 s,
Pine Forest at about 6 min, Summit at about 27 min, first rebirth at about 35 min.

## Codes built in

`RELEASE`, `SNOWDAY`, `MERRYSMASH`, `1KLIKES`, `500FAVS`, `10KVISITS`, `SNOWMANAWAKE`, `NEWYEAR2027`.
Add or remove codes in `src/server/Codes.luau`. Announce each one when its milestone is hit (see the social kit).
