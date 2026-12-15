# Snowball Smash Social Agency

This folder is the agency that runs marketing for Snowball Smash. The strategy, research and full scripts live in [`../docs/social-media-kit.md`](../docs/social-media-kit.md). This folder turns that kit into a routine you can follow each day.

## The team

The team is set up as a Ruflo swarm called `snowball-agency`, with shared memory in the namespace `snowball-agency`.

| Role | Ruflo agent | What it does | Where its work lives |
|---|---|---|---|
| Director | `agency-director` | Sets the weekly plan, picks the winning hooks, decides which code drops next | [weekly-review.md](weekly-review.md) |
| Content producer | `content-producer` | Writes each clip: hook, shot list, caption, hashtags | [post-queue.md](post-queue.md), [shot-list.md](shot-list.md) |
| Studio camera crew | `studio-capture` | The Claude on your Mac, using the Roblox_Studio tools: sets up shots, giant-ball footage, in-engine thumbnails | [studio-prompts.md](studio-prompts.md) |
| Community manager | `community-manager` | Discord, comment replies, code announcements, moderation | [community.md](community.md) |
| Video format and hashtags | `content-producer` | The Capy Crew-style mascot video format, plus the hashtag rules | [capy-format.md](capy-format.md) |
| Growth and outreach | `growth-outreach` | Share Links, creator DMs, the $5/day ad test | [outreach.md](outreach.md) |
| Analyst | `analyst` | Logs numbers every day and flags what's working | [tracker.csv](tracker.csv) |

## What you do and what Claude does

Claude can't log in to TikTok, YouTube, X or Discord for you, and can't post or reply there. The agency is built so your part is about **20 minutes a day**:

| You (about 20 min a day) | Claude (on your Mac or here) |
|---|---|
| Record clips: Claude sets up each shot, you press record | Writes every caption, title, hashtag set and reply |
| Post the queued clip with its caption | Sets up Studio shots and thumbnail renders |
| Paste the day's numbers into `tracker.csv` (or tell Claude) | Reads `tracker.csv` and rewrites next week's queue around the winners |
| Approve code drops | Adds or retires codes in `src/server/Codes.luau`, rebuilds and pushes |

## Daily routine (20 minutes)

> Every post is a draft until you approve it: Claude prepares the TikTok upload, and you confirm each post yourself. Before Kids and Select eligibility, use the preview-only rules at the top of [post-queue.md](post-queue.md).

1. **Post** today's item from [post-queue.md](post-queue.md): TikTok, then YouTube Shorts, then Roblox Moments, then X.
2. **Reply** to the top 10 comments using [community.md](community.md). Make one video reply to the best comment.
3. **Log** yesterday's numbers in [tracker.csv](tracker.csv).
4. **Bank** three new clip ideas from playing: funny fails, giant smashes, close escapes.

## Weekly loop (Sundays)

Tell the Claude on your Mac (or this chat): **"Run the agency weekly review."** It follows [weekly-review.md](weekly-review.md):

1. It reads `tracker.csv`.
2. It keeps the 2 best hooks, cuts the formats that are losing, and writes next week's [post-queue.md](post-queue.md).
3. It decides the next code and records it.

## Launch timeline

| When | What | Checklist |
|---|---|---|
| Mon Dec 14 – Fri Dec 18 | Pre-launch: handles, Discord, footage, thumbnails, publish privately | [launch-checklist.md](launch-checklist.md) |
| **Sat Dec 19, 12 PM ET** | Launch: `RELEASE` code, 2 clips | [post-queue.md](post-queue.md) |
| Dec 20 – Jan 2 | Daily posting, holiday events, creator outreach, small ad test | [post-queue.md](post-queue.md), [outreach.md](outreach.md) |
| After Jan 2 | 3 clips a week, one update every 1–2 weeks, a new code with each update | [weekly-review.md](weekly-review.md) |
