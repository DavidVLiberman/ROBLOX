# Snowball Smash launch checklist · Dec 15–19, 2026

**Owner only.** Complete the following steps under the intended creator account or group owner. The proposed broad launch is Saturday, Dec 19 at noon Eastern. No settings, payments, publication or purchases happen through this checklist.

## 1. Check access today

- [ ] Use an account in good standing at least two days old. At 18 or older, use **Roblox → Settings → Account Info → Continue with ID** and complete [ID verification](https://create.roblox.com/docs/production/publishing/account-verification) directly with Roblox. Under 18, use facial age estimation. In **Settings → Security**, turn on [2-Step Verification](https://en.help.roblox.com/hc/en-us/articles/212459863-Add-2-Step-Verification-to-Your-Account). Never send documents or codes to the team.
- [ ] From the approved local build, use **Studio → File → Publish** and choose the correct creator and game. Confirm the existing start place for updates. When ready to release, choose **Continue**, answer the age-restricted content question accurately and follow the Publish prompts.
- [ ] In [Creator Dashboard](https://create.roblox.com/dashboard/creations) select Snowball Smash. Fill in **Publish settings → Game details** with name, description and genre. Open **Publish settings → Content ratings → Get a rating**. Complete the entire [questionnaire](https://create.roblox.com/docs/production/promotion/content-ratings#generate-ratings), including the most mature content players may encounter. Review the preview and select **Send**. Kids permits Minimal or Mild. Select also permits Moderate.
- [ ] For all-ages reach, check whether an active Roblox Plus or Premium subscription has run for two consecutive months. If it qualifies, skip the standard fee. Otherwise review **Audience → Reach → Experience reach → Refundable publishing fee → Pay**. Confirm **Pay 1,000** only if choosing the standard fee. Read the terms shown before paying. Roblox's [publishing guide](https://create.roblox.com/docs/production/publishing/publish-games-and-places#optional-fees) and [Kids and Select FAQ](https://create.roblox.com/docs/production/publishing/kids-and-select#frequently-asked-questions) describe different refund conditions.
- [ ] When the build is ready, open **Publish settings → Manage Audience → Manage access → Public**, disable **Friends** restriction, then **Save Changes**. Verify which audience has access. During evaluation, invite age-checked players aged 16+ to play voluntarily. Roblox evaluates account tenure, play history and platform spend. No purchase in this game is required. Check **Manage Audience** daily for the [100 unique highly engaged plays within 60 days and safety review](https://create.roblox.com/docs/production/publishing/kids-and-select#publishing-requirements). The dashboard updates hourly.

## 2. Decide by Thursday, Dec 17 at 11 AM ET

The Saturday eligibility check is at 11 AM. Thursday evening leaves less than 48 hours.

- [ ] If eligibility is pending, keep the [preview-only fallback](post-queue.md) or review the optional expedited route. Under **Audience → Reach → Experience reach**, the blue alert's gray **Pay** button opens the **Pay 50,000** confirmation for qualified creators. This is a separate owner decision. The [48-hour review](https://create.roblox.com/docs/production/publishing/publish-games-and-places#expedited-review-fee) may restart after corrections. Approval by launch is uncertain. Refund requests after 90 days have conditions. Check them before paying.

## 3. Set the start place and store

- [ ] In **Creator Dashboard → Snowball Smash → Configurations → Places**, click the [starred start place](https://create.roblox.com/docs/projects/configure-games#allow-copying). In **Basic Settings** set [Max Players](https://create.roblox.com/docs/reference/engine/classes/Players#MaxPlayers) to **12**. Save and reopen to verify. Leave the matchmaking preference separate.
- [ ] Once published and accessible, open **Monetization → Passes → Create pass**. Add an icon, name, description and category, then create it. Open its **Sales** page, set the base price, enable sale and save. Repeat for all five [passes](https://create.roblox.com/docs/production/monetization/passes#create-a-pass).
- [ ] Open **Monetization → Developer Products → Create developer product**. Add icon, name, description, category and base price. Click **Save Changes**. Repeat for all seven [products](https://create.roblox.com/docs/production/monetization/developer-products#create-a-developer-product). Use PNG, JPG or BMP icons no larger than 512×512 with the main artwork inside the circle.
- [ ] For each item use its thumbnail **⋯ → Copy Asset ID**. Send the twelve numeric IDs paired with these keys for [Config.luau](../src/shared/Config.luau). Verify displayed prices against actual purchase prompts, including [regional pricing](https://create.roblox.com/docs/production/monetization/regional-pricing). Test receipt delivery and owned benefits before promoting sales.

| Config section | Key | Name | Base Robux |
| --- | --- | --- | ---: |
| GamePasses | `DoubleSnow` | 2x Snow | 199 |
| GamePasses | `DoubleCoins` | 2x Coins | 249 |
| GamePasses | `AutoSell` | Auto Sell | 149 |
| GamePasses | `Speed` | Speed Boots | 99 |
| GamePasses | `VIP` | VIP | 299 |
| Products | `StarterPack` | Starter Pack | 49 |
| Products | `CoinsSmall` | Coin Pouch | 25 |
| Products | `CoinsMedium` | Coin Sack | 75 |
| Products | `CoinsLarge` | Coin Chest | 199 |
| Products | `CoinsHuge` | Coin Vault | 499 |
| Products | `InstantFill` | Instant Fill | 19 |
| Products | `ServerBlizzard` | Server Blizzard | 59 |

- [ ] Optional, any time: **Creator Dashboard → Snowball Smash → Engagement → Badges → Create a badge** for each key in `Config.Badges` (Welcome, FirstSmash, FirstBuddy, Zone2–Zone5, FirstRebirth, WokeSnowman). The first 5 badges each day are free. Send the IDs with the pass and product IDs. Badges show on the game page and give players goals to hunt.

## 4. Check launch materials

- [ ] Dec 15–18, secure handles and prepare real Studio recordings. Follow the [current gameplay queue](post-queue.md) for the five edits. Review privacy, music rights and accurate feature claims. Confirm a real gameplay video, icon and thumbnails in Creator Dashboard. Put the scale comparison first. Save verified channel links in [outreach.md](outreach.md).
- [ ] Dec 18, test the released game on a real phone and with friends. Check co-op, opt-in PvP, saving, store behavior and the approved launch code.
- [ ] Dec 19 at 11 AM ET, check **Manage Audience** and verify the correct build is publicly accessible. Select the eligible or preview-only [posting plan](post-queue.md). Confirm each post individually. Log results only after publication.

## 5. Social and store tasks by day

### Accounts (if not done yet)
- [ ] Claim **@SnowballSmashRBX** on TikTok, YouTube, X and Instagram. If it's taken, use the next name on the list in the kit, section 2. Use the same handle everywhere.
- [ ] Bio: `Roll it. Grow it. SMASH it. ❄️ New Roblox game 👇 codes in Discord`
- [ ] Profile picture: the game icon. Until it's made, use a Studio screenshot of a giant snowball.
- [ ] Create the Discord server with the channel layout in kit section 7. Turn on Community features.
- [ ] Create a Roblox Group named "Snowball Smash" (free). Publishing the game under the group makes a team easier later.


### Store page (Thu Dec 17)
- [ ] **[Claude]** Prompt 4: render the icon and 3 thumbnails in-engine.
- [ ] Creator Hub → your game → set the description from kit section 8. Upload the icon and the thumbnails. **Put Thumbnail 1 ("Scale") first.** Search results show the first 16:9 thumbnail.
- [ ] Creator Hub → Place settings → **Videos**: upload a 30–60 s **real gameplay** video (takes S2, S3, S4 and the Snowman shot). No voiceover, no music with lyrics, no text, no cinematic edits, or it gets rejected. Approved videos autoplay on Recommended For You.
- [ ] Register with **Tipalti** for Creator Rewards. Players who find the game by searching its name earn us audience-expansion rewards.
- [ ] Creator Hub → Share Links: make one link each for TikTok, YouTube, X, Discord and Ads. Paste them into the table in [outreach.md](outreach.md).

### Launch day (Sat Dec 19)
- [ ] 11:00 AM ET: confirm **Manage Audience shows Kids and Select eligible**. If it doesn't, follow the audience-gate rule in the post queue. The game is already public for 16+.
- [ ] 12:00 PM ET: **if eligible**, post Clip 1, X #4 with `RELEASE` and the Discord code post. **If not**, post preview Clip 2 and hold Clip 1 ([post-queue.md](post-queue.md), "Which version can go out?").
- [ ] 7:00 PM ET: post Clip 2 (only if eligible; otherwise skip the evening repeat).
- [ ] That evening: log the first numbers in `tracker.csv`.
