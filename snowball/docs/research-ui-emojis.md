# Research: emojis in top Roblox game UIs vs. Snowball Smash

*Researcher agent `ui-emoji-research`, Dec 16, 2026. No game code was changed.*

## TL;DR

- **In 10 top games, no emojis serve as the main HUD, menu or shop icons.** I checked 40+ UI screenshots and promo thumbnails. All 10 games use custom drawn image icons with thick stroked text. A few small emojis show up in secondary spots in about 3 of the 10 games (my estimate).
- **Emojis live on the Roblox game page, not in the game.** 6 of 10 titles contain emojis (8 in total), and 6 of 10 descriptions do (44 in total).
- **Snowball Smash has 212 emojis in client UI code plus Config**, on 172 lines (4 of them in comments), plus 43 more in server messages. They are the icons for every HUD pill, menu tile, big button and reward popup.
- **Plan:** draw about 16 core icons (plus about 10 optional ones) on one sprite sheet. Drop decorative emojis from titles, hints and status labels. Keep emojis only in chat-style toasts, update notes and the store page.

## 1. Games checked

The list combines the [Nov 2026 top-20 by average players](https://bloxodes.com/stats/reports/roblox-november-2026) with the requested simulator and pet games. Title and description counts come from the live Roblox Games API (`games.roblox.com/v1/games`, fetched Dec 16, 2026). The UI notes are **my estimate from screenshots** on fan wikis and the games' Roblox thumbnails. They are not statements by the developers.

Key: **Emoji level** is none / a few (in text-like spots) / many (in buttons and HUD).

### Grow a Garden ([page](https://www.roblox.com/games/126884695634066))
| | |
|---|---|
| Emoji level in UI | **None seen** in 4 screens ([shop](https://growagarden.fandom.com/wiki/File:Limited_Time_Shop_GUI.png), [season pass](https://growagarden.fandom.com/wiki/File:Season_Pass_Rewards_GUI.png), [trading](https://growagarden.fandom.com/wiki/File:Trading_Ui.png)) |
| Instead | Drawn coin, token and gift-box icons, the Robux glyph, lock icons, heavy outlined text, stud-textured panels and a red X close button |
| Emojis appear in | Title `[🎅] Grow a Garden 🌶️` and 3 in the description |

### Steal a Brainrot ([page](https://www.roblox.com/games/109983668079237))
| | |
|---|---|
| Emoji level in UI | **None seen** ([Santa's Shop](https://stealabrainrot.fandom.com/wiki/File:Santa%27s_Shop_UI.png), [Headless Merchant](https://stealabrainrot.fandom.com/wiki/File:Headless_Merchant_UI.png)) |
| Instead | Custom currency icons (gold elf, candy corn), the Robux glyph, a monochrome gift icon on "Gift Player", and green/orange stroked numbers |
| Emojis appear in | 11 in the description, none in the title |

### Pet Simulator 99 ([page](https://www.roblox.com/games/8737899170))
| | |
|---|---|
| Emoji level in UI | **A few.** The `14 Days of ✨ Gifts! ✨` header looks like Twemoji sparkles (my estimate). Everything else is images ([advent](https://petsimulator.fandom.com/wiki/File:PS99_Advent_Calendar_GUI.png), [free rewards](https://petsimulator.fandom.com/wiki/File:PS99_Free_Rewards_GUI.png), [rank rewards](https://petsimulator.fandom.com/wiki/File:Rank_rewards_GUI.png)) |
| Instead | Large glossy rendered gift, star and lock icons; timers stroked over the icons; "Locked"/"Done!" plates |
| Emojis appear in | Title `🎄 [RNG] Pet Simulator 99! 🎲` and 3 in the description |

### Adopt Me! ([page](https://www.roblox.com/games/920587237))
| | |
|---|---|
| Emoji level in UI | **None seen** ([Pet Pen](https://adoptme.fandom.com/wiki/File:Pet_Pen_interface.png), [Shop button](https://adoptme.fandom.com/wiki/File:Gamepass_Shop_GUI.png), [trade phone](https://adoptme.fandom.com/wiki/File:Trading_Hub_Phone_UI.png)) |
| Instead | Fully illustrated icons. The Shop button is a cart image with a banner, and the trade menu uses app-style icon tiles |
| Emojis appear in | Title `[DAY 16 🎁] Adopt Me!` and 10 in the description |

### Blox Fruits ([page](https://www.roblox.com/games/2753915549))
| | |
|---|---|
| Emoji level in UI | **A few.** A 🔔 next to "Update Release Notifications" looks like an emoji (my estimate). Player crew names contain flag emojis ([What's New](https://blox-fruits.fandom.com/wiki/File:What%27s_New_UI.png), [Crew](https://blox-fruits.fandom.com/wiki/File:Crew_GUI.png)) |
| Instead | Text-heavy windows, rendered fruit images, and plain yellow/red buttons |
| Emojis appear in | None in the title or description |

### Bee Swarm Simulator ([page](https://www.roblox.com/games/1537690962))
| | |
|---|---|
| Emoji level in UI | **A few.** The Sticker Book's "Inbox"/"Index" buttons carry small mailbox/book emojis (my estimate) ([Sticker Book](https://bee-swarm-simulator.fandom.com/wiki/File:Sticker_Book_UI.png)) |
| Instead | The HUD is a row of flat white silhouette icons (egg, quest map, bee face, badge, gear, money bag) with a red "!" badge ([HUD](https://bee-swarm-simulator.fandom.com/wiki/File:GUI.png)) |
| Emojis appear in | None in the title or description |

### Dress To Impress ([page](https://www.roblox.com/games/15101393044))
| | |
|---|---|
| Emoji level in UI | **None seen** ([Daily Login](https://dress-to-impress.fandom.com/wiki/File:Daily_Login_-_Menu.png), [Buy Money](https://dress-to-impress.fandom.com/wiki/File:Shop_-_Buy_Money.png)) |
| Instead | Custom pink illustrated assets: cash bundles, a heart-shaped close button and a big check stamp for claimed days |
| Emojis appear in | Title `[DAY 4 🎁] Dress To Impress` and 7 in the description |

### 99 Nights in the Forest ([page](https://www.roblox.com/games/79546208627805))
| | |
|---|---|
| Emoji level in UI | **None seen** ([Costume menu](https://99-nights-in-the-forest.fandom.com/wiki/File:Costume_Menu.png)) |
| Instead | Item renders, grey silhouette category tabs and italic stroked text |
| Emojis appear in | Title `99 Nights in the Forest 🔦` |

### Murder Mystery 2 ([page](https://www.roblox.com/games/142823291))
| | |
|---|---|
| Emoji level in UI | **None seen** ([rewards popup](https://murder-mystery-2.fandom.com/wiki/File:GUI.jpeg), [Shop button](https://murder-mystery-2.fandom.com/wiki/File:Shop_new.png)) |
| Instead | Item renders, a crown icon inside a button, and a graffiti-style image button |
| Emojis appear in | None in the title or description |

### Brookhaven RP ([page](https://www.roblox.com/games/4924922222))
| | |
|---|---|
| Emoji level in UI | **None seen** ([Family](https://brookhavenrp.fandom.com/wiki/File:Family_Feature_GUI.png), [RP name](https://brookhavenrp.fandom.com/wiki/File:Gui.jpg)) |
| Instead | Small 3D-render icons and plain clean text |
| Emojis appear in | Title `Brookhaven 🏡RP` and 10 in the description |

None of the 47 promo thumbnails across these 10 games contains an emoji. All of them rely on big outlined display text. I checked this myself by viewing every thumbnail.

## 2. What the DevForum and docs say

- **The engine draws emojis the same way on every device.** This corrects a common assumption. Roblox renders emojis with its own bundled Twemoji set, not the phone's or PC's font ([Emojipedia](https://emojipedia.org/roblox)). A Roblox staff member confirmed "Roblox actually uses Twitter Emojis" ([DevForum](https://devforum.roblox.com/t/emoji-rendering-wrong-repro/277418)). Roblox announced emoji for GUIs "across all platforms" in 2017 ([Roblox](https://about.roblox.com/newsroom/2017/07/game-emoji-support)). So "it looks different on iOS vs Xbox" is mostly not the problem. Device-dependent rendering does affect special non-emoji glyphs ([DevForum](https://devforum.roblox.com/t/2175425)), and one reply warns: "I would not count on all devices being able to display those characters" ([DevForum](https://devforum.roblox.com/t/are-fancy-fonts-emojis-allowed-in-ui/621718)).
- **The real problems are these:**
  1. **UIStroke does not outline emojis** ([DevForum feature request](https://devforum.roblox.com/t/allow-outlines-on-emojis/2806249)). Replies there say emojis "blend in" when used as icons. Our whole HUD uses thick dark strokes, so the emojis are the only unoutlined elements on screen.
  2. **The emoji set is frozen at Emoji 12.1 (2019)** ([Emojipedia](https://emojipedia.org/roblox)). Newer emojis such as 🪙 (Emoji 13.0), which our social kit lists, would not render in game.
  3. **Emojis cannot be tinted or given gradients** ([DevForum](https://devforum.roblox.com/t/2175425)). We can't recolor an icon for a disabled, locked or rarity state.
  4. **Emoji-only TextScaled labels in BillboardGuis have size and draw-order bugs** ([DevForum](https://devforum.roblox.com/t/emoji-rendering-wrong-repro/277418)). We use this pattern in Balls, BuddyModels and Effects.
  5. **Text stroke used to draw a box around emojis.** Roblox fixed this in Nov 2025 ([DevForum](https://devforum.roblox.com/t/emojis-have-outline-when-using-text-stroke/3137869)).
- **Players read emoji icons as cheap.** In a UI feedback thread, emoji icons were called blurry ("That's what happens when you use emoji's as icons"), out of proportion and stock-looking. The advice was to make purpose-built icons ([DevForum](https://devforum.roblox.com/t/id-like-some-feedback-about-my-menu-ui-layout/247003)). Roblox's own guide says icons should share "a visual identity", and style choices should be applied "consistently throughout the game" ([Roblox docs](https://create.roblox.com/docs/production/game-design/ui-ux-design)). Twemoji's thin, flat style can't match our chunky stroked look.
- **Readability for kids:** I found no source that tests emojis against icons for kids. The points above (no stroke, small fine details, no tinting) suggest image icons read better, but that is my inference.

## 3. Our audit (client code + Config)

I counted characters in the emoji blocks (U+2300–27BF, U+2B00–2BFF, U+1F000–1FAFF) with a Python script.

| File | Emojis | Lines |
|---|---:|---:|
| `src/client/UI.luau` | **120** | 96 |
| `src/client/Fight.luau` | **48** | 41 |
| `src/shared/Config.luau` | 20 | 20 |
| `src/client/Buddies.luau` | 17 | 9 |
| `src/client/AutoRoll.luau` | 2 | 2 |
| `src/client/BuddyModels.luau` | 2 | 1 |
| `src/client/Effects.luau` | 2 | 2 |
| `src/client/Balls.luau` | 1 | 1 |
| Other client files | 0 | 0 |
| **Total** | **212** (48 distinct) | 172 |

The server (`src/server/*`) adds 43 more, mostly in Shop and Gameplay reward and toast strings.

**Most frequent:** 💰 ×31, ❄️ ×25, ⚔️ ×25, ⭐ ×10, ⚡ ×9, 🎁 ×8, 💎 ×7, 💥 ×6, 🎨 ×6, 🌈 ×5, 👟 ×5, ♻️ ×5, ✅ ×5.

**The places that matter most** (by screen time and size):

1. **HUD pills**
   - The coin icon `💰` sits in a gold circle (`UI.luau:501`).
   - The snow bar icon is `❄️` (`:583`).
   - The rebirth/battle line is `♻️ … ⚔️` (`:2274`).
   - The boost line is `⚡`/`👑` (`:2276`).
   - The zone line uses `📍`/`🏠` (`:2299-2302`).
   - The hint line uses `👉 ⭐ 🛒 💥` (`:2308-2324`).
2. **Menu tiles:** 10 `MENU` tiles (`:1798-1807`) and 4 rail tiles (`:1861-1873`). The emoji is the only icon on each tile.
3. **Big buttons**
   - `💰 SELL` and `🔁 AUTO` (`:587`, `:592`).
   - `❄️ THROW`, `⚔️ FIGHT!` and `JOIN ⚔️` (`Fight.luau:436/483/512`).
   - `🎁 CLAIM DAY`, plus the `💰` price buttons (`:808`, `:838`).
4. **Reward popup:** a 110 px emoji icon (`:1506`, `:1603`), which is the largest emoji on screen, plus `+N 💰` amounts.
5. **Store and upgrade cards:** a 72 px `p.Icon` (`:1259`) driven by `Config.Icon` fields (upgrades, passes, products).
6. **Window titles and tabs:** `📜 📅 ⏱️ 🎟️ ⚔️`, the store tabs `⭐ 💰 ⚡`, and the settings rows `🎵 🔊 🥔`.
7. **Toasts and banners:** zone, rebirth, blizzard and duel banners (`:1987-2265`, `Fight.luau:671/728`).

**Code coupling to fix in the same pass:** `UI.luau:404-422` splits server reward strings on the `💰 ⚡ 🎨` markers to choose line icons. `:2470` detects a `💎` prefix to show the purchase thank-you. If those emojis are removed from server strings without switching to a structured payload, the reward popups break.

## 4. Recommended plan

**A. Replace with image icons.** About 16 core icons cover most of the visible usage:

coin · snow/snowflake · battle power (crossed snowball "swords") · speed boot · gift · 2x boost (lightning) · gem/store · rebirth (snowflake loop) · star (pass/MVP/max) · skins (paint ball) · code ticket · zones map · upgrades (up arrow) · settings gear · Snow Buddy face · daily calendar

Optional, about 10 more: quests scroll, lock, check/claimed stamp, trophy, auto-roll loop, invite (+person), snowman/blizzard, target, shield, VIP crown. The 7 Config pass/product icons can reuse coin, snow, boot and crown, plus one auto-sell robot.

**Suggested format:** one 1024×1024 sprite sheet with 128 px cells, shown via `ImageRectOffset`. That needs a single upload and gives a single asset ID to put in a new `Config.Icons` table. **The owner must upload the sheet in Studio's Asset Manager**, because agents cannot upload or moderate assets.

**Phase order:**
1. HUD and menu tiles (16 icons, the biggest visible win).
2. The reward popup, store and upgrade cards.
3. World billboards (`Balls`, `BuddyModels`, `Effects` float text).

**B. Drop with no replacement.** Use colored or stroked text instead:
- The emojis in window titles (📜 📅 ⏱️ 🎟️ 🏠 📍) and the hint line.
- `✅` on Equipped, Claimed and OWNED: use green text, or the check stamp once it exists.
- `⚠️` in duel odds: use orange text.
- 🔴/🔵 team markers and the 🟡⚪ dots: use colored text or Frames.
- The settings emojis (🎵 🔊 🥔) and store tab emojis.

**C. Keep (fine in chat-style text):**
- At most one emoji at the start of toasts and banners such as Welcome, "The blizzard has passed" and the code-redeemed message.
- Update notes, social posts and the Roblox description (top games use 3–11 there).
- One emoji in the game title, as 6 of 10 top games do.
- Use only Emoji ≤12.1 characters, so no 🪙.

**Icon style for a bright, chunky winter simulator:**
- Rounded, slightly chubby shapes in 3/4 front view.
- 2–3 tone cel shading with one white highlight.
- A thick dark-navy outline (about 6–8% of the icon size) that matches our UIStroke color, so icons and text read as one family.
- Saturated ice-blue, gold, coral-red and mint palette.
- A small **snow cap on top of every icon** to tie the set together.
- Aim for the glossy look of PS99 and Grow a Garden rather than the flat white silhouettes of Bee Swarm.
- Draw at 256 px, export at 128 px, and test at 40 px on a phone.

## 5. Addendum (Dec 17, 2026): Steal an Egg

*Researcher agent `ui-emoji-cleanup`. I checked 5 in-game screenshots from guide sites. The counts below are my own from those screenshots.*

### Steal an Egg
Steal an Egg went viral in Aug 2026 and peaked above 500K players. MassivelyOP later reported that Roblox removed it ([MassivelyOP](https://massivelyop.com/2026/08/29/roblox-clamps-down-on-gen-ai-brainrot-scrolling-games-after-steal-an-egg-goes-viral/), [player.one](https://www.player.one/robloxs-steal-egg-beating-some-platforms-biggest-games-164086)), so I could not open its live page.

| | |
|---|---|
| Emoji level in UI | **One per screen at most.** The HUD, buttons, Pet Index and shop show **0 emojis**. The only emoji is a face after the biome name in the zone banner ("Snow 😟", "Lake 😐"), which works as a difficulty marker ([gamepass guide](https://allthings.how/steal-an-egg-how-to-get-gamepasses-in-roblox/), [selling guide](https://allthings.how/steal-an-egg-on-roblox-how-to-sell-eggs-for-money/), [beginner guide](https://allthings.how/steal-an-egg-beginner-guide-biomes-speed-and-pets-explained/)) |
| Instead | **Buttons:** flat green/blue buttons with a drawn white icon and a word ("cart image + Shop", "book image + Index"), plus square icon tiles for eggs and pets.<br>**Currency:** plain stroked text such as `$37.9M` in green, and a drawn boot icon for speed (`47K`).<br>**Pet Index:** reward chips are drawn icons (boot, cash stack) with `+420` and `$100`, and the button just says `CLAIM!`. |
| Takeaway | Steal an Egg and the 10 games in section 1 agree. Numbers carry a drawn icon or a plain prefix (`$`), never an emoji. At most one emoji appears, in a short announcement-style banner. |

**What this means for Snowball Smash:** emojis stay only in short banners and toasts, at most one each, at the start. HUD numbers use words ("Coins", "Snow", "Power") until drawn icons exist. Menu tiles keep one emoji each as a placeholder icon.
