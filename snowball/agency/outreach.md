# Outreach: Share Links, creators, ads

Owner: `growth-outreach`. Source: kit sections 0.5 (Share Links), 3 (timeline), 10 (creators), 11 (ads). Creator outreach and ads both start **Mon Dec 28**.

---

## 1. Share Links

Make them Thu Dec 17: Creator Dashboard → Creations → Snowball Smash → **Share Links** → Create. One per channel, one per creator. Results show on the **Acquisition** page. Log joins daily in [tracker.csv](tracker.csv).

| Channel | Link | Where it's used |
|---|---|---|
| TikTok | `[SHARELINK_TIKTOK]` | TikTok bio link slot; TikTok captions say "link in bio" |
| YouTube | `[SHARELINK_YT]` | Shorts description line 1, channel About + banner link |
| X | `[SHARELINK_X]` | X bio, launch post (X #4), code posts, NYE post (X #10) |
| Discord | `[SHARELINK_DISCORD]` | `#welcome`, every code post in [community.md](community.md) |
| Roblox Moments / Group | `[SHARELINK_GROUP]` | Roblox Group shout, Group description |
| Instagram | `[SHARELINK_IG]` | IG bio (only if the account is active) |
| Ads | `[SHARELINK_ADS]` | Not used inside the ad itself; keep for comparing ad cohorts if Ads Manager supports it |
| Creator: [name] | `[SHARELINK_CREATOR_1]` | Given only to that creator (add one row per creator) |

Rule: never reuse a link across channels, or the numbers can't be compared.

---

## 2. Finding 10–20 micro creators (1K–50K followers)

**Who fits:** posts Roblox simulator, codes or "new game" content; posted in the last 14 days; clean, kid-safe channel; 1K–50K followers; real comments (not bot-like). **Skip** anyone whose content is mean, edgy, uses "free Robux" bait, or who looks under 13. Contact only through public business options (YouTube About email, TikTok/X business DM, creator Discord ticket). Never move to private chat apps.

**Search terms**

| Platform | Search | Filter |
|---|---|---|
| TikTok | `roblox simulator`, `new roblox game`, `roblox codes`, `roblox simulator codes`, `underrated roblox games`, `roblox winter`, `#robloxsimulator`, `#robloxcodes` | Videos tab, sort by "This week"; check follower count on profile |
| YouTube | `new roblox simulator`, `roblox simulator codes december 2026`, `all codes roblox simulator`, `underrated roblox games 2026`, `roblox christmas games 2026` | Upload date: This week; Type: Video and Shorts |
| X | `roblox codes`, `new roblox game`, `#RobloxDev` creators who post videos | Latest tab |

Shortlist 20, contact the best 10 on Dec 28, the next 5–10 on Dec 30 if replies are slow.

**Tracking table** (copy a row per creator)

| Creator | Platform | Followers | Contacted date | Reply | Creator code | Share link | Joins |
|---|---|---|---|---|---|---|---|
| [@handle] | TikTok | [12K] | [2026-12-28] | [none / yes / no] | [HANDLE] | [SHARELINK_CREATOR_1] | [0] |
| | | | | | | | |
| | | | | | | | |

---

## 3. DM templates

**A. First contact (Dec 28)**
```
Hi [name]! I'm the developer of Snowball Smash, a new Roblox game: roll a snowball to mountain size, flatten everything, and wake a server-wide Giant Snowman ☃️

I really liked your [video title] and think your viewers would have fun with it. Here's a code made just for your audience: [CREATORCODE] (bonus coins + 2× snow), plus a link so I can see how many of your viewers join: [SHARELINK].

You'll also get an early look at the next zone before anyone else. No strings attached, and no need to post if it's not your thing. Thanks for reading! ❄️
```

**B. Follow-up (4 days later, once only)**
```
Hi [name], just bumping this in case it got buried 🙂 Your code [CREATORCODE] is live in Snowball Smash whenever you want it. Happy New Year either way! ❄️
```

**C. Thank-you + repost (after they post)**
```
Thank you so much for the video, [name]! 🙌 We reposted it on our TikTok/X and gave you a shoutout in our Discord. Your code [CREATORCODE] is staying live for another week. Want an early look at the next zone when it's ready?
```

If they ask for money: "We're a tiny team with no sponsorship budget right now, but we'd love to keep in touch for later." If any payment ever happens, they must label the post as sponsored (#ad / platform's paid-partnership toggle).

---

## 4. Creator code plan

- One code per creator, named after them (uppercase, letters/numbers only, ≤ 30 chars), e.g. `SNOWYBLOX`.
- Reward: `Coins = 6, BoostMinutes = 15` (a bit better than `RELEASE`, below `MERRYSMASH`). Same for every creator.
- Lives 14 days from the creator's post, then retired.
- Creator codes must be added to `src/server/Codes.luau` by Claude, rebuilt and republished **before** the DM goes out.

**Prompt to give Claude (add):**
```
Add creator codes to snowball/src/shared/Config.luau in src/server/Codes.luau:
  ["CREATORCODE1"] = { Coins = 6, BoostMinutes = 15 },
  ["CREATORCODE2"] = { Coins = 6, BoostMinutes = 15 },
Keys must be UPPERCASE (redeem uppercases input). Don't change any other code. Rebuild, then tell me it's ready to publish. Also add each code to the creator tracking table in agency/outreach.md.
```

**Prompt to give Claude (retire):**
```
Remove these creator codes from src/server/Codes.luau in snowball/src/shared/Config.luau: [CODE1, CODE2]. Rebuild, then tell me it's ready to publish.
```

Never tie a creator code to likes, favorites or follows. Never give creators Robux or items for promoting the game without disclosure.

---

## 5. $5/day Roblox Ads Manager test

Setup: Ads Manager (13+ account, verified email) → **Sponsored Experience** → goal **Maximize Plays** → broad 13+ targeting, all devices → **$5/day**. Creative A = best organic thumbnail by play-through rate, creative B = second best. Converting Robux to ad credits can't be undone; check current minimums in Ads Manager before starting.

| Item | Rule |
|---|---|
| **Run window** | Dec 28 – Jan 6 (10 days, $50) |
| **Reserve** | $20–$50, only if the test is profitable |
| **Start only if** | Organic D1 retention ≥ 15–20% **and** first-play bounce looks acceptable. If not, fix the game first (see [weekly-review.md](weekly-review.md)). |
| **Judge on** | Cost per play and ad-cohort D1. Not on RFY: ad players don't count toward recommendation signals. |
| **Kill rule (day 5)** | Pause if cost per play > **2× the median of days 1–3**, **or** ad-cohort D1 < **half of organic D1**. |
| **Extend** | If neither kill condition hits by Dec 30 review, keep running; consider the reserve for the Jan 9–10 weekend. |
| **Log** | Daily spend, plays, cost per play in the `notes` column of [tracker.csv](tracker.csv) (`ads: $5, 120 plays, $0.04/play`). |

---

## 6. What not to do

- ❌ Buy followers, likes, views, visits or favorites. No bots, no follow-for-follow, no engagement pods.
- ❌ Reward anyone for liking, favoriting, following or sharing. Codes are public milestones for everyone.
- ❌ Misleading ads or thumbnails: only show things that are really in the game. No fake player counts, no fake "giveaways", no copyrighted characters or music.
- ❌ Undisclosed sponsorships: anything paid or gifted must be labeled #ad / sponsored.
- ❌ DM players or anyone who looks under 13; never ask creators for age, address or personal socials.
- ❌ Mention or trash other games by name.
- ❌ Spam other Discords, comment sections or Roblox groups with links.
- ❌ Run ads before D1 retention is healthy.
