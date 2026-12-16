# Handoff: Snowball Smash. Continue from here.

You're taking over **Snowball Smash**, an original Roblox snowball simulator. You roll snow, grow a giant ball, smash props, sell, upgrade, unlock 5 zones, rebirth, and the whole server works together to wake the Giant Snowman. **Launch is Sat Dec 19, 2026 at 12 PM ET.**

## Setup
- Repo: `github.com/DavidVLiberman/ROBLOX`, branch **`claude/compassionate-turing-k39ouh`**. On the Mac it's at `~/Roblox/ROBLOX`; the game is in `snowball/`. Run `git pull` first. Commit and push to that branch after every finished task.
- Read these first: `snowball/README.md`, `docs/game-plan.md`, `docs/audit-v2.md`, `docs/research-genre-ui.md`, `docs/research-v2-growth.md`, and `agency/README.md`.
- Build: `cd snowball && SKIP_SFX=1 tools/build.sh`. It needs Lune 0.10.x and Rojo 7.6.x; if they're missing, download the release binaries from GitHub into a temp folder and point `LUNE=` and `ROJO=` at them. The build must print `OK`. Type-check with `luau-lsp analyze` (Roblox definitions). The progression sim is `lune run tools/test/pacing.luau`.
- If the Roblox_Studio MCP is connected, use it to open `snowball/SnowballSmash.rbxl` and **playtest every change for real**. Studio is the only real test.
- **Rules:**
  - The server is authoritative.
  - Redeem codes live server-only in `src/server/Codes.luau`.
  - Keep the performance rules in the README: no per-frame `GetDescendants`, pooled effects, a 10 Hz HUD, and low-graphics support.
  - Only use emoji that Roblox renders: 💰 ❄️ 🎟️ ✅ work; the coin glyph and ✕ rendered blank.
  - Kid-safe: never reward individual likes or favorites.

## Ruflo agents: run these yourself
`npx -y ruflo@latest swarm init --topology hierarchical --max-agents 6 --name snowball-quality`, then `ruflo agent spawn -t <type> --name <name>`. Use your own subagents to do each agent's work, and store results with `ruflo memory store --namespace snowball-agency`.

| Agent | Type | Job |
|---|---|---|
| art-director | analyst | Finish or verify `docs/art-direction-v2.md`, then lead the visual upgrade |
| mechanics-designer | researcher | Finish or verify `docs/mechanics-v2.md`, then spec Snow Buddies and the other new mechanics |
| luau-gameplay | coder | Build the mechanics (server and client) |
| studio-builder | coder | Uses the Roblox_Studio MCP: swaps in Creator Store meshes, lighting, playtests |
| qa | tester | Playtests every change in Studio on desktop and on the phone emulator; regression list in `docs/audit-v2.md` |
| social-media | coordinator | Runs `agency/`: post queue, captions, the TikTok posting flow |

If `docs/art-direction-v2.md` or `docs/mechanics-v2.md` doesn't exist or is unfinished, the previous session's agents didn't finish. Redo that research yourself; their briefs are under "Research briefs" below.

## To-do list, in order

### Status as of Dec 15
- **Done (ChatGPT session):** A1 screenshots, A2 reviewed Studio meshes in `map/Map.rbxm`, A3 textured ball with clumps and powder trails, A4 per-zone lighting and sky, A5 pooled shards and an impact punch, A6 animated Giant Snowman, B7 Snow Buddies.
- **Done (Claude session):**
  - B8 daily quests (`src/server/Quests.luau`, a card in 🎁 Rewards, test `tools/test/quests.luau`) and the Auto-roll toggle (`src/client/AutoRoll.luau`, left of the snow bar).
  - B9 Team Spirit: counted in fifths, shows "you +X", and re-checks the goal when someone leaves.
  - B10 pacing: first-fill boost ×1.2; the sim gives first sell 29 s, Pine 5.8 min, rebirth 34.7 min.
  - C11 props are crushed per player.
  - C12 Avalanche is opt-in from ⚙️ Settings (+15% snow in Glacier/Summit when on; 30 s toggle cooldown).
  - C13 remote trails are halved and culled (A3); Max Players is still an owner setting.
- **Integrated after the merge:** visible Buddy team portraits, Best snow and Best coins, duplicate counts, tappable first-globe/next-zone/rebirth goals (F2), fixed quest payouts, stale-claim protection, idle UTC refresh, faster laps, Auto Sell stopping, personal prop timers, shield checks and session-specific save locks.
- **D local checks done:** see [mechanics and Studio checks](docs/mechanics-checks.md). Use a published test environment for live persistence and two real accounts for multiplayer, social and paid access verification.
- **Added Dec 16 (Claude):**
  - R6 holiday events: Christmas (Dec 24–26 UTC) and New Year (Dec 31 18:00 UTC to Jan 1) give 2x snow, with a HUD pill, a 48 h "starts in" teaser and a banner. The dates are in `Config.Events`; test `tools/test/events.luau`.
  - R4: the favorite prompt fires once, after Frozen Lake is unlocked; the notification opt-in after the first daily claim. Neither is ever rewarded.
  - R2: 9 badges wired in `src/server/Badges.luau`. Each ID in `Config.Badges` is 0 (off) until the owner creates the badge.
- **Added Dec 16, Snowball Fight update (Claude):** throwing snowballs, Battle Power, 1v1 duels in sky arenas, a Red vs Blue Snowball Fight every 20 min, pet Battle/Speed stats, and Golden/Rainbow crafting with new pet looks. See [docs/snowball-fight.md](docs/snowball-fight.md), with tests in `tools/test/combat.luau` and `buddies.luau`. **Not yet playtested in Studio:** run the 2-player checks in that doc first.
- **Deferred by owner:** E (social). Keep owner tasks below separate. Other audit ideas R2, R4, R6 and R7 remain backlog.

### A. The game looks old: visual quality pass (highest priority)
1. **Look first.** Playtest and screenshot the hub, the Meadow, a smash, Pine Forest, the HUD with a menu open, and the Glacier. Save the shots to `snowball/screenshots/`. Compare them with the trending simulators (Grow a Garden, Steal a Brainrot, Snipe For Animals, Throw An Egg Into Space, Chop a Tree and Grow an Egg, Grow Wings!).
2. **Swap primitive props for real meshes.** The map is generated from Parts by `tools/buildmap.luau`. Insert free Creator Store models (snowy pines, cabins, fences, rocks, snowmen, lamps) and replace the props. **Every prop model must keep** the attributes `Req` and `Radius`, plus a `PrimaryPart` named `Root`; the server reads those (`Gameplay.luau` props table, the `Crushed` attribute; `Balls.luau` hides crushed props). Keep the gate walls, prompts, sell pads, spawns and leaderboard names exactly as they are. After the swap, the map lives in Studio rather than in the Lune script: export it (`Map.rbxm`) back into `snowball/map/` so Rojo keeps it, and note in the README that `buildmap.luau` is now only the original layout.
3. **Ball.** Give it a snow material with real texture (MaterialVariant or SurfaceAppearance), chunks or debris that stick to it as it grows, and a better trail.
4. **Lighting and sky.** Use Future lighting, a stylised sky, Atmosphere, color grading, and a different mood per zone. Keep FPS good on mobile.
5. **Smash feel.** Physics chunks that fly off and fade (pooled), a big impact effect, and a camera punch that grows with prop size.
6. **Characters and the Giant Snowman.** A proper snowman model with glowing eyes and an awakening animation.

### B. Mechanics depth (see `docs/mechanics-v2.md`)
7. **Snow Buddies:** companion pets hatched from snow-globe eggs, with rarities (Common to Mythic), snow/coin multipliers, 3 equip slots, a collection index, and a hatch animation. Save them in `Data.luau` (add defaults; `reconcile` fills in old saves). Validate everything server-side.
8. **Auto-roll toggle and daily quests** (3 per day, with rewards).
9. **Server co-op goal** visible in the HUD, tied into the Giant Snowman.
10. Re-check pacing with `tools/test/pacing.luau`: first sell under 30 s, Pine Forest around 4–6 min, first rebirth around 35 min. Optionally lower the Pine Forest cost to 300, per the audit.

### C. Remaining audit items (`docs/audit-v2.md`, P1)
11. Prop state is shared, so one big player can clear a zone's props for everyone: make props per player (client-side crush, with server validation), or speed up respawn.
12. PvP opt-in: the saved `PvP` field is never read. Wire it up, or remove it from the plan.
13. Snow-trail cost on mobile with 20+ players; set Max Players to about 12.

### D. Verify the last session's unplayed work in Studio
- The new UI: reward modal, candy buttons, prop labels, coin fly, right rail with Gift/Daily/Starter/Invite, banners, the store, the rebirth confirm.
- Friend boost, Share Link welcome bonus, the `FLAKE`/`SMASH` codes.
- Data session lock, the kick on failed load, the VIP tag and chat prefix, the PvP spawn shield and safe strip.

### E. Social media (agency)
14. The posting plan is `agency/post-queue.md`, with launch steps in `agency/launch-checklist.md`. TikTok is connected through the Higgsfield connector (account id `054cd24a-4a52-4ead-a1e0-236d7ef6fa03`). Posting means uploading the clip to Higgsfield, then `tiktok_prepare_publish`; the owner confirms each post.
15. The owner **rejected** the code-made teasers in `social/out/`. Make real gameplay clips with Studio (`agency/shot-list.md`, `agency/studio-prompts.md`), and Flake videos (`agency/capy-format.md`) only if the owner starts the Higgsfield trial. If they do: cancel auto-renewal first, test one image, then render at 480p.

## Owner-only tasks: remind the owner, don't do them
- **Kids and Select (launch blocker):** until the game passes evaluation, only age-checked players 16+ can play. The owner needs: ID verification plus 2FA, the content questionnaire, the 1,000 R$ refundable fee, publishing publicly, and 100 plays from highly engaged 16+ players. Decide by Thu Dec 17 whether to pay the 50,000 R$ expedited review. Steps are in `agency/launch-checklist.md`.
- Create the 5 game passes and 7 developer products (`docs/game-plan.md`) and send the IDs to put in `Config.luau`.
- Set Max Players to about 12 in the game settings.
- Content questionnaire: answer violence as "mild / unrealistic" (snowball fights, knockouts as snow puffs). Create the 2 new badges (`FirstDuelWin`, `EventWin`) too.

## Research briefs (if you need to redo them)
- **art-director:** find what makes top simulators look high quality (thumbnails and screenshots, Roblox lighting/material/VFX docs, DevForum art threads). Split the work into what can be done in code and what needs Studio and the Creator Store. Write `docs/art-direction-v2.md`.
- **mechanics-designer:** research pets/eggs/index, auto-farm, quests, offline earnings, events and co-op in the top games. Design 3–5 mechanics for our loop, with data models, server logic, UI, fair monetization, and balancing checked with `pacing.luau`. Write `docs/mechanics-v2.md`.
