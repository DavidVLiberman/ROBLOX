# Snowball Smash: audit v2 (what's left for a top-tier simulator)

*`gameplay-auditor` agent, snowball-polish2 swarm, 2026-12-15. This is a read-only audit: no source file was changed.*

**How it was done.** I read every file in `src/`, plus `tools/buildmap.luau`, `pacing.luau`, `inspect.luau` and
`postbuild.luau`. `luau-lsp analyze` reports no type errors. I ran `tools/test/pacing.luau` as it stands, plus three
variants (a per-sell log of the first 7 minutes, Pine Forest at 300, and 8 rebirths).

**Effort:** S = under 2 h, M = half a day to a day, L = several days. Items marked **🐞 BUG** are real defects in the
current code. Everything else is a gap or an improvement.

---

## P0: must fix before the Dec 19 launch

| # | Item | Where | Concrete change | Effort |
|---|---|---|---|---|
| P0-1 | **Nothing can be bought.** Every game pass and product ID is 0, so the Store toasts "not for sale yet" and the game earns no Robux. | `src/shared/Config.luau` `Config.GamePasses`, `Config.Products` | Create the 5 passes and 7 products on the Creator Hub and paste in the IDs. While there, check that the audio sprite `123337968264188` is approved by moderation and that the publishing account or group may use it. Audio uploaded by a user does not play in a group-owned experience unless permission is granted. | S (owner task) |
| P0-2 | **🐞 BUG: data can be lost on server shutdown.** When a server shuts down (for example, every "Restart servers for updates" during launch week), `PlayerRemoving` calls `Data.release`, which starts a save and then sets `profiles[player] = nil`. `BindToClose` then loops over `Players:GetPlayers()`, which can already be empty, or calls `Data.save` and gets `false` because the profile is gone. So it returns at once, and the server can close before the save from `release` finishes. | `src/server/Data.luau` `Data.release`, `BindToClose` | Add a module counter `inflight`: increment it at the start of `Data.save` and decrement it in all exits. In `release`, clear `profiles[player]` only **after** the save returns. In `BindToClose`, save every profile still in the `profiles` table (not `Players:GetPlayers()`), then wait until `inflight == 0` or 25 s pass. | S |
| P0-3 | **🐞 BUG: a failed load is silent.** After 4 failed `GetAsync` calls, the player plays on a fresh default profile that will never save (`canSave = false`). To them it looks like their progress was wiped, and anything they earn is thrown away. | `src/server/Data.luau` `Data.load`; `Main.server.luau` `onPlayerAdded` | If `loaded` is false and `store` exists, call `player:Kick("Snow servers are busy. Your progress is safe, please rejoin!")`. Alternatively, keep retrying every 10 s in the background, show a red "not saving" toast, and keep the Store disabled. ProcessReceipt already returns NotProcessedYet in this case, which is correct. | S |
| P0-4 | **🐞 BUG: the paid "VIP tag" doesn't exist.** The VIP pass promises "+25% coins, Galaxy ball, **VIP tag**". `applyPass` only sets the `VIP` attribute, and nothing reads it. | `src/server/Monetization.luau` `applyPass`; `Config.GamePasses.VIP.Desc` | Add a client `TextChatService.OnIncomingMessage` handler that sets `props.PrefixText = "<font color='#FFD54A'>[👑 VIP]</font> " .. msg.PrefixText` when the sender's `VIP` attribute is true. Also add a small overhead BillboardGui "👑 VIP" on the server at `CharacterAdded`. Also list the sell-anywhere perk VIP already has (`Shop.actions.sell`) in the description, since it sells the pass. | S |
| P0-5 | **🐞 BUG: a paying player can lose their pass for the whole session.** `UserOwnsGamePassAsync` is tried once inside a `pcall`. If it fails, which is common under launch-day load, the pass is never applied. | `src/server/Monetization.luau` `Monetization.onPlayer` | Retry 3 times with backoff (1, 3, 6 s). If it still fails, retry once more on the next `CharacterAdded`. | S |
| P0-6 | **Players get spawn-camped in the PvP zones.** The Zone4/Zone5 spawn markers (`buildmap.luau` `spawnMarker`, at `z0+20`) and the gate are inside the avalanche area. A player who just paid 120K for Glacier always has a smaller ball than the veterans there, so they can be flattened and knocked back every 4 s (`VictimCooldown`). `research-market.md` §5 found exactly this kind of early flattening makes players quit. | `src/server/Gameplay.luau` `checkAvalanche`, `Gameplay.teleport`, `makeBall`; `Config.PvP` | (1) Make a no-avalanche safe strip at `z0 .. z0+50` of each PvP zone, checked for both victim and attacker. (2) In `teleport`, `makeBall` and `unlockZone`, set `protectedUntil[player] = now + 8` and show a faint bubble. (3) Raise `VictimCooldown` to 8. (4) A victim with less than 2% of the attacker's capacity loses snow but gets no knockback, so it stops being a toy. | S |

---

## P1: high value (launch week, or the first update)

### Bugs and exploits

| # | Item | Where | Concrete change | Effort |
|---|---|---|---|---|
| B1 | **🐞 BUG: the Rewards window eats taps.** `UI.init` rebuilds the whole Rewards window every second (`rerender()` → `clear()`). That destroys the CLAIM button under the player's finger. A tap that spans a rebuild never fires `Activated`, so on mobile roughly 1 claim tap in 10 is lost. | `src/client/UI.luau` `UI.init` (1 s loop), `renderers.Rewards` | Keep references to the timer TextLabels and button labels, and update only their `.Text` and colour each second. Rebuild only when `giftsClaimed`, `DailyDay` or `LastDaily` changes. | S |
| B2 | **🐞 BUG: smash rewards with a full ball are thrown away, and the popup lies.** `smash` passes the uncapped `reward` to the Effect, but `addSnow` clamps to capacity. With a full ball you smash for 0 snow yet see "SMASH! +X ❄️". | `src/server/Gameplay.luau` `smash`, `addSnow` | Choose one. **(a, recommended)** Let smashes overflow up to 150% of capacity. The ball "overstuffs", which feels great and makes smashing worth doing between sells. To do this, add a `cap` parameter to `addSnow`, and change `Formulas.diameter` and the HUD bar to show overflow in gold. **(b)** Send the real `added` amount and, when it is 0, show "BALL FULL, SELL!" instead. | S |
| B3 | **🐞 BUG: your own ball can snap back to an old size after a smash.** The `Effect` remote reaches the client before the new `Size` and `Diameter` replicate, so `Effects.punchBall` tweens toward the **old** `Diameter`. The tween then overrides the server's resize for 0.35 s, and the ball stays wrong until the next change bigger than 0.08 studs. Standing still after a smash shows it plainly. | `src/client/Effects.luau` `punchBall` | Don't tween `ball.Size`. Tween a client-only `UIScale`-style multiplier instead (keep `punch` in a table, apply `Size = Diameter * punch` in `Balls.rollAll`), or re-read `GetAttribute("Diameter")` in `Completed` and on `GetAttributeChangedSignal("Diameter")`. | S |
| B4 | **🐞 BUG: progress can roll back on a fast server hop** (rejoin, "join friend"). `Data.save` uses `UpdateAsync` but ignores the stored value, and there is no session lock. Server B can load data from before server A's leave-save and overwrite it later. Up to 90 s of progress is lost, along with any codes redeemed in that window, which can then be redeemed twice. | `src/server/Data.luau` `load`, `save` | Add `Session = {Job = game.JobId, T = os.time()}`. On load, claim it with `UpdateAsync`: if another job holds a lock less than 120 s old, retry for up to 10 s and then take it over. On save, abort if the stored `Session.Job` isn't ours. Clear it on release. Or move to ProfileStore. | M |
| B5 | **Shared prop state lets one player starve everyone else.** `prop.crushed` is server-wide. `checkProps` also allows `abs(prop.zone - zone) <= 1`, and a late-game ball reaches 30–80 studs. One veteran walking through clears a zone's props for 25 s, including the Meadow props that new players need. | `src/server/Gameplay.luau` `Prop.crushed`, `smash`, `checkProps`; `src/client/Balls.luau` `watchProp` | Track crushes per player: `crushed[player][prop] = respawnAt`. Fire the hide to the owner only (`Effect:FireClient` with `"crush"`), and use `FireAllClients` for the burst only. This also removes the replicated `Crushed` attribute. Restrict `checkProps` to `prop.zone == zone`. | M |
| B6 | **The promised PvP opt-in is missing.** `game-plan.md` sells "opt-in PvP", and `Data.defaults` has `PvP = false`, but nothing reads that field. Avalanche is forced in zones 4–5. | `src/server/Data.luau`; `Gameplay.checkAvalanche`; `UI renderers.Settings` | Either remove the claim and the dead field, or add a ⚔️ Avalanche toggle. A player who opts out can't flatten or be flattened, and opting in pays +15% snow in PvP zones as the incentive. | S |
| B7 | **Teleport exploits.** HRP position is client-owned, so an exploiter can tap a sell pad from anywhere (free Auto Sell) or teleport to props and players. | `src/server/Gameplay.luau` `tick` | Track `lastPos[player]`. If the horizontal move in one tick is more than `walkSpeed * dt * 2.5 + 8` (and the server didn't teleport them), skip sell, smash and avalanche for that tick and pull them back once a run of violations crosses a threshold. | S |
| B8 | **Rebirth happens on one tap.** It wipes coins, upgrades and zones 3–5 at once. | `src/client/UI.luau` `renderers.Rebirth` | Turn the first tap into "TAP AGAIN TO CONFIRM", which reverts after 3 s. List what is kept and gained, including the next skin unlocked. | S |

### First 5 minutes and pacing

Here is what `pacing.luau` showed for a player who never smashes:

```
0:32 first sell (+40) and first upgrade (Power 1)
0:59 / 1:35 / 2:06 / 2:46 upgrades after each sell (ball 9.1 → 12.1 studs)
2:46 → 5:48 four identical sells of 148, nothing new  ← dead stretch
5:48 Pine Forest; 12.0 Frozen Lake; 19.3 Glacier; 27.3 Summit; 34.7 rebirth 1
Rebirths 2..8 at 67 / 106 / 153 / 214 / 301 / 427 / 625 min
```

| # | Item | Where | Concrete change | Effort |
|---|---|---|---|---|
| F1 | **A 3-minute dead stretch before the first new zone** (2:46–5:48). Pine Forest costs 500 while a sell is about 148, and nothing new happens in that time. | `Config.Zones[2].Cost` | Lower Pine Forest to **300**. The simulation then gives Pine Forest at 4.1 min and leaves the rest of the curve about the same (rebirth 1 at 33.6 min). Also put 2–3 "big" Meadow props (Snow Fort, req 120) in `buildmap.luau` `ZONE_PROPS[1]`, so the first smash you have to grow into lands around minute 3. | S |
| F2 | **No goal is shown after the tutorial.** The hints go blank at `Tutorial = 4` (`UI.frame`), and the player gets no nudge toward the next goal. | `src/client/UI.luau` `frame` (hint section) | Add a persistent "NEXT GOAL" chip above the snow bar: the next zone cost or the rebirth cost, with a progress bar (for example "🔓 Pine Forest 148 / 300 💰"). Tapping it opens the right window. When it is affordable, point the beam at the gate's PromptPart. | S |
| F3 | **Smashing, the core verb, is introduced late.** It only comes up at tutorial step 3, after the first upgrade, but it works from second 1 (Fence needs 5). | `UI.frame` hints | Make step 1 say "💥 Roll into fences & presents to SMASH them!". Combine with G1 (requirement labels). | S |
| F4 | **There is no guide from spawn into the Meadow.** The beam only shows when the ball is full. | `UI.setBeam` / `frame` | At `Tutorial == 0` and zone 0, point the beam at `Gates.Gate1`. | S |
| F5 | **Each rebirth replays a 30–40 minute loop that is the same every time.** Each rebirth only adds +50%, and after rebirth 5 (about 3.6 h) nothing new unlocks. | `Config.Rebirth`, `Config.Skins` | Add a reward per rebirth: rebirth tokens for a small permanent shop (start with +1 zone kept, +10% walk speed, auto-sell radius), plus a trail or hat at 2/4/6/8. | M |

### Retention systems (the genre standard; the game has none of these today)

| # | Item | Where | Concrete change | Effort |
|---|---|---|---|---|
| R1 | **Daily quests.** 3 quests a day, for example "smash 25 props", "sell 10 full balls", "roll 5K snow", "awaken the snowman". Each pays coins or a boost, and a bonus chest comes when all 3 are done. | new `src/server/Quests.luau`; hook `Gameplay.sell`, `smash`, `addSnow`, `Event.start`; a new `Quests` tab in `UI MENU` | Save `Quests = {Day, Progress, Claimed}`. Roll the quests with seeded `Random` from the UTC day, and scale targets to capacity. | M |
| R2 | **Badges.** There is no BadgeService at all. Badges show on the game page and players hunt them. | `src/server` (new `Badges.luau`) | Award with `BadgeService:AwardBadge` (pcall): Welcome, First Smash, each zone unlock, First Rebirth, Woke the Snowman, 1M sell. The owner creates the badges, and the IDs go in Config. | S |
| R3 | **Friend and group boosts.** These spread the game and cost nothing. | `Formulas.rollRate`; `Gameplay.rate`; boost pill in `UI.frame` | Give +10% snow for each friend in the server, up to +40% (`player:IsFriendsWith`, cached on join and leave), and +10% for members of the game's group (`IsInGroupAsync`). Show "👥 +20%" in the boost pill. | S |
| R4 | **Favorite and notification prompts.** | client `UI` | Call `AvatarEditorService:PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true)` once, after the first zone unlock (pcall it, and check in Studio that it shows the experience favourite prompt). Call `ExperienceNotificationService:PromptOptIn()` after the first daily claim ("get pinged when your daily is ready"). | S |
| R5 | **Offline earnings.** A reason to come back. | `Data.defaults` (`LastSeen`); `Main.onPlayerAdded` | On join, pay `min(hoursAway, 8) * 3600 * rollRate(zoneBest) * 0.05`, with a popup: "❄️ The Snow Factory kept working: +X". Offer 2x with a dev product, which presents well. | M |
| R6 | **A holiday event loop, which matters because launch falls in the winter-break window.** The Giant Snowman is the only event. | new `src/server/Calendar.luau` driven by a `Config.Events` date table (UTC) | Dec 24–26, Christmas: present props worth 5x snow spawn in every zone, with a limited "Santa" skin. Dec 31–Jan 1, New Year: 2x snow from 18:00 UTC, a countdown banner, and fireworks at midnight. Weekend 2x. Show an event banner and countdown under the Spirit bar. | M |
| R7 | **Smash Index (collection).** There are 33 prop kinds and nothing counts them. | server `smash` (record `Index[kindName]`); a new "📖 Index" window | The first smash of each kind gives a reward. Completing a zone's set gives a permanent +5% snow in that zone. Show silhouettes for kinds not yet smashed. | M |
| R8 | **Auto-roll (AFK) toggle.** Players expect it, and AFK time raises session length and concurrency. | client `Balls` / `UI` | A HUD toggle that calls `Humanoid:Move` in a slow circle while it's on. It stops on any manual input. The server already accepts this. | S |

### Game feel

| # | Item | Where | Concrete change | Effort |
|---|---|---|---|---|
| G1 | **Players can't tell what they can smash.** Props carry no requirement label, so players learn by bumping into them and getting a toast every 4 s. | new client module (pooled BillboardGuis) reading `Req` | Within about 80 studs, show "❄️ 250" above each prop, green if `state.Snow >= Req` and red if not. Pool around 20 billboards. | S–M |
| G2 | **Smashing isn't satisfying yet.** The prop just turns invisible, with particles. | `Balls.watchProp`, `Effects` smash branch | Over 0.12 s, flatten the parts (shrink Y and tilt) and *then* hide them. Fly 6–12 white "snow orb" particles from the prop into your ball. Add a 0.05 s hitstop and a short pitch-rising "chunk" combo sound for smashes within 1.5 s of each other ("x3 COMBO!"). Pop props back in with a scale-up tween when they respawn. | M |
| G3 | **In PvP zones you can't read who is dangerous.** A 1.5x snow gap is only about a 10% size difference on the log diameter curve. | client, overhead BillboardGui on each other ball inside zones 4–5 | Show the other player's snow count, red if they can flatten you and green if you can flatten them. The server could publish `Snow` as a ball attribute. | S |
| G4 | **Other players' huge balls block the view.** Balls 30–160 studs across (CanCollide off) can fill the whole screen when one sits on or near your camera. | `Balls.rollAll` | For other players' balls, set `LocalTransparencyModifier = 0.7` when the camera is inside or within 0.6 × the ball's radius of it. | S |
| G5 | **Growth milestones go unmarked.** Today growth is a log curve: 9 studs at the start, 14 at 7 min, about 65 at 1e9 snow. Players don't get told when they hit a size milestone. | client `Effects`, keyed on `Diameter` | At diameter thresholds (bigger than a bench, a pine, a cabin, a lighthouse, the Giant Snowman), toast "Your snowball is bigger than a CABIN!" with a fanfare and confetti, once per save. Smooth growth on the client too: lerp the visual size instead of the 5 Hz ≥0.08-stud steps. | S |

### Monetization presentation

| # | Item | Where | Concrete change | Effort |
|---|---|---|---|---|
| M1 | **There are no offers in context.** The Store is a menu tile only. | `UI.frame` (FULL hint), `act` error path, `Effects` blizzard end | On the first 3 FULL balls of a session, show a small "⚡ Auto Sell" card by the snow bar. On a "Need X more 💰" error, add a "Get coins" button that opens Store › Boosts & Coins. When a blizzard ends: "Start another blizzard for everyone: R$59". | S–M |
| M2 | **The Starter Pack is buried as one row in a list.** | `UI` | Show a one-time popup after the first zone unlock (or at minute 8), with art, "one time only" and a 24 h countdown saved in Data. | S |
| M3 | **The Store looks like a settings list.** | `UI renderers.Store` | Use image icons for passes, "BEST VALUE" / "POPULAR" ribbons (Coin Vault, 2x Snow) and the Robux glyph `utf8.char(0xE002)`. Show the real value beside each coin pack ("= 12.4M coins for you"). Sort owned passes last. | M |
| M4 | **There's no Premium benefit.** This costs nothing and earns Premium Payouts. | `Formulas.sellValue` caller in `Gameplay.sell` | Give +10% coins when `player.MembershipType == Enum.MembershipType.Premium`, show "⭐ Premium +10%" in the boost pill, and use `MarketplaceService:PromptPremiumPurchase` from the Store. | S |

### Performance (mobile, 20+ players)

| # | Item | Where | Concrete change | Effort |
|---|---|---|---|---|
| PF1 | **Snow trails run on every ball, every frame.** `rollAll` allocates a new `NumberSequence` for each ball every frame and writes `Rate`, and smoke particles up to 16 studs wide stack up a lot of overdraw with 20 big balls. | `src/client/Balls.luau` `rollAll`, `trailFor` | Set `Size` only when the diameter changes. For other players' balls, set Rate to 0 beyond 150 studs and halve it otherwise. Turn other players' trails off when low graphics is on. | S |
| PF2 | **Server size.** The zones are 220 × 240 studs and late balls are 65–160 studs across. With 20+ players, Glacier and Summit are wall-to-wall balls. | Studio Game Settings | Set Max Players to 16 (or 18) for launch. Profile with the MicroProfiler on a low-end phone, with 16 test clients in the late zones. | S |

---

## P2: later

| # | Item | Where | Change | Effort |
|---|---|---|---|---|
| L1 | Pets and companions | new system | Already #1 in `game-plan.md` §5. It's the genre's biggest earner. | L |
| L2 | Weekly leaderboard and a "biggest ball in server" crown | `Leaderboard.luau` | Add a second OrderedDataStore keyed by ISO week, plus an overhead crown for the server's top `Snow`. The board currently shows only all-time best sell. | M |
| L3 | Zone 6, and top-tier props after rebirth 5 | `Config.Zones`, `buildmap.luau` | Content runway past about 3.6 h. | L |
| L4 | Weld.C1 rewritten every frame for every ball | `Balls.rollAll` | Rotate a client-only visual clone (or skip balls more than 250 studs away), so the client doesn't touch 20 joint CFrames every frame. | M |
| L5 | State snapshot sent up to 6.7 times a second with full nested tables | `Gameplay.snapshot`, flush loop | Put `Snow` in a player attribute, and send the full snapshot only when something other than snow changes. | S |
| L6 | Smash and respawn effects broadcast to every client | `Gameplay.smash`, the respawn `task.delay` | Once B5 lands, send to the owner plus players within about 300 studs only. | S |
| L7 | Neon skins (Lava, Galaxy) at 100+ studs, under bloom | `Gameplay.applySkin` | Above 60 studs, switch to SmoothPlastic with a coloured Highlight, or lower bloom when low graphics is on. | S |
| L8 | Music fatigue (one looping track) | `Audio.luau`, `make_sfx.py` | Add 2–3 tracks per zone tier, with a crossfade on zone change and a blizzard variant. | M |
| L9 | Gifting passes | `Monetization`, Store | Add a "Gift" button that sells a per-pass gift developer product to a chosen player in the server. | M |
| L10 | The spirit bar's blizzard fill assumes a single blizzard | `UI.frame` | Stacked Server Blizzards make `(bEnd-now)/BlizzardDuration` exceed 1. Store `BlizzardStart` and divide by the real total. | S |
| L11 | Respawn always puts you back in the hub | `Gameplay.makeBall` / CharacterAdded | Respawn at the spawn of the highest unlocked non-PvP zone (or the last zone you were in), after the P0-6 shield. | S |
| L12 | Small tap targets on phones | `UI.rescale` | At uiScale 0.62, the window ✕ (56 px) and upgrade buttons (52 px tall) come out at 32–35 px. Make touch versions at least 70 px before scaling, and check the sell button against the jump button in the Studio device emulator (iPhone SE, 844×390). | S |

---

## What already works well (keep it)

- The server makes every decision: there are no client-authored values, and the single RemoteFunction is rate-limited and wrapped in a pcall. Codes are server-only.
- ProcessReceipt is idempotent (PurchaseId list), confirms only after a successful save, and refunds a repeat Starter Pack purchase as coins.
- Effects are pooled, the HUD updates at 10 Hz, crushed props are hidden by each client, shadows are trimmed, and lighting is baked.
- The first sell and first upgrade both come at about 30 s, the FULL beam leads to the nearest pad, and missing a day pauses the daily streak instead of resetting it.
