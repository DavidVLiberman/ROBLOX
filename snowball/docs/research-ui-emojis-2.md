# Research 2: emojis and UI look in popular Roblox simulators

*Agent `emoji-cut-2`, Dec 17, 2026. This builds on `docs/research-ui-emojis.md` (the first pass checked 10 top games, plus Steal an Egg, from 40+ screenshots). That data is not repeated here. This pass adds Roblox's own design docs, DevForum style threads and the simulator UI kits on sale, then changes the game.*

## TL;DR

1. **Top simulators show about zero emojis in normal play.** The HUD, buttons, shop and reward popups use drawn icons and stroked text. At most one emoji appears, at the start of an announcement-style banner or toast. The first pass found this in 10 of 10 top games and in Steal an Egg. This pass found nothing that contradicts it.
2. **Roblox's own guidance asks for simple icons with a shared visual identity.** It says "Simple icons are legible even when they are small" and that related icons should share a palette and similar shapes. It wants legibility first: text on a contrasting colour or with a stroke, and stylized fonts kept for titles. Emojis can't take a stroke or a tint, so they break all three rules.
3. **The genre has a standard look,** taken from DevForum guides and the simulator UI kits sold on BuiltByBit and itch.io:
   - Rounded candy buttons with a darker UIStroke outline.
   - One chunky font family (Fredoka One or Gotham).
   - White numbers with a dark stroke.
   - A currency pill: the icon overlaps the left edge, a big number sits inside, and a green "+" button sits at the right end.
   - Fixed colour roles: green = buy, grey = disabled, red = close, gold = premium/Robux.
4. **Every simulator UI kit and icon pack sells the same icon set:** coin/coin stack, gem, cash bag, rebirth, shop, settings, plus the HUD counters for clicks, gems and rebirths. This is the icon vocabulary players expect. The packs are drawn images, never emojis.
5. **Big numbers use short suffixes** (K, M, B, T, Qa…) with trailing zeros trimmed and commas below 1K. The usual bug to avoid is rounding 9,999 up to "10.0K". Our `Format.short` already does this (`tools/test/format.luau`).

## 1. Sources and what each adds

| Source | What it says (short quotes) |
|---|---|
| [Roblox docs: Choose an art style](https://create.roblox.com/docs/tutorials/curriculums/user-interface-design/choose-an-art-style) | Icons should be "simple and recognizable"; "Simple icons are legible even when they are small". Games in one genre share symbols, so players read them without help. It is "more important for your UI to be legible than aesthetically pleasing". Give text a contrasting colour or a stroke. Use stylized fonts sparingly. |
| [Roblox docs: UI and UX design](https://create.roblox.com/docs/production/game-design/ui-ux-design) | Put a colour container behind button text or icons. Highlights and shadows "suggest 3D depth". Grey means unusable. Close buttons are red with a white X. Related icons share a palette and shapes. Apply each rule "consistently throughout the game". |
| [DevForum: UI Design Guide](https://devforum.roblox.com/t/ui-design-guide/2975811) | A stroke gives buttons "more definition". "Stick to a single font family across the entire UI". Keep the palette restrained; use friendly colours on buttons. |
| [DevForum: Designing UI tips](https://devforum.roblox.com/t/3074034) | UIStroke uses offset only (no scale), so pick a stroke that works on every screen. Use scale-based UICorner. Keep HUD items on the screen edges, with popups and toasts in familiar spots. |
| [DevForum: cartoony UI feedback](https://devforum.roblox.com/t/feedback-on-cartoony-ui/1921675) | For a simulator-style "$500" button, reviewers asked for white numbers and a stroke so the amount "pops". The text and background colours were "almost the same". |
| [DevForum: Allow outlines on emojis](https://devforum.roblox.com/t/allow-outlines-on-emojis/2806249), [Are fancy fonts / emojis allowed in UI?](https://devforum.roblox.com/t/are-fancy-fonts-emojis-allowed-in-ui/621718), [Robux/Premium unicode glyphs](https://devforum.roblox.com/t/premium-verified-and-robux-unicode-characters/2175425) | Emojis can't be outlined and "blend in" as icons. Developers ask for built-in glyphs so they don't have to upload icons. Builders who want a consistent UI use image assets. |
| [BuiltByBit: Vibrant Simulator UI Kit](https://builtbybit.com/resources/vibrant-simulator-ui-kit.98929/), [Simulator UI Pack](https://builtbybit.com/resources/simulator-ui-pack.109049/), [Money & Currency Icon Pack](https://builtbybit.com/resources/money-currency-icon-pack.108701/), [itch.io Roblox UI assets](https://itch.io/game-assets/tag-roblox/tag-user-interface) | (Listing summaries from search; the pages returned 403.) The kits contain a main HUD with click, gem and rebirth counters, a nav bar, currency, shop and settings frames, and coin, coin-stack, cash, bag, gem, rebirth, shop and settings icons. |
| [DevForum: FormatNumber](https://devforum.roblox.com/t/formatnumber-%E2%80%93-universal-number-formatting-system-for-roblox/3974899), [suffix rounding bug](https://devforum.roblox.com/t/suffix-number-causes-round-up-issue/2395159) | K/M/B/T/Qa/Qi… suffixes with trailing zeros trimmed ("12.50K" becomes "12.5K"), commas for small numbers, and no "10.0k" for 9,999. |
| [Beebom: Escape Tsunami For Brainrots rebirth guide](https://beebom.com/escape-tsunami-for-brainrots-rebirth-guide) and other guides on the 2026 chart-toppers | These only say where buttons sit (for example, Rebirth on the left side). They have no UI text with emojis. The guide sites don't describe UI art, so the per-game emoji counts stay those of the first pass. |

**Limits:** I couldn't view new in-game screenshots in this pass. The marketplace pages blocked fetching, and guide pages carry no UI descriptions. The "about zero" count rests on the first pass's 40+ screenshots. Everything here only describes genre conventions. Nothing was copied from a specific game.

## 2. Where emojis are still fine

These are the places popular games use them, and they match what the first pass saw:
- **One emoji at the start of a short, chat-style announcement:** a server event, a big moment or a friend joining. Examples are a zone-banner face, a ✨ around an event header and a 🔔 on an update note.
- **The Roblox game page:** title and description (3–11 emojis in top games). This is outside the game code.

They are never the icon on a button, a HUD counter, a shop card or a reward popup.

## 3. What we change (done in this pass)

**Emoji count in `src`:** U+1F300–1FAFF, U+2600–27BF and ⭐ U+2B50.

| | Before | After |
|---|---:|---:|
| Total | 64 | 6 |
| Seen in the HUD, buttons, shop or popups | ~50 | 0 |

1. **New `src/client/Icons.luau`** draws 17 simple icons from Frames, UICorner, UIGradient and UIStroke, with no image uploads. They are coin (stacks of 1–4), snowflake, snowball, rainbow ball, gift, gem, ticket, trophy, crossed swords, calendar, person, gear, up arrow, speed chevrons, map pin, rebirth ring and crown. A spec can add a stroked tag such as `snow:2x` or `coin2:AUTO`. Every icon has the HUD's dark-navy outline, which an emoji can't have.
2. **HUD:** the coin pill now has a drawn coin, and the snow bar a drawn snowflake. The rebirth/power line on phones says "Rebirth 3 · Power 12K". The PvP marker on phones says "PvP ON/off".
3. **Menu and rail tiles:** each tile has a drawn icon and its caption. Window titles are plain words.
4. **Upgrade and store cards:** `Config.Icon` fields now name drawn icons, for example `coin3`, `snow:2x`, `crown` and `ball:MAX`.
5. **Reward popup:** it shows a drawn gift, ticket, coin stack, gem, trophy, swords or snowflake. The purchase thank-you card no longer keys on a 💎 prefix. It matches the two Monetization messages ("Thanks for buying X!", "You got X! Thank you!").
6. **Banners and toasts:** "You can now SMASH", NEW ZONE, REBIRTH, DUEL and SNOWBALL FIGHT are text-only. Their banner colour carries the mood.
7. **Kept (6, all one-per-message announcements):**
   - ❄️ on the welcome toast
   - 🌨️ on the blizzard banner
   - 🌨️ on the "summoned a SERVER BLIZZARD" broadcast
   - ⛄ on "THE GIANT SNOWMAN AWAKENS"
   - 👋 on "Friend joined"
   - ⚔️ on the server-wide "won a snowball duel" broadcast

**Not changed:** the world signs and gate prompts built into `map/Map.rbxm` by `tools/map/build_zones.luau` and `tools/buildmap.luau` still contain "🔒 / 💰" text. Changing them needs a map rebuild, which the owner runs by hand.

**Later, when someone can upload assets:** swap the drawn shapes for a single sprite sheet (plan in the first doc, §4). `Icons.draw` is the single place to change.
