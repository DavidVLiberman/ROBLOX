# Research: Combat Update and Pet Upgrades (Snowball Smash)

Researched December 2026. Most sources are fan guides and DevForum threads, not official docs. Where sources conflict, this doc says so. The numbers in the final section are our proposals, based on this research.

---

## 1. 1v1 challenge and duel flows

**Sending and accepting**
- **Steal a Brainrot (Duels Machine):**
  - Pick an opponent from the server, your friends, or by username.
  - The target gets Accept/Decline, and "nothing is at risk until they accept."
  - Both players move to a private server with no outside interference.
  - A final confirm screen comes before the match locks.
  - https://allthings.how/how-duels-machine-works-in-steal-a-brainrot/
- **Blade Ball:**
  - Players stand on portal pads (2 pads for 1v1). Once all pads are filled, a **5s timer** starts.
  - **W/L records show above heads.**
  - After a match you can rematch or leave.
  - https://prodigygamers.com/2023/11/06/roblox-blade-ball-how-to-do-duels-1vs1-or-4v4/
- **Arm Wrestle Simulator:**
  - Challenges happen at physical "Player Battles" tables. https://holdtoreset.com/arm-wrestle-simulator-gym
  - The fight is a click-to-fill bar that pushes the opponent back, and power level limits who you can challenge (described for an event mode). https://www.sportskeeda.com/roblox-news/arm-wrestle-simulator-ninja-event-guide
- **DevForum pattern:**
  - Client sends the request, the server forwards it, and the target answers in their own GUI.
  - Common bug: the popup shows for the sender instead of the target.
  - https://devforum.roblox.com/t/how-do-i-make-a-request-gui-work/3268746

**Rounds, rewards, ranking**
- **Blade Ball:** first to **3** wins. https://namu.moe/w/Blade%20Ball
- **Steal a Brainrot:** first to 3, with respawns between rounds. (Link above.)
- **Dueling Grounds:**
  - The intro shows both names and win counts. Ranked is 3 rounds.
  - **Losers are paid too:** about 300–400 gold for a win, 100–150 for a loss.
  - https://allthings.how/dueling-grounds-how-to-play-your-first-1v1-duel-on-roblox/
- **Untitled Boxing Game:**
  - 5 leagues with 3 divisions each.
  - Each division's reward is paid **once on first entry**, and you keep it if you drop down.
  - https://bloxodes.com/wiki/untitled-boxing-game/ranks

**Stat gaps.** The top duel games (Blade Ball, UBG, Dueling Grounds) mostly **keep grind stats out of combat**. Wins come from skill, and Dueling Grounds titles "give no combat advantage" (link above). Muscle Legends is the counter-example. Higher strength wins PvP, and low-durability players "go down quickly."
- https://www.sportskeeda.com/roblox-news/what-roblox-muscle-legends-about
- https://musclelegendsdurability.pages.dev

**Anti-griefing.** No source documents cooldown values. The patterns we found:
- consent before anything is at stake
- a confirm screen
- an isolated arena
- a manual exit back to public play

All four appear in Steal a Brainrot (link above).

## 2. Power scaling

- No public source has Arm Wrestle's or Muscle Legends' actual PvP formula. One DevForum clicker duel proposal moves the bar by the power difference on each click. https://devforum.roblox.com/t/2595047
- Linear attack-minus-defense breaks down at large numbers. A ratio form like `ATK/(DEF/ATK+1)` keeps damage bounded. https://rpgmaker.net/forums/topics/19829
- Log scaling compresses growth, but use log(1+x) to avoid trouble near 0. https://forum.godotengine.org/t/how-to-have-damage-scale-up-high-at-low-level-and-then-low-at-later-levels/26334/2
- Simulator stats grow exponentially (rebirth multipliers apply to all stats). https://www.sportskeeda.com/roblox-news/what-roblox-muscle-legends-about. Combat should therefore read a **log-compressed Power with a clamped ratio**, never raw size.

## 3. Server-wide PvP events

- **Death Ball "Red v Blue":**
  - Random team assignment, **1 HP** per player, **5-minute** rounds.
  - Rewards come through daily missions, not only from winning.
  - https://www.sportskeeda.com/roblox-news/death-ball-red-v-blue-guide
- **Blade Ball Snowmen vs Yetis:**
  - You pick a team through a hub popup.
  - Milestone rewards go to the first team to reach each elimination total.
  - https://www.sportskeeda.com/roblox-news/blade-ball-snowmen-vs-yetis-guide
  - https://sportskeeda.com/roblox-news/blade-ball-zombies-vs-vampires-event-guide
- **Cadence:**
  - Catch a Monster bosses run every **15 min, aligned to the UTC clock**, so all servers are in sync. https://catchamonsterhub.com/guides/boss-guide
  - Blox Fruits uses per-server timers, which encourages server hopping. https://blox-fruit-cfa.pages.dev/guides/boss-respawn-timers
  - Grow a Garden 2 events last 2–5 min. https://allthings.how/grow-a-garden-2-weather-events-and-what-each-one-does/
- **Balancing:** Roblox's Team code sample rebalances by assigning players to the smaller team. https://create.roblox.com/docs/reference/engine/classes/Team
- **Rewards:**
  - The Games gave prizes for points earned by playing, not only for winning. https://corp.roblox.com/newsroom/2025/09/the-takeover-roblox-platform-wide-event
  - ASTD added a bonus only for high scorers on the winning team. https://allstartd.fandom.com/wiki/Teams

## 4. Throw and projectile feel

- **BedWars snowball:**
  - Cooldown went from 0.15s to **0.22s** and knockback from 0.7 to 0.8.
  - It skips the target's damage cooldown, so it's a low-damage spam tool.
  - https://robloxbedwars.fandom.com/wiki/Snowball
- **Arc:**
  - Roblox gravity is **196.2 studs/s²**.
  - Step origin + v·t + ½g·t² and raycast between steps.
  - Lower custom gravity gives a floatier, more readable arc.
  - https://devforum.roblox.com/t/artillery-aiming-with-predicted-projectile-angle/3619074
  - https://devforum.roblox.com/t/modeling-a-projectiles-motion/176677
- **Architecture:**
  - Projectiles "should always be created on the client" as visuals only.
  - The visual projectile "should never be used for hit detection." The server owns hits, usually through FastCast.
  - https://devforum.roblox.com/t/how-to-make-good-projectiles/1581728
- **Server validation (official laser tag tutorial):**
  - Checks argument types, the angle against the expected direction, the shooter's distance from the origin, the target's distance from the hit point, and that nothing blocks the path, using tolerance constants.
  - https://create.roblox.com/docs/tutorials/curriculums/gameplay-scripting/detect-hits
  - For projectiles: confirm the claimed hit is near the server-simulated path. https://devforum.roblox.com/t/server-side-hit-detection/1295976
- **Aim assist:**
  - Roblox's official aim assist (in the FPS and Laser Tag templates) sorts targets by nearest distance or smallest angle and eases strength by distance. It doesn't run in Studio playtest. https://devforum.roblox.com/t/get-aim-assist-in-studio-templates-or-add-it-to-your-experience/4082644
  - For throws, nudge the target toward the nearest character's feet and lead their movement. https://devforum.roblox.com/t/aim-assist-of-sorts/2934019
  - Assist decided on the client can be spoofed, so validate on the server. https://devforum.roblox.com/t/how-to-make-aim-assist-and-a-security-question-to-go-along-with-it/190783
- **Hit feedback:**
  - Layer small effects: subtle camera shake, a brief hit-stop, bassy impact sound, outlined damage text, and a victim flash.
  - Play them on the client immediately, and clean up effects with Debris.
  - https://devforum.roblox.com/t/how-can-i-make-my-game-more-livelysmooth/2694396
  - https://devforum.roblox.com/t/help-with-combat/3844625
  - https://devforum.roblox.com/t/whats-the-most-effective-method-of-making-hits-feel-more-responsive-on-high-ping/3136591

## 5. Pet visuals and progression

**Crafting**
- **PS99:** 10 pets → Golden, and 10 Golden → Rainbow.
  - https://progameguides.com/roblox/how-to-make-golden-pets-in-pet-simulator-99-roblox/
  - https://twinfinite.net/guides/rainbow-pets-pet-simulator-99/
- **PSX:** golden success odds were 13% with 1 pet and 100% with 6. https://progameguides.com/roblox/how-to-make-golden-pets-in-pet-simulator-x-roblox/
- **Adopt Me:** 4 full-grown → Neon, and 4 Neon → Mega Neon (16 total). https://progameguides.com/roblox/how-to-make-a-neon-pet-in-adopt-me

**Multipliers (sources conflict)**
- PS99:
  - One guide says Rainbow is about 20% over Golden and 50% over Normal. https://twinfinite.net/guides/rainbow-pets-pet-simulator-99/
  - Another says there's no stat difference. https://thenerdstash.com/where-is-the-rainbow-machine-in-pet-simulator-99-answered/
  - Community figures for Huge pets: Normal 200%, Gold 230%, Rainbow 290%. https://discord.com/topics/953136710001233961
- PSX enchant: Golden 1.25x, Rainbow 1.5x. https://pet-simulator.fandom.com/wiki/Enchants_(Pet_Simulator_X)
- Bee Swarm "Gifted" bees get better stats plus a hive bonus that doesn't stack. https://bee-swarm-simulator.fandom.com/wiki/Bees
- **Takeaway:** tiers are mainly prestige and visuals, with a modest stat bump of about 1.2–1.5x per tier.

**Speed bonuses**
- **Grow a Garden 2:** the Bunny gives **flat +5 WalkSpeed**, and sources disagree on stacking.
  - https://allthings.how/what-the-bunny-pet-does-in-grow-a-garden-2-5-walk-speed/
  - https://nerdschalk.com/grow-a-garden-2-what-does-the-bunny-pet-do-and-how-to-get-it-guide/
- **Grow a Garden:** Grey Mouse +10%, Raptor about 14%. Same-passive stacking is reportedly blocked. https://roonby.com/2025/09/11/all-grow-a-garden-pets-that-increase-movement-speed/
- **Bee Swarm:** Hasty Bee gifted bonus is +20% movespeed (from a search snippet; the page was blocked). https://bee-swarm-simulator.fandom.com/wiki/Hasty_Bee
- **Default WalkSpeed:** 16. https://devforum.roblox.com/t/beginners-guide-to-humanoids/617587
- **Pattern:** small boosts (+5, or +10–20%), with no stacking or a cap.

**Looking "high quality"**
- **Movement:** lerp toward an offset behind the player, plus a sine bob and slight tilt. Don't weld.
  - https://devforum.roblox.com/t/pet-simulator-x-esque-pet-movement/1683012
  - https://devforum.roblox.com/t/how-to-make-pet-float-up-and-down-gently/1386241
- **Modeling:** rounded-square Pet Sim-style bodies, smooth shading, simple paws, **big expressive eyes**, about 3k polys (keep under 10k).
  - https://devforum.roblox.com/t/creating-simulator-styled-pets-in-blender/517174
  - https://devforum.roblox.com/t/feedback-on-a-basic-pet-model/605932
  - https://devforum.roblox.com/t/how-are-modern-simulator-pets-made/2882620
- **Glow:**
  - Highlight outline (fill transparency 1) + Neon parts + ParticleEmitter with ZOffset 2.
    - https://devforum.roblox.com/t/dark-matter-effect/2306391
    - https://devforum.roblox.com/t/how-do-i-get-a-particle-effect-in-front-of-a-highlight-effect/2707313
  - **Only 31 Highlights render at once**, and disabled ones still take a slot. https://create.roblox.com/docs/effects/highlighting
- **Hatching:** tween-shake the egg in a ViewportFrame or in front of the camera, reveal the pet, and color the label by rarity.
  - https://devforum.roblox.com/t/how-can-i-make-my-egg-hatching-system-with-this-effect/625278
  - https://devforum.roblox.com/t/pet-hatching-framework-part-1/1480291

## 6. Kid safety and content rating

- **Labels:**
  - "Minimal" means occasional mild violence. "Mild" means *repeated* mild violence. Both are open to **Roblox Kids (5–8) and Select (9–15)**.
  - Cartoon reactions like "poofing into smoke" count as unrealistic violence, so a snow-burst knockout fits.
  - https://create.roblox.com/docs/production/promotion/content-maturity
- **Under-disclosure:** marking violence "occasional" when it's repeated has caused label rejections. https://devforum.roblox.com/t/updates-to-content-maturity-and-compliance-moderation-policies/3709028
- **Wagering:**
  - "No real money, Robux, or in-game items of value may be exchanged in connection with any gambling activities," and simulated gambling is banned. This applies to **all ages**.
  - Pet-stake duels like Steal a Brainrot's are a risk pattern to avoid.
  - https://about.roblox.com/community-standards
- **PolicyService:** gives per-player eligibility flags such as `ArePaidRandomItemsRestricted`. https://create.roblox.com/docs/reference/engine/classes/PolicyService
- **Kids/Select listing:** needs an age-checked creator with 2SV and 100 engaged unique plays within 60 days. https://create.roblox.com/docs/production/publishing/kids-and-select

---

## Recommendations for Snowball Smash

**Power:** `Power = floor(10 * log2(1 + Size/StartSize)) * (1 + petPowerBonus)`. Show it on the HUD and nameplate.

**Damage:**
- `ratio = clamp(sqrt(P_att/P_def), 0.67, 1.5)`
- `damage = 10 * ratio`
- Fixed **100 HP**.
- The strongest player needs 7 hits and the weakest needs 15. No one-shots.

**Throws:**
- Cooldown **0.7s**, speed **100 studs/s**, gravity **~70 studs/s²**, range **90 studs**.
- Small capped knockback (about 15 studs/s), no stunlock.
- Client-first hit marker, damage number, poof sound, and 0.05s hit-stop.
- Server validation:
  - rate limit (cooldown minus 0.1s)
  - origin within 10 studs of the thrower
  - target within 6 studs of the server's FastCast path
  - no obstruction on the path

**Aim:** PC aims with the mouse. On mobile and gamepad, a big THROW button auto-targets the nearest enemy within a **25° cone / 60 studs**, leading their movement.

**Duels:**
- **Sending:** click a player, then choose Challenge. The target sees Accept/Decline with both Power values and an "Uneven match" tag when the ratio is over 2x. Requests expire in **15s**.
- **Spam limits:** **30s** cooldown before re-challenging the same player, a "Block challenges" toggle, and a max of 3 open requests.
- **Format:** private arena, **best of 3**, a 3-2-1 countdown, and **60s rounds** (when time runs out, the next hit wins). 3s between rounds.
- **Rewards:** the house pays, never the loser. A win pays **3x** and a loss **1x** one full snowball's sell value. Daily win cap 20.
- **Streaks and display:** streak bonus +10% per win, capped at +50%. W/L shows above heads. Weekly wins leaderboard, and badges at 1/10/100 wins.
- **No pet or coin wagers, ever.**

**Red vs Blue:**
- Every **20 min**, clock-aligned across servers.
- **30s** JOIN banner, then a **3-minute** match.
- Teams balanced by count, then by total Power.
- **Normalized damage** (10 dmg / 100 HP).
- Respawn after **3s** with a 2s shield.
- Score: +1 per knockout, +0.2 per hit.
- Rewards: everyone who plays at least 60s gets a participation reward, the winning team gets **+50%**, and the MVP gets a badge.

**Pets:**
- **Golden:** **5 duplicates → Golden** (guaranteed) at **1.5x stats**. Later, 5 Golden → Rainbow at 2.25x.
- **Speed:** **+1 to +3 WalkSpeed** per pet, with total pet speed **capped at +8** (16 → 24).
- **Power:** pet Power bonus capped at **+30%**.
- **Visuals:**
  - rarity-colored name tags
  - sparkles for Epic and above
  - gold shimmer for Golden
  - Highlights only on your own equipped pets
  - a 0.5-stud, 1.5Hz bob
  - big eyes

**Rating:** in the questionnaire, declare **repeated mild, unrealistic violence**. That gives "Mild", which is still Kids/Select eligible. Knockouts burst into snow, with no blood and no "death" wording.
