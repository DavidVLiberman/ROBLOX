# Shot list (S1–S10)

Owner: `studio-capture` (the Claude on your Mac, which sets up each shot) and you (you press record).
Every clip in [post-queue.md](post-queue.md) is cut from these shots. Each shot has a setup prompt in [studio-prompts.md](studio-prompts.md).

**When to record:** S1 on Tue Dec 15. S2–S9 (the "8 shots") on Wed Dec 16, about 1 hour in total. S10 whenever you see a funny moment, and again on Dec 21 for reply videos.

**Before any shot:** run **Prompt 1** once to install the Studio-only recording tools (`/snow`, `/zone`, `/snowman`, Option+H to hide the HUD, the orbit and dolly cameras). The commands are listed at the bottom of this file.

---

## How to record on a Mac

### Option A: OBS (recommended, because it records the game sound)
| Step | Setting |
|---|---|
| Install | OBS Studio 30+ (free, obsproject.com). Allow Screen Recording in System Settings → Privacy & Security. |
| Canvas | Settings → Video → Base **1080×1920**, Output **1080×1920**, FPS **60** (30 is fine too). |
| Video source | + → **macOS Screen Capture** → Method: **Window** → pick the Studio window (in multi-player tests, the **Client** window). Hold **Option** and drag the edges to crop to the 3D viewport only, then scale it to fill the canvas. A 16:9 viewport cropped to the centre works. |
| Audio source | + → **Application Audio Capture** → Roblox Studio (needs macOS 13+). Turn the Mic off. |
| Output | Settings → Output → Recording Format **MP4** (or MKV, then File → Remux). Set a hotkey for Start/Stop Recording. |

### Option B: QuickTime (quick and silent)
- Press Cmd+Shift+5 → **Record Selected Portion** → draw a tall box over the viewport → Record.
- QuickTime **does not capture system audio**, so you lose the crunch and ka-ching sounds. Use it for silent B-roll and thumbnails only, or add sound back in your editor.

### Studio settings for every shot
- **Quality:** while playing, press Esc → Settings → Graphics Quality → Manual → max. In Studio, File → Studio Settings → Rendering → Editor Quality Level → max.
- **One player:** Test tab → **Play** (F5).
- **2–4 players:** Test tab → **Clients and Servers** → Local Server, Players: 2–4 → **Start**. Each player gets its own window. Click into a window to control that player. Record one window. Afterwards, Test → **Cleanup** closes them all. Test players are Player1, Player2, … and have test IDs, so they never touch your real save.
- **Vertical HUD shots (optional):** Test tab → Device → pick a portrait phone. The game then shows its real mobile layout.
- **Clean frame:** Option+H hides the game HUD, the chat and the Roblox top bar. Turn the HUD **on** only when the shot needs numbers (coins, size, codes, Snowman meter).
- **Honesty rule (kit §5):** the debug commands only skip grind time to get to a state a real player can reach. Never show the tools on screen, and never show anything the live game can't do.

---

## Ball size cheat sheet (snow in ball → diameter)

| Snow | 100 | 2,500 | 50K | 500K | 2M | 30M | 300M |
|---|---|---|---|---|---|---|---|
| Diameter (studs) | ~11 | ~20 | ~29 | ~37 | ~41 | ~51 | ~60 |
| Biggest prop it smashes | Lamp Post (32) | Cabin (2,500) | Lighthouse (30K) | Research Tent (450K) | Snowcat (1.5M) | Ski Lodge (25M) | Observatory (300M) |

You can only smash props in **unlocked** zones and only in your own zone or the next one over. Use `/unlock` first.

---

## The shots

| ID | Used in (clips) | What to show | Setup | Record (raw → final) | Prompt |
|---|---|---|---|---|---|
| **S1** | Clip 12 teaser (Dec 15), Clip 8 cold open, Dec 31 / Jan 2 B-roll | Black, then fog, a slow pan up the **Giant Snowman** in the hub, its eyes switching from black to glowing blue (sparkles and light come on), hard cut | Hub (`/zone 0`). 1 player. `/time 0` (night) plus heavy fog. HUD off. Camera: **dolly** from the snowman's feet up to its face (Option+1 at the feet, Option+2 at the face, Option+D, 8 s). Then `/snowman` to light the eyes, and record again for the glint | 2 min → 8–12 s | Prompt 2 |
| **S2** | Clip 1 (Dec 16 "coming" cut, Dec 19 full), Dec 22 repost, Jan 1 recap | A tiny ball becomes a giant: 6 jump-cut sizes, a drone orbit of the giant ball, then it flattens a **Ski Lodge** | 1 player, `/unlock`. Meadow (`/zone 1`): `/snow 10`, roll 3 s. Then 6 takes at `/snow 100`, `5000`, `50000`, `2000000`, `30000000`, `300000000`, a few seconds of rolling each, HUD on (size and coins tick up). Then Summit (`/zone 5`), `/snow 30000000`, HUD off, Option+O orbit 6 s, then roll into a Ski Lodge (needs 25M). Third-person camera behind the ball | 6 min → 20–25 s | Prompt 3-S2 |
| **S3** | Clip 2 (Dec 19), Clip 2 alt (Dec 28), Clip 11 tip 1 | The giant ball ploughs a straight line of pines in **Pine Forest**, seen from the top, then the sell pad coin burst | 1 player. `/zone 2`, `/snow 5000` (smashes Giant Pine 1,300 and Cabin 2,500). `/respawn 3` so props come back quickly for retakes. Takes: (a) behind the ball through 4–6 trees; (b) top-down: zoom the camera all the way out and tilt straight down; (c) back to the hub, roll onto the Snow Factory sell pad with HUD on | 5 min → 15–20 s | Prompt 3-S3 |
| **S4** | Clip 3 (Dec 20), part 2 if asked | POV of the small snowball: a giant ball crests the rise, **AVALANCHE**, the small player is knocked back and loses 30% (no death, just a bounce) | **2 players** (Clients and Servers). Both `/unlock`, both `/zone 4` (Glacier Peaks; PvP only works in Glacier and Summit). Player1 `/snow 2000000` (big). Player2 `/snow 100000` (small; needs a 1.5× gap). Record **Player2's window**: camera low, looking up at Player1 rolling in. Second take from Player1's side | 4 min → 12–18 s | Prompt 3-S4 |
| **S5** | Clip 4 (Dec 18 "TOMORROW", Dec 19 store), reply video | "Will it smash?": **Fence** ✅ → **Snowman** ✅ → **Cabin** (big crash, coins) | 1 player, `/unlock`. Meadow: `/snow 3000`, hit a Fence, then a Snowman. Pine Forest (`/zone 2`): hit a Cabin (req 2,500). For each hit, start the take about 1 s before impact. HUD on for the floating numbers | 4 min → 10–15 s | Prompt 3-S5 |
| **S6** | Clip 5 (Dec 20), Clip 5 alt (Dec 29), Clip 10 rebirth (Dec 26) | The real loop: roll → sell → **upgrade** → **unlock a zone** (coins), plus the **rebirth** press (snow multiplier x1 → x1.5) | 1 player, `/reset` (fresh save). Take (a): play the first 60 s for real (first sell, Bigger Ball upgrade). Take (b): `/coins 8000`, open 🗺️ Zones, unlock Frozen Lake. Take (c): `/coins 30000000`, `/snow 300000000`, open ♻️ Rebirth, hover, press, tiny ball, roll in Meadow. HUD on throughout | 6 min → 20–25 s | Prompt 3-S6 |
| **S7** | Clip 7 codes (Dec 23; re-cut Dec 24, Dec 26 if `1KLIKES` drops, Dec 31), Clip 11 tip 3 | 🎟️ Codes window: type the code → REDEEM → toast and coin jump. Then the daily streak window | 1 player, HUD on, Device = portrait phone (optional). `/resetcodes` before each take. Record `RELEASE` now. Record `SNOWDAY`, `NEWYEAR2027` (and `1KLIKES` if it is hit) the same day, but **post each one only on its drop day**. Then open the Daily window | 3 min per code → 10–15 s | Prompt 3-S7 |
| **S8** | Clip 6 zone tour (Dec 21), Clip 9 cozy ASMR (Dec 25), X2 zone map (Dec 17), Jan 2 roadmap | Beauty shots: one 3 s orbit or dolly per zone (Meadow → Forest → Lake → Glacier → Summit), and a sunset slow roll past fences | 1 player, `/unlock`, HUD off. For each zone: `/zone N`, `/snow 50000`, Option+O orbit (slow) or a dolly over the zone gate sign. Cozy take: `/time 17.6` (sunset), Meadow, `/snow 1000`, walk slowly into fences, game sound only | 8 min → 15 s (tour) and 15–20 s (ASMR) | Prompt 3-S8 |
| **S9** | Clip 8 (Dec 24), Dec 25 event clip, Dec 31 countdown clip, Clip 11 tip 2 | The whole server fills the Snowman meter by selling, it hits 100%, the eyes glow, sparkles, x3 **BLIZZARD** with heavy snowfall, and everyone gets a coin gift | **3 players**. `/spirit 85` (85% full, so the last sells happen on camera). Each player `/snow 5000` (a sell only feeds the meter when the ball is at least half full, and `/snow` sets capacity so it is), then they take turns rolling onto the hub sell pad. Record one client with HUD on (meter), then an orbit of the Snowman (Option+N) with HUD off. Retake: `/snowman` to replay the awakening | 6 min → 20–25 s | Prompt 3-S9 |
| **S10** | Reply videos (Dec 20, Dec 26), Dec 22 / Dec 30 remixes, Clip 11 extras | Funny fails, all real: rolling into a prop that's too big ("Need ❄️ 2.5K snow…" toast), bouncing off a locked zone gate, getting flattened by a friend | 2 players. Small ball (`/snow 200`) into a Cabin. Walk into a locked gate (fresh `/reset`, Meadow → Forest gate). A PvP bounce like S4 | 5 min → 8–12 s each | Prompt 3-S10 |

**File naming:** `S2_take3_2026-12-16.mp4`. Keep the raw files in one folder. The best take of each shot goes in a `selects/` subfolder.

---

## Recording tool commands (installed by Prompt 1, Studio only)

| Chat command | Does |
|---|---|
| `/snow N` | Set the snow in your ball to N (raises capacity to fit, so the ball shows its real size for N) |
| `/coins N` | Set your coins |
| `/zone 0-5` | Teleport (0 = hub, 1 = Meadow … 5 = Summit) |
| `/unlock` | Unlock all 5 zones |
| `/rebirths N` · `/skin Id` | Set rebirths · equip a skin (Classic, Frost, Gold, Candy, Lava, Rainbow, Galaxy) |
| `/spirit P` | Fill the Giant Snowman meter to P% (players finish it for real) |
| `/snowman` · `/blizzard S` | Wake the Snowman now (x3 blizzard, 90 s) · blizzard for S seconds |
| `/time H` · `/fog on\|off` | Clock time (0 night, 17.6 sunset, 15.2 default) · heavy fog |
| `/respawn S` · `/resetprops` | Prop respawn time (default 25 s) · respawn every prop now |
| `/resetcodes` · `/reset` | Clear redeemed codes · fresh new-player save |

| Key (Option = Alt) | Does |
|---|---|
| Option+H | Hide or show HUD, chat and the Roblox top bar |
| Option+O · Option+N | Orbit my ball · orbit the Giant Snowman (press again to stop) |
| Option+[ / Option+] | Slower or faster orbit |
| Option+1 · Option+2 · Option+D | Mark dolly start · mark dolly end · play the dolly (8 s, eased) |
| Shift+P | Roblox's built-in developer freecam (also works in Studio) |

Saving is turned off automatically for any player who uses a command (`DevNoSave`), so recording never writes giant numbers into a real save.
