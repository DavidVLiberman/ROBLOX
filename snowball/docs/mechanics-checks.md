# Snowball Smash mechanics checks

The [mechanics report](mechanics-v2.md) informed the collection, daily rewards, pacing and shared event. The build uses the original Snow Buddies characters. Hatching is free and earned from successful smashes. There are no purchased chances or luck modifiers.

| Recommendation | Implemented behavior | Check |
| --- | --- | --- |
| Give players a clear first egg and next goal | At 3 smashes the goal opens Buddies. Further globes are earned every 10 successful smashes. The zone and rebirth goals open previews. | Verified 2/3, first hatch and 250/500 Pine Forest prompt in Studio. |
| Show the collection and avoid silent swaps | Cards show the six chances, rarity, owned count and both bonuses. Three portraits show the active team. A new species joins an empty slot. A duplicate increments the count. | Tested portraits, three followers, the reduced-effects reveal and milestones 3, 12 and 13 in Studio. The deterministic test enumerates all 100 rolls. |
| Keep bonus calculations on the server | Best snow and Best coins select owned species only on request. Each bonus caps at 6%. Several teams can tie at the cap. | `tools/test/buddies.luau` checks unauthorized equips, repeated hatches, rebirth, old milestones and stacked sales. |
| Keep steering optional | Auto-roll walks a local route. The server measures actual movement. Cancels include manual input, jumping, blocked routes, filling the ball and selling. | Tested manual override, high speed and both sale modes in Studio. Auto Sell used a temporary local test flag. |
| Keep daily tasks apart from the streak | The Rewards panel shows three objectives, ready count, UTC reset and half-capacity payout. Only accepted rolling snow, successful hits and qualifying sales count. | Tested the claim after two rebirths. A simulated UTC clock checks the day change. A stale day sent through the real remote fails. |
| Share the Blizzard | Five smashes equal one qualifying sale. The HUD shows personal and team credit. A smaller team can reach the goal when someone leaves. | Tested a 19/40 sale, a 20/40 sale and extending an active storm. `tools/test/spirit.luau` simulates two players and both deadlines. |
| Preserve the original progression | The first fill gets a 20% boost. Pine costs 500 coins. | The no-smash baseline reaches a first sale in 28.7 seconds, Pine in 345 seconds and rebirth in 2,079 seconds. The simulator starts in snow and assumes a 12-second sell trip. |

## Arena and Buddy checks

1. Roll a full starter ball. Open Duels, check the 40 snow and 70 power, then choose Practice. On desktop, point at the snowman and hold F. On a landscape phone, tap THROW. The target starts with 100 shield and 40 power. At 70 power, two hits show 26 damage and four show 53. End practice and verify you still have the same snow. Repeat with an empty ball for 10 damage per hit.
2. Open Snow Buddies and equip a team. Smash one eligible prop to earn 1 XP per equipped species. Selling at least half a ball adds 2 XP. Check that level 2 appears at 5 XP. Craft a Golden Buddy from five copies and verify its level remains unchanged.
3. Choose Best battle and check the combined stats against +40% power and +10 speed limits. Check the names, levels and tier colors on followers, enter practice, and confirm followers disappear until you return to rolling.
4. For real two-client coverage, follow the [duel and event steps](snowball-fight.md#test-in-studio). The Lune suite simulates players, remote calls, time and physics services. It runs the production server handlers and does not verify network latency or two independent clients.
5. In a published test experience with a separate store, rejoin after training. Confirm XP, tier and the team survive. Local unpublished play only checks the profile in memory.

## Repeating the checks

From the game folder run `SKIP_SFX=1 tools/build.sh`, then `lune run tools/test/pacing.luau`. The first command compiles source, rebuilds the place, checks both maps and exercises game logic. It accepts only the six reviewed Creator Store mesh and texture pairs. All 163 smashable models need Req, Radius and a PrimaryPart named Root. No scripts or linked packages are permitted under the map.

Use a fresh unpublished copy for Studio tests on desktop and landscape phone. Every diagnostic script lives outside the Rojo source tree. Never add these utilities to a published place.

| File under `tools/test/studio` | How to run and what it checks |
| --- | --- |
| `meadow.luau` | Use as a temporary LocalScript during Play. From the village spawn it walked to the Meadow, smashed four props and sold 40 snow. Total movement time to the pad was 21.7 s on desktop and 21.9 s on the iPhone 17 Pro emulator. Initial loading and idle time are excluded. |
| `trails.luau` | Run as a temporary LocalScript in a fresh Play session. Twelve of 24 synthetic remote balls emitted powder nearby and zero emitted on Low. This measures emission counts. Physical phone FPS remains untested. |
| `server-command.luau` | Execute in the Server data model. Nineteen checks use the production modules with simulated players, time, storage, friend relationships, join data and pass ownership. Includes save conflicts, old saves, outage kick, opt-in, spawn shields and safe strips. |
| `codes-client.luau` | Execute in the Client data model. On a fresh profile the real server granted 200 coins each for FLAKE and SMASH and rejected repeats. |
| `client-command.luau` | Execute on the Client. Checks button and label counts in the actual scene. Runs UI callbacks on a temporary copy with stand-in responses, including the two-tap rebirth, Starter preview, VIP prefix, tabs, press movement, reward modals, coin fly and banners. |

The desktop and iPhone 17 Pro landscape checks ran in Roblox Studio using a local unpublished copy. They do not establish live persistence, delivery of a paid entitlement, actual invitations, two-account networking or physical phone performance. Keep those release checks separate. No purchases or changes to account settings are required for these local checks.
