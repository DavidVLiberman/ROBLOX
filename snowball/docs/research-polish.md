# Polish research: look, feel, sound and performance

*Market-research agent, 2026-12-14. No code was changed. This report compares Snowball Smash Simulator with top
Roblox simulators and Roblox performance guidance, then lists the changes that would help most.*

## 0. How the research was done, and its limits

- **The three YouTube videos (WdnUwPqpESM, fDZ8GX4aGzc, Ww89Ha9asqw): not identified.** Web searches for each ID,
  alone and together with "roblox", found no page that mentions them. youtube.com and noembed.com (an oEmbed title
  lookup) cannot be reached from this session. To use them, paste the titles or allow `www.youtube.com` in the
  session's network settings.
- **create.roblox.com and devforum.roblox.com could not be fetched** (DNS blocked here). The findings below come
  from web-search summaries of those pages, plus our own reading of the code and a scan of `map/Map.rbxm`.
- **No design breakdowns of Pet Simulator 99, Grow a Garden or Bee Swarm turned up.** Where this report describes
  how those games look and sound, it uses general genre knowledge and is marked *(genre convention)*. Check it by
  playing the games for 10 minutes each before committing art time.

## 1. How the successful simulators present themselves

### UI
- **Image-based, chunky and glossy.** A DevForum thread notes that most UI in Pet Simulator 99 and Pls Donate is
  custom images: each button and panel is drawn art, not a default Frame. Coverage calls PS99 "high-gloss" and a
  "visual spectacle". Bee Swarm is described as "colorful, clean… function over flash". There are third-party
  "Grow a Garden style" UI packs sold to developers, so that look is now a recognizable template.
- *(genre convention)* The common layout:
  - The currency counter sits top-left or center-left, with a large icon and thick dark stroke.
  - Square icon buttons run down the left edge (Shop, Pets, Rebirth, Codes), each with a red "!" badge.
  - A big contextual action button sits at the bottom middle.
  - Popups have a bright header, a big red X close button, and open with a Back/elastic pop.
  - Fonts are Fredoka One, Luckiest Guy or Gotham Black, all with heavy strokes.
  - Colors are saturated (lime green, sky blue, gold) on bright panels, not dark navy.
- **Coin fly-to-counter is standard.** Several DevForum threads ask how to copy the Pet Simulator 99 or Void Fishing
  "currency effect". The usual recipe:
  1. Clone 5–15 coin ImageLabels at the screen position where the money was earned.
  2. Scatter them outward briefly.
  3. Tween each one along a bezier arc to the counter, with random stagger and rotation.
  4. Punch-scale the counter as each coin lands, with a rising-pitch tick sound.
  5. Tween the counter's number up to the new value rather than setting it in one jump.

### Game feel
- Many small effects stack on every important action: a sound with pitch variation, particles, a brief camera
  kick (0.1–0.3 s, kept subtle), a UI punch, and a number popup. Squash and stretch on contact helps too. Too much
  shake overwhelms players. *(itch.io / Game Developer juice guides; astanahub Roblox juice article)*

### Sound *(genre convention, and the Roblox audio docs)*
- **Layers:**
  - A looping, cheerful background track, usually ducked a little in menus.
  - Ambient beds for each zone (wind, birds).
  - A rolling or footstep loop.
  - A "pop" for UI.
  - A coin "ching" or rising "tick" ladder for currency.
  - A deep "crunch" or "thump" with a little bass for destruction.
  - A short fanfare or stinger for unlocks, rebirths and events.
- **Routing:** sounds go through SoundGroups (Music, SFX, UI), and many games add a mute or music toggle in
  Settings. The SoundGroup volume multiplies each child sound's volume.
- **Source:** the Creator Store has more than 100,000 free, licensed SFX and music tracks from Roblox partners. In
  Studio, open Toolbox → Audio, search "coin", "pop", "snow crunch" or "wind", and copy the asset ID.
- **Typical levels:** music 0.2–0.35, ambience 0.15–0.3, UI clicks 0.3–0.4, coins 0.4–0.5, big impacts 0.6–0.8.
  Never play several full-volume sounds in the same frame.

### Similar snowball games
- **Grow Snowball Race** (by "Fashion!", an incremental simulator) and **Snowball Roll Race** (gather snow, roll a
  big ball down a hill, plus a spin wheel and timed rewards) are the direct comparisons. Both lean on large,
  readable numbers, run-style progression and reward UI.

## 2. Roblox performance guidance (official docs and DevForum)

| Topic | Guidance | Source |
|---|---|---|
| CastShadow | Turn it off on small, distant, edge and foliage parts. There is "no visual difference" in the official example. Fewer shadow casters means a cheaper frame. | Roblox environmental-art "Optimize your experience"; DevForum map optimization guide |
| Unique assets / draw calls | Reuse the same mesh or asset IDs and merge meshes. More unique calls cost more memory and frame time. | Same official tutorial |
| Lighting technology | Unified Lighting maps old settings to new ones: Future → Realistic (quality), ShadowMap → Soft (quality), Voxel → Soft. Voxel is cheapest. Shadow-map cost grows with lights × geometry. There is a fixed budget for local light updates per frame, so use fewer shadow-casting lights. Mobile runs a reduced path. | DevForum "Unified Lighting is Fully Live"; zeux "The Future Is Bright"; FiB Phase 3 staff replies |
| Physics | Physics and collisions are the biggest cost. Unanchored visual debris should be anchored once it settles, pooled (PartCache), or replaced with ParticleEmitters. Creating instances itself causes spikes. | DevForum "Thousands of Unanchored Parts", PartCache, voxel debris threads |
| RenderStepped | Code bound to RenderStepped blocks the frame. Keep only camera work there and move the rest to Heartbeat or a throttled loop. Cache lookups and avoid unchanged per-frame Text writes. | DevForum "Heartbeat switching to variable frequency", RenderStepped vs Heartbeat threads |
| Mobile | Low-end devices are memory-bound and crash on out-of-memory errors. Test at graphics levels 2/4/8/10. | Roblox performance "design" docs; DevForum lighting modes guide |
| Profiling | Use the MicroProfiler (Ctrl+F6) and the Developer Console's Memory and Scene views. | Official tutorial |

## 3. What our client does today

**Map** (scan of `map/Map.rbxm`):
- About 1,860 BaseParts (1,707 Part and 150 WedgePart), 200 Models, 34 PointLights and 39 SurfaceGuis.
- Every part keeps the default `CastShadow = true`, and `Lighting.GlobalShadows = true`.
- `Lighting.Technology` is never set (`src/server/Main.server.luau`), and `StreamingEnabled` is not set in
  `default.project.json`.

**Effects** (`src/client/Effects.luau`):
- Every smash calls `burst()`, which spawns 8–26 **unanchored, physics-simulated Snow parts** up to 9 studs wide,
  each with its own tween, plus an anchor Part and a ParticleEmitter.
- This runs for **every client within 500 studs, for every player's smash**, and again (within 300 studs) for
  every prop respawn.
- `confetti()` spawns 30 more unanchored Neon parts.
- Every number popup creates a new Part and BillboardGui (`floatText`). There is no pooling.
- Camera shake rotates `cam.CFrame` in RenderStepped. It works, but it fights the default camera and can cause
  jitter.

**Balls** (`src/client/Balls.luau`):
- The snowfall emitter (Rate 70, Lifetime 5–7 s) keeps about 420 particles alive. In a blizzard (Rate 400) that
  rises to about 2,800 particles with LightEmission.
- It writes `e.Rate` and reads attributes every frame.
- `rollAll` runs `GetChildren()` every frame. That is fine.

**UI** (`src/client/UI.luau`):
- `frame()` runs on RenderStepped and rewrites about 10 Text properties every frame.
- It rebuilds strings with `Format`, and recomputes badges by looping over upgrades, zones and gifts every frame.
- Every State event (up to 5 per second) also calls `Balls.refreshGates()`, which walks
  `gates:GetDescendants()`.
- It calls `rerender()`, which rebuilds the whole open window, whenever Coins change. A shop left open while you
  sell or auto-sell rebuilds constantly.

**UI look:**
- Dark navy panels (22, 38, 72) use the FredokaOne font, a 3 px dark stroke and a white→grey gradient.
- Buttons get a hover and press scale effect, which is good.
- The coin counter only does a scale punch when coins change. There is no fly-to-counter effect and no
  count-up.
- Everything is emoji plus text and there are no image icons, so it reads as a "default" UI next to PS99 or GaG.

**Sound** (`src/shared/Config.luau`, `Config.Sounds`):
- Only four sounds exist: `clickfast.wav`, `electronicpingshort.wav`, `swoosh.wav` and `button.wav`. These are the
  2008-era built-in engine sounds, which players recognize as "free model" audio.
- A "swoosh" plays for a smash.
- There is no music, no ambience, no rolling sound, no coin or upgrade/purchase sound, no zone unlock, rebirth or
  blizzard stinger, and no SoundGroups.
- Only smash varies pitch.

**Server, as it affects the client:**
- `Gameplay.setPropVisible` sets Transparency, CanCollide and CanQuery on each part of a prop on the server. Every
  smash and respawn replicates many property changes.
- The ball part is resized on the server each tick (`updateBall`).

## 4. Prioritized changes (max 15)

QW = quick win (under 1 hour, low risk).

| # | Change | Touches | Why | QW |
|---|---|---|---|---|
| 1 | **Replace smash debris parts with particles.** Drop the unanchored `chunk` parts in `burst()`. Use two pre-made ParticleEmitters (snow chunks and puff) on a few pooled, anchored attachment parts, and `:Emit()` a count scaled by radius (cap about 40). Only run it for your own smashes, plus others' within about 150 studs at reduced count. Make `confetti()` a ParticleEmitter too. | `src/client/Effects.luau` `burst`, `confetti`, `Effect` handler | Unanchored physics debris on every client for every smash is the most likely cause of the reported lag. DevForum advice is to anchor, pool or use particles. | ✅ |
| 2 | **Set CastShadow = false on most map parts.** Keep it only on large hero props (cabins, trees, giant snowman). Set it false on everything under about 4 studs, on ground and terrain slabs, on Neon parts, on fences, logs, stones, ornaments and gate walls, and on the snowball part itself. | `tools/buildmap.luau` `part()`/`wedge()` helpers and `src/server/Gameplay.luau` `makeBall` | Official docs say there is no visible loss, and it costs less to draw each frame with about 1,860 casters. | ✅ |
| 3 | **Take UI work out of RenderStepped.** Run `frame()` on a 10 Hz loop or Heartbeat. Write Text only when the value changes (cache the last string). Compute badges only when state changes. Call `Balls.refreshGates()` only when `s.Zones` changes. Do not `rerender()` the open window on every coin change; update only the affordability labels and buttons. | `src/client/UI.luau` `frame`, `onState`, `rerender`; `src/client/Balls.luau` | It cuts per-frame CPU on mobile and stops the window rebuilding (and click-eating) constantly while selling. | ✅ |
| 4 | **Replace all sounds with Creator Store SFX** (licensed, free), each with 2–3 variants and random pitch of ±8%: soft "pop" click, coin "ching", deep snow "crunch/thump" smash (pitch lower for bigger props), error "bonk", purchase or upgrade "level-up", zone unlock fanfare, rebirth whoosh plus choir, blizzard wind gust and horn. | `src/shared/Config.luau` `Config.Sounds`; `Effects.sound` (pick random variant) | The current 2008 built-ins are the main reason the sound feels bad. | ✅ (IDs need picking in Studio Toolbox) |
| 5 | **Add a music and ambience layer with SoundGroups.** Create Music (0.3), Ambience (0.25), SFX (0.6) and UI (0.4) groups. Add one looping upbeat winter track, a quieter variant during Blizzard, and soft wind/bird ambience per zone with crossfade on zone change. Add a 🔇 music toggle in Settings or the HUD. | `src/client/Effects.luau` (new music and ambience section), `Config.Sounds`, `UI.luau` toggle | Every top simulator has music. Silence makes the world feel empty. | |
| 6 | **Coin fly-to-counter and count-up on sell.** Spawn 8–15 coin ImageLabels at the sell position on screen, burst them out, bezier-tween them to the coin counter with stagger, play a rising "tick" per coin, and punch the counter. Tween the displayed number from old to new value over about 0.6 s. | `src/client/UI.luau` (`Effects.onSell`, `coinsLabel`), `Effects.luau` sell branch | It is the single most recognizable "juice" in PS99-style games, and it makes selling feel rewarding. | |
| 7 | **Pool number popups and only show nearby ones.** Reuse about 10 BillboardGuis attached to one anchored holder, and drop `Part` creation per popup. Show other players' sell popups only within about 80 studs. Add a pop-in scale with Back easing and a tilt, and color by size of reward. | `src/client/Effects.luau` `floatText` | It removes instance churn and makes popups feel snappier. | ✅ |
| 8 | **Choose a lighting technology and trim lights.** Set `Lighting.Technology` explicitly (ShadowMap or Voxel, now "Soft"). Turn `PointLight.Shadows` off (keep the default false) and lower `Range` on the 34 lights, removing lamp lights more than about 2 per cluster. Make the giant snowman light only turn on during an event. | `src/server/Main.server.luau`, `tools/buildmap.luau` lamp/campfire/sellPad/star | Light count matters, and there is a fixed budget for local light updates per frame. | ✅ |
| 9 | **Reduce the snowfall particle budget.** Normal Rate 25–35 with Lifetime 3–4 s and a smaller emitter box; Blizzard Rate about 120. Update `Rate` only when the blizzard state flips, and scale it by `UserGameSettings.SavedQualityLevel`. | `src/client/Balls.luau` `snowfall` | Blizzard currently keeps about 2,800 particles alive. Mobile drops frames there. | ✅ |
| 10 | **Enable StreamingEnabled with sensible radii.** Use a target radius of about 512 and a minimum of about 192 studs, with zone props as `Atomic` models. | `default.project.json` Workspace `$properties` | It reduces memory on mobile across five zones. UI.luau already handles gates that stream in. | ✅ (test gates and SELL beam) |
| 11 | **Restyle the HUD toward the genre look.** Use brighter panels: light sky-blue or white with a dark outline, instead of navy. Make the left-side square icon buttons image-based (Shop/Upgrades/Zones/Rebirth/Codes/Rewards) with red "!" badges. Add a big round SELL/action button at bottom center. Put a large currency counter with a coin image top-left. Use a red round X on windows and pop windows open with Back easing. Use Luckiest Guy or Fredoka One with a 3–4 px stroke. | `src/client/UI.luau` palette `C`, `button()`, root layout | It makes first impressions match player expectations, which matters for thumbnails and retention. | |
| 12 | **Smash hit feel.** Add a 0.05 s hitstop or slow-mo tween on the ball, squash and stretch on the ball (scale pulse), and a bass "thump" pitched by prop size. Replace `cam.CFrame` rotation shake with `Humanoid.CameraOffset` positional shake for 0.15–0.3 s. Add a short `FieldOfView` punch for big smashes. | `src/client/Effects.luau` (`shake`, smash branch), `Balls.luau` | Smashing is the core verb, so it should be the juiciest moment. Today it is a swoosh and a jitter. | |
| 13 | **Hide crushed props on the client.** On smash, the server sets a single `Crushed` attribute (already done). Clients hide or show the parts locally and stop replicating per-part Transparency, CanCollide and CanQuery. Keep the server's collision logic as it is. | `src/server/Gameplay.luau` `setPropVisible`; new listener in `Balls.luau` | It cuts replication spikes when several players smash at once. | |
| 14 | **Rolling feedback.** Add a soft looping "snow crunch/roll" Sound on your own ball. Its volume and PlaybackSpeed follow speed, and it is silent when standing. Add a small snow-trail ParticleEmitter at the ball base (Rate tied to speed). Add a "FULL!" sound plus a bar shake when capacity is reached. | `src/client/Balls.luau`, `Effects.luau`, `UI.luau` bar | Continuous feedback for the main activity is what makes simulators feel "alive". | |
| 15 | **Mobile and low-end pass.** Bump the `UIScale` minimum so buttons are at least 44 px on phones. Move the hint text so it does not overlap the thumbstick and jump button. Skip confetti, other players' bursts and the bloom tweak when `SavedQualityLevel` is 4 or less. Profile with the MicroProfiler on a phone. | `src/client/UI.luau` `rescale`, `Effects.luau`, `Main.server.luau` | Most Roblox players are on mobile, and the user reports lag. | |

**Suggested order:** 1 → 3 → 2 → 9 → 8 → 7 → 4 (fixes the lag and the bad sound fast), then 5, 6, 12, 14
(feel), then 11, 13, 10, 15.

## Sources

- Roblox Creator Docs, *Optimize your experience* (environmental-art curriculum): https://create.roblox.com/docs/tutorials/curriculums/environmental-art/optimize-your-experience
- Roblox Creator Docs, *Improve performance*: https://create.roblox.com/docs/performance-optimization/improve
- Roblox Creator Docs, *Sound groups*: https://create.roblox.com/docs/sound/groups, and *SoundGroup*: https://create.roblox.com/docs/reference/engine/classes/SoundGroup
- Roblox Creator Docs, *Audio assets* (Creator Store audio): https://create.roblox.com/docs/audio/assets
- Roblox Creator Docs, *UI and UX design*: https://create.roblox.com/docs/production/game-design/ui-ux-design
- DevForum, *Let There Be (Unified) Light! Unified Lighting is Fully Live*: https://devforum.roblox.com/t/let-there-be-unified-light-unified-lighting-is-fully-live/3401512
- DevForum, *Future is Bright Phase 3 Released*: https://devforum.roblox.com/t/future-is-bright-phase-3-released/878634
- DevForum, *Roblox Lighting Modes, what do I use for my game?*: https://devforum.roblox.com/t/roblox-lighting-modes-what-do-i-use-for-my-game/1687174
- A. Kapoulkine, *The Future Is Bright: Updating Lighting Systems in Roblox*: https://medium.com/@zeuxcg/the-future-is-bright-updating-lighting-systems-in-roblox-27dcc85cc391
- DevForum, *A small guide to optimizing your maps and builds*: https://devforum.roblox.com/t/a-small-guide-to-optimizing-your-maps-and-builds/2487901
- DevForum, *Performance considerations, improvements, and optimizations*: https://devforum.roblox.com/t/performance-considerations-improvements-and-optimizations-when-making-a-game/817499
- DevForum, *Thousands of Unanchored Parts*: https://devforum.roblox.com/t/2449035
- DevForum, *PartCache*: https://devforum.roblox.com/t/partcache-for-all-your-quick-part-creation-needs/246641
- DevForum, *How to create optimized voxel debris?*: https://devforum.roblox.com/t/how-to-create-optimized-voxel-debris/3895942
- DevForum, *RunService.Heartbeat switching to variable frequency*: https://devforum.roblox.com/t/runservice-heartbeat-switching-to-variable-frequency/23509
- DevForum, *RenderStepped, Stepped, Heartbeat. Why should I care?*: https://devforum.roblox.com/t/renderstepped-stepped-heartbeat-why-should-i-care/1902117
- DevForum, *How to achieve this currency effect like Pet Simulator 99?*: https://devforum.roblox.com/t/how-to-i-achieve-this-currency-effect-like-pet-simulator-99/3137676
- DevForum, *Flying cash animation script*: https://devforum.roblox.com/t/flying-cash-animation-script/1418205
- DevForum, *Catchy money UI effect like Void Fishing*: https://devforum.roblox.com/t/how-would-i-go-about-adding-a-catchy-money-ui-effect-like-void-fishing/3108889
- DevForum, *Cash text tween up to the amount*: https://devforum.roblox.com/t/how-do-i-make-my-cash-text-tween-up-to-the-amount-from-the-old-amount/2662560/6
- DevForum, *What should I change on this UI to make it more engaging* (PS99 and Pls Donate UI are image-based): https://devforum.roblox.com/t/what-should-i-change-on-this-ui-to-make-it-more-engaging/3556871
- DevForum, *Volume Control Settings*: https://devforum.roblox.com/t/volume-control-settings/3822574
- earnaldo.com, *Bee Swarm Simulator vs Pet Simulator 99*: https://earnaldo.com/blog/bee-swarm-simulator-vs-pet-simulator-99
- Screenwise, *Parent's guide to Pet Simulator 99*: https://screenwiseapp.com/guides/parent-s-guide-to-roblox-pet-simulator-99
- itch.io, *GAG UI pack* ("Grow a Garden style" UI kit): https://adrianart.itch.io/gag-ui-pack
- Sportskeeda, *Why Grow a Garden is popular*: https://www.sportskeeda.com/roblox-news/why-grow-garden-popular
- allroblox, *Grow Snowball Race*: https://allroblox.com/en/game/grow-snowball-race/ ; Destructoid, *Snowball Roll Race codes*: https://www.destructoid.com/snowball-roll-race-codes/
- itch.io blog, *Making a game feel juicy with simple effects*: https://itch.io/blog/1059831/making-a-game-feel-juicy-with-simple-effects ; Astana Hub, *Roblox "juice"* (hitstop 0.04–0.06 s, CameraOffset shake): https://astanahub.com/en/blog/sekret-khitov-v-roblox-chto-takoe-sok-skriptera


---

## Status (implemented)

| # | Item | Status |
|---|---|---|
| 1 | Pooled particle bursts & confetti (no physics debris), reduced detail for other players' smashes | ✅ |
| 2 | Shadows only on large parts (691 of 1,858), PointLight range capped, CanTouch off map-wide | ✅ |
| 3 | HUD at 10 Hz, text only when changed, gates only on zone change, window rebuild only on real changes | ✅ |
| 4 | New sound set: 14 synthesized sounds in one sprite, pitch variation, separate small and big smash sounds | ✅ (needs one upload, see README) |
| 5 | Music + wind ambience + SFX in sound groups, with a mute toggle in ⚙️ Settings | ✅ |
| 6 | Coins fly into the counter, counter rolls up, tick sounds | ✅ |
| 7 | Pooled number popups with bounce, other players' popups only nearby | ✅ |
| 8 | ShadowMap lighting baked into the place | ✅ |
| 9 | Snowfall 30 normally, 120 in a blizzard, rate changed only on blizzard start/end, ×0.35 on low graphics | ✅ |
| 10 | StreamingEnabled | ⏸ Left off on purpose: the map is small (~1,900 parts), and streaming would cause pop-in of props and gates without measurable gain. The client code is streaming-safe if you turn it on later. |
| 11 | Simulator HUD look: glossy bright buttons, 2-column icon tile menu with badges, gold coin pill, snow bar with icon, window header and round ✕ | ✅ |
| 12 | Heavier smashes: smooth positional camera shake, FOV punch on big smashes, ball swell, bass boom | ✅ |
| 13 | Clients hide smashed props from one attribute | ✅ |
| 14 | Rolling-snow loop that follows speed and ball size, snow trail behind every ball, FULL sound + bar bounce | ✅ |
| 15 | Mobile: bigger scale on touch devices, snow bar raised above the thumbstick/jump button, low-graphics mode | ✅ (profile on a real phone after publishing) |
