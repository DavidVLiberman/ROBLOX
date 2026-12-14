# Weekly review

Owner: `agency-director` with `analyst`. Trigger phrase: **"Run the agency weekly review."** Run on Sundays, plus the kit's checkpoints **Wed Dec 23, Wed Dec 30, Sat Jan 2**. Claude follows these steps in order and ends with the report in step 8.

---

## Step 1. Load the data
- [ ] Read `agency/tracker.csv`. Drop any row whose `notes` contains `EXAMPLE`.
- [ ] This week = the last 7 dated rows; last week = the 7 before. If fewer than 3 rows exist, say "not enough data yet" and only do steps 5–7.
- [ ] Missing cells = unknown, not 0. List which metrics are missing and ask the user for them (especially **play-through rate** and **first-play bounce** from Creator Dashboard → Analytics; the user can paste them into `notes` as `ptr=12; bounce=48`).
- [ ] Also read `agency/post-queue.md` (what was posted), the `notes` column (ads, events, updates) and `src/shared/Config.luau` → `src/server/Codes.luau` (which codes are live).

## Step 2. Week-over-week table
For each metric: this week, last week, change %. Use **sum** for flow metrics and **last value** (or average) for level metrics.

| Metric | How | Flag if |
|---|---|---|
| Total clip views (TikTok + YT Shorts + Moments) | sum | down > 20% |
| X impressions | sum | down > 30% |
| Followers total, Discord members, favorites | last value; show net gain | net gain ≤ 0 |
| Game visits | sum of daily values (or last minus first if cumulative) | down > 20% |
| CCU peak | max | — |
| D1 retention % | average | **< 15%** (see step 4) |
| Avg session min | average | < 12 |
| Likes ratio % | last value | < 85% |
| Robux earned | sum | watch only |
| Share Link joins, each channel | sum | best channel; any channel at 0 for 7 days |

Joins per 1,000 views by channel = joins ÷ views × 1000. This says which platform's audience actually plays.

## Step 3. Rank clips
- [ ] Each row's `clip_posted` is one clip/hook. Rank by **best_clip_3s_hold_pct** first, then by total views across platforms.
- [ ] Tag each clip by format: growth time-lapse, smash compilation, PvP POV, will-it-smash, progression/coins, zones, codes, Snowman event, ASMR, rebirth, tips, teaser (kit section 5 clips 1–12).
- [ ] Mark any hook with **> 60% 3 s hold** as a winner.

## Step 4. Decision rules

| Rule | Action |
|---|---|
| **Keep the top 2 hooks** | Next week, post a new-footage variant of each (new first 1.5 s, same structure). |
| **Cut losers** | Any format in the bottom third for **3 posts in a row** is dropped for 2 weeks. |
| **First 15 clips** | Treat as hook tests. Don't cut a format on fewer than 3 posts. |
| **Views up, joins flat** | The clip isn't showing the core loop or the CTA. Add "Search Snowball Smash" + code on screen earlier; check the bio link is the right Share Link. |
| **Joins up, D1 < 15%** | **Fix the game before marketing harder.** Pause new ad spend. Run the D1 checklist below. |
| **High first-play bounce / low play-through** | Test a new thumbnail (add a variant, keep the best performer in the test, don't restart daily). Make sure thumbnails and clips show real gameplay. |
| **Avg session < 12 min** | Check the gap to Pine Forest (500 coins) and the first upgrades; check playtime gifts are visible. |
| **Likes ratio < 85%** | Read the newest `#bug-reports` and comments; fix the top complaint and say so in the update log. |
| **One channel has ≥ 50% of joins** | Shift the next week's extra effort (video replies, second daily post) to that channel. |
| **Ads running** | Apply the kill rule in [outreach.md](outreach.md) section 5. |

**D1 < 15% checklist (likely in-game causes and where to look)**

| Likely cause | Check | File |
|---|---|---|
| First sell takes too long (should be under ~60 s) | `BaseRollRate`, `MinRollSpeed`, `BaseCapacity` | `src/shared/Config.luau` |
| Tutorial hint unclear or stuck | Tutorial stages 0–3 hint text and the sell-pad arrow | `src/client/UI.luau` (hint block "Hints / tutorial", "Tutorial arrow") |
| Tutorial stage doesn't advance | `data.Tutorial` set at 10 snow (→1) and on first sell (→2) | `src/server/Gameplay.luau` |
| First upgrades feel too pricey | `Config.Upgrades` `BaseCost` / `Growth` | `src/shared/Config.luau` |
| Pine Forest gate too far (500 coins) | `Config.Zones[2].Cost` | `src/shared/Config.luau` |
| No reason to come back tomorrow | Daily streak rewards and cooldown | `Config.Daily`, `src/server/Shop.luau` |
| Early session feels empty | `Config.PlaytimeGifts` timings (5/10/15/25/40 min) | `src/shared/Config.luau` |
| PvP squashing new players | PvP is only Glacier/Summit; check `Config.PvP.SizeRatio`, `VictimCooldown` | `src/shared/Config.luau` |
| Snowman event never fires in small servers | `Config.Snowman.BaseGoal`, `GoalPerPlayer` | `src/shared/Config.luau`, `src/server/Event.luau` |
| Lag / data loss on mobile | Ask the user to test on phone; check DataStore errors | `src/server/Data.luau` |

Propose at most 2 changes per week, with the exact numbers, and ask the user to approve before editing game code.

## Step 5. Pick the next code (milestone ladder)
Read live codes in `src/server/Codes.luau` and current likes/favorites/visits. Drop the **first** code in this ladder whose trigger has been hit and that hasn't been announced:

| Order | Trigger | Code |
|---|---|---|
| 1 | Launch | `RELEASE` |
| 2 | Dec 24 holiday update | `SNOWDAY` |
| 3 | Dec 25 / backup when a milestone stalls > 5 days | `MERRYSMASH` |
| 4 | 1,000 likes | `1KLIKES` |
| 5 | First server wakes the Giant Snowman | `SNOWMANAWAKE` |
| 6 | 500 favorites | `500FAVS` |
| 7 | 10,000 visits | `10KVISITS` |
| 8 | Dec 31 | `NEWYEAR2027` |
| 9+ | Each update after Jan 2 | New code: Claude adds it to `src/server/Codes.luau` (e.g. `UPDATE3`, `5KLIKES`, `GLACIERFROST`) |

- [ ] Retire codes older than 7–10 days (Claude deletes them from `src/server/Codes.luau`, rebuilds; user republishes).
- [ ] Update the `#codes` pin, the X pin and the game description CODES line (kit section 8).
- [ ] Use the ready-to-paste post in [community.md](community.md) section 2.
- [ ] Never tie a code to an individual like/favorite.

## Step 6. Rewrite the next 7 days in `post-queue.md`
- [ ] Keep the existing format of [post-queue.md](post-queue.md). Replace only the next 7 days.
- [ ] Mix: 2–3 variants of the top 2 hooks, 1 code clip (Clip 7 re-cut) if a code drops, 1 event/Snowman clip, 1 new test format. No cut formats.
- [ ] Each item: date, time (main clip 2–4 PM ET, second clip ~7 PM ET), clip #/hook, on-screen text, caption, 3–5 hashtags, CTA with the current code, which Share Link.
- [ ] Add the matching X post and Discord post for each day.
- [ ] Note any footage that needs a Studio shot (link the prompt in [studio-prompts.md](studio-prompts.md)).

## Step 7. Cadence check
| Period | Clips | Game updates | Codes |
|---|---|---|---|
| Dec 19 – Jan 2 | 1 a day (2 on launch day and Sun Dec 20) | Small update logs every 2–4 days | Ladder above |
| **After Jan 2** | **3 clips a week** (e.g. Tue, Thu, Sat, 3–4 PM ET; school is back) | **One update every 1–2 weeks** | **One new code with each update** (Claude adds it to `src/server/Codes.luau`) |

After Jan 2: weekly review stays on Sundays; ads only continue if the kill rule passed; keep creator outreach to 3–5 new creators per update.

## Step 8. Report (paste back to the user, keep it short)
```
📊 SNOWBALL SMASH WEEKLY REVIEW — week of [Mon DD]

Headline: [one sentence: better/worse and why]

Numbers (this week vs last):
- Clip views: [n] ([+/-x%])   - Visits: [n] ([+/-x%])
- D1: [x%]   - Session: [x] min   - Likes ratio: [x%]
- Followers +[n]   - Discord +[n]   - Favorites +[n]
- Best channel by joins: [channel] ([n] joins, [n] per 1K views)

Top hooks: 1) [clip] [hold%] [views]  2) [clip] [hold%] [views]
Cut: [formats] (3 weak posts in a row)

Game health: [OK / D1 below 15%: proposed fixes 1) … 2) …]
Thumbnail: [keep / test new variant: …]
Ads: [not started / running: $/play, keep or kill]

Next code: [CODE] when [trigger]. Retire: [codes].
Next 7 days: written to post-queue.md ([n] clips, [n] X posts).
Need from you: [missing metrics, approvals, footage to record]
```
