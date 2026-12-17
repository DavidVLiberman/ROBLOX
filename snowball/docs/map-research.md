# How the first route teaches Snowball Smash

**The most useful change is a trail to the first free Buddy.** A new player can follow the center of Snowy Meadow all the way to the next gate and still need one more smash. The existing negative-X route reaches three eligible targets in the first half of the field.

## What the reference shows

This comparison uses BIG Games’ published map images and design notes, the Snowball Smash place data at e831b34, and the team’s recorded Studio checks. I did not play a live Pet Simulator 99 session. The screenshots represent particular releases. They cannot establish current retention or how quickly a new player progresses.

| What I could see or verify | What that suggests for Snowball Smash |
| --- | --- |
| The first map image in [BIG Games’ Update 1](https://www.biggames.io/post/pet-simulator-99-update-1) groups breakables inside colored borders. Twin pillars and a tall red building frame the way forward. The same update gives the Flower Field a garden merchant and the Bamboo Forest a machine. | An area can be recognizable at a distance and give the player a specific reason to go there. Use a few high-contrast marks in the snow, with a visible prop to aim at. Leave enough open ground for a large ball to turn. |
| [Update 77](https://www.biggames.io/post/pet-simulator-99-update-77) shows repeated gateway silhouettes through a green-to-purple landscape. A raised side platform at Fantasy spawn displays an egg and explains the action. | Keep the village path open. Give free hatching a physical location to the side of the path, with a globe and the player’s own progress. Keep the existing Buddies button so players can hatch from anywhere. |
| [Update 12](https://www.biggames.io/post/pet-simulator-99-update-12) documents five areas connected by quests, with rewards and activities to discover. | Five winter areas can support different player experiences. Make existing landmarks into goals before expanding the map. |

## How the current route plays

I inspected the [Studio map](../map/Map.rbxm) with Lune. Coordinates below are X and Z in studs. SpawnLocation sits at (0, −125) facing a broad entrance at Z = 0. The hub teleport lands five studs closer. At the default speed of 16, walking directly from spawn takes about 7.8 seconds before the first snow can accumulate. The tree and Giant Snowman stand to the right when facing the arch and the factory stands to the left. All seven props in the first 80 studs of the Meadow are at least 18 studs right of center.

| Path through Snowy Meadow | Estimated hits before reaching the far gate | First globe |
| --- | --- | --- |
| Straight ahead at X = 0 | Fence, fence | One smash short |
| Right from spawn at X = −22.5 | Fence, present, bush | 7.3 seconds after the arch |
| Left from spawn at X = 22.5 | Bush, snowman, fence | 11.9 seconds after the arch |

These are estimates. I sampled each straight route every 0.1 seconds from Z = 0 through the 240-stud Meadow. I used the production [roll rate and diameter](../src/shared/Formulas.luau), first-fill multiplier, 40 capacity, actual prop positions and radii, the server’s forward ball offset, contact check and half-requirement snow award. I assumed constant forward movement with no optional boosts, previous smashes, collision deflections, steering or lag. The team’s earlier [Studio route](mechanics-checks.md) also used the negative-X lane, then turned toward the sell pad. That longer route recorded four smashes and a 40-snow sale in 21.7 seconds on desktop and 21.9 seconds on the phone emulator, excluding loading and idle time.

## Recommendations from the review

1. **Lead with the first three smashes.** Curve a trail of shallow blue tracks from the plaza through the arch to the fence at (−23, 87), present at (−19, 107) and bush at (−27, 125). Use the server’s count to advance the cue, including when a player chooses a different prop. Fade the trail after three successful smashes. Avoid forcing a path or moving the existing models.
2. **Keep the earned hatch visible.** The original [goal logic](../src/client/UI.luau) gives a full ball’s sale priority over the hatch action. Preserve the sell guide and a compact, tappable Buddy-ready cue at the same time. Show one clear action on the globe display at spawn. Reuse the current server-earned globes, odds and collection screen.
3. **Give each gate a concrete target.** Gate signs already show price and snow multiplier. Preview the easiest local smash in Zones, label its snow requirement separately from the gate’s coin price, and point to Bigger Ball when capacity is too low. Verify previews against all five zone folders during build, since a client may not have distant models loaded.
4. **Make fights discoverable without forcing them.** Put a small target snowman and an optional Practice prompt on the side of the village path. Use the existing 30-second drill. Leave duels and Red vs Blue opt-in. Avoid putting a match prompt over a player’s first three smashes.

| Area | Gate cost in coins | Snow per roll | First reachable target and snow needed |
| --- | ---: | ---: | --- |
| Snowy Meadow | Free | 1× | Fence · 5 |
| Pine Forest | 500 | 5× | Small Pine · 100 |
| Frozen Lake | 8,000 | 25× | Rowboat · 3,000 |
| Glacier Peaks | 120,000 | 120× | Ice Spike · 100,000 |
| Blizzard Summit | 2,500,000 | 600× | Ski Lift Tower · 6,000,000 |

The first two data columns come from [Config](../src/shared/Config.luau). The target column is the lowest Req in each map folder. Opening a gate and having enough snow capacity to smash a prop there are separate milestones.

## What changed after the review

The first route now has blue footprints through the first three props, followed by gold tracks past the bench to the sell pad. The guide remains available until both the first hatch and a sale, so a player can finish the route in either order. A globe beside the village path displays Pip and opens the existing Buddies menu. The normal menu works anywhere. The HUD keeps the hatch action and sell direction together. The Zones menu previews each easiest target from a table checked against the built map. A village practice station remains a future option.

## Studio results

A fresh local test walked the marked waypoints with Humanoid movement. Time starts on first movement and ends when the HUD displays the hatch action. The figures describe a scripted route, not a sample of human players.

| Test | First smash | Globe available | Before sale | Result |
| --- | --- | --- | --- | --- |
| Desktop | 13.4 s | 16.0 s | 4 smashes, 40 snow | Hatched Pip, sold for 40 coins |
| iPhone 17 Pro emulator | 13.0 s | 15.5 s | 4 smashes, 40 snow | Hatched Pip, sold for 40 coins |

On both runs we opened Buddies from the full-ball HUD, hatched once, viewed the Zones preview and reached the gold sell pad. The guide then cleared. The tests used local profiles and included no purchases.

## How to check the change

Run fresh desktop and landscape phone sessions. Compare straight-ahead play with following the new trail. Record time from first movement to first smash, third smash, first hatch and first sale. Count players reaching Pine’s gate without a Buddy. Test a full ball with a ready globe, alternate routes, respawn and a return from practice. Check that no marker blocks the camera, an input, a sell pad or the free choice of route. Use those results before adjusting the first gate’s price.
