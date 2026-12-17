# Research: phone HUD sizing in top Roblox simulators (copy-this numbers)

Date: 2026-12-17. Research only; no game code was changed.

**Method.** I pulled real phone gameplay frames (landscape, Roblox touch jump button visible) from YouTube.
These are the auto-generated `maxres1/2/3.jpg` frames, not creator thumbnails. I removed letterbox bars and
measured every HUD element against the **screen height (H)**. Element sizes stay constant in %H across
16:9 and 20:9 phones; only the width changes. Frames are saved in
`/tmp/claude-0/s/415262264311/scratchpad/hudshots/<game>/`, with gridded copies in `.../scratchpad/grids/`.

Measurement error is about ±1%H, because frames are 576–720 px tall and some are compressed. Everything
is measured by eye against a 5%H grid, so treat each number as an **estimate**. As a sanity check I used
Roblox's jump button, which is 70 pt on every phone: it measured 15–19%H in all frames, which is what a
360–393 pt tall screen should show.

---

## 1. "Copy this": medians across the top games (fractions of screen height H)

On a 390 pt tall phone (iPhone 13/14), 1%H = 3.9 pt. On a 360 dp Android, 1%H = 3.6.

| Element | Median of top games | In pt on 390-pt phone | Range seen |
|---|---|---|---|
| **Total HUD coverage** (bounding boxes, excluding Roblox's own controls) | **≈ 13.5 % of screen area** | – | 4 % (Grow a Garden) to 23 % (PS99, Muscle Legends) |
| **Side menu button (square icon)** | **8.5 %H** visible icon, plus a small label under it | 33 pt | 7.5–11.8 %H |
| **Side menu pitch** (centre to centre) | **10 %H** | 39 pt | 7–14 %H |
| **Menu shape** | **1 column on the left** (SAB, Blade Ball, Muscle Legends, PSX). Busier games use small grids: 3×3 (PS99), 4×2 (BGSI). | – | – |
| **Menu vertical span** | **top edge 26 %H, bottom edge 66 %H** | 101–257 pt | top 19–33 %H, bottom 50–71 %H |
| **Menu left margin** | the device safe-area inset + about **2 %H** (no notch: 2–4 %H; notched iPhone: about 15 %H, which is the 59 pt Dynamic Island inset) | – | – |
| **Buttons visible at once** (menu clusters, excluding hotbar and currencies) | **about 6–7** | – | 3 (Steal a Brainrot) to about 17 (Muscle Legends) |
| **Currency pill height** | **6.7 %H** per currency row | 26 pt | 4–11 %H |
| **Currency pill width** | **about 40 %H** (pill-style games) | 156 pt | 31–47 %H |
| **Currency position** | left side, mid-to-low (4 of 8 games: PS99, GaG, SAB, BGSI); 2 at the top (BSS, Muscle), 2 mid-right (Blade Ball, PSX) | – | – |
| **Right column** (where used) | top 20 %H, bottom **≈ 72 %H**, icons 11 %H in BGSI | – | ends at 60–77 %H |
| **Gap above the jump button** | **≈ 7 %H** between the right column and the top of the jump ring (the jump ring's top sits at about 77–80 %H) | 27 pt | 2.5–9 %H |
| **Bottom-centre hotbar / action slot** | **14 %H** square slots, 1–5 %H above the bottom edge | 55 pt | 11–23 %H |
| **Hotbar width** | 1 to 7 slots; a 6–7-slot bar is **78–91 %H** wide, centred | – | – |
| **Clear zones every game keeps** | the centre third of the width between about 15 %H and 80 %H (only short-lived popups go there); the bottom-left about 32 %H (thumbstick); the bottom-right jump square | – | – |
| **Top-right corner** | nearly empty: Roblox's "⋯" button lives there; at most one small icon (BSS "?", Muscle calendar) | – | – |

**In one sentence:** menu buttons are 8.5 %H icons on a 10 %H pitch, in one column (or 2–3 columns at most)
on the left, from 26 % to 66 % of the screen height. Currencies are 6.7 %H × 40 %H pills. The bottom-centre
hotbar is 14 %H slots. A right column, if any, ends 7 %H above the jump button. The whole HUD stays around
13 % of the screen.

---

## 2. Per-game measurements (phone frames)

The %H values are fractions of the in-game screen height. "Cov." is the union of HUD bounding boxes as a
% of screen area.

| Game (frame) | Aspect of frame | Menu buttons (size, count, grid, vertical span) | Currency | Right side | Bottom | Cov. |
|---|---|---|---|---|---|---|
| **Pet Simulator 99**, mid-game phone (`R48RM-anWd8` f2)¹ | 1.78 (cropped from a wider phone) | 8.3 %H icons, pitch 10.4 %H, **3 cols × 3 rows** = 9, 26–56 %H, flush to the left edge | 2 rows, 5.5 %H text+icon, about 17 %H wide, at 59–72 %H, left | quest list as text only (no panel) 26–65 %H; "Rewards" button 7.6 %H tall × ≥26 %H wide at 69–77 %H | inventory button 14 %H at bottom centre; potion/boost tray (3 rows of 5.5 %H icons) bottom-left, 76–97 %H | **23 %**¹ |
| Pet Simulator 99, new account (`x2N96oPDB68` f1) | 2.14 | 3 small item icons at 33–40 %H; basket 6 %H | 2 rows, 7 %H, left, at 52–68 %H | – | inventory button 13 %H | (low; early game) |
| **Grow a Garden** (`d90GQVAKrxY` f1, Android) | 1.78 | **3 text buttons along the top centre** (SEEDS / GARDEN / SELL): 6 %H tall, 15–25 %H wide, row 67 %H wide at 16–22 %H; "Shop" 4.6 %H at 55 %H on the left | plain text, 4 %H, bottom-left corner | none | 1 tool slot, 14 %H, bottom centre | **4 %** |
| **Bee Swarm Simulator** (`YZXFCt1NtrQ` f2) | 2.22 | **6 icons in one row** under the topbar, 7.5 %H, pitch 8.9 %H, at 23–30 %H, 4 %H from the left; buff row of 4.7 %H icons above it | 2 bars (Honey, Pollen) at the top: 5.2 %H tall × about 47 %H wide each | "?" 6 %H | **7-slot hotbar**, 11 %H slots, 78 %H wide, 84–95 %H | **9.5 %** |
| **Steal a Brainrot** (`9ViJPny_ICc` f3, iPhone; same in `CrJcUQRFntU`) | 2.16 | **1 column × 3** (Index / Rebirth / Shop), 8.8 %H icon + label = 11 %H, pitch 11 %H, 33–68 %H, x starts at 15 %H (notch inset) | plain text "$9.02T", 6 %H, bottom-left | timers row (5 %H icons) bottom-right, left of the jump button | **6-slot hotbar**, 14 %H slots, 91 %H wide, 85–99 %H | **10 %** |
| **Blade Ball** (`TsoOh-HxS3g` f1) | 2.14 | **1 column × 7** small text buttons, 4.5–5 %H tall × 16 %H wide (Skills is 10 %H), 19–68 %H, 2.5 %H from the left; Extra / Info / Settings sit in the topbar row | coin pill on the right: 7.4 %H × 31 %H at 21–29 %H | Block / Ability action buttons, 17 %H squares at 32–70 %H, **9 %H above the jump button** | none | **10 %** |
| **Bubble Gum Simulator INFINITY** (`83KHnS0tyjY` f1) | 2.22 | **4 cols × 2 rows** = 8 icons, 7.8 %H (+label), pitch 9.5 %H, block 38 %H wide at 32–50 %H, 13 %H from the left | **3 stacked pills**, 7.3 %H × 44 %H, pitch 10 %H, at 53–80 %H on the left | **1 column × 4** big icons (Shop / Season / Items / Index), 11 %H + label, pitch 14 %H, 17–72 %H, 7 %H above the jump button | height-progress bar, 6 %H thick × 82 %H wide, bottom centre | **18 %** |
| **Muscle Legends** (`LusK5L1Ezho` f1) | 2.23 | **1 column × 5** text buttons, 6.1 %H × 21 %H, pitch 8.4 %H, 31–71 %H, 12 %H from the left | 2 big pills at the top centre, 11 %H × 34 %H each, plus Settings / Wheel / Auto-Lift on the same row | 3 wide buttons + 2×2 icons (9.6 %H), 19–77 %H, **only 2.5 %H above the jump button** | 3 tool slots, 13.6 %H | **22 %** (the densest) |
| **Pet Simulator X** (`W4n5eGvAT74` f3, iPhone 8, 16:9) | 1.78 | **1 column × 3** round buttons, 11.8 %H, pitch 14 %H, 25–66 %H, 2 %H from the left | 3 pills on the right, 8.3 %H × 40 %H, pitch 10.5 %H, at 31–60 %H | (the pills) | pets button 19 %H (+label); potion row 8 %H icons bottom-left | **17 %** |

¹ The PS99 phone frame is a horizontal crop of a wider phone screen: the left edge is cut, but the top
bar and the bottom are intact, so the %H values hold. On the full-width phone, coverage would be about 19 %.

**Not measured from phone footage (PC only, labelled):**
- **Steal a Brainrot, PC** (`4SyRz54XLFQ` f1, mouse cursor visible): menu is **2 cols × 3 rows** (Shop, Rebirth,
  Index, Duels, Trade, Codes), 10.7 %H cells, at 34–68 %H. On the phone frames above it is **1 column × 3**:
  **SAB collapses the menu from 6 to 3 buttons on phones.** The two videos may be different game versions,
  so this is an estimate.
- **Pet Simulator 99, PC** (`EFCPGkBHuyM` f2, cursor visible): the left grid is 3 × 2 at 7.6 %H, the same layout
  as on phone.
- Fisch and Anime Fighting Simulator: no usable phone frame with the HUD visible, so not measured.
- A "Steal It All!" video (`THFwbtVDnjA`) was **excluded**: it is a non-Roblox clone app.

### What the successful games do on phones (patterns)
1. **Small icons, big hotbar.** Menu icons are about 8.5 %H (≈33 pt). The primary actions (hotbar or tool
   slots, PS99 inventory, Blade Ball Block / Ability) are much bigger, at 14–17 %H.
2. **They hide or collapse menus.** SAB shows 3 buttons on phone versus 6 on PC. Grow a Garden has only
   4 buttons in total. PS99 shows its quests as bare text with no panel.
3. **Left stack from about 26 % to 66 % of the height.** It never goes into the bottom-left thumbstick
   third, and never above about 19 % (where Roblox's topbar is).
4. **Right column (if any) stops about 7 %H above the jump button.** Top-right stays empty for Roblox's "⋯".
5. **The centre stays clear.** Big numbers and quest text float as text without panels.
6. Coverage of about 10 % is typical (BSS, SAB, Blade Ball). PS99, BGSI and Muscle Legends go to 18–23 %,
   and they are visibly cluttered in the frames.

---

## 3. Brief: device viewports and Roblox's own controls

### Viewport (`Camera.ViewportSize`, in points / dp), landscape
On iOS, GUI units are UIKit points. On Android they behave like dp: a 1920×1080 phone runs at about
640×360 (DevForum, Nexus 5 report). The Android rows in this table are estimates from typical dp sizes.

| Device | Aspect | Viewport (pt) | Safe-area insets (L / R / bottom) | ScreenGui with CoreUISafeInsets (approx.) |
|---|---|---|---|---|
| iPhone SE 2/3 | 16:9 | 667 × 375 | 0 / 0 / 0 | 667 × 317 (minus the 58 topbar) |
| iPhone 13 / 14 | 19.5:9 | 844 × 390 | 47 / 47 / 21 | about 750 × 311 |
| iPhone 14 Pro / 15 / 16 | 19.5:9 | 852 × 393 | 59 / 60 / 21 | **733 × 313** (Roblox's own example) |
| iPhone 15/16 Pro Max | 19.5:9 | 932 × 430 | 59 / 59 / 21 | about 814 × 351 |
| Galaxy S2x (FHD+) | 19.5:9 | about 780 × 360 (est.) | punch-hole, small | about 780 × 302 |
| Galaxy A5x | 20:9 | about 915 × 412 (est.) | small | about 915 × 354 |
| Low-end 720×1600 Android | 20:9 | about 800 × 360 (est.) | 0 | about 800 × 302 |
| iPad 9th gen / 10th gen | 4:3 / 1.44 | 1080 × 810 / 1180 × 820 | 0 / 0 / 20 | – |
| Android tablet 16:10 (Tab A8) | 16:10 | about 1280 × 800 (est.) | 0 | – |

- **Topbar / GuiInset:** 58 pt tall since the 2024 topbar change (it was 36 before). Roblox's own
  `GetInsetArea` docs example for a phone returns `None = -59,-58,792,334` and `CoreUISafeInsets = 0,0,733,313`.
  One DevForum post says mobile stays at 48; this is unresolved, so always read `GuiService:GetGuiInset()`
  and `TopbarInset` at runtime, not at the first frame, where it is still 0.
- `ScreenInsets.CoreUISafeInsets` (which our HUD uses) = device safe area + Roblox core UI. Use it for buttons.
  `DeviceSafeInsets` covers only notches. `GuiService.ViewportDisplaySize` buckets screens into Small, Medium
  and Large, but Small covers both phones and tablets.

### Roblox touch controls (PlayerModule source, current client)
The rule, in TouchGui units. TouchGui is a ScreenGui with the default insets, so these are measured inside
the area below the topbar:
- **Jump button:** `minAxis = min(AbsoluteSize.X, AbsoluteSize.Y)`; small screen if `minAxis <= 500`
  (every phone).
  - **Phones:** size **70**, `Position = UDim2.new(1, -95, 1, -90)`. It occupies x from W−95 to W−25 and
    y from H−90 to H−20.
  - **Tablets** (min > 500): size **120**, `Position = UDim2.new(1, -170, 1, -210)`. It occupies x from
    W−170 to W−50 and y from H−210 to H−90.
  - With avatar "ability controls" turned on: 72 / 120, inset 64 / 100–112.
- **Dynamic thumbstick** (the default): it appears where the player touches, anywhere in the **left 40 % of the
  width × bottom 2/3 of the height**.
  - Resting ring on phones: 74 pt wide, centred at (66, H−56).
  - Resting ring on tablets: 148, centred at (132, H−112).
  - The classic thumbstick is 70 / 120.
- **On a 390-pt phone**, the jump button is about **18 %H** square, and its top edge sits at about **77 %H**
  of the screen. The thumbstick's resting ring reaches up to about 76 %H.

---

## 4. What this means for our numbers (`src/client/UI.luau` → `rescale()`, touch branch)

On every phone the `min(vp.X/1200, vp.Y/700)` term is decided by the height, because every phone is wider
than 1.71:1. So `uiScale ≈ vp.Y/700`, and **an element's size as a fraction of H is simply GUI/700**.
Positions also shift down by the 58-pt topbar inset (≈15 %H), because the ScreenGui uses CoreUISafeInsets.

| Our element | Now (GUI → %H) | Top-game median | Verdict / what to set |
|---|---|---|---|
| Menu cell 56, pad 8 | 8.0 %H icon, 9.1 %H pitch | 8.5 %H icon, 10 %H pitch | **Size is fine.** Keep 56–60 GUI cells and raise the pad to 10–12 so the pitch reaches 10 %H. |
| Menu shape: 5 × 2 at (12,136) | 45 %H wide × 17 %H tall; spans about 34–52 %H | 1 column (or a grid of at most 4 × 2 / 3 × 3) at 26–66 %H | 5 columns is wider than any top game; BGSI's 4 × 2 is the widest seen (38 %H). **Change to 2 cols × 3 rows (5 buttons + "More") or 2 × 4.** Top edge ≈ 26 %H of the screen (y ≈ 75 GUI inside the safe area); bottom ≤ 66 %H. |
| 10 menu buttons + 4 rail = 14 visible | 14 | ≈ 6–7 (max 12–17 in the cluttered games) | **Collapse on phones:** show about 6–8, and put the rest behind "More". This is what SAB does on phone (6 → 3). |
| Right rail: 4 × 52 in the top-right row | 7.4 %H tiles in the top-right corner | top-right is left empty; the right column runs 20–72 %H | **Move the rail into a vertical right column** at 20–60 %H with 8.5 %H tiles (60 GUI), ending ≥ 7 %H above the jump ring (bottom ≤ 70 %H). |
| Coin / rebirth pills 270 × 94 | 39 %H wide, 2 × 6.7 %H | 40 %H × 6.7 %H per row | **Matches. Keep.** |
| Spirit bar 330 × 62, top centre | 47 %H × 8.9 %H | top bars: 5.2 %H (BSS), 11 %H (Muscle) | **Thin it to 40–45 GUI** (≈6 %H). Width is fine (BSS bars are 47 %H). |
| Snow bar 340 × 50 + SELL/AUTO 104 × 56 | bar 49 %H × 7.1 %H; buttons 15 × 8 %H; block about 74 %H wide | bottom hotbar 14 %H slots, 78–91 %H wide | **Not oversized.** SELL/AUTO are primary actions, and top games make those 14 %H. Keep them **at least 8 %H tall** (31 pt); 10–12 %H is closer to the 44-pt touch guidance. Keep the block clear of the thumbstick zone (left 40 %) and the jump square: the block is centred and 74 %H ≈ 34 % of the width on 19.5:9, so it fits. |
| Toasts 430 wide at y 84 | 61 %H wide at about 27 %H | short-lived popups: PS99 quest card is 48 %H × 21 %H | **Narrow to ≤ 380 GUI (≈ 54 %H), at most 2 stacked**, and auto-hide. |
| Total coverage | ≈ 12 % (iPhone 14) to 14 % (SE), as nominal bounding boxes | median 13.5 % | Nominal sizes are **already at the median**. If the phone still looks covered, the cause is probably things outside the nominal frames (labels or badges overflowing, windows, stacked toasts) or the 14 visible buttons. **Target ≤ 12 %, hard cap 15 %, measured on 667 × 375 and 844 × 390.** |

### Per aspect-ratio recommendations
| Class | Example viewport | HUD coverage target | Menu | Min touch target | Min text |
|---|---|---|---|---|---|
| Small 16:9 phone | 667 × 375 | ≤ 12 % (cap 15 %) | 2 cols × 3 rows on the left + "More"; rail as a right column of 4 | 44 pt hit box (icon can be 8.5 %H ≈ 32 pt with invisible padding to 44) | about 12 pt; nothing below 11 pt (≈ 3 %H) |
| Modern 19.5–20:9 phone | 844 × 390, 800 × 360 | ≤ 12 % (the extra width is free space; don't widen the HUD) | same; you can add 1–2 more buttons in the left column | same | same |
| Tablet (4:3, 16:10) | 1180 × 820, 1280 × 800 | ≤ 10 % | full 10-button menu (2 cols × 5) fits; the jump button grows to 120 pt and sits higher (bottom 210 pt is taken) | 44 pt | 14 pt |

- **UIScale:** scale by the **short side** (height): `vp.Y/700` on phones. The current `min()` already
  resolves to height on all phones, and the measured games keep sizes constant in %H across aspect ratios.
  Keep the `min()` so 4:3 tablets get width-limited and stay compact.
- **Touch targets:** Apple's HIG says 44 × 44 pt; Android says 48 × 48 dp. The top games' *visible* icons
  are smaller (≈33 pt), but their pitch is ≈39 pt. Use an 8.5 %H icon inside a ≥ 11 %H (44 pt) hit frame
  where space allows.
- **Text:** Roblox's docs only say to use the smallest legible size and to respect `PreferredTextSize`. Our
  labels use TextScaled, which ignores PreferredTextSize. Add a `UITextSizeConstraint` with
  MinTextSize ≈ 11–12.

---

## 5. Sources

Phone gameplay frames (YouTube auto-frames at `https://i.ytimg.com/vi/<id>/maxres{1,2,3}.jpg`):
- Pet Simulator 99: https://www.youtube.com/watch?v=R48RM-anWd8 , https://www.youtube.com/watch?v=x2N96oPDB68 , https://www.youtube.com/watch?v=XtB9qJx-BQ8 , https://www.youtube.com/watch?v=NCW7xwz34L4 ; PC: https://www.youtube.com/watch?v=EFCPGkBHuyM
- Grow a Garden: https://www.youtube.com/watch?v=d90GQVAKrxY , https://www.youtube.com/watch?v=k9o1tl47bR4
- Bee Swarm Simulator: https://www.youtube.com/watch?v=YZXFCt1NtrQ , https://www.youtube.com/watch?v=KE0KksSvIPo
- Steal a Brainrot: https://www.youtube.com/watch?v=9ViJPny_ICc , https://www.youtube.com/watch?v=CrJcUQRFntU ; PC: https://www.youtube.com/watch?v=4SyRz54XLFQ
- Blade Ball: https://www.youtube.com/watch?v=TsoOh-HxS3g , https://www.youtube.com/watch?v=CIrX22P3BFI
- Bubble Gum Simulator INFINITY: https://www.youtube.com/watch?v=83KHnS0tyjY
- Muscle Legends: https://www.youtube.com/watch?v=LusK5L1Ezho , https://www.youtube.com/watch?v=47oh2MvaczA
- Pet Simulator X (iPhone 8): https://www.youtube.com/watch?v=W4n5eGvAT74

Roblox engine / docs:
- TouchJump, DynamicThumbstick, TouchThumbstick, ControlModule source (client tracker mirror): https://github.com/MaximumADHD/Roblox-Client-Tracker/tree/roblox/scripts/PlayerScripts/StarterPlayerScripts/PlayerModule.module/ControlModule
- GuiService (GetGuiInset, TopbarInset, GetInsetArea phone example, ViewportDisplaySize, PreferredTextSize): https://create.roblox.com/docs/reference/engine/classes/GuiService
- ScreenInsets enum: https://create.roblox.com/docs/reference/engine/enums/ScreenInsets
- Adaptive design guidelines (collapse less-important buttons into a menu on small screens; legible text): https://create.roblox.com/docs/production/publishing/adaptive-design
- Cross-platform development: https://create.roblox.com/docs/projects/cross-platform
- Position and size UI objects (avoid the thumbstick and jump zones): https://create.roblox.com/docs/ui/cross-platform-design
- ViewportDisplaySize announcement: https://devforum.roblox.com/t/full-release-build-cross-platform-ui-with-the-viewportdisplaysize-api/3880384
- Topbar height 58: https://devforum.roblox.com/t/how-tall-is-the-roblox-top-bar/3248916 ; https://devforum.roblox.com/t/what-are-the-new-topbar-inset-dimensions/3237388
- Android GUI units (≈640×360 on a 1080p phone): https://devforum.roblox.com/t/phone-resolution-smaller-in-roblox/28049
- Notched screen support / SafeAreaCompatibility: https://devforum.roblox.com/t/notched-screen-support-full-release/2074324
- Touch target guidance: Apple HIG, 44 × 44 pt (https://developer.apple.com/design/human-interface-guidelines/accessibility); Android, 48 × 48 dp (https://support.google.com/accessibility/android/answer/7101858)
