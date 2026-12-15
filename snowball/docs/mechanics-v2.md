# Snowball Smash mechanics v2

Design proposal for the launch build. Measurements below come from the original pacing simulator and isolated variants. Studio acceptance checks remain separate.

## What to borrow from the genre

- [Pet Simulator 99 update 77](https://www.biggames.io/post/pet-simulator-99-update-77) connects unlocked eggs with collection completion and runs team events alongside solo goals. Here, the collection answers “what can hatch next?” and the shared goal advances while players pursue their own quests.
- [Update 1](https://www.biggames.io/post/pet-simulator-99-update-1) documents Auto Farm and the addition of acquisition information to the collection. Show both the source of each Buddy and the condition that stops Auto-roll.
- [Roblox quest design](https://create.roblox.com/docs/production/game-design/introduction-to-quest-design) recommends short daily tasks with modest rewards. A new player can do all three in the Meadow.
- [Genre research §1](research-genre-ui.md) describes offline growth and restocks in Grow a Garden. Defer offline income. Snowball Smash rewards active steering and close calls, and the current streak and playtime gifts already supply return rewards. If tested later, limit offline earnings to a few sales and measure effects on the first upgrade.
- [Roblox’s random item guidance](https://create.roblox.com/docs/production/monetization/paid-random-items) covers indirect purchases. Our coin packs make coins unsuitable for a free random hatch. Award globes directly at gameplay milestones. No paid rolls, paid luck, purchases of globes, exchanges, trading or rewards for likes and favorites.

## 1. Snow Buddies

**First minute.** Earn a snow-globe egg after 3 successful prop smashes, then one every 10. Display “Smash 2 more props” or “Hatch · 1 ready” on the Buddies screen. The server counts a smash once, including a valid full-ball smash. Count neither contact with a locked prop nor a respawn. Paid Instant Fill supplies no globes.

Use six original companions. Each has a unique silhouette and a text rarity label. Show all outcomes before the player hatches.

| Buddy | Rarity | Chance | Rolling snow | Sale coins |
| --- | --- | ---: | ---: | ---: |
| Pip the chick | Common | 45% | +2% | +1% |
| Tuck the seal | Uncommon | 28% | +1% | +2% |
| Bramble the hare | Rare | 15% | +2% | +2% |
| Sleet the fox | Epic | 8% | +3% | +2% |
| Lumi the owl | Legendary | 3% | +2% | +3% |
| [Flake](../agency/capy-format.md) the scarfed snowball | Mythic | 1% | +3% | +3% |

**Save.** Add `Buddies = { Owned = {}, Equipped = {}, Hatched = 0 }` to `Data.defaults` and let `reconcile` populate older profiles. Use a map from stable species ID to duplicate count and a dense list of at most three distinct equipped IDs. The collection index is the set of positive counts. Keep it through rebirth. Derive available globes from `max(0, floor((Smashed + 7) / 10) - Hatched)`. This credits existing saves for prior smashes without a migration payout on every login.

**Server.** Route hatch and equip through the existing rate-limited Shop action handler. Check the loaded profile, available globes and, for equip, a known string ID and positive ownership. Reject repeated equips and a fourth slot. Apply each change without yielding. Draw one integer in 1–100 server-side using the cumulative weights, increment Hatched and Owned, fill an empty slot if the species is new and publish the result. Duplicates raise the collection count. Never replace an equipped Buddy silently. Guard double taps while waiting for a result. Use the same weight table to show the odds.

Sum the equipped bonuses separately, cap each sum at 6%, then multiply `Gameplay.rate` and the sale proceeds once, rounding coins down. Show the actual team totals. Leave crush rewards, coin packs, quest rewards and Snowman gifts unchanged. On load, discard unknown or duplicate equip entries. The server alone decides bonuses.

**Client.** Show a six-entry index with silhouettes, owned counts, three slots, bonuses and a clear Equip or Remove action. A successful hatch rocks the globe, separates its halves and reveals the awarded Buddy and rarity. Keep the animation under 1.5 seconds, allow skipping and use a simple reveal on low graphics. Closing the panel cannot undo the award. Render up to three small, noncolliding followers behind the avatar. Cache their parts, remove them on unequip and respawn, and cull distant players’ companions. Keep labels and badge updates in the 10 Hz HUD loop.

## 2. Auto-roll

A free, session-only toggle starts off. Move the character along a small circle inside the current unlocked snow zone. Keep the route inside the play area and away from sell pads and gates. Cancel on manual movement, jump, death, teleport, zone change, full ball or a stall. Avoid the hub and PvP while the player has Avalanche enabled. Display “Auto-roll ON · move to stop” and retain a reachable off button on touch. Preserve normal character controls immediately after a stop.

The client requests movement only. The server still checks speed, ground contact, zone, capacity and prop reach. No new snow grant, remote selling, simulated input, idle bypass or offline loop. Test with and without the Auto Sell pass, especially if it clears snow before the client sees a full ball.

## 3. Three daily quests

Save `Quests = { Day = -1, Progress = {}, Claimed = {} }`. Use the UTC day number from server time. Reset on join, at midnight while online, and before an increment or claim. Keep the existing 20-hour daily streak separate. Pick one row per objective below, alternating the two goals by UTC day parity for all players.

| Objective | Even day | Odd day | Server source |
| --- | ---: | ---: | --- |
| Roll snow | 120 | 160 | Actual amount accepted while rolling, excluding smashes and purchased fills |
| Smash props | 8 | 10 | Successful crushes |
| Sell at least half a ball | 4 | 5 | Existing half-capacity check before snow resets |

Each claim pays half the current capacity in coins, rounded down. Display the amount live. Clamp progress at the target, preserve fractional roll progress internally and round down for display. Validate the quest ID and day, completion and unclaimed status, then mark claimed and credit coins together without yielding. A stale action across midnight must fail. Show three progress bars, a UTC reset countdown and the number ready. Keep the same buttons alive during countdown updates. Queue the existing reward modal once per grant.

## 4. Wake the Giant Snowman together

Reuse `Event` and the Spirit bar. Label it “Team Spirit” and explain “Sell half a ball +1 · Smash +0.2”. The old “Sells” label omits smash credit. Prefer integer fifths internally so five smashes always equal one sale. Show fractional progress, the shared goal and the player’s contribution this round. Display the reminder once at 80%. The current target is 30 + 8 per player, or 38 solo and 126 at 12 players.

Keep the existing 90-second ×3 Blizzard and gift of twice capacity for each loaded player. On awakening reset contribution counters and show a countdown. Late joiners see the remaining time. An extension must keep the eyes lit through the new end time. Clear departed players’ temporary state. If someone leaves and the goal falls below the accumulated score, re-evaluate once with players still present. Never award two gifts for the same goal crossing.

## Pacing check

From the game folder run `lune run tools/test/pacing.luau`. The baseline prints minutes to one decimal place. Printing elapsed seconds instead reveals that “0.5 min” is 32 seconds. For the variants below I ran the same script through Lune on stdin, applying ×1.20 to the first fill and fixed companion bonuses after the first sale. The 12-second trip, purchase order and 500-coin Pine gate stayed unchanged.

| Scenario | First sale, seconds | Pine, minutes | First rebirth, minutes |
| --- | ---: | ---: | ---: |
| Original | 32.0 | 5.81 | 34.71 |
| First fill boost only | 28.7 | 5.76 | 34.65 |
| Boost, then +2% snow and +1% coins | 28.7 | 5.68 | 33.94 |
| Boost, then +6% snow and +6% coins | 28.7 | 4.87 | 32.38 |

Use the first fill boost only while `BestSell == 0`. Keep Pine at 500. The no-companion 300-coin variant reached Pine at 4.06 minutes and rebirth at 33.52. The 500-coin gate leaves room for smashes, quests and friends. The simulated route omits all three, real travel variance and paid boosts. Immediate max bonuses represent a stress case. Measure time from spawn separately in Studio, since the simulator starts on snow.

## Acceptance checks

- Desktop and phone. Hatch at 3 and 13 smashes, verify no extra roll at 12, test a duplicate, reject an unowned or fourth equip, unequip and rejoin. Check three followers, all odds and the reduced reveal.
- Verify manual override on keyboard and touch, full-ball stop, respawn cleanup and no movement after disabling Auto-roll. Check panel edges and jump controls on a small phone.
- Test the UTC boundary while the panel is open. Replay a claim and try an incomplete claim. Verify zero extra rewards, one successful modal and no streak reset.
- With two players, check shared Spirit, individual contributions, departure, the 80% reminder, awakening, gift, extension and return to sleep. Verify only active gameplay contributes.
