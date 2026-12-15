# Research v2: how new Roblox games actually grow (Dec 2026)

*Prepared Tue Dec 15, 2026 by the `genre-researcher` and `growth-outreach` agents, four days before launch. This builds on [research-market.md](research-market.md), [social-media-kit.md](social-media-kit.md), [../agency/capy-format.md](../agency/capy-format.md) and [../agency/post-queue.md](../agency/post-queue.md), and doesn't repeat them. Tags: **[Official]** = Roblox docs or Roblox staff posts; **[Live data]** = pulled today from Roblox's public APIs; **[Dev report]** = one developer's account on the DevForum; **[Creator claim]** = self-reported by a YouTuber or blogger (unverified); **[Opinion]** = third-party commentary. Section 8 covers what I couldn't access.*

---

## 0. The short version (read this first)

1. **🚨 Launch blocker: a brand-new game can't reach under-16 players until it passes "Roblox Kids and Select" evaluation.** Until then it's playable only by **age-checked users aged 16+**. To get through it you need: an ID-verified creator with 2FA, a Minimal/Mild content rating, **a refundable 1,000 Robux publishing fee** (or 2+ months of Plus/Premium), and then **100 unique plays from "highly engaged" age-checked players within 60 days**. A highly engaged player has made a Roblox purchase in the last 60 days. The alternative is a **refundable 50,000 Robux expedited review**, which takes up to 48 hours. Our TikTok audience is mostly under 16. If we aren't eligible on Sat Dec 19, most viewers who search "Snowball Smash" can't play it. None of our docs mention this. **Check Creator Hub → your game → Audience → Reach today.** [Official] [S1][S2][S3]
2. **Upload a real gameplay video to the game page** (Creator Hub → Place settings → **Videos** tab). Since July 29, 2026, these videos autoplay on the Recommended For You (RFY) row. Roblox says videos gave **up to +39% playtime from RFY**. The rules: real current gameplay only, with no voiceover, no music with lyrics, no promo text and no cinematic trailer. [Official] [S6]
3. **Your first 16:9 thumbnail is your search result.** Since March 2026, Search shows the first 16:9 thumbnail, not the icon. The icon still shows on Charts and Continue. Put the clearest gameplay thumbnail first. [Official] [S7]
4. **"Search SNOWBALL SMASH on Roblox" is the right CTA, and it pays.** Under Creator Rewards, a new or returning user who reaches the game by **searching its name or opening a direct link**, then plays 10+ minutes, earns us **35% of their first $100 of Robux purchases** in their first 2 months. This needs an average of 100 DAU during the 60-day hold and a Tipalti registration. [Official] [S8]
5. **Social features are ranking signals.** "Intentional co-play days per user" is an "Important" RFY signal. Roblox's Friend Referral System (`ReferredByPlayerId`) tracks and rewards invites, and co-play sessions run **1.9× longer** than solo ones. Our game has **no invite, referral, share or capture code** (I grepped `src/`). [Official] [S4][S9]
6. **The snowball theme is crowded and flopping.** Of the 40 Roblox search results for "snowball", **31 are recent games and 29 of those have ≤20 players right now**: "Roll a Snowball", "Roll Snowballs for Animals" ×10+, "Grow a Snowball" and so on. Hits this month are short, verb-led names with a clear twist ("Throw An Egg Into Space" at 56.6K CCU, "Chop a Tree and Grow an Egg" at 50K, "Grow Wings!" at 24K). Our distinct name, the **smash** hook and the server-wide Snowman are what set us apart. Lean on them in every frame. [Live data] [S20][S21]
7. **The "$1,000 in 7 days" Capy Crew story is unverified.** Both comments on the Higgsfield blog say the game and the TikTok don't exist, and I couldn't find "Capy Crew" in Roblox search. The blog gives **no TikTok handle**. Its *process* advice is still usable (sections 1 and 6). [Creator claim] [S11][S12]
8. **Hold paid ads.** Roblox says ads don't hurt RFY, and its 21-campaign study found a median +14% play sessions and +10% D7. Small developers on the DevForum report the opposite pattern: worse playtime and lost Home recommendations while ads ran, plus bot-like or sanctioned-region traffic. The one exception is the **Ads Manager objective that targets highly engaged players for Kids and Select eligibility**, if we're stuck below the threshold. [Official + Dev report] [S5][S14][S15][S16]

---

## 1. The three YouTube videos and the Higgsfield blogs

YouTube showed this session a "Sign in to confirm you're not a bot" wall, so **I couldn't get transcripts or caption tracks for any of the three videos**. My retries were stopped. What's below comes from each page's title, description and chapters, read from the page data. For video 2 it also comes from the creator's own written guide.

### Video 1: `WdnUwPqpESM`, "Building a Viral Roblox Game with Claude Fable 5.2 [FULL PROCESS]"
- **Channel:** @LanceyPooAi · **48,350 views** · ~618 likes · published **Dec 10, 2026**. #roblox #claude #gamedev
- **How he built it:** He used Claude Fable 5.2 with Roblox Studio and **ForgeGUI**, an AI asset tool that also sponsors the video. He took the viral **Throw an Egg into Space** (live data today: **56,611 CCU, 67.4M visits, created Nov 10, 2026**) and reskinned it as "Throw a Knife into Space". Chapters: *The Prompt → First Playtest → The Original Game → Sending the Fixes → Version 2 → The Final Prompt → The Finished Game → Publishing*. The workflow: one prompt, play-test, **compare side by side with the original game and list everything it does better**, send those fixes back to Claude, repeat, then publish.
- **Marketing:** None shown. The description pushes ForgeGUI and a paid Skool community. I found no "Throw a Knife into Space" in Roblox search results, so I can't confirm its traffic.
- **Lesson for us:** The "compare against the hit and list every gap" loop is a good QA method. But Roblox explicitly ranks **non-unique games** lower in search and recommendations [Official, S4]. Cloning is the wrong move for us.

### Video 2: `fDZ8GX4aGzc`, "AI Built My Roblox Game in 2 Hours — It Made $1,000 in 7 Days"
- **Channel:** Sanji Nai-Chien (the same person as **@sanjii** on Higgsfield) · **413K views** · about Dec 11, 2026. *Note: capy-format.md gives a slightly different title. This is the title YouTube shows today.*
- His build and marketing guide is on Higgsfield [S11]. Highlights below.

**How he built Capy Crew** [Creator claim]
- **Tools:** Claude with the **Roblox Studio MCP** (Studio → Assistant → MCP Servers → "Enable Studio as MCP server", then Quick connect to Claude Desktop) and the **Higgsfield MCP connector**. He uploaded two skills, `roblox-game-builder.skill` and `roblox-tiktok.skill`. I couldn't download them (section 8). He used Higgsfield Plus ($39) and Claude Pro ($20).
- **Genre choice:** "Pick a game that already works." A collector simulator is four moves: units make a resource → you sell it → coins buy eggs → eggs hatch rarer units. "All the game needs on top is a character that stops a thumb mid-scroll."
- **Mascot:** He generated **4 concepts** on a clean studio background at 1:1, picked one, cleaned stray sparkles before the 3D step, and then **used it as the reference for every generation after**.
- **Three build passes, hitting Play after each:** (1) the world only, with parts named and grouped in folders; (2) the core loop with saved data; (3) progression (6 rarities, merge 3 → 1, rebirth balanced so the **first rebirth comes at about 10 minutes**). "One giant prompt is where the AI breaks things."
- **Debugging:** "Screenshot, circle, one sentence." He also says to **check for duplicate scripts first** when anything fires twice.
- **Art:** He made a GLB of the mascot with baked textures, and told Claude "do not overwrite or recolor the imported mesh". He built 6 rarity tiers from one mesh using materials, accessories and ParticleEmitters. Higgsfield made the icon (1:1), the thumbnail (16:9), 5 Daily Shop skins and a sound set.
- **Shop:** 2x Cash 199 R$, Auto-Collect 149, coin packs at 25/79/199, Luck Boost 49, Skip Rebirth 99, skins at 49 each with 3 of 5 shown per day. **A generous first 5 minutes:** you start with 25 coins, egg 1 costs 10 and egg 2 costs 15, so the second purchase is instant.

**How he marketed it** [Creator claim]
- **No ads on a cold game.** He cites another creator: **$6.24 of Roblox ads bought 83,000 impressions and zero active players the next day.**
- **Use an older TikTok account**, because "brand-new accounts can sit at zero views for their first uploads". He builds the name, avatar and bio from the mascot.
- **Research step:** he had Claude break down **three viral Roblox *story* TikToks from small accounts in the last 30 days**, shot by shot, into a checklist. The checklist he got:
  - **First frame: something moving straight at the camera.**
  - **No shot longer than 3 seconds.**
  - **Five beats: hook, rising action, conflict, comeback, payoff.**
- **"The story of the TikTok is the loop of the game."** Video 1 was **13 shots in 28 seconds**: Capy as the weakest player → a villain takes everything → one last egg hatches a 0.1% Secret → rebirth → first place on the server.
- **The bridge into the game:** the game name appears **in the caption, in the on-screen text, and in the pinned comment**. **Every TikTok gets its own code** (CAPY, ORANGE, SECRET), each with the same reward, **so he can tell which video brought players in**.
- **Cadence:** **48 hours between the first uploads.** The one number he watches is the **2-second hold rate**. "Don't judge the format by the first upload… it's mostly a coin flip."
- **Cost:** about **190 Higgsfield credits per 13-shot video at 480p, about 870 at 1080p.** "If an animation is rejected, resubmit unchanged first; 3 of my 4 went through on the second try."
- **Hashtags and TikTok handle:** **none given** in either blog, and his Higgsfield profile links no TikTok. The Higgsfield profile shows this blog at **9.2K views, 16 likes**. Both comments under it: *"fake theres no game or tiktok"* and *"This game and Tik Tok don't exist."*

**His "viral animated shorts" guide** [S12] is about a different, non-Roblox format: faceless 2D-in-3D explainers styled after @ricksclips3000. That's where the **paradox first line → escalation → "You see…" → twist** script formula comes from, delivered at four words a second with almost no hard cuts. capy-format.md mixed this formula into the Roblox TikTok structure. The Roblox-specific structure he actually used is **hook → rising action → conflict → comeback → payoff**.

### Video 3: `Ww89Ha9asqw`, "I Made a Viral Roblox Game From Scratch Using Claude AI (Step by Step Tutorial)"
- **Channel:** @yxii · **28,913 views** · ~243 likes · **Dec 9, 2026**. #roblox #claudeai #genshinimpact
- **How he built it:** He used Claude Pro or Max ("the free plan doesn't include Claude Code"; Max "so Claude can finish a whole phase without hitting the usage limit") with Claude Code and ForgeGUI (the sponsor) for 3D models, UI, icons and sounds placed straight into Studio. He connected Claude to Roblox Studio and used one **"master prompt"** that builds **phase by phase**. The game, "Astraverse", has a Genshin-style door loading screen, cutscenes, a 4-hero party, a 2-phase boss, and gacha with pity and 6 banners.
- **Marketing:** None for the game. The video gates the master prompt behind **"if this video hits 300 likes"**, which is engagement bait for the channel. I found no "Astraverse" game in Roblox search.

### What the three have in common
- **All three are sponsored** (ForgeGUI twice; the Higgsfield blog sits on the tool vendor's own site). All use "Viral" plus "Claude" in the title, and two cite dollar figures. **None shows player-side analytics.**
- These videos grow the **YouTuber's** channel with an audience that wants to *make* games. That's a different audience from the kids who *play* simulators. The same pattern shows in YouTube's related videos: "I tried making a VIRAL game in 24 Hours" (Noodley, 676K), "I Made a Roblox Game for $50,000" (1.6M), "ChatGPT vs Claude make Snipe For Animals" (56K, 5 days old) [Live data, from the watch-page related list]. **Takeaway:** a "we built a Roblox game with AI" devlog could bring *creator* attention and goodwill, but it isn't a player-acquisition channel. Keep it out of the launch queue.

---

## 2. Platform facts that change our plan [Official]

| Fact | Detail | Source |
|---|---|---|
| **Kids and Select gate** | Account tiers: **Kids** (5–8), **Select** (9–15, *or any self-declared age 9+ until age-checked*), **Roblox** (age-checked 16+). Reaching under-16 users requires an age-checked, ID-verified creator with 2FA, a Minimal/Mild/Moderate rating, the **1,000 R$ refundable fee** (refunded after the game holds 25 highly engaged players for 60 days) **or** 2+ months of Plus/Premium, and an evaluation. **Trial phase: the game is first available only to age-checked users 16+.** It becomes eligible after **100 unique plays by highly engaged age-checked users in a 60-day window**. Engagement is "evaluated hourly". Progress shows at Creator Hub → game → Publish Settings → **Manage Audience** (Audience → Reach). The **expedited review costs 50,000 R$** (refundable after 90 days if the game is in good standing), takes up to 48 hours, and is aimed at "a timed launch or running an off-platform campaign". *History: in June 2026 the entry bar was 500 highly engaged players and the expedited fee was 100,000 R$. Current docs say 100 plays and 50,000 R$.* | [S1][S2][S3] |
| **RFY signals** | Most important: **play-through rate, first-play bounce (<60 s and 61–180 s), play days per user (D1, D2–7, D8–28), playtime per user** (capped at 60 min per day). Important: **intentional co-play days** (joins, invites, private servers), qualified sessions, spend days, Robux per user. In March 2026 Roblox added a **"deep play-through rate"** signal. New games get early signals immediately, with no 28-day wait. "Retrieval requires only a very low minimum number of plays from any source", and there is **no penalty for a weak first test**: the algorithm re-tests daily. | [S4][S6] |
| **Custom thumbnail required** | A game with only the default thumbnail is **not eligible** for Home recommendations. Metadata that "leads with giveaways" (Robux or money) and metadata that doesn't match the game get reduced exposure. | [S4] |
| **Gameplay video on Home** | Autoplays on RFY (from Jul 29, 2026) and in Standout Games. Roblox reports up to **+39% playtime** from RFY and **+47% quality plays** in Standout tests. Upload it in Place settings → Videos. **Rejected if** it uses voiceover, narration, music with lyrics, promo text, cinematic or dramatized footage, or content that isn't in the game. | [S6] |
| **Search uses 16:9** | Search results show the **first 16:9 thumbnail**. Icons stay on Charts and Continue. | [S7] |
| **Share Links** | Unlimited experience links, each with analytics, plus optional **custom LaunchData** for in-game perks. Make one per channel. | [S10] |
| **LaunchData on mobile is flaky** | Roblox staff confirmed (Nov 21) that in-app ad entry points drop LaunchData. In one test only **14% of ad joins** carried it. A fix is rolling out "over the next two weeks". `games/start?placeId=…&launchData=…` links worked on mobile. **Don't rely on LaunchData alone for attribution. Use codes too.** | [S13] |
| **Creator Rewards** | Daily engagement: **5 R$** when an Active Spender plays 10+ minutes and we're among their first 3 games that day. Audience expansion: **35% of the first $100** spent by new or returning users who arrive via **name search or a direct link** and play 10+ minutes. Requires an average of 100 DAU during the 60-day hold. | [S8] |
| **Friend Referral System** | `Player:GetJoinData().ReferredByPlayerId` identifies the inviter. A Creator Hub banner shows the reward name and image, and players see a tooltip about the reward. Invitees who aren't logged in see a game preview. **Co-play sessions are 1.9× longer.** | [S9] |
| **Capture and share APIs** | `CaptureService`: `CaptureScreenshot`, `TakeScreenshotCaptureAsync`, `StartVideoCaptureAsync`/`StopVideoCapture`, **`PromptShareCapture(capture, launchData, …)`**. "Include preset moments where a capture is automatically taken for a user." `SocialService`: `PromptGameInvite`, `CanSendGameInviteAsync`, **`PromptLinkSharingAsync`** (platform share sheet with a generated link), `PromptRsvpToEventAsync`. Players had already made **240M+ video captures** and **930M screenshots** by Sept 2025. Roblox **Moments** (13+) turns captures into an in-app short-video feed with a Join button. | [S17][S18][S19] |
| **Events and updates** | Experience Events: up to 5 thumbnails, "Notify Me"/RSVP, then stream and push notifications at start, plus an Events section on the game page. Update announcements send a notification with a Join link to opted-in players. | [S22] |
| **Social links** | Since June 30, 2026, social links on game pages are visible **only to age-checked users 16+**. *(The kit already notes this.)* | [S3] |
| **Coming: Play on the Web** | Announced at RDC26 for late 2026: anyone who clicks a game's page URL can "start playing immediately in Chrome, with no app or install required". I couldn't confirm if it's live yet. If it is, YouTube and Discord links have no install friction. | [S23] |

---

## 3. How small developers actually got their first players (2025–2026)

| Evidence | What happened | Source |
|---|---|---|
| A solo developer gets 0 RFY impressions after 9 days | Replies: "totally normal… you must gain your first players externally". One developer reached Home recommendations **without ads**, through social posts and a community, "after a while". Another says it took "two weeks of consistent players". The original poster later posted a chart showing growth. | [Dev report] [S24] |
| "Sleep to Win" (2025) | Title of 3 words or fewer that says what the game is; mobile-first ("60–90% of players"); daily rewards and timed gifts; then **10,000 R$ of ads over 6 days**. Reported **100–300 CCU** and about **70K R$ at 72 hours**. | [Dev report] [S25] |
| Ads: three developers | "On three different games… **stopping ads doubled playtimes** and a week later allowed us to grow on Home Recs" ($4K spent). Another dev's second 150-credit run "dropped all my game stats and lost all my home recommendations". Another dev who paid the 50K expedited fee and then ~50K R$ in ads got **50% Russian traffic and 71% non-age-verified** players. | [Dev report] [S14][S15][S16] |
| Roblox's ad data | 21 incrementality studies: all brought incremental plays, with a **median +14% play sessions and +10% D7 retained users**. Two in three games that reinvested ≤4% of earnings in Earnings-objective ads got ROAS >100%. | [Official] [S5] |
| Creator spotlights | **Restaurant Tycoon 3**: "at least **two short-form videos per week** across Instagram, TikTok and YouTube Shorts" before release. **Dandy's World**: "she made **one promotional video**, which now has over 1M views", then word of mouth. **Fisch**: trailer amplified on X and YouTube, plus a Discord with moderator applications from day one. | [Official] [S26] |
| A plane-combat game with weekly social posts | It stuck at 1–6 visits a day. Feedback: the icon and thumbnails weren't readable, the description was a wall of text, and there was no mobile support. | [Dev report] [S27] |

**What actually drives visits for a new simulator:**
1. A concept you can read from the title (verb plus object).
2. An icon and thumbnail that show that verb.
3. A fast time-to-fun and generous first minutes, so bounce stays low.
4. Some external traffic: short-form video, friends, Discord.
5. Retention that holds, so RFY "expands".

Ads are a weak lever for a tiny budget, and some developers say they actively hurt.

---

## 4. What's trending right now (live, Tue Dec 15, 2026)

Roblox's own Top Trending, Up-and-Coming and Top Playing charts, with details from the games API [S20]. **Every simulator in this table was created in Oct–Nov 2026.**

| Game | CCU now | Created | Max players | Title pattern | Hook |
|---|---|---|---|---|---|
| Steal An Egg | 412,173 | Jul 25 | 7 | Verb + a + noun | steal, hatch pets, treadmill |
| Snipe For Animals | 165,082 | Nov 14 | 6 | Verb + For + noun | snipe animals into your pen |
| Throw An Egg Into Space | 56,611 | Nov 10 | 5 | Verb + noun + absurd goal | power meter throw → hatch pet |
| Chop a Tree and Grow an Egg [🎄] | 50,025 | Nov 4 | 8 | Two verbs + season tag | chop → feed egg → hatch; **gift to a friend** |
| Grow Wings! | 24,123 | Nov 7 | 8 | **Grow** + noun + "!" | "Start with tiny wings. Grow them HUGE!" |
| Clean a Pool!💦 | 22,369 | Nov 3 | 24 | Verb + noun | satisfying cleanup |
| Burn Every Pixel 🔥 | 9,721 | Nov 15 | 12 | Verb + scale | **destroy millions of pixels**, weather events, bosses |
| [UPD] Dig the Desert! | 5,425 | Nov 17 | 20 | Verb + place | dig, sell, bigger tools |
| Hammer Million Nails 🔩 | 5,221 | Nov 14 | 16 | Verb + huge number | incremental destruction with friends |

*Platform context: Simulation is the biggest genre by players right now, at about 1.5M CCU [S21, RoWatcher explorer]. RoWatcher's commentary says Dec 20–Jan 2 is "the most valuable CCU window of the year" and favours "three-word-or-fewer titles and sub-30-second time-to-fun" [Opinion, S21].*

**What their game pages look like** [Live data]
- **Titles:** short and verb-led, saying exactly what you do. A bracket tag for state or season goes at the front or the end ("[🎄]", "[UPD]", "[UPD 8]", "[RELEASE]", "[❄️]"). About half add one emoji.
- **Descriptions:** "Welcome to X!" (or a one-line hook), then a **"How to Play:"** list of 5–7 emoji one-liners (🥚 🐣 💰 ⬆️ 🏃 🥷 ✨), then "Supports Desktop, Console, Mobile, and Tablet". Throw An Egg lists **ACTIVE CODES** (`HOHOHO`, `40KLIKES`) right in the description.
- **Update cadence:** **every top-trending simulator was updated in the last 1–3 days** (Dec 12–15). Many advertise update numbers in the title ("[UPD 8] Build a Ball").
- **Server size:** most hit simulators run **5–8 players per server**. Small servers fill quickly when CCU is low, so nobody lands alone.
- **Icons** (contact sheet saved at `/tmp/claude-0/s/415262264311/scratchpad/research/icons_sheet.png`): bright, saturated, blue-sky or snow background; a **blocky Roblox avatar doing the verb** with the core object large; often **an arrow showing the transformation** (tree → egg, tiny → huge wings); **Santa hats and snow added for December** on 5 of 8; **no text** on 7 of 8. Burn Every Pixel is running an "⏳ SOON" teaser icon.

**The snowball niche** [Live data, S20]: Roblox search for "snowball" returns 40 games. **31 are recent (Oct–Dec 2026) and 29 of those have ≤20 players.** Examples: "Roll a Snowball" (several), "Roll Snowballs for Animals" (10+ clones), "Grow a Snowball", "Roll the Biggest Snowball", "Snowball.io", "Raise A Snowball". The old "Grow Snowball Race" has **1 player**. The best snow-themed newcomers are "[❄️] Roll A Tiny Army" (1,830), "Build a Snow House" (910) and "Shovel the Snow" (326). **Lesson:** "snowball" alone pulls no one, and copycat metadata gets ranked down [S4]. We win on the **smash spectacle** (it's the same appeal as Burn Every Pixel and Hammer Million Nails) and on the **distinct name and mascot**.

---

## 5. Short-form video: what the evidence says

I couldn't read TikTok (the tag pages return "Something went wrong" without a login) or YouTube Shorts analytics. These are the strongest signals I could verify:
- **Story equals game loop** (Sanji): the video's beats should be the moves the player will actually make. For us that's tiny → grow → get bullied or crushed → comeback → SMASH, or the Snowman wakes up [Creator claim, S11].
- **First frame:** something moving **at the camera**. **Every shot under 3 s.** Judge each video by its **2-second hold rate** [Creator claim, S11]. Our queue already uses a 0–1.5 s overlay and a 3-second-hold A/B rule, so add the 2-second number.
- **Real gameplay beats a trailer when it comes to keeping players.** Roblox **rejects** dramatized or cinematic videos for the in-app slot because mismatched expectations raise bounce, and bounce is a top RFY signal [Official, S6]. AI-animated mascot videos (the Flake format) can win reach, but every viewer who arrives expecting a cartoon and finds a blocky simulator is a bounce. **Test the Flake format with a tracking code before relying on it.**
- **Cadence:** Restaurant Tycoon 3 posted at least 2 short videos a week [Official spotlight, S26]. Sanji spaced his first uploads 48 hours apart on an *older* account. Our 1–2 a day is fine on volume. On a **brand-new account, expect the first few posts to get almost no views**, and don't kill a format after one post.
- **Creator clips drive the spikes:** RoWatcher attributes this week's biggest risers (RED MIST +687%, the "obby but you shrink every stage" game +261%) to creator clips and plain-language titles [Opinion, S21]. "Steal with Spider Arms" opened at 24K CCU, which RoWatcher guesses came from "someone made a TikTok" [Opinion]. That makes our micro-creator outreach list (kit §10) worth working this week.
- **Hashtags:** no new verifiable data. Keep the capy-format.md rules. Neither Sanji blog lists hashtags.

---

## 6. What to change in our plan (specific edits)

### `agency/launch-checklist.md` (new P0 items; the owner should add these)
- [ ] **Today (Tue Dec 15):** Creator Hub → game → **Audience → Reach / Manage Audience**. Confirm the creator account is ID-verified with 2FA, the questionnaire is done (Minimal/Mild), and the **1,000 R$ refundable fee is paid** (or Plus/Premium has run 2+ months). Note how many highly engaged plays the game has so far.
- [ ] **Today: make the game public for 16+** if it isn't already, so the 60-day evaluation clock starts. Seed it with **age-checked adults and older teens who have bought something on Roblox in the last 60 days**: family, the dev's friends, Discord members aged 16+. Ask each to play 10+ minutes. Target: **100 unique plays well before Sat Dec 19.** Check Manage Audience daily (it updates hourly).
- [ ] **Decide by Thu Dec 17:** if the plays aren't on track, either pay the **50,000 R$ refundable expedited review** (48 hours) or move the "LIVE for everyone" push (see post-queue below). Don't post "search it now" CTAs to a mostly-under-16 TikTok audience before the game is eligible.
- [ ] **Thu Dec 17:** upload a **30–60 s real-gameplay video** in Place settings → Videos. No voiceover, no lyric music, no text. Use shot-list takes S2, S3, S4 and the Snowman shot.
- [ ] **Thu Dec 17:** reorder thumbnails so **Thumbnail 1 ("Scale", the giant ball crushing a cabin) is first**, because that one becomes the search tile.
- [ ] **Thu Dec 17:** register with **Tipalti** for Creator Rewards (audience-expansion payouts).
- [ ] Create **Experience Events**: "Giant Snowman Blizzard Weekend" (Dec 19–20) and "New Year Countdown Smash" (Dec 31). Share the RSVP links in Discord.

### `agency/post-queue.md`
1. **Rules table, new row "Audience gate":** "Until Manage Audience shows Kids & Select eligible, posts may say 'Dec 19' and 'join the Discord', but not 'play now'. If the game isn't eligible by 11 AM Sat Dec 19, post Clip 2 at 12 PM, **hold Clip 1 (our best asset) for the day eligibility lands**, and send 16+ X and Discord audiences to play in the meantime."
2. **Rules table, Hook row:** add "Frame 1 has motion **toward the camera** (the ball rolling at the lens). No shot longer than 3 s. Log **2-second hold** in `tracker.csv` alongside 3-second hold."
3. **Rules table, new row "Pinned comment":** on every TikTok and Short, pin `Search SNOWBALL SMASH on Roblox ❄️ code: [current code]`. That puts the name in the caption, the overlay *and* the pinned comment, as Sanji did.
4. **Codes row:** add one **tracking code per format** with the same reward as `RELEASE`: `FLAKE` (only in Flake/AI story videos) and `SMASH` (only in gameplay clips). Redemption counts per code tell us which format brings players, which works around the LaunchData mobile bug. *(Needs a game-side change: add both codes to the code config.)*
5. **Sat Dec 19, 11:00 AM:** add "Confirm Manage Audience = eligible; publish Experience Event; check the gameplay video is approved".
6. **Sat Dec 26 reply video and Mon Dec 28 creators:** add "DM 5 micro-creators the per-creator Share Link and code (kit §10). Creator clips drive most spikes this month."
7. **Hashtag rule:** keep it, but add "the game name must appear as a word in the caption. TikTok search and Roblox name-search (Creator Rewards credit) both key off it."

### `agency/capy-format.md`
1. **Fix the source row:** the video is **"AI Built My Roblox Game in 2 Hours — It Made $1,000 in 7 Days"** by Sanji Nai-Chien (@sanjii), **413K views** (Dec 11, 2026).
2. **Fix the structure:** for the Roblox TikTok, his five beats are **hook → rising action → conflict → comeback → payoff**. The "paradox → escalation → 'You see…' → twist" formula comes from his *non-Roblox* ricksclips shorts guide. Keep "You see…" only as an optional voice line.
3. **Add his checklist:** first frame moving at the camera; no shot over 3 s; 1–3 s clips; story equals game loop; name in the caption, overlay and pinned comment; **one code per video**; 48 hours between the first uploads; judge by 2-second hold; ~190 credits at 480p and ~870 at 1080p per 13-shot video (**render the first Flake video at 480p** to test cheaply); resubmit rejected animations unchanged once.
4. **Replace the "What I couldn't get" paragraph with:** the TikTok handle, hashtags and per-video views aren't published anywhere. Both blog comments say the game and TikTok don't exist, and "Capy Crew" doesn't show up in Roblox search. **Treat the $1,008 as unverified sponsor content.**
5. **Add a bounce warning:** use Flake videos for reach, but every Flake video's last 3–4 s should show **real gameplay** of the same beat ("…and in the game it looks like THIS") so viewers know what they're joining. Track `FLAKE` against `SMASH` redemptions.

### `docs/social-media-kit.md`
1. **§8 description:** switch to the format the charts use (keep it under ~980 characters; only list platforms and features that are really in the game):
   ```
   ❄️ Roll a tiny snowball into a MOUNTAIN and SMASH everything!

   How to Play:
   ❄️ Roll through snow to grow your snowball
   💥 Smash fences, trees, cabins and smaller snowballs
   🪙 Sell your snow for coins and buy upgrades
   🏔️ Unlock 5 zones, from the Meadow to the Summit
   🔁 Rebirth for permanent multipliers
   ☃️ Fill the Giant Snowman with your server to start a ×3 Blizzard!

   🎁 ACTIVE CODES
   ・RELEASE

   👫 Invite a friend: you both get a reward!   ← only once the referral feature ships
   📱 Supports Mobile, Tablet and Desktop   ← list only what's enabled
   ```
   Don't lead with codes, likes or Robux. "Leading with giveaways" reduces exposure [S4].
2. **§8 title:** keep **"Snowball Smash"** as the constant core. It's distinct among roughly 30 "Roll/Grow a Snowball" clones, and name searches earn Creator Rewards credit. A front bracket tag (`[RELEASE] Snowball Smash ❄️`, later `[🎄] Snowball Smash`) matches the charts as well as the current trailing tag does. Either is fine; just don't rename the core.
3. **§9 icon:** add a December variant with a **Santa-hat avatar** (5 of 8 trending icons have one). Show the transformation in one image: **tiny pebble → arrow → giant ball smashing a cabin**, with the avatar's excited face visible and no text. Make sure it doesn't look like the clones' plain white ball on blue. **Flake's eyes and red scarf** are our recognisable element.
4. **§9 thumbnails:** "Thumbnail 1 must be first. Since Mar 2026 it's the search-result image." Add a line about the **gameplay video** (§6 above).
5. **§10 creators:** say that each creator gets **their own code plus a Share Link**, because LaunchData is unreliable on mobile [S13].
6. **§11 ads:** add the dev reports (ads coinciding with lost Home recommendations, bot-like or sanctioned-region traffic). If ads run at all: target **US/UK/CA/AU**, and consider the **"Qualify for Kids and Select" (Engagement) objective** only if we're stuck below the highly-engaged threshold. Expect a higher cost per play; it doesn't stop on its own. Otherwise keep the existing kill rules.
7. **§12 metrics:** add "Manage Audience progress (highly engaged plays / 100)", "deep play-through rate", "RFY impressions", "code redemptions per code", and "Creator Rewards audience-expansion users".

---

## 7. Game-side features research says drive growth (prioritized)

| # | Feature | Why (evidence) | Effort |
|---|---|---|---|
| **P0-1** | **Kids and Select readiness**: rating questionnaire, fee, seeding 100 highly engaged plays. Not code, but it blocks everything else. | Without it the game reaches only age-checked 16+ users [S1][S2]. | Ops |
| **P0-2** | **Generous first 60 seconds**: rolling within 10 s, the first sell and first upgrade within 60 s, the first cabin smash within 3 minutes. | First-play bounce under 60 s and 61–180 s are top RFY signals [S4]. Sanji's start: "second purchase right away" [S11]. | S |
| **P0-3** | **Tracking codes `FLAKE` and `SMASH`**, plus a **LaunchData reader** for Share Links: `GetJoinData().LaunchData` → a small welcome bonus and an analytics event. | Shows which video format brings players. Ad and in-app links drop LaunchData about 85% of the time on mobile right now [S13]. | S |
| **P1-1** | **Friend invite and referral reward**: a "Invite friends ❄️" button using `SocialService:CanSendGameInviteAsync` → `PromptGameInvite`, shown at natural moments (after the first Snowman wake, after a new size record), **not on join**. Reward both players with a cosmetic **trail** when `ReferredByPlayerId` joins. Set up the Creator Hub referral banner. | Co-play days are an "Important" RFY signal; co-play sessions are 1.9× longer [S4][S9]. Never reward liking or favoriting; friend referral is Roblox's own supported system. | M |
| **P1-2** | **Auto-capture "smash moments"**: on a new size record, the first cabin or Ski Lodge smash, the Snowman waking and rebirth, call `CaptureService:CaptureScreenshot` (or a short `StartVideoCaptureAsync` clip). Then offer **"Share your smash?"** via `PromptShareCapture(capture, launchData="share_smash")`. | Roblox built capture and share for "preset moments". 240M+ video captures. Shared captures carry an invite link with launch data. Moments shows captures with a Join button [S17][S19]. | M |
| **P1-3** | **Clip/photo mode**: hide the HUD, slow-motion and orbit camera, and a giant on-screen size number ("1,204,000 ❄️"). | Makes our own shot list and creators' TikToks easy to record. Creator clips are this month's main spike driver [S21]. "Story equals game loop" needs readable numbers on screen [S11]. | S–M |
| **P1-4** | **Server size of 8 to 12** (check the current setting). | Hit simulators run 5–8 per server [S20], so low CCU still means full, social servers and the Snowman gets filled. | S |
| **P1-5** | **Experience Events and update announcements**: scheduled "Blizzard Hour" windows and the New Year countdown, with `PromptRsvpToEventAsync` from an in-game noticeboard. | RSVP users get stream and push notifications with Join [S22]. Play days per user (D2–7) are a top signal [S4]. | S |
| **P2-1** | **Gift to a friend in the server** (a skin or a 15-minute boost), as in Chop a Tree's "GIFT any shop item to a friend in your server". | Social spending and co-play. It's visible in a top-5 trending simulator's description [S20]. | M |
| **P2-2** | **Experience notifications** (Open Cloud `UserNotification`), sent only to opted-in 13+ users: "Your server's Giant Snowman is 90% full!" or "Daily gift ready". | Brings lapsed players back and raises play days [S4][S28]. | M |
| **P2-3** | **Daily update ticks plus a title tag** ("[UPD 1]", "[UPD 2]"…) through Jan 2. | Every trending simulator updated in the last 1–3 days. RoWatcher links update tags to re-engagement [S20][S21]. | ongoing |
| **P2-4** | **Per-creator codes** (`CREATORNAME`), all giving the same reward. | Works where LaunchData fails. Credits creators. | S |

---

## 8. What I couldn't access (be aware)
- **YouTube transcripts and captions for all three videos.** YouTube showed a "Sign in to confirm you're not a bot" wall, and my further attempts were stopped by this session's permission rules. I used titles, descriptions, chapters and view counts from the page data, plus Sanji's written guide for video 2. Video 2's metadata (title, channel, 413K views) comes from YouTube's related-videos list on video 3's page, because its own page returned a CAPTCHA.
- **The `roblox-tiktok.skill` and `roblox-game-builder.skill` files.** The blog's download buttons didn't produce a file in the headless browser, so I described the skill's approach from the blog text only.
- **TikTok.** The tag pages return "Something went wrong" without a login. I found no handle for Sanji or Capy Crew, no per-video view counts, and no hashtag volumes.
- **DevForum "I tested posting on social media every day for a month: results"** (topic 3600142): "not permitted". It's deleted or restricted.
- **RoWatcher articles** read like automated or opinion commentary. I've used them only as [Opinion]. Their "72-hour audit" claim conflicts with Roblox's own FAQ ("no penalty… the algorithm re-tests daily").
- **Live numbers** (CCU, visits) were pulled about 01:10 UTC on Dec 15, 2026 and change by the hour.
- **The Kids and Select thresholds changed several times in 2026.** Read the live Manage Audience page rather than trusting any number here.

---

## Sources
- [S1] Roblox Creator Docs, Roblox Kids and Select: https://create.roblox.com/docs/production/publishing/kids-and-select
- [S2] Roblox Creator Docs, Publish games and places (publishing fee and expedited review fee): https://create.roblox.com/docs/production/publishing/publishing-experiences-and-places
- [S3] DevForum (staff), Roblox Kids and Select Global Launch: https://devforum.roblox.com/t/4685717
- [S4] Roblox Creator Docs, Discovery and Discovery FAQ: https://create.roblox.com/docs/discovery · https://create.roblox.com/docs/discovery-faq
- [S5] DevForum (staff), Ads Manager RDC Recap: Earnings, ROAS & Incrementality (Oct 2, 2026), including developer replies: https://devforum.roblox.com/t/4909790 · Ads Manager docs: https://create.roblox.com/docs/production/promotion/ads-manager
- [S6] DevForum (staff), How we are improving Home this year (gameplay video on RFY, deep PTR): https://devforum.roblox.com/t/4502571
- [S7] DevForum (staff), Search results will now show 16:9 thumbnails: https://devforum.roblox.com/t/4525356
- [S8] DevForum (staff), Introducing Creator Rewards: https://devforum.roblox.com/t/3777628
- [S9] DevForum (staff), Announcing the new Friend Referral System: https://devforum.roblox.com/t/3623795
- [S10] Roblox Creator Docs, Share links: https://create.roblox.com/docs/production/promotion/share-links
- [S11] Higgsfield blog (@sanjii), Build a Roblox Game in 2 Hours With Claude: Every Prompt + Both Skills: https://higgsfield.ai/@sanjii/blogs/build-a-roblox-game-in-2-hours-with-claude-every-prompt-both-skills
- [S12] Higgsfield blog (@sanjii), How to Make Viral Animated Shorts in Claude (Full Workflow): https://higgsfield.ai/@sanjii/blogs/how-to-make-viral-animated-shorts-in-claude-full-workflow
- [S13] DevForum, Mobile app drops launchData… only ~15% of Ads Manager traffic carries launch data (with staff reply): https://devforum.roblox.com/t/4985464
- [S14] DevForum, Roblox Ads Killed My Game: https://devforum.roblox.com/t/4692891
- [S15] DevForum, 50% Russian Visits, 250 Highly Engaged Visits SKIP IS BAD!: https://devforum.roblox.com/t/4991076
- [S16] DevForum, What is the best method to promote my game?: https://devforum.roblox.com/t/4016948
- [S17] Roblox Engine API, CaptureService: https://create.roblox.com/docs/reference/engine/classes/CaptureService
- [S18] Roblox Engine API, SocialService: https://create.roblox.com/docs/reference/engine/classes/SocialService
- [S19] DevForum (staff), Roblox Moments: https://devforum.roblox.com/t/3919813
- [S20] Roblox public APIs (live, Dec 15, 2026): explore-api `get-sorts` (Top Trending, Up-and-Coming, Top Playing Now), `games.roblox.com/v1/games`, `/v1/games/votes`, `thumbnails.roblox.com/v1/games/icons`, and the omni-search for "snowball", "grow snowball", "roll snowball", "snow simulator", "capy crew", "astraverse" and "throw a knife into space"
- [S21] RoWatcher genre explorer and news (Week of Dec 12; Week of Nov 27; 72-hour and viral-mechanics essays): https://rowatcher.com/news · https://rowatcher.com/news/roblox-week-of-dec-12-red-mist-erupts-dandy-s-fades
- [S22] Roblox Creator Docs, Experience events and updates: https://create.roblox.com/docs/production/promotion/experience-events
- [S23] DevForum (staff), RDC26: What We Announced: https://devforum.roblox.com/t/4865880
- [S24] DevForum, New public experience has received 0 Home Recommendation impressions after 9 days: https://devforum.roblox.com/t/4780294
- [S25] DevForum, This is how my game got on the algorithm: https://devforum.roblox.com/t/3794592
- [S26] DevForum Creator Spotlights: Restaurant Tycoon 3 https://devforum.roblox.com/t/3840933 · Dandy's World https://devforum.roblox.com/t/3639226 · Fisch https://devforum.roblox.com/t/3269481
- [S27] DevForum, Plane Havoc struggling to get players: https://devforum.roblox.com/t/3593382
- [S28] Roblox Creator Docs, User notifications: https://create.roblox.com/docs/cloud/guides/experience-notifications
- YouTube (page metadata only): https://www.youtube.com/watch?v=WdnUwPqpESM · https://www.youtube.com/watch?v=fDZ8GX4aGzc · https://www.youtube.com/watch?v=Ww89Ha9asqw
- RoMonitor Stats (platform CCU context): https://romonitorstats.com/
