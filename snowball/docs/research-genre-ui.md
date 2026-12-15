# Genre UI and game-feel research: what top Roblox simulators share

*Ruflo swarm `snowball-polish2`, agents `genre-researcher` and `ux-designer`, 2026-12-15. No game code changed.
This builds on `docs/research-polish.md`, whose 15 items are all marked done. This report covers the layer
above it: HUD layout, reward presentation, retention hooks and shop presentation.*

**Scope and limits.** create.roblox.com, devforum.roblox.com, roblox.com, youtube.com, rolearn.dev and
rowatcher.com could not be opened from this session (DNS blocked). All findings come from web-search
snippets of those pages plus press, wikis and guide sites. Wherever a point rests on a third-party UI-kit
vendor or on general genre knowledge rather than a cited page, it is marked *(convention)*. Before you
spend art time, check it by playing Pet Simulator 99, Grow a Garden, Bubble Gum Simulator Infinity and a
"+1 strength per click" wall-breaker for 10 minutes each on a phone. We extract **patterns only**. No game's
names, art, characters, logos or exact screens are to be copied.

---

## 1. What top simulators share

| # | Shared pattern | Seen in / evidence | Source(s) |
|---|---|---|---|
| 1 | **Currency counter top-left** with a big icon, thick dark stroke and a "+" button that opens the shop's currency tab. Counters **tick up** to the new value instead of jumping. | Simulator UI kits; DevForum placement threads advise top/top-left for mobile because the thumbstick takes the bottom-left. | [S1], [S2], [S3], [S4] |
| 2 | **Square icon-tile menu on the left edge** (Shop, Pets/Items, Rebirth, Rewards, Codes…). Each tile has a **red notification badge** when something is claimable. | Simulator UI packs advertise red badges on Daily, Rewards, Quests and Rebirth; Mining-sim style games keep UI on the center-left and right edges. | [S3], [S1], [S5] |
| 3 | **Chunky "candy" buttons**: rounded corners, UIGradient top-light to bottom-dark, thick dark UIStroke, a darker "lip" under the face that the face moves down onto when pressed. The press is a size/position tween on down, with a reverse tween on up. | DevForum "3D button effect", "make buttons like Pet Simulator" and semi-skeuomorphic UI threads. | [S6], [S7], [S8], [S9] |
| 4 | **Color = meaning.** Green means buy or affordable, grey means can't afford, gold/yellow means premium or Robux, red means close or danger, blue means navigate or teleport. **Rarity tiers** use grey, green, blue, purple, gold/orange, then red or pink. | Rarity colors follow a WoW-style ladder for the lower tiers, but the top tier varies by game. | [S10], [S11], [S12] |
| 5 | **Feedback length scales with how often it happens.** Clicks get under 0.25 s, count-ups get 0.5–1 s, and only big moments get long sequences. Errors get a distinct sound plus a short red flash, not only text. | Game-feel course notes on feedback systems. | [S13] |
| 6 | **Reward popups are modal "YOU GOT" cards**: dimmed background, rays behind an icon, the amount counts up, then one big green button. The daily-reward screen **opens on join** when a reward is ready, with claimed, today and locked tiles and a big day-7 prize. | Roblox's Engagement Rewards package auto-pops on join (`isHiddenOnJoin = false`). UI kits describe the same 7-day layout. | [S14], [S3] |
| 7 | **Visible countdown timers** pull players back: "free gift in 2:14", a shop restock every 5 min, boost timers. Pet Simulator 99 gives easy **free gifts every ~5 min**. Grow a Garden's **5-minute shared seed-shop restock** is credited as a key retention driver. | Grow a Garden press coverage; BIG Games update notes. | [S15], [S16], [S17] |
| 8 | **Quests and goals on the right side of the screen**: always-visible small trackers with progress bars and a reward icon. Dailies may rotate. | PS99 shows its quests on the right of the screen. The Roblox quest-design guide cites a daily-quest popup that lays each quest out as a tile with its reward. | [S18], [S19] |
| 9 | **Onboarding = just-in-time.** Arrows or beams to the next goal, low early thresholds, the core loop completed within minutes, a "joyful moment" after the first loop, funnel analytics on each step. | Roblox onboarding and retention docs. | [S20], [S21], [S22] |
| 10 | **Server-wide events with banners**: weather or luck events that everyone in the server shares, announced in chat or a banner with a countdown. Rare finds are announced to the server, or to every server. | Grow a Garden weather and admin events, Fisch server events, RNG games with global messages. | [S23], [S24], [S25] |
| 11 | **Offline or AFK earnings, capped**, computed on rejoin and shown as a "while you were away" popup. Auto-farm passes sell when they remove repetitive input. Roblox's Creator Rewards discourages designs that rely on AFK play. | Grow a Garden's offline growth; idle-mechanics guides; Roblox Creator Rewards announcement. | [S15], [S26], [S27] |
| 12 | **Starter pack is the best-value offer**, available from spawn and surfaced by a popup at a meaningful moment (level-up, a loss). Use popups sparingly. Shops should communicate value clearly. Industry benchmark: a starter pack adds 2–10% revenue. | Roblox "Starter pack design" and "Recommended strategies" docs. | [S28], [S29] |
| 13 | **Rebirth/prestige is presented as a trade**: "lose X, gain +Y% forever", with a progress bar to the cost. | Muscle Legends rebirth guide (+5% per rebirth), Mining Simulator 2. | [S30], [S31] |
| 14 | **Friend boost**: commonly +10% per friend in the server, capped (5–20% shown in listings). The bonus is shown in the HUD. Use the cached `IsFriendsWith`, because it has misfired under API latency. | DevForum friend-boost threads. | [S32], [S33] |
| 15 | **Collection or index**: bestiaries/indexes with completion rewards. Event-only indexes give exclusive items. | Fisch bestiary event rewards. | [S34] |
| 16 | **Mobile first**: more than half of Roblox sessions are on mobile. Use `ScreenInsets.CoreUISafeInsets` for interactive GUIs, keep the UI minimal on small screens, keep the thumb zones (bottom-left stick, bottom-right jump) clear, and test in the Device Simulator. | Roblox mobile input, ScreenInsets and UI/UX docs. | [S35], [S36], [S2] |
| 17 | **Breakables show their requirement** *(convention)*: walls, rocks and props display the strength/size you need, green when you meet it and red when you don't, plus a "you can now break X!" moment when a new tier opens. Wall-breaker and mining sims lean on this for goal clarity. | +1 strength wall games; mining-sim backpack/sell loop. | [S31], [S37] |

---

## 2. Gap analysis: Snowball Smash today vs the genre

✅ = matches the genre, 🟡 = partial, ❌ = missing.

| Pattern | Our implementation | Status | Gap |
|---|---|---|---|
| Currency top-left + count-up | `UI.luau` `coinPill`/`coinIcon`/`coinsLabel`; count-up in `animate()` (lerp `dt*9`); punch in `onState` | ✅ | No "+" button on the coin pill to open the coin store. |
| Coin fly-to-counter | `coinFly(amount)` from `Effects.onSell` | 🟡 | Coins start at a **random spot near screen center**, not at the player. The server already sends the HRP position as arg `b` of the `"sell"` effect (`Gameplay.sell`), but `Effects.init` ignores it. Coins use a plain `Quad In` straight line, with no outward scatter first. |
| Left icon-tile menu with badges | `MENU` loop, `menuGrid` (2 columns on PC, 4×2 on touch), `badges[key]` "!" | ✅ | Badges are static: no pop-in, no idle wobble, no count. The Store and Codes tiles never badge. |
| Candy buttons | `button()`: gradient, stroke, `shine()`, hover 1.06, press 0.92 | 🟡 | No **3D lip/depth**, so pressing doesn't read as "pushing in". Unaffordable buttons are just `C.grey` and still invoke the server, then toast. There is no shake or red flash and no "Need X more". |
| Color semantics | `C` palette; green for buy, grey for locked | 🟡 | Robux buttons use `C.green`/`C.ice`, the same as coin buttons. The genre uses gold for premium. |
| Rarity tiers | none | ❌ | Skins (`Config.Skins`) and props have no rarity colors. Every popup in `floatText` is one of two colors. |
| Reward modal | none: rewards are `UI.toast` lines (`act()` → toast) | ❌ | Daily, playtime, codes, zone unlock and rebirth all show as a 40 px toast. That is the biggest "feels cheap" gap compared with the genre. |
| Daily auto-open on join | `renderers.Rewards` only opens when clicked; `badges.Rewards` | ❌ | Claimable dailies should pop on join. The day tiles have no "today" highlight and no big day 7. |
| Visible gift countdown on HUD | Timers only inside the Rewards window (`renderers.Rewards`, refreshed in the 1 s loop) | ❌ | The genre shows "🎁 FREE 2:14" on a HUD tile all the time. |
| Quests / goal tracker | Tutorial hints only (`state.Tutorial` 0–4 in `frame()`) | ❌ | Nothing tells a player past the tutorial what to do next. There are no dailies or quests. `TotalSnow`, `Smashed` and `BestSell` are already in `snapshot()`, so they are cheap to build on. |
| Onboarding arrows | `setBeam()` to the nearest sell pad when full; pulsing Upgrades tile at tutorial 2 | 🟡 | Good start. There is no beam to the **next gate** once you can afford it, and no "first sell" joyful moment beyond the normal sell. |
| Breakable requirements | Props carry a `Req` attribute (`tools/buildmap.luau:718`, `Balls.watchProps`) but show **no label** | ❌ | Players can't see what they can smash, and there is no "You can now smash X!" moment. |
| Server event banner | Spirit bar (`spirit`, `frame()`) turns into a Blizzard timer; `Fanfare` sound | 🟡 | There is no full-width announcement banner, screen tint or "almost awake (80%)" call to action. Blizzard start/end is only visible if you look at the bar. |
| Big-moment screens (zone/rebirth) | `confetti()` + `Fanfare` + toast | 🟡 | There is no title banner ("NEW ZONE!") and no screen flash. |
| Starter pack / shop | `renderers.Store`: one list of 70 px rows; Robux price buttons; "(Best Value)" in the product **name** | 🟡 | No tabs, ribbons or icons. Coin packs show "15x capacity", not the **actual coin amount** at your level. The starter pack is never surfaced outside the list. |
| Contextual upsell | `sellBtn` is only visible if you own AutoSell/VIP | ❌ | When the ball is FULL, the genre shows a locked "Sell anywhere" button that prompts the pass. |
| Window chrome | `window` 620×460, gold `header`, red round X, scale 0.85→1 Back 0.2 s | 🟡 | There is no background dim, no blur and no tabs. The window can't be closed by tapping outside it. |
| Friend boost | none | ❌ | It is a cheap social hook. |
| Offline earnings | none | ❌ | Optional (see P2). It must be capped. |
| Safe-area insets | `gui` uses `IgnoreGuiInset = false` and no `ScreenInsets` set | 🟡 | Set `ScreenInsets = CoreUISafeInsets` so the UI stays clear of notches. |
| Performance | HUD at 10 Hz, pooled popups, quality scaling (`Effects.quality`) | ✅ | New effects must respect `Effects.quality` and pool their instances. |

---

## 3. Implementation list

**Conventions for every item.**
- **Sizes** are in UI offset pixels **before** the root `uiScale`. `rescale()` already scales them: touch is 0.62–1.05 and PC is 0.55–1.15, so a 78 px tile is about 48 px on a 390 px-tall phone, which stays at or above the 44 px tap minimum.
- **"Mobile"** means `UserInputService.PreferredInput == Touch`, the branch already in `rescale()`.
- **Colors** are RGB.
- **Tweens** are `TweenInfo.new(time, style, dir)`.
- **New sounds** reuse the existing sprite names in `SoundSprite.luau` (`Click`, `Pop`, `Sell`, `Upgrade`, `Fanfare`, `Error`, `Whoosh`, `Gift`, `Blizzard`). Don't add audio uploads.
- **New per-frame work** goes in `animate()` only if it's a tween-free pulse. Everything else goes in the 10 Hz `frame()`.

### P0: do first (client-heavy, high impact, about 1–2 days total)

#### P0-1. Reward modal ("YOU GOT!") with a queue: `UI.luau`
Replace toast-only rewards for **daily, playtime, code, zone unlock, rebirth, product purchase**.

- **API.** `UI.reward({ title: string, lines: {{icon: string, text: string, color: Color3?}}, amount: number?, color: Color3? })`. It pushes to a queue `rewardQueue`. Only one modal shows at a time; the next one shows 0.15 s after the previous closes.
- **Dim.** Full-screen `Frame` (Size 1,1 scale; `ZIndex` 50, black). BackgroundTransparency tweens 1 → 0.45 in 0.2 s Quad Out. Tapping it does nothing (avoids accidental closes).
- **Card.** 440×340, centered (`AnchorPoint` 0.5,0.5; Position 0.5,0.5). Same style as `window`: corner 22, stroke 4.5 `C.dark`, gradient (110,180,255)→(40,100,205). `UIScale` goes 0.4 → 1 with `TweenInfo.new(0.35, Back, Out)`.
- **Rays.** A holder Frame 300×300 behind the icon (ZIndex card+1). It has 12 child Frames, each 18×300, AnchorPoint 0.5,0.5, Position 0.5,0.5, `Rotation = i*15`. Each is BackgroundColor3 (255,230,120) with a UIGradient on Transparency (keypoints 0:1, 0.5:0.35, 1:1), Rotation 90. In `animate()`, while the modal is open: `rays.Rotation += 25*dt`. On `Effects.quality < 1`, use 6 rays.
- **Icon.** 120×120 TextLabel emoji (or a skin color circle for skins), centered at y=120. It pops 0 → 1.15 → 1: Back Out 0.3 s, then Quad 0.1 s.
- **Title.** y=20, 400×50, gold (255,215,70), FredokaOne, `textStroke()` thickness 3.
- **Amount.** 400×56 at y=196. Count from 0 to `amount` over 0.6 s (Quad Out) with `Format.short`. Play `Click` at pitch 1.0 → 1.6 every 0.06 s while it counts (cap 10 ticks).
- **Button.** "AWESOME!" 240×64, `C.green`, at y=264 (P0-2 lip style). On click: close the card (scale 1 → 0.8 plus fade, 0.15 s), then, if `amount`, call `coinFly(amount, cardCenter)` (see P0-4).
- **Sounds.** `Gift` on open; `Fanfare` instead for zone/rebirth.
- **Wiring.** In `act()`, for `daily`, `playtime` and `redeem`, call `UI.reward` with `b` (the server message) instead of the toast. Server messages already look like "+1.2K 💰, 10 min 2x Snow ⚡" (`Shop.grantCoinsAndBoost`). Split on ", " into `lines`. Optional improvement: have `grantCoinsAndBoost` also return a table `{coins=, boost=, skin=}` as a third value so the client doesn't parse text. In `Effects.init`, for `"zone"`/`"rebirth"` with `mine`, call a hook `Effects.onBigMoment(kind, a)` that UI sets to a P0-7 banner (not a modal, so play isn't interrupted).

#### P0-2. Candy button v2: 3D lip, semantic colors, can't-afford feedback: `UI.luau` `button()`
- **Lip.** Make the TextButton a child of a holder Frame of the requested size; the face is the TextButton.
  - Holder: BackgroundTransparency 1.
  - `lip`: a Frame with the same size, Position (0,0,0,5), color = `color:Lerp(Color3.new(0,0,0), 0.35)`, corner 10, stroke `C.dark` 3, ZIndex face−1.
  - Face: Size (1,0,1,-5).
  - Press (`MouseButton1Down`/`InputBegan` Touch): face Position tweens to (0,0,0,4), 0.06 s Quad Out.
  - Release: back to (0,0,0,0), 0.12 s Back Out.
  - Keep the existing scale hover (1.06) **on PC only**, where `PreferredInput ~= Touch`, because touch fakes hover ([S7]).
  - Return the face, so callers keep working. Callers that set `AnchorPoint`/`Position`/`Size` must have those applied to the holder: move those three keys from `props` to the holder inside `button()`.
- **Semantic palette** (add to `C`):
  - `buy = (70,210,110)` (current `green`)
  - `cant = (120,128,145)`
  - `robux = (255,190,40)` with gradient (255,235,130)→(240,160,20), dark text stroke
  - `nav = (90,180,255)`
  - `close = (240,85,85)`
  - Robux buttons in `renderers.Store` switch to `C.robux` with text `"R$ " .. price` (keep the plain "R$" text; there is no reliable Robux glyph in FredokaOne).
- **Can't afford.** Add `button(props, color, onClick, opts)`, where `opts = { cost = number?, currency = "Coins" }`.
  - If `state.Coins < cost` when clicked, **do not call the server**.
  - Shake the holder: Position X offsets −8, +8, −6, +6, −3, 0, at 0.04 s each.
  - Flash the face's UIStroke to (255,60,60) and back to `C.dark` over 0.3 s.
  - Play `Error`.
  - Call `UI.toast("Need 💰 " .. Format.short(cost - state.Coins) .. " more!", "warn", true)`.
  - Use this for upgrade, zone and rebirth buttons.
- **Affordable shimmer.** When a `cost` button is affordable, add a white UIGradient on a child "Sheen" Frame (full size, BackgroundTransparency 0.6). Its Transparency keypoints are 0:1, 0.45:1, 0.5:0.2, 0.55:1, 1:1, at Rotation 20. Tween Offset X from −1 to 1 over 0.7 s Linear, repeated every 2.2 s (TweenInfo RepeatCount −1 with DelayTime 1.5). Skip it on `Effects.quality < 1`.

#### P0-3. Requirement labels on props + "You can now smash X!": `Balls.luau` (new `labelProps()`), `UI.luau`
- **Labels.** For each prop Model with `Req`, create one BillboardGui per prop on the client:
  - Size 120×36, `StudsOffsetWorldSpace` (0, radius + 3, 0), `MaxDistance = 70`, `AlwaysOnTop = false`, `LightInfluence = 0`.
  - Inside: a TextLabel "❄️ " .. `Format.short(req)`, FredokaOne, TextScaled, stroke 2.5 `C.dark`, on a pill Frame with corner 1,0 at BackgroundTransparency 0.25.
- **Pill color**, recomputed in `frame()` at 2 Hz (not every tick) against `state.Snow`:
  - green (70,210,110) when `state.Snow >= req`
  - orange (255,150,50) when `capacity >= req` but the ball isn't full enough yet
  - red (240,85,85) when `capacity < req` (you need upgrades)
- **Visibility.** Hide the label while `Crushed`, reusing `watchProp`'s `apply()`. With about 160 props and MaxDistance 70, roughly 10–25 are visible at once, so the cost is acceptable. On low graphics, set MaxDistance to 45.
- **New-tier moment.** Keep a sorted unique list of `(kind = model.Name, req)`. Whenever `Formulas.capacity(level)` first passes a new kind's `req` (track `lastTierShown` in a local variable; persisting it is optional):
  - Show a P0-7 banner "💥 You can now SMASH " .. kind:upper() .. "S!" in orange.
  - Play `Upgrade`.
  - Point the beam (P1-3) at the nearest such prop for 8 s.

#### P0-4. Coin fly from the world + scatter + gold coins: `UI.luau` `coinFly`, `Effects.luau`
- In `Effects.init` `"sell"`, pass the world position: `Effects.onSell(a, b)`. `b` is already the HRP position from `Gameplay.sell`.
- `coinFly(amount, worldPos?)`:
  - The start is `Camera:WorldToViewportPoint(worldPos)` if it is on screen, else the current screen-center rule.
  - **Phase 1, scatter:** each coin tweens to `start + random unit*(40..90)` px in 0.18 s Quad Out, scale 0.6 → 1.
  - **Phase 2, home in:** 0.45 s Quad In to the target, Size 34 → 22, Rotation ±30.
  - Stagger is `i*0.035`.
  - The count stays `clamp(floor(log10(amount+1)*2)+3, 4, 12)`, times `Effects.quality` (min 3).
  - Use a gold circle Frame (26×26, corner 1,0, gradient (255,245,170)→(240,170,30), stroke 2 (150,90,0)) rather than the 💰 emoji, so it reads as a coin at a glance and renders the same on every platform. Pool 16 of them instead of `new` + `Destroy` each time.
- On each landing, punch `coinPill`'s UIScale to 1.08 (0.08 s), then back to 1 (0.15 s Back).
- Add a "+" button on `coinPill`: 34×34, `C.buy`, at the right edge (AnchorPoint 1,0.5; Position 1,-6,0.5,0). It opens the Store on the Coins tab (P1-1).

#### P0-5. HUD right rail: free-gift timer, daily, starter offer: `UI.luau`
Add `rightRail` (UIListLayout).
- **PC:** vertical, AnchorPoint (1,0.5), Position (1,-12,0.5,-40), tiles 78×78, padding 10.
- **Mobile:** horizontal, AnchorPoint (1,0), Position (1,-12,0,12) under the Roblox top bar, tiles 64×64. It must not overlap `spirit` (centered, 420 wide): at the touch scale of about 0.63 on an 844 px viewport, spirit spans 290–554 px and the rail spans about 690–832 px, so they don't overlap. Keep the jump-button corner (bottom-right) empty.

Tiles use the `button()` style:
1. **🎁 Gift** (`C.gold`). The label under the icon shows the next unclaimed playtime gift countdown, `Format.time(left)`, or "CLAIM!" when ready. When ready, the badge shows the count of ready gifts and the tile wobbles: Rotation ±6° on a sine with a 1.2 s period, in `animate()`. A tap opens Rewards.
2. **📅 Daily** (`C.nav`). Shows "READY!" or `Format.time(dailyWait())`. When ready it has a badge plus wobble.
3. **⭐ Starter Pack** (`C.robux`). Only shows if `not state.BoughtOnce.StarterPack` **and** `Config.Products.StarterPack.Id ~= 0`. The label reads "R$ 49". A tap opens the P1-2 offer card.

Then move the Rewards badge logic from `frame()` into a shared `readyGifts()` helper. The left `MENU` "Rewards" tile can stay, so returning players find it where they expect.

#### P0-6. Daily reward pops on join; clearer streak tiles: `UI.luau` `renderers.Rewards`, `onState`
- In `onState` when `first`: if `dailyWait() <= 0`, `task.delay(2.5, …)` and open Rewards. This matches `isHiddenOnJoin = false` in Roblox's Engagement Rewards [S14]. Only do it when `state.Tutorial >= 2`, so a brand-new player's first 60 s stays on rolling.
- **Tiles.** The row height goes 56 → 78 and the card height 170 → 200.
  - **Claimed:** `C.buy` with a ✓ overlay.
  - **Today (claimable):** gold (255,205,60) with a 3 px white stroke that pulses (Transparency 0 ↔ 0.6, 0.8 s sine) and scale 1.08.
  - **Locked:** (60,80,120) at BackgroundTransparency 0.2.
  - **Day 7:** 1.6× width (Size `UDim2.new(1.6/7.6, -6, 1, 0)`; the other days use `1/7.6`), with a 🎨 icon and a "BIG!" ribbon. The ribbon is a red Frame 40×16 rotated 12° at the top-right.
- Claiming goes through P0-1 `UI.reward`.

#### P0-7. Announcement banner + screen flash: `UI.luau` (new `banner()`), `Effects.luau`
- `UI.banner(text, color, duration?)`:
  - Full-width strip: Size (1,0,0,86) on PC and (1,0,0,64) on mobile; Position y=110 below the spirit bar; BackgroundColor `color`; gradient white→(200,200,200) at Rotation 90; stroke `C.dark` 4.
  - Text 0.8 height, FredokaOne, stroke 3.
  - It enters from X scale −1 to 0 in 0.35 s Back Out, holds for `duration` (default 2.2 s), then exits to X scale +1 in 0.3 s Quad In.
  - It is queued like the modal, but **independently**.
- `Effects.flash(color, alpha)`: a full-screen Frame (ZIndex 60, `Active = false`) whose BackgroundTransparency goes from `alpha` (0.55 default) to 1 in 0.35 s Quad Out. Skip it if the player turned on low graphics. Keep it under 0.5 alpha (photosensitivity).
- **Uses:**
  - Zone unlock: banner "🗺️ NEW ZONE: " .. name .. " (x" .. mult .. " snow)" in the zone's `Color` darkened 20%, plus a white flash at 0.6.
  - Rebirth: banner "♻️ REBIRTH " .. n .. "! x" .. mult .. " SNOW FOREVER", purple, plus a purple flash.
  - Blizzard start (detect the `BlizzardEnd` attribute rising in `frame()`): banner "🌨️ BLIZZARD! x3 SNOW FOR EVERYONE", purple, 3 s, plus a `Blizzard` sound.
  - Blizzard end: a short toast only.
  - Snowman at ≥ 80% (`SpiritPoints/SpiritGoal`, once per cycle): banner "⛄ The Giant Snowman is almost awake! SELL to wake him!" in `C.nav`.
  - New smash tier: from P0-3.

#### P0-8. Safe area and window dim: `UI.luau`
- On `gui`, set `ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets` [S35]. Keep `IgnoreGuiInset = false`.
- **Window dim:** when `openWindow` runs, show a full-screen black Frame behind `window` (ZIndex below it) that tweens to BackgroundTransparency 0.5 in 0.15 s. It is a TextButton with `Text = ""` and `AutoButtonColor = false`, so **tapping it closes the window**.
- On PC only, add a `BlurEffect` (Size 0 → 10 in 0.2 s) to `Lighting`, and skip it on touch and on low graphics.
- Window open animation: change it to scale 0.6 → 1 with `TweenInfo.new(0.25, Back, Out)` and play `Pop`. On close, scale 1 → 0.85 plus `Visible = false` after 0.12 s.

### P1: next (needs small server additions, about 2–4 days)

#### P1-1. Store v2: tabs, cards, ribbons, real amounts: `UI.luau` `renderers.Store`, `Config.luau`
- **Tabs** at the top of `content`: "⭐ Passes", "💰 Coins", "⚡ Boosts", each a 150×44 `button()`. The active tab is `C.robux` and the others are `C.cant`. Use `storeTab` state, default "Passes".
- **Grid.** `UIGridLayout` with CellSize 180×220 (PC) and 170×210 (mobile), padding 12.
  - Card: icon 80×80 emoji at the top, name, one-line benefit, and a price button 150×50 in `C.robux`.
  - Owned passes show a green "OWNED ✓" stamp rotated −8°.
- **Coins tab.** Show the **actual amount**: `Format.short(math.floor(Formulas.capacity(state.Levels.Capacity) * p.CapacityCoins))`. This is exactly what `Monetization.grantProduct` grants (`Gameplay.capacity(data) * product.CapacityCoins`, with no rebirth multiplier).
- **Ribbons** (add `Tag` to `Config.Products` and `Config.GamePasses`):
  - `CoinsMedium.Tag = "POPULAR"` (blue)
  - `CoinsHuge.Tag = "BEST VALUE"` (red (235,60,60))
  - `StarterPack.Tag = "ONE TIME"` (gold)
  - `DoubleSnow.Tag = "TOP PICK"`
  - Drop "(Best Value)" from `CoinsHuge.Name`.
  - Ribbon: a 110×24 Frame rotated 0, at the card's top-left (−6,−6), white text, stroke 2.
- Order passes by price, ascending; Roblox guidance is to communicate value clearly and transparently [S29].

#### P1-2. Starter pack offer card, shown sparingly: `UI.luau`
- Reuse the P0-1 modal shell with a gold header: "⭐ STARTER PACK".
  - Two lines: "💰 " .. real coin amount, "⚡ 30 min 2x Snow".
  - A strikethrough "value" label is **not** used (it misleads kids); see [S28]'s caveat on aggressive popups.
  - Buttons: "R$ 49" in `C.robux` (prompts the product) and "Maybe later" as small grey text.
- **When it pops automatically:** at most **once per session**, and never in the first 3 minutes. Show it at the first of these:
  - after unlocking zone 2 (Pine Forest, about 6 min by `tools/test/pacing.luau`)
  - after the player taps an unaffordable zone button twice in one session
  - Never if bought or if `Id == 0`.
- Track `offerShownThisSession` client-side. This follows Roblox's guidance: available from spawn (the rail tile, P0-5), with popups at meaningful moments and sparingly [S28].

#### P1-3. Goal tracker + 3 daily quests: `UI.luau`, `Shop.luau`, `Data.luau`, `Config.luau`
- **"Next goal" pill (client only):** under the right rail. PC: 260×64 at (1,-12,0.5,60), AnchorPoint (1,0). Mobile: 230×52 under the rail row.
  - It picks the first of: the next affordable upgrade; the next zone (`state.Coins / zone.Cost`); the rebirth (`state.Coins / rebirthCost`).
  - Shows an icon, text like "Unlock Pine Forest", and a progress bar (`C.buy` fill, `Format.short(x) .. "/" .. Format.short(y)`).
  - At 100%, the pill wobbles, and **the beam** (`setBeam`) points to the gate for that zone. Find gates via `map.Gates` children with attribute `Zone`.
- **Daily quests (server):**
  - Add `Config.Quests = { {Id="Smash", Text="Smash %d props", Stat="Smashed", Goal={25,60,150}, Reward={Coins=4}}, {Id="Sell", Text="Sell %d times", Stat="Sells", …}, {Id="Roll", Text="Roll %s snow", Stat="TotalSnow", GoalCapacityMult={20,50,120}, …}, {Id="Gift", Text="Play %d minutes", …} }`.
  - On first load of a UTC day, `Shop` picks 3 and stores `data.Quests = { Day=…, List={ {Id, Base=statAtStart, Goal, Claimed} } }`. Add a `data.Sells` counter, incremented in `Gameplay.sell`.
  - New action `actions.claimQuest(i)`.
  - Add `Quests` to `snapshot()`.
- **UI:** a collapsible "📜 Quests 1/3" tab under the goal pill, opening 3 rows (260×54 each) with progress bars. Completed rows turn green with a "CLAIM" button that goes through `UI.reward`. A completed-quest badge also shows on the pill. Reset label: "New quests in 5:12:09".

#### P1-4. Contextual "Sell anywhere" upsell: `UI.luau` `sellBtn`
- Always create `sellBtn`.
  - With AutoSell/VIP: as now, `C.robux`.
  - Without: show it **only when `full`**, as "💰 SELL 🔒" in `C.cant` with a small "AUTO SELL" ribbon. A tap calls `promptPass(Config.GamePasses.AutoSell.Id)`. If the Id is 0, hide it.
- Hide it again 1 s after a sell.
- On mobile, `sellBtn` sits right of the snow bar, as today at (1,14,0,54). Check that it stays clear of the jump button at 0.62 scale. If it overlaps, put it above the bar: Position (0.5,0,0,-70), AnchorPoint 0.5,1.

#### P1-5. Rarity tiers for skins and props: `Config.luau`, `UI.luau`, `Effects.luau`
- Add `Config.Rarity`:
  - `{ Common=(200,205,215), Uncommon=(90,220,110), Rare=(70,160,255), Epic=(170,90,255), Legendary=(255,190,40), Mythic=(255,70,120) }`
  - Labels: "COMMON" through "MYTHIC".
- **Skins:** Classic=Common, Frost=Uncommon, Candy=Rare, Gold=Epic, Lava=Legendary, Rainbow=Mythic, Galaxy=Mythic.
  - `renderers.Skins`: card stroke and a rarity strip (full width, 22 px, at the bottom) in the rarity color.
  - Mythic gets an animated rainbow UIGradient (Rotation += 90*dt in `animate()` while the window is open).
- **Props:** map `req` per zone tier to rarity: the bottom 40% of the zone's reqs is Common, the next 25% Uncommon, then 20% Rare, 10% Epic, and the top 5% Legendary.
  - Smash `floatText` uses the rarity color.
  - Epic+ smashes add `Effects.flash(rarityColor, 0.75)` and a `Pop` at pitch 1.3.
  - This makes big smashes feel like "rare drops" with no new loot system.

#### P1-6. Badge juice: `UI.luau`
- When a badge flips to visible: UIScale 0 → 1 with Back Out 0.3 s, plus `Pop` at volume 0.5 (at most once per 2 s overall).
- While visible: rotation ±8° on a sine with a 1.4 s period (in `animate()`; only iterate the visible badges).
- Size 26 → 28. Show a **number** where it makes sense: Upgrades = count affordable, Rewards = count claimable.

#### P1-7. Size milestone / personal best: `UI.luau`, `Effects.luau`
- When `state.Snow` crosses 1K, 10K, 100K … (×10 steps) **for the first time ever** (store `data.BestBall` server-side, or compare with `TotalSnow` milestones client-side), show a banner: "🏔️ " .. Format.short(milestone) .. " SNOW BALL!" (gold) plus confetti at your ball.
- When a sell beats `state.BestSell`, show "NEW BEST SELL!" as the floatText prefix in gold at size 1.5. This feeds the global leaderboard, so add "Check the board in the village!" on the first one.

### P2: later (bigger systems)

| # | Change | Files | Spec |
|---|---|---|---|
| P2-1 | **Friend boost** | `Gameplay.rate`, `UI.luau` stats | +10% snow per friend in the server, cap +40% [S32]. Cache `IsFriendsWith` once per pair on join, in a pcall, and default to false on error (see the misfire report [S33]). Add a HUD pill under the rebirth pill: "👥 Friends +20%" in green (60,190,100), shown only when > 0. |
| P2-2 | **Smash Index** (collection) | new `renderers.Index`, `Data.luau` `data.Index = {[kind]=true}`, `Gameplay.smash` | 33 prop kinds as a grid of 110×120 tiles: silhouette (`C.dark`) until smashed once, then zone-colored with the name. A reward every 5 kinds (`UI.reward`), and a **"Complete Zone X" bonus of +10% snow in that zone**. A new MENU tile "📖 Index" with a badge for new entries. |
| P2-3 | **Snow Bank (offline)** | `Data.luau`, `Shop.luau`, `UI.reward` | On join, `away = min(now - LastSeen, 2h)`. Grant `away/60 * 0.1 * capacity` coins (10% of one ball per minute away, capped at 12 balls). Show a "❄️ While you were away…" modal with a "x2 (R$ 25)" product option. Keep it well below active income; this is a return hook, not an AFK farm [S26], [S27]. |
| P2-4 | **Weekly leaderboard + top-3 crown** | `Leaderboard.luau` | A second OrderedDataStore keyed `Week_<isoWeek>`. Show a 👑 BillboardGui over the current server's biggest ball (it is visible in thumbnails and clips). |
| P2-5 | **Shop restock / rotating daily deal** | `Shop.luau`, `renderers.Store` | One rotating "Deal of the hour" coin offer (an existing product at a real, shared global time, e.g. `os.time()//3600`). Show the countdown on its card. This copies the *timer* pattern [S16], not fake scarcity. |
| P2-6 | **Global announce for big moments** | `Event.luau` (MessagingService) | "⛄ The Giant Snowman woke up in another server!" plus server-wide rare moments, using the P0-7 banner [S25]. |
| P2-7 | **Number formatting polish** | `Format.luau` | Add `Format.commas(n)` for exact values under 1M in tooltips and the reward modal (genre UIs show "12,450" for small sums and "1.2M" for big ones) [S13]. Keep `Format.short` for the HUD. |
| P2-8 | **Image-based icons** | `UI.luau` | Replace emoji icons with one uploaded sprite sheet (ImageRectOffset), so icons look the same on iOS, Android and Windows. Emoji render differently on each platform; DevForum notes top games use image-based UI [S9]. |

---

## 4. Suggested build order

P0-2 (buttons) → P0-1 (modal) → P0-7 (banner/flash) → P0-4 (coin fly) → P0-5 (right rail) → P0-6 (daily pop)
→ P0-3 (prop labels) → P0-8 (safe area/dim). Then P1-1/P1-2 (store and starter pack, so monetization is
presentable before the Dec 19 public launch), then P1-3 (goals/quests), then the rest.

**Test checklist after P0:**
- Studio Device Simulator: iPhone SE landscape and iPad; check the right rail against the spirit bar, `sellBtn` against the jump button, and the banner against the toasts.
- Graphics level 1 with Low graphics on: no rays, shimmer, blur or flash.
- No `Instance.new` in a per-sell path. Coins, popups and rays are pooled or created once.

---

## Sources

- [S1] DevForum, *UI Placement Help*: https://devforum.roblox.com/t/ui-placement-help/3256770
- [S2] Roblox Creator Docs, *UI and UX design*: https://create.roblox.com/docs/production/game-design/ui-ux-design
- [S3] BuiltByBit, *Roblox Simulator UI Kit with 10 Menus*: https://builtbybit.com/resources/roblox-simulator-ui-kit-with-10-menus.134404/ ; *Vibrant Simulator UI Kit*: https://builtbybit.com/resources/vibrant-simulator-ui-kit.98929/
- [S4] DevForum, *Cash text tween up to the amount*: https://devforum.roblox.com/t/how-do-i-make-my-cash-text-tween-up-to-the-amount-from-the-old-amount/2662560/6 ; DevForum, *Currency effect like Pet Simulator 99*: https://devforum.roblox.com/t/how-to-i-achieve-this-currency-effect-like-pet-simulator-99/3137676
- [S5] DevForum, *Some advice on UI's needed* (Mining Simulator layout): https://devforum.roblox.com/t/some-advice-on-uis-needed/598157 ; *Feedback on Game UI*: https://devforum.roblox.com/t/feedback-on-game-ui/226311
- [S6] DevForum, *How can I make a 3D Button Effect?*: https://devforum.roblox.com/t/help-how-can-i-make-a-3d-button-effect-please/4040921
- [S7] DevForum, *Make buttons like pet simulator*: https://devforum.roblox.com/t/make-buttons-like-pet-simulator/3984742
- [S8] DevForum, *How To Make Semi-Skeuomorphic UI*: https://devforum.roblox.com/t/how-to-make-semi-skeumorphic-ui/1943325 ; Roblox Docs, *UI animation*: https://create.roblox.com/docs/ui/animation
- [S9] DevForum, *What should I change on this UI to make it more engaging* (top games use image-based UI): https://devforum.roblox.com/t/what-should-i-change-on-this-ui-to-make-it-more-engaging/3556871
- [S10] DevForum, *Need help on selecting value colors*: https://devforum.roblox.com/t/need-help-on-selecting-value-colors/793985
- [S11] TV Tropes, *Color Coded Item Tiers*: https://tvtropes.org/pmwiki/pmwiki.php/Main/ColorCodedItemTiers
- [S12] GGRecon, *I want games to decide on a rarity system*: https://ggrecon.com/articles/i-want-games-to-decide-on-a-rarity-system
- [S13] Kahibaro, *Roblox game design: Feedback systems*: https://kahibaro.com/course/64-roblox-game-design/5903-feedback-systems
- [S14] Roblox Creator Docs, *Engagement rewards* feature package: https://create.roblox.com/docs/resources/feature-packages/engagement-rewards
- [S15] Sportskeeda, *Why Grow a Garden is popular*: https://www.sportskeeda.com/roblox-news/why-grow-garden-popular ; GamerTweak: https://gamertweak.com/why-is-grow-a-garden-so-popular-on-roblox/
- [S16] Yahoo Tech, *Millions are flocking to grow virtual gardens*: https://tech.yahoo.com/gaming/articles/millions-flocking-grow-virtual-gardens-160456564.html ; PC Gamer: https://www.pcgamer.com/games/survival-crafting/i-played-the-roblox-hit-thats-pulled-in-10-billion-visits-and-while-im-not-sold-on-it-i-can-see-how-its-cultivated-a-mass-following
- [S17] BIG Games, *Pet Simulator 99 Update 77* (free gifts every 5 min): https://biggames.io/post/pet-simulator-99-update-77
- [S18] Pet Simulator wiki, *Ranks (PS99)*: https://pet-simulator.fandom.com/wiki/Ranks_(Pet_Simulator_99) ; ProGameGuides, *How to rank up fast in PS99*: https://progameguides.com/roblox/how-to-rank-up-fast-in-pet-simulator-99-roblox/
- [S19] Roblox Creator Docs, *Introduction to quest design*: https://create.roblox.com/docs/production/game-design/introduction-to-quest-design
- [S20] Roblox Creator Docs, *Onboarding*: https://create.roblox.com/docs/production/game-design/onboarding ; *Onboarding techniques*: https://create.roblox.com/docs/en-us/production/game-design/onboarding-techniques
- [S21] DevForum, *Improving Onboarding through Funnel Events*: https://devforum.roblox.com/t/improving-onboarding-through-funnel-events/3064458
- [S22] Roblox Creator Docs, *Retention*: https://create.roblox.com/docs/production/analytics/retention
- [S23] Beebom, *All Grow a Garden weather events*: https://beebom.com/grow-a-garden-weather-events ; Sportskeeda, *When admin abuse starts*: https://www.sportskeeda.com/roblox-news/when-admin-abuse-start-grow-garden
- [S24] Deltia's Gaming, *Aurora Borealis server event in Fisch*: https://deltiasgaming.com/?p=175663
- [S25] DevForum, *Brainrot RNG bulletin board* (global rare-roll messages, server luck events): https://devforum.roblox.com/t/brainrot-rng-bulletin-board/3026054
- [S26] creation.dev, *Idle mechanics*: https://www.creation.dev/glossary/idle-mechanics ; *Roblox passive income guide*: https://www.creation.dev/learn/roblox-passive-income-guide ; DevForum, *AFK thing in game*: https://devforum.roblox.com/t/afk-thing-in-game/3370570
- [S27] DevForum, *Introducing Creator Rewards*: https://devforum.roblox.com/t/introducing-creator-rewards-earn-more-by-growing-the-community/3777628
- [S28] Roblox Creator Docs, *Starter pack design*: https://create.roblox.com/docs/production/game-design/starter-pack-design ; DevForum, *Starter pack price points poll*: https://devforum.roblox.com/t/poll-starter-pack-price-points/397653
- [S29] Roblox Creator Docs, *Recommended strategies*: https://create.roblox.com/docs/get-started/strategies ; *Monetization foundations*: https://create.roblox.com/docs/production/game-design/monetization-foundations
- [S30] Driffle, *Muscle Legends rebirth guide*: https://driffle.com/blog/muscle-legends-rebirth-guide-costs-gains-losses/
- [S31] ProGameGuides, *Mining Simulator 2 money/rebirth guides*: https://progameguides.com/roblox/how-to-get-money-fast-in-roblox-mining-simulator-2/ , https://progameguides.com/roblox/how-to-rebirth-fast-in-roblox-mining-simulator-2/
- [S32] DevForum, *Making a friend boost system*: https://devforum.roblox.com/t/2392990
- [S33] DevForum, *IsFriendsWith() may be critically failing*: https://devforum.roblox.com/t/isfriendswith-may-be-critically-failing-and-causing-enormous-economy-disruption/3243290
- [S34] Sportskeeda, *Fisch Fischfest bestiary guide*: https://www.sportskeeda.com/roblox-news/roblox-fisch-fischfest-bestiary-guide
- [S35] Roblox Creator Docs, *ScreenInsets*: https://create.roblox.com/docs/reference/engine/enums/ScreenInsets ; DevForum, *Notched Screen Support*: https://devforum.roblox.com/t/notched-screen-support-full-release/2074324
- [S36] Roblox Creator Docs, *Mobile input*: https://create.roblox.com/docs/input/mobile ; *Device Simulator*: https://create.roblox.com/docs/studio/device-simulator
- [S37] Earnaldo, *+1 Muscle to Break Walls guide*: https://earnaldo.com/blog/1-muscle-to-break-walls-free-robux-guide
- Market context: Rowatcher, *Top 10 Roblox games by players, March 2026*: https://rowatcher.com/news/top-10-roblox-games-by-players-march-2026-data-breakdown ; Steal a Brainrot rarity tiers: https://www.sportskeeda.com/roblox-news/all-secrets-steal-brainrot ; Bubble Gum Simulator Infinity secret pets: https://www.sportskeeda.com/roblox-news/what-secret-pets-bubble-gum-simulator-infinity ; Snow Shoveling Simulator: https://allroblox.com/en/game/snow-shoveling-simulator/
