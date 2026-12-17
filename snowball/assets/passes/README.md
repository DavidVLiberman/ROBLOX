# Snowball Smash passes

These are the five permanent pass listings for Snowball Smash. Each name and base price matches [Config.GamePasses](../../src/shared/Config.luau). The icons are original 512 × 512 PNGs with transparent corners. Roblox can display different prices by region.

| Icon | Pass | Base Robux | Player description |
| --- | --- | ---: | --- |
| [<img src="DoubleSnow.png" width="76" alt="2x Snow">](DoubleSnow.png) | 2x Snow | 199 | Roll up snow twice as fast and earn double snow from smashed props. Your ball still fills to its normal capacity. |
| [<img src="DoubleCoins.png" width="76" alt="2x Coins">](DoubleCoins.png) | 2x Coins | 249 | Earn double coins every time you sell snow, including automatic sales. |
| [<img src="AutoSell.png" width="76" alt="Auto Sell">](AutoSell.png) | Auto Sell | 149 | Sell your snow automatically whenever your ball fills up. You can also use the Sell button while rolling to cash in early. |
| [<img src="Speed.png" width="76" alt="Speed Boots">](Speed.png) | Speed Boots | 99 | Walk 30% faster, including your speed upgrades. Your Snow Buddies add their speed bonus on top. |
| [<img src="VIP.png" width="76" alt="VIP">](VIP.png) | VIP | 299 | Earn 25% more coins from snow sales, sell while rolling without visiting a pad, and unlock the Galaxy ball skin and VIP tag. |

## Connecting the listings

1. Select the published Snowball Smash experience in [Creator Dashboard](https://create.roblox.com/dashboard/creations) and check **Monetization → Passes** for existing items. Reuse any matching pass.
2. For each missing pass use its icon, name and description above. Keep it off sale during setup. Set the base price on its Sales page.
3. Use **⋯ → Copy Asset ID** on each pass and put its pass ID in the matching `Config.GamePasses` entry. The key is the icon filename without `.png`. Use the game pass ID, never the icon ID.
4. Before opening sales, check the linked build, ownership grants and purchase prompts against the [Roblox pass guide](https://create.roblox.com/docs/production/monetization/passes). Confirm the player sees the appropriate price.
