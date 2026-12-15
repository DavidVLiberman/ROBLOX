# Snowball Smash Social Agency

This folder is the agency that runs marketing for Snowball Smash. The strategy, research and full scripts live in [`../docs/social-media-kit.md`](../docs/social-media-kit.md). This folder turns that kit into a routine you can follow each day.

## The team

The social-media coordinator in the `snowball-quality` swarm uses the `snowball-agency` memory namespace. The table lists the editorial roles.

| Role | Ruflo agent | What it does | Where its work lives |
|---|---|---|---|
| Director | `agency-director` | Sets the weekly plan, picks the winning hooks, decides which code drops next | [weekly-review.md](weekly-review.md) |
| Content producer | `content-producer` | Writes each clip: hook, shot list, caption, hashtags | [post-queue.md](post-queue.md), [shot-list.md](shot-list.md) |
| Studio camera crew | `studio-capture` | The Claude on your Mac, using the Roblox_Studio tools: sets up shots, giant-ball footage, in-engine thumbnails | [studio-prompts.md](studio-prompts.md) |
| Community manager | `community-manager` | Discord, comment replies, code announcements, moderation | [community.md](community.md) |
| Video format and hashtags | `content-producer` | The Capy Crew-style mascot video format, plus the hashtag rules | [capy-format.md](capy-format.md) |
| Growth and outreach | `growth-outreach` | Share Links, creator DMs, the $5/day ad test | [outreach.md](outreach.md) |
| Analyst | `analyst` | Logs numbers every day and flags what's working | [tracker.csv](tracker.csv) |

## Daily routine

1. Check the [owner checklist](launch-checklist.md) and [audience gate](post-queue.md) before using any caption. Keep unpublished work labeled as drafts.
2. Record real gameplay in a local Studio session. Review the exact clip with the owner. Follow the Higgsfield handoff in the queue for each authorized TikTok draft. The owner confirms each post individually.
3. Use [community.md](community.md) for reply drafts. Record verified results in [tracker.csv](tracker.csv) and save three new shot ideas.

## Weekly loop (Sundays)

Tell the Claude on your Mac (or this chat): **"Run the agency weekly review."** It follows [weekly-review.md](weekly-review.md):

1. It reads `tracker.csv`.
2. It keeps the 2 best hooks, cuts the formats that are losing, and writes next week's [post-queue.md](post-queue.md).
3. It decides the next code and records it.

## Launch timeline

| When | What | Checklist |
|---|---|---|
| Mon Dec 14 – Fri Dec 18 | Pre-launch: handles, Discord, footage, thumbnails, owner-led release and eligibility checks | [launch-checklist.md](launch-checklist.md) |
| **Sat Dec 19, 12 PM ET** | Launch or preview depending on access | [post-queue.md](post-queue.md) |
| Dec 20 – Jan 2 | Daily posting, holiday events, creator outreach, small ad test | [post-queue.md](post-queue.md), [outreach.md](outreach.md) |
| After Jan 2 | 3 clips a week, one update every 1–2 weeks, a new code with each update | [weekly-review.md](weekly-review.md) |
