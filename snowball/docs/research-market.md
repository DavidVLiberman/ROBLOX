# Market Research: Winter Snowball-Rolling Incremental Simulator (Roblox)

*Prepared by the market-research agent on 2026-12-14. Method: web search only. YouTube is blocked, and direct page fetches to most third-party sites (ggrecon, destructoid, rowatcher, allroblox) failed DNS in this sandbox, so some third-party figures come from search-result summaries. Each claim is tagged **[Official]** (Roblox docs or newsroom), **[3rd-party]** (guides, trackers, press) or **[Rec]** (our own recommendation, not sourced).*

---

## 1. What's trending (Nov–Dec 2026) and whether the concept fits

### Platform snapshot
- **Steal-and-collect simulators lead the charts.** *Steal An Egg* was the most-played game of November 2026, peaking at about 5.93M concurrent users on 14 Nov. It lost about 486K average players over the month. **[3rd-party]** [Bloxodes Nov 2026 report](https://bloxodes.com/stats/reports/roblox-november-2026), [Studiokrew Nov 2026](https://studiokrew.com/blog/top-roblox-games-november-2026/)
- Simulation/tycoon titles are well represented in the top 10. Brookhaven RP is still a top-10 game, and RIVALS is the only shooter in the top 10. **[3rd-party]** [Studiokrew](https://studiokrew.com/blog/top-roblox-games-november-2026/)
- **New games can still break in.** 28 new games entered the top 100 in November, and total visits rose while stays per visit got slightly shorter. **[3rd-party]** [Bloxodes](https://bloxodes.com/stats/reports/roblox-november-2026). GGRecon tracked 127 new games launched since September for its fastest-growing list. **[3rd-party]** [GGRecon](https://www.ggrecon.com/articles/fastest-growing-new-roblox-games-november-2026/)
- **Holiday titles do chart.** *The Hob* (holiday-themed, released 23 Nov 2026) reached #11 in Survival trending and #81 in Top Trending on 7–8 Dec 2026. **[3rd-party]** [Rotrends](https://rotrends.com/game/10778709503)
- **Big games run holiday events.** RIVALS Festive Event (11 Dec 2026 – 8 Jan 2027), 99 Nights in the Forest "Christmas Is Coming" weekly updates from 12 Dec, Dress to Impress Winter Update until 31 Dec, and Jailbreak Winter Update from about 23 Dec. One guide reports no platform-wide Roblox winter event announced as of early December; the platform event "Sleigh Days" ended 12 Dec. **[3rd-party]** [StealthyGaming RIVALS](https://stealthygaming.com/rivals-festive-event-2026/), [StealthyGaming 99 Nights](https://stealthygaming.com/99-nights-in-the-forest-christmas-update/), [Industry.co.id schedule](https://www.industry.co.id/read/160561/jadwal-update-natal-roblox-wib-rivals-99-nights-dti-jailbreak), [Rosenberry Rooms](https://www.rosenberryrooms.com/what-is-the-next-roblox-event-winter/)

### Fit assessment **[Rec]**
- **Genre fit is good.** Incremental "grow a number, unlock zones, rebirth" simulators are a proven Roblox format, and a snowball that visibly grows makes the progress easy to read. Crushing smaller players is a light version of the PvP-steal tension behind the current steal-games trend.
- **Timing is tight.** It is already 14 December, and winter search interest peaks roughly from now to early January. A launch after about 20 Dec gets only a few weeks of the seasonal window. Either ship an MVP within days, or plan the theme so the game survives past January (see Tweak 3).
- **Risk: a seasonal-only theme.** Pure Christmas branding drops off sharply after New Year. A "winter/ice" theme (not "Christmas") keeps the game viable through February, with holiday content added as a removable layer.

### Existing snowball games to differentiate from
| Game | What it is | Source |
|---|---|---|
| **Grow Snowball Race** (formerly *Snowball Roll Race*) | The closest competitor. You collect snow to grow a ball and race it downhill against other players' balls. Has codes (e.g. "SECRETSANTA" for 5x Snow Potions). Active since about Dec 2023, with code pages updated into 2026. | [Destructoid](https://www.destructoid.com/snowball-roll-race-codes/), [ProGameGuides](https://progameguides.com/codes/snowball-roll-race-codes-december-2023/), [Prima Games](https://primagames.com/codes/snowball-roll-race-codes), [Twinfinite](https://twinfinite.net/roblox/grow-snowball-race-codes/), [MrGuider (Jul 2026)](https://www.mrguider.org/roblox-codes/snowball-roll-race-codes-wiki/), [AllRoblox](https://allroblox.com/en/game/grow-snowball-race/) |
| **Snowball Simulator ☃️** (Super EZ Games, Nov 2025) | A throwing game: train strength and throw snowballs for distance. It does not roll. | [RoWatcher](https://rowatcher.com/games/9091039608/snowball-simulator) |
| Snowball Battles, Snowball Madness, Snowball Rush | Snowball-fight PvP or freeze tag. | [Sportskeeda](https://widgets.sportskeeda.com/roblox-news/snowball-battles-codes), [DevForum](https://devforum.roblox.com/t/snowball-madness-alpha/726334) |
| Snow Roll.io (mobile, not Roblox) | An .io game where your snowball eats smaller players. Shows the "crush smaller" mechanic works outside Roblox. | [App Store](https://apps.apple.com/us/app/snow-roll-io/id1545852074) |

**How we differentiate [Rec]:** Grow Snowball Race is a linear race down a hill. Our game should be an **open, persistent world**: crushing props and players, zones gated by snowball size, and a **server-wide co-op Giant Snowman** goal. Neither competitor appears to have a shared community build. Avoid "Race" and "Roll Race" in our title.

---

## 2. Proven retention mechanics

### What Roblox's recommendation system rewards **[Official]**
- The **Recommended for You** sort weights **play-through rate** (how often users who see the tile then play) and **first-play bounce rate** (a negative signal) most heavily, followed by **play days** and **playtime per user**. Signals are averaged per user over Day 1, Day 2–7 and Day 8–28 windows; the window was extended from 7 to 28 days. Players acquired through ads are excluded. [Discovery FAQ](https://create.roblox.com/docs/discovery-faq), [Discovery docs](https://create.roblox.com/docs/production/promotion/discovery), [Roblox Newsroom, Jun 2026](https://about.roblox.com/newsroom/2026/06/optimizing-discovery-great-games-reach-millions-players-roblox)
- **Implication:** the first 60 seconds (bounce rate) and coming back on later days (play days, D7) count for more than total revenue.

### First 5 minutes
- Roblox's onboarding guidance: teach the essentials, get to the fun quickly, leave players wanting more, and make sure there is enough content available up front for a fun first session. **[Official]** [Onboarding](https://create.roblox.com/docs/production/game-design/onboarding), [Retention](https://create.roblox.com/docs/production/analytics/retention), [Strategies](https://create.roblox.com/docs/get-started/strategies)
- Simulators should have players collecting and watching numbers go up **within the first minute**, and the best onboarding is "invisible". **[3rd-party]** [rolearn.dev](https://rolearn.dev/guidance/first-week-retention-optimization)
- **Recommended script [Rec]:**
  - 0–10s: spawn on a downhill slope already rolling. No menu before the player can move.
  - by 30s: the first sell, and coins appear.
  - by 60s: the first upgrade bought.
  - 2–3 min: the first prop you couldn't crush before now gets crushed (power fantasy), and the next zone gate is visible with a size requirement.
  - by 5 min: zone 2 unlocked, plus a first glimpse of the Giant Snowman progress bar.

### Session length, D1 and D7
- Big D7 drops usually come from **milestone spacing that doesn't match how often players return**, not from missing content. A friend in-game is claimed to roughly double D7 (one source, unverified). **[3rd-party]** [RoWatcher D7](https://rowatcher.com/news/the-roblox-retention-cliff-nobody-talks-about-day-7)
- Making early rewards more generous to fix D1 can backfire. Measure D7/D30 before drawing conclusions. **[3rd-party]** [RoWatcher reward pacing](https://rowatcher.com/news/reward-pacing-in-roblox-why-generosity-kills-retention)
- **Targets [Rec]:** a first session of 15–25 minutes. Per-session goals should be reachable in 10–15 minutes so short mobile sessions still finish something.

### Daily rewards
- Streak systems tend to fall off around **day 14**, once the big streak bonuses are claimed. Tie streak rewards to gameplay (e.g. a day-5 chest that unlocks an ability) rather than currency alone. **[3rd-party]** [RoWatcher, Day 14](https://rowatcher.com/news/why-roblox-reward-schedules-break-after-day-14)
- **Recommended [Rec]:** a 7-day rotating calendar. Days 1–4 give boosts and currency; **day 5 gives a cosmetic snowball trail**; **day 7 gives an exclusive snowball skin**. A missed day pauses the streak instead of resetting it. Add free timed session gifts at 5, 10, 15, 25 and 40 minutes of play to raise playtime per user.

### Rebirth pacing
- Players should reach the first rebirth somewhere in the **30–60 minute** range. If the requirement is too steep, players quit before ever seeing the mechanic. Decide carefully what resets and what is kept. **[3rd-party]** [creation.dev glossary](https://www.creation.dev/glossary/rebirth), [DevForum, clicker sims](https://devforum.roblox.com/t/how-do-clicker-simulator-games-work/286665)
- **Recommended [Rec]:**
  - First rebirth available at about **35–45 minutes** of normal play.
  - Each rebirth gives **+50% permanent snow/coin multiplier** (additive), plus 1 Rebirth Token for a separate permanent-upgrade tree.
  - Rebirth requirements scale ×2.5–3 per rebirth.
  - Keep zone unlocks for zones 1–2 so players don't replay the tutorial.

### Leaderboards
- **Recommended [Rec]:** an in-world physical leaderboard near spawn showing biggest snowball ever, total snow and rebirths, with a **weekly reset board** so newcomers can place. Also a per-server "Biggest Ball Right Now" crown, which also marks the target for crushing.

---

## 3. Monetization norms

- **Revenue mechanics [Official]:**
  - Developer products are repeatable purchases (currency, boosts, potions) and can be priced from 1 Robux up. [Developer products](https://create.roblox.com/docs/production/monetization/developer-products), [Passes](https://create.roblox.com/docs/production/monetization/passes)
  - **Regional pricing** is available. [Roblox Newsroom, Apr 2025](https://about.roblox.com/newsroom/2025/04/roblox-launches-regional-pricing-for-in-experience-items)
  - **Price Optimization** produced a **median +4% earnings** (Slap Battles +15%). Its recommendations were mostly to *lower* prices. It requires at least 60K transactions in 30 days, so it won't apply to us at launch. [Price optimization](https://create.roblox.com/docs/en-us/production/monetization/price-optimization), [DevForum](https://devforum.roblox.com/t/price-optimization-now-includes-item-level-price-recommendations/3894427)
- **Observed game-pass prices [3rd-party]:**
  - **2x Coins:** 250 (Pet Simulator), 250 (Halloween Simulator), 399 (My Dragon Simulator), 125 (Mega Noob Simulator), 299 (Steal a Brainrot "2x Money").
  - **VIP:** 149–375; Steal a Brainrot VIP is 375.
  - **Auto-collect:** about 149.
  - Guides suggest multiplier passes at **99–249** and utility passes at **49–149**.
  - Sources: [Rolimons example](https://www.rolimons.com/gamepass/4918516), [creation.dev pricing](https://www.creation.dev/learn/how-to-price-game-passes-roblox), [BuffGet, Steal a Brainrot 2026](https://buffget.com/news/steal-a-brainrot-game-pass-prices-robux-2026), [DevForum, fair prices](https://devforum.roblox.com/t/fair-prices-for-my-gamepasses/572864)
- **Bundle tiers:** offer a small discount at higher tiers and mark one item as "Best Value". **[3rd-party]** [DevForum monetization guide](https://devforum.roblox.com/t/roblox-game-monetization-guide/1235207)

### Recommended price sheet **[Rec]**
| Item | Type | Robux |
|---|---|---|
| Starter Pack (2x snow 30 min, 5K coins, exclusive "Candy Cane" skin), one purchase only, offered after the first sell | Dev product (flagged) | **49** |
| 2x Snow (permanent) | Game pass | **199** |
| 2x Coins (permanent) | Game pass | **249** |
| Auto-Sell (sell from anywhere) | Game pass | **149** |
| +25% Walk/Roll Speed | Game pass | **99** |
| VIP (VIP zone, chat tag, +10% all, gold trail) | Game pass | **299** |
| Lucky Snow (2x crit chance) | Game pass | **129** |
| Coin bundles | Dev products | **25 / 75 / 199 / 499 ("Best Value") / 999** |
| 15-min Server Boost (2x snow for everyone; buyer's name announced) | Dev product | **59** |
| Skip to next zone gate (only offered once the player is within 20% of it) | Dev product | **39–79** (scales) |
| Snowman Event "Golden Carrot" (adds +X% to the server Giant Snowman; cosmetic reward) | Dev product | **19** |
| Holiday limited skin bundle (sold until about 6 Jan) | Dev product | **149** |

Keep core progression earnable without paying. Server-wide boosts help the whole server, so paying players benefit others instead of being resented.

---

## 4. Title, icon, thumbnail and the holiday window

- **Title [Official]:**
  - Keep the name stable; frequent renames hurt findability.
  - Don't put version or update text in the name.
  - Use primary search terms in the description.
  - Avoid irrelevant keywords. Games that ignore these practices won't rank in search or qualify for homepage recommendations.
  - Metadata changes can take **up to 14 days** to repopulate in search and discovery.
  - Sources: [Descriptions](https://create.roblox.com/docs/production/publishing/descriptions), [Publishing](https://create.roblox.com/docs/production/publishing/publishing-experiences-and-places), [Discovery](https://create.roblox.com/docs/discovery), [DevForum research](https://devforum.roblox.com/t/my-current-research-on-the-roblox-algorithm/2707618)
- **Title [3rd-party]:** put searchable keywords at the front, since the title is weighted most and scanned left to right. [RoWatcher](https://rowatcher.com/news/why-roblox-game-titles-are-a-search-engine-not-a-brand), [rolearn SEO](https://rolearn.dev/guidance/roblox-game-seo-title-description-tags)
  - **Recommended:** **"Snowball Simulator: Crush & Grow"** or **"Giant Snowball Simulator"**, keyword-first. Note that "Snowball Simulator ☃️" already exists, so prefer a distinct but keyword-led name such as **"Mega Snowball Simulator"**. Avoid "Race". The title should not include "Christmas", so it survives after the holidays; put the holiday angle in the description and thumbnails.
  - Emojis: no source found either way. Many top games use one emoji (e.g. ☃️/❄️). Low risk, but keep it at the end of the title.
- **Icon [Official]:** square, at least 512×512, conveys theme, tone and genre, and must stay readable at small sizes. Must pass moderation, so allow lead time. [Experience icons](https://create.roblox.com/docs/production/publishing/experience-icons)
  - **Recommended:** a huge snowball filling about 70% of the frame, with a tiny avatar pushing it and a squashed prop. Bright saturated sky blue against white, with a heavy outline. No text, or at most one big number such as "1,000,000".
- **Thumbnails [Official]:** 16:9 at 1920×1080. Several thumbnails cycle on the detail page, and alt text is supported. Roblox staff say to test more thumbnails and wait at least 7 days between personalization changes. [Thumbnails](https://create.roblox.com/docs/production/publishing/thumbnails), [Promotional thumbnails](https://create.roblox.com/docs/production/promotion/promotional-thumbnails), [DevForum staff tips](https://devforum.roblox.com/t/5-tips-from-roblox-staff-to-get-the-most-out-of-thumbnail-personalization/3471689)
  - **Recommended:** 3–4 thumbnails, each showing one idea:
    1. Size contrast: a giant ball crushing a house.
    2. The server-wide Giant Snowman event.
    3. Zones: ice cave, frozen city.
    4. A holiday variant with festive lights, swapped out around 2 Jan.
- **Holiday window [Rec, based on the event calendar above]:** major games run events from about 11 Dec to about 8 Jan. School break (about 19 Dec – 4 Jan in the US) is when demand peaks. Publish **before about 19 Dec**, with a "Winter Event ends Jan 6" countdown, codes tied to like/favourite milestones, and a planned **Jan 6–10 post-holiday update** so the game is still relevant after the season.

---

## 5. Three concrete tweaks to the concept **[Rec]**

1. **Make the Giant Snowman the social hook and a reason to come back each day.**
   - Every sell deposits a share of the snow into a shared server Snowman.
   - At 100% it "comes alive": a 3-minute server-wide 3x boost and a loot rain.
   - A **global** (cross-server, via MemoryStore) daily snowman tier unlocks free rewards for everyone who contributed that day.
   - Why: this targets play days and D7, and adds co-op with friends (a D7 driver) without forcing PvP.
2. **Keep player-crushing opt-in so newcomers don't bounce.**
   - Players can only absorb a ball **at least 1.5× smaller**, and only in **"Avalanche Zones"**. Spawn and zone 1 are safe areas.
   - A crushed player keeps their coins and 70% of their snow, and gets a 10-second "revenge" speed boost.
   - Why: first-play bounce is a negative discovery signal, and being flattened in minute one by a whale's ball is a classic simulator churn cause. This keeps the "steal" tension that is trending.
3. **Theme it "Winter" and treat "Christmas" as a removable layer, with a weekly reset.**
   - Base world: ice, glaciers and a snow city. The Christmas skins, lights and limited items are an event layer that ends on 6 Jan, which also creates a deadline that drives purchases.
   - Add **weekly leaderboards** and rotating **"Snowball of the Week" prop sets** so the game survives past January.
   - This differentiates us from Grow Snowball Race (a seasonal race game) and avoids the January drop.

---

### Data gaps
- No verified genre D1/D7 benchmarks were found.
- No authoritative concurrent-player numbers for Grow Snowball Race were found.
- Several third-party pages could not be opened directly in this sandbox (DNS blocked), so those figures come from search summaries. Check them on Rolimons or Rotrends before final pricing.
