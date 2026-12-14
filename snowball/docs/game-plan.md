# Snowball Smash Simulator: Game Plan

*Built by a Ruflo swarm (hierarchical topology): market-research and social-media researcher agents, a Luau
gameplay coder and a QA tester agent. Their findings are in Ruflo memory under the namespace `snowball` and in this folder.*

## 1. Why this game

| Research finding | Where it comes from | What we did |
|---|---|---|
| Simulators and incremental games dominate new hits and fast risers on Roblox (Steal a Brainrot, Grow a Garden, Pull An Egg, +1 per second games) | `research-market.md` §1, trackers | Built a simple, readable simulator loop: roll → sell → upgrade → unlock → rebirth |
| Winter break (Dec 19 – Jan 6) is Roblox's biggest traffic window, and big games run holiday events | `research-market.md` §4 | Winter theme, holiday codes, ship before Dec 19 |
| Roblox's recommendations reward play-through rate, keeping first-time players from leaving, and how many days and how long people play (D1, D2–7, D8–28) | Roblox creator docs (`research-market.md` §2) | First sell in 30 s, first upgrade in 30 s, a tutorial arrow, daily streak, playtime gifts |
| Viral clips are "satisfying" moments with a hook in the first 1.5 s: things getting huge, things getting destroyed | `social-media-kit.md` §5 | Size-scaling balls with smash explosions, camera shake and huge balls flattening cabins and planes, so every session produces clippable moments |
| Closest rivals: *Grow Snowball Race* (a linear race) and *Snowball Simulator* (throwing) | `research-market.md` §1 | Set apart by an open world, smashing, size-gated props, a co-op Giant Snowman and opt-in PvP |
| Getting flattened in your first minute makes new players quit | `research-market.md` §5 | PvP only in zones 4–5, needs a 1.5× size gap, you keep 70% of your snow, plus a 4 s shield |

The YouTube videos you linked couldn't be opened from this cloud session (youtube.com is blocked here).
If you paste their titles or transcripts, the plan can fold in anything specific from them.

## 2. Core loop

```
Walk → ball grows ──► ball full ──► SELL pad ──► coins ──► upgrades / next zone
   ▲                                                          │
   └──── smash props (instant snow), PvP in late zones ◄──────┘
                         every sell fills the Giant Snowman ──► server-wide ×3 Blizzard
coins ≥ rebirth cost ──► REBIRTH (+50% snow forever, new skins) ──► replay zones faster
```

## 3. Content shipped in v1

- 5 zones with their own looks: Meadow, Pine Forest, Frozen Lake (giant ice rink), Glacier Peaks (ice spikes,
  crystals, igloos), Blizzard Summit (aurora sky, ski lift, radio tower, frozen yeti, observatory).
- About 160 smashable props in 33 kinds, with requirements from 5 to 300M snow.
- A hub village: Christmas tree plaza, the Giant Snowman, the Snow Factory sell building, a global leaderboard, houses and lamps.
- 7 ball skins, 3 upgrades, rebirths, a 7-day streak, 5 playtime gifts, 8 codes, 5 game passes, 7 developer products.
- Full mobile-scaled UI, a tutorial arrow to the nearest sell pad, toasts, floating numbers, snowfall (heavier
  during a blizzard), smash explosions, camera shake and confetti.

## 4. Launch timeline

| Date | Task |
|---|---|
| **Dec 14–16** | Open `SnowballSmash.rbxl`, playtest, publish **private**, create passes and products, paste IDs, record footage |
| **Dec 16–18** | Teaser clips (social kit, clips 1, 2 and 12), set up Discord, make the icon and thumbnails |
| **Dec 19 (Sat)** | Go **public**, post the `RELEASE` code, post the launch clip on TikTok, Shorts and X |
| Dec 19 – Jan 2 | One clip a day, milestone codes, watch D1 retention in Creator Analytics |
| Dec 28 – Jan 6 | Small Sponsored-Experience ad test ($5/day) **only if D1 retention is ≥ 15–20%** |
| Jan 6–10 | Post-holiday update: new zone or prop rotation, swap the holiday layer for winter |

## 5. Ideas for the next updates (already sorted by impact)

1. **Pets/companions** that boost snow (the biggest simulator monetizer, missing from v1 on purpose to keep it simple).
2. **Weekly-resetting leaderboard** and a "biggest snowball this server" crown.
3. **Zone 6**, for example "Aurora Ice Caves", plus new top-tier props after players reach rebirth 5.
4. **A Giant Snowman counter shared by every server**, with rewards for everyone who helped (this needs MessagingService).
5. **Trails and hats** as code and streak rewards.

## 6. What only you can do

- Publish from Studio under your Roblox account and make passes and products (they cost nothing to create, but
  Roblox ties them to your account).
- Record gameplay in Studio for clips: the social kit has a shot list.
- Create the social accounts (TikTok, YouTube, X, Discord). Claude can draft every post, but logging in and
  posting needs your accounts.
