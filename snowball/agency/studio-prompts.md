# Studio prompts (for the Claude on your Mac)

Owner: `studio-capture`. Paste these into **Claude Code on your Mac**, which has the **Roblox_Studio MCP** connected. Through it, Claude can read and edit the open place, run Luau, and start or stop a playtest.

**What Claude does and what you do:**

| Claude (via MCP) | You |
|---|---|
| Writes and installs the recording tools, sets ball sizes, teleports, wakes the Snowman, moves the camera, poses thumbnail scenes, edits codes | Opens Studio, clicks into the game window, **presses record** in OBS or QuickTime, plays the shot, takes the screenshots, adds text in Canva, posts |

Claude can't press record, can't see your screen recording, and can't post anywhere. If a step needs a key press in the game (Option+H, Option+O…), Claude will tell you to press it.

**Before any prompt:** open the repo clone on your Mac (`git pull` on branch `claude/compassionate-turing-k39ouh`), then open `snowball/SnowballSmash.rbxl` in Roblox Studio (or your published place with Rojo connected).

Index: [1 Recording tools](#prompt-1-studio-only-recording-tools-run-once) · [2 Snowman teaser (S1)](#prompt-2-s1-giant-snowman-teaser) · [3 Per-shot setups (S2–S10)](#prompt-3-per-shot-setups-s2s10) · [4 Icon and thumbnails](#prompt-4-icon-512512-and-3-thumbnails-19201080) · [5 Weekly review](#prompt-5-run-the-agency-weekly-review) · [6 Add or retire a code](#prompt-6-add-or-retire-a-code)

---

## Prompt 1: Studio-only recording tools (run once)

**Decision: commit the tools to `snowball/src`, guarded by `RunService:IsStudio()`.** Why:
- `tools/build.sh` rebuilds `SnowballSmash.rbxl` from `src/` and `map/`. Anything added only inside the open place would be **wiped by the next rebuild**, and nobody could review it in git.
- The guard is the first line of both scripts. In the live game, `IsStudio()` is false, so the server script returns before it creates anything (**no RemoteEvent exists for exploiters to call**) and the client script returns before it binds any key. The scripts ship in the place file, but they do nothing there.
- A small change to `Data.save` skips saving for players flagged `DevNoSave`, and only in Studio. Commands set that flag, so a recording session never writes 300M snow into a real save.

```text
You're connected to Roblox Studio through the Roblox_Studio MCP. Repo: my local clone of the ROBLOX repo, game in snowball/ (Rojo project snowball/default.project.json: src/server → ServerScriptService.Server, src/client → StarterPlayer.StarterPlayerScripts.Client, src/shared → ReplicatedStorage.Shared). Read snowball/src/server/{Main.server,Gameplay,Event,Data,Shop}.luau, src/shared/{Config,Formulas}.luau and src/client/UI.luau first.

Add Studio-only recording tools for making social clips. Hard rule: they must NEVER run in the live game.

1. snowball/src/server/StudioRecording.server.luau. First executable line:
   if not game:GetService("RunService"):IsStudio() then return end
   Reuse the existing modules via require(script.Parent.Data/Gameplay/Event); they're cached, so it's the same state Main uses. Create the RemoteEvent ReplicatedStorage.StudioRecording ONLY after the guard. Commands (use TextChatCommand instances under TextChatService so they don't print to chat; if Triggered can't be handled server-side, have the client forward them through the remote). Each command sets player:SetAttribute("DevNoSave", true) and calls Gameplay.markDirty:
   /snow N: set data.Snow = N; if capacity < N, raise data.Levels.Capacity to the lowest level whose capacity >= N (Formulas.capacity). The ball resizes on the next tick.
   /coins N · /zone 0-5 (Gameplay.teleport) · /unlock (all data.Zones["1".."5"] = true) · /rebirths N · /skin Id (also add it to data.Skins)
   /spirit P: Event.add enough points to reach P% of the goal (30 + 8 per player), never 100%
   /snowman: Event.start() · /blizzard S: Event.start(S)
   /time H (Lighting.ClockTime) · /fog on|off (Atmosphere Density 0.75/Haze 3 and back to 0.32/1.6)
   /respawn S (Config.PropRespawn = S on the server) · /resetprops (set every Map.Props model's "Crushed" attribute false and fire the "respawn" effect, mirroring Gameplay)
   /resetcodes (data.Codes = {}) · /reset (replace the profile with fresh defaults the same way Data.load does for a new player, then teleport to the hub)
2. snowball/src/server/Data.luau: in Data.save, add near the top
   if RunService:IsStudio() and player:GetAttribute("DevNoSave") then return true end
   (RunService is already used in that file; make sure it's defined above.) Touch nothing else.
3. snowball/src/client/StudioRecording.client.luau, same guard on the first line. Keybinds (ignore when gameProcessed, i.e. while typing), all with LeftAlt/RightAlt held (Option on Mac):
   H: toggle PlayerGui.SnowballHUD.Enabled, the TextChatService ChatWindowConfiguration/ChatInputBarConfiguration and StarterGui:SetCoreGuiEnabled(All) plus the top bar.
   O: toggle an orbit of my own ball (Scriptable camera, radius = 2.2 × ball diameter, height 0.4 × radius, looking at the ball centre). N: the same orbit around Workspace.Map.Hub.GiantSnowman. [ / ]: halve/double the orbit speed (default 18°/s).
   1 / 2: save the current camera CFrame as dolly A / B. D: tween the camera A→B over 8 s, Quad InOut, then hand the camera back (CameraType Custom).
   Restore the normal camera whenever an orbit stops or the character respawns.
4. Don't touch gameplay numbers, UI, monetization or the map. No debug UI on screen. Never let the tools fake something players can't do; they only skip grind time.
5. Sync into the open place: if Rojo is connected, it syncs. If not, use the MCP to create the same Script/LocalScript with the same source in ServerScriptService.Server and StarterPlayer.StarterPlayerScripts.Client, and replace the Data ModuleScript source.
6. Test with the MCP: start Play, run /snow 30000000, /zone 5, /snowman, and check the Output for errors; check the ball diameter is about 51 studs and ReplicatedStorage BlizzardEnd is in the future. Stop the playtest. Tell me to try Option+H and Option+O myself.
7. If lune and rojo are installed, run SKIP_SFX=1 snowball/tools/build.sh (it rebuilds SnowballSmash.rbxl and runs tools/test/inspect.luau). Otherwise say it was skipped.
8. git add only those three files (plus SnowballSmash.rbxl if rebuilt), commit "Add Studio-only recording tools (guarded by RunService:IsStudio)", and push to branch claude/compassionate-turing-k39ouh.
Finish with a table of every command and key, and one line that proves the guard: what happens on a live server.
```

---

## Prompt 2: S1 Giant Snowman teaser

Matches **S1** in [shot-list.md](shot-list.md). Used Dec 15 (Clip 12), then as B-roll.

```text
Use the Roblox_Studio MCP. The Studio-only recording tools from snowball/src/server/StudioRecording.server.luau should be installed (if not, stop and tell me to run Prompt 1).
Set up shot S1 (snowball/agency/shot-list.md): the Giant Snowman teaser.
- Start a solo Play test. Teleport me to the hub (/zone 0 equivalent), night (ClockTime 0), heavy fog on.
- Put my character behind the Snowman's plaque so it isn't in frame (about 30 studs from Workspace.Map.Hub.GiantSnowman, outside the camera path).
- Using the tool's dolly, set dolly A at the Snowman's feet, looking up (camera ~15 studs in front of the Bottom ball, low), and dolly B framing the Head and Eyes. Don't play it yet.
- Tell me exactly: "Press Option+H to hide the HUD, start OBS recording, then press Option+D." Wait for me to say "done".
- Then wake the Snowman (Event.start via /snowman) so the eyes glow, and tell me to record 5 s of the face with Option+N orbit.
- When I say "wrap", stop the playtest. Don't save the place.
```

---

## Prompt 3: per-shot setups (S2–S10)

Paste the **preamble**, then the block for the shot. Each block matches the shot-list ID.

**Preamble (paste first every time):**
```text
Use the Roblox_Studio MCP and the Studio-only recording tools (Prompt 1). Read snowball/agency/shot-list.md and set up the shot below exactly. Start the right kind of playtest yourself (solo Play, or tell me to use Test → Clients and Servers with N players when the shot needs more than one, and wait until the clients are up). Run the setup commands for me on the server (call the same functions the chat commands use). Before each take, tell me in one line what to do: which window to click, which key to press, when to hit record. After each take, wait for "next" or "again" (reset props with /resetprops on "again"). Stop the playtest on "wrap". Never save the place.
```

| ID | Paste after the preamble |
|---|---|
| **S2** | `Shot S2 "Tiny to MASSIVE". Solo. Unlock all zones. Take 1: Meadow, snow 10, HUD on, I roll for 3 s. Takes 2–7: set snow to 100, 5000, 50000, 2000000, 30000000, 300000000 in turn while I roll in the Meadow (camera third-person behind the ball). Take 8: teleport to the Summit, snow 30000000, tell me to hide the HUD and press Option+O for a 6 s orbit. Take 9: point me at the nearest Ski Lodge (Req 25M; give me its position and which way to walk) and I roll into it.` |
| **S3** | `Shot S3 "ate the whole forest". Solo. Unlock all, Pine Forest, snow 5000, prop respawn 3 s. Find the straightest line of 4+ "Pine Tree"/"Giant Pine" props in Workspace.Map.Props.Zone2 and teleport me to the start of it, facing along it. Take 2: same line, tell me to zoom all the way out and tilt the camera straight down (top-down). Take 3: hub, snow 5000, HUD on, I roll onto the Snow Factory sell pad.` |
| **S4** | `Shot S4 "POV: you're the small snowball". 2 players (Clients and Servers). Unlock all for both, both to Glacier Peaks (zone 4, PvP on). Player1 snow 2000000, Player2 snow 100000. Put Player2 in an open spot and Player1 about 80 studs away facing Player2. I record Player2's window (low camera looking up). Take 2: record from Player1's window as it rolls through. Remind me PvP needs a 1.5× gap and the victim is protected for 4 s between hits.` |
| **S5** | `Shot S5 "Will it smash?". Solo. Unlock all, snow 3000, HUD on. Take 1: put me 25 studs from a Fence in the Meadow, facing it. Take 2: same for a Snowman (Req 18). Take 3: Pine Forest, 30 studs from a Cabin (Req 2500), facing it. I start recording about 1 s before impact.` |
| **S6** | `Shot S6 "the grind + rebirth". Solo. Take 1: /reset (fresh save), HUD on, I play the first 60 s for real: roll, sell, buy Bigger Ball. Take 2: coins 8000, I open 🗺️ Zones and unlock Frozen Lake. Take 3: coins 30000000 and snow 300000000, I open ♻️ Rebirth, hover, press it, then roll a tiny ball in the Meadow (multiplier shows x1.5).` |
| **S7** | `Shot S7 "codes". Solo, HUD on. Optional: tell me to set Test → Device to a portrait phone. Run /resetcodes before each take. Codes in order: RELEASE, SNOWDAY, NEWYEAR2027 (and 1KLIKES only if I say the milestone was hit). For each one I open 🎟️ Codes, type it, press REDEEM. Remind me which day each one may be posted (post-queue.md). Last take: I open the Daily window.` |
| **S8** | `Shot S8 "zone tour + cozy". Solo, unlock all, snow 50000, HUD hidden. For zones 1→5: teleport me, set dolly A/B to sweep over that zone's gate sign towards the zone (or tell me to use Option+O), I record 4 s each. Cozy take: ClockTime 17.6, Meadow, snow 1000, point me at a row of Fences; I walk slowly through them with the game sound up.` |
| **S9** | `Shot S9 "the Giant Snowman WOKE UP". 3 players (Clients and Servers). Spirit meter to 85%. Each player snow 5000. Line the players up near the Snow Factory sell pad. I record Player1 with HUD on while all three roll onto the pad one after another until the meter fills and the blizzard starts. Take 2: HUD off, Option+N orbit of the Snowman during the blizzard. Retake: /snowman.` |
| **S10** | `Shot S10 "fails". 2 players. Take 1: Player1 snow 200, Pine Forest, roll into a Cabin (shows the "Need ❄️ … snow" toast, HUD on). Take 2: /reset Player1, walk from the Meadow into the locked Pine Forest gate (bounce-back + 🔒 toast). Take 3: repeat the S4 PvP hit from the victim's side.` |

---

## Prompt 4: icon (512×512) and 3 thumbnails (1920×1080)

Kit §9 briefs. These are **in-engine renders**: Claude poses the scene, lighting and camera, and **you take the screenshot**. Add text later in Canva (free) using the kit fonts and colours: white fill, thick navy `#13233F` outline, orange `#FF7A1A` accent. **No text on the icon.**

```text
Use the Roblox_Studio MCP, in Edit mode (not Play). We're making the game icon and 3 thumbnails from kit section 9 (snowball/docs/social-media-kit.md). Everything you add goes in one Folder, Workspace._ThumbnailScene, so it's easy to delete. Do NOT save the place and don't touch src/.

Shared setup: Lighting ClockTime 14.5, Brightness 3, a ColorCorrection with saturation +0.2 and contrast +0.1 (put it in the folder's note so I can remove it, or remove it yourself at the end), Atmosphere haze low so the sky reads icy blue. Use a generic R15 blocky rig (Avatar → Rig Builder equivalent: create a Block Rig by script), no real people, no brands. Snowballs are Ball parts, Material Snow, colour (248,252,255), the same look as in-game.

1. ICON (square): a giant ball (diameter 40) bursting through a wooden fence from the Meadow (clone a "Fence" prop from Workspace.Map.Props.Zone1 and break it into a few angled pieces with flying snow chunks: small Snow parts), the rig pushing it with arms forward, the ball filling ~70% of frame. Camera: low and close, about 35° FOV. Tell me to drag the viewport into a square and take Cmd+Shift+4 (then Space to grab the window, or drag a square). I'll resize it to 512×512 in Preview (Tools → Adjust Size).
2. THUMB 1 "Scale": in Pine Forest next to a Cabin prop, a tiny rig on the left looking up; on the right a ball (diameter 60) half-crushing the Cabin (tilt a few Cabin parts, add debris). Low wide camera, sky at the top for text space.
3. THUMB 2 "Giant Snowman": the real Workspace.Map.Hub.GiantSnowman with its eyes awake (set Eye parts Neon (80,220,255) and enable its sparkles and light, as Event does), ClockTime 18.3 (dusk), 4–6 rigs with small balls in front cheering. Low camera looking up.
4. THUMB 3 "Zones": a high wide shot from the hub looking down the +Z axis over the zone gates, with 3 balls of growing size (10, 25, 45) placed in the Meadow, Forest and Lake. If one camera can't show the zones well, tell me to take 3 screenshots and I'll make diagonal panels in Canva.
For each one: set Workspace.CurrentCamera, tell me to hide Studio overlays (View → uncheck UI, selection boxes off, press Cmd+Shift+4), and wait for "next". For 16:9, tell me to size the viewport close to 16:9 so I can crop to 1920×1080.
At the end, delete Workspace._ThumbnailScene, restore the lighting values you changed and the Snowman's eyes, and list exactly what you reverted.
```

After capture: upload on Creator Hub → your game → Places/Thumbnails (3–5 thumbnails; kit §9 explains thumbnail personalization). Keep the best performer in every later test.

---

## Prompt 5: "Run the agency weekly review"

Sundays (Dec 20, Dec 27, Jan 3) and the kit's review days (Dec 23, Dec 30, Jan 2). Works on the Mac or in the cloud chat.

```text
Run the agency weekly review. Repo: my clone of ROBLOX, branch claude/compassionate-turing-k39ouh (git pull first). Follow snowball/agency/weekly-review.md step by step, using snowball/agency/tracker.csv as the only source of numbers. Don't invent or estimate any number; if a field is empty, say so and leave [X].
1. Rank last week's clips by 3-second hold % and average watch time; name the 2 winning hooks and any format that lost 3 posts in a row.
2. Check D1 retention and first-play bounce against the kit targets (D1 ≥ 20%, like ratio ≥ 85%), and the ad start rule (D1 ≥ 15–20%) before Dec 28.
3. Rewrite next week's entries in snowball/agency/post-queue.md: swap in the winning hooks (use the A/B alternates already listed), keep every code on its scheduled day only, and keep the brand voice rules (kid-safe, no rewards for likes, no fake numbers).
4. Check community-wide milestones (likes, favourites, visits) against the code ladder in kit §3. If one has really been hit, propose the code drop for my approval. Don't drop it yourself.
5. Summarise in 5 lines, show the diff, and commit "Weekly review [date]" to the branch only after I say "ship it".
```

---

## Prompt 6: add or retire a code

Pushing to git does **not** update the live game. The live game only changes when you **publish from Studio**. Claude does the code edit and you press Publish.

```text
[ADD] code [CODE] with reward [Coins = N and/or BoostMinutes = M]   — or —   [RETIRE] code [CODE]
Repo: my ROBLOX clone, branch claude/compassionate-turing-k39ouh (git pull first).
1. Edit snowball/src/server/Codes.luau only (codes live server-side since the move out of Config.Codes, so players can't read them early). Codes are upper-case keys; Coins are multiplied by the player's capacity (and rebirth multiplier); BoostMinutes is 2× snow. To retire, delete the line (players then see "That code doesn't exist (yet 👀)"; anyone who redeemed it keeps what they got).
2. Rebuild: SKIP_SFX=1 snowball/tools/build.sh (needs lune + rojo; it rebuilds SnowballSmash.rbxl and runs tools/test/inspect.luau). If the tools aren't installed, say so and skip.
3. Also update the open place via the Roblox_Studio MCP (or Rojo sync): set the same source on the ModuleScript ServerScriptService.Server.Codes. Playtest, redeem the code (or check that a retired code is rejected), and stop.
4. git add snowball/src/server/Codes.luau snowball/SnowballSmash.rbxl, commit "Codes: add/retire [CODE]", push to claude/compassionate-turing-k39ouh.
5. Tell me to: File → Publish to Roblox (to the existing experience); update the CODES line in the game description (kit §8); update the pinned #codes message in Discord; post the ready-made announcement from snowball/agency/community.md §2 only on the day post-queue.md says.
```

**Code calendar (kit §3–4):** `RELEASE` Dec 19 · `SNOWDAY` Dec 24 · `1KLIKES` only when 1,000 likes is really hit (earliest Dec 26) · `NEWYEAR2027` Dec 31. `500FAVS`, `10KVISITS`, `SNOWMANAWAKE` and `MERRYSMASH` are built in but have no scheduled day: drop them only when the milestone is real and the Director approves. All 8 codes are already in `src/server/Codes.luau`. That file is server-only, so players can't read the codes, but anyone who guesses one can redeem it. For strict control, retire the unannounced ones now with this prompt and re-add each one on its day. Otherwise follow community.md: if one leaks, announce it early. `community.md` §2 also lists `MERRYSMASH` for Dec 25 as optional, but the kit calendar doesn't schedule it, so it needs the Director's OK.
