# Snowball Smash art direction

**Make the first roll legible.** From spawn, the player should see a small, textured ball, the gap through the arch and a fence they can knock over. By Pine Forest they should recognize the same ball from its uneven snowy rim even when it fills half the screen.

## Studio baseline

| Playtest capture | Observation | First change to test |
| --- | --- | --- |
| [Village](../screenshots/hub.jpg) | The trunk occupies the center and the ornaments seem to float. Two hints repeat the same instruction. | Move the whole decorated tree off the path. Keep its ornaments against the boughs. Give the center 20 studs to the gate and one directional cue. |
| [Meadow](../screenshots/meadow.jpg) | At 0/40 the avatar hides the starter ball. The distant gate price dominates the screen. | Test a slightly higher, offset camera that eases back to center with growth. Give the near fence a warm cedar silhouette. |
| [Pine Forest](../screenshots/pine.jpg) | Stacked green cylinders fill both edges and mask the route. | Use tapered, uneven tiers with a distinct snow shelf. Preserve a gap between trunks at player height. |
| [Glacier](../screenshots/glacier.jpg) | The white ball blends into the ground and the 800K label meets the Spirit bar. | Add cool blue shadow under the ball and violet distance haze. Suppress labels that intersect the HUD. |
| [Zones menu](../screenshots/menu.jpg) | The gold title and large buttons read clearly over a busy gate. | Keep this hierarchy. Check the bottom row, close control and scrolling at phone scale. |
| [Smash on phone](../screenshots/smash.jpg) | A few white sparkles blend into the terrain. | Keep foreground pieces visible against the ground. |

## Simulator comparisons

Use the [genre research](research-genre-ui.md) and [growth study](research-v2-growth.md) as creative references. The examples below translate each game’s hook into a Snowball Smash design decision.

| Reference | How to apply the idea |
| --- | --- |
| [Grow a Garden](https://www.roblox.com/games/126884695634066) | Mark shared weather changes visually. A mint sky and the Snowman’s pose should make Blizzard clear even with sound off. |
| [Steal a Brainrot](https://www.roblox.com/games/109983668079237) | Give the most valuable object a striking silhouette against a simple lane. The exposed snowball needs to read first. |
| [Snipe For Animals](https://www.roblox.com/games/134649509355224) | Keep collectible creatures distinct on a phone. For Buddies vary ears, tails and body shape before adding rarity color. |
| [Throw An Egg Into Space](https://www.roblox.com/games/128516664027669) | Connect a rising meter to visible motion. Let the ball acquire clumps as the bar fills. |
| [Chop a Tree and Grow an Egg](https://www.roblox.com/games/86473586185495) | Connect impact and growth. Carry a fleck of the broken object onto the snowball. |
| [Grow Wings!](https://www.roblox.com/games/135213262003668) | Frame tiny and giant versions from the same angle. Keep one avatar in view as a size reference. |

## Studio and Creator Store

Select free models with broad shapes, few materials and consistent scale. For each pine, cabin, fence, rock, snowman and lamp, inspect the source in isolation. Keep only reviewed geometry and necessary textures. Remove scripts, package links, prompts, hidden hitboxes and stray lights. Reuse the same mesh across sizes. Check that mesh and texture assets load in Play.

Keep the existing smashable Model and its anchored, invisible PrimaryPart named `Root`. Preserve numeric `Req` and `Radius`, pivot, zone, name and footprint. Place the visual base at snow level, keep decorative geometry nonblocking and check that the requirement label clears the highest point. Keep gates, walls, prompts, pads, spawns and leaderboard intact. Export `map/Map.rbxm` and check it again after a rebuild.

## Code and motion

- **Light.** Use the [Unified Lighting](https://devforum.roblox.com/t/3401512) Realistic look for the Future target. Balance cool shadows with amber window light. A pale sky and low bloom should preserve the ridges in white snow. Transition locally over about one second on zone change. Village gets warm afternoon, Meadow clear blue, Pine green shade, Lake a peach horizon, Glacier cyan with violet shadows, Summit indigo with mint highlights.
- **Ball.** Use a tiled [snow material](https://create.roblox.com/docs/parts/materials) with fine grain. Add a few irregular packed clumps rotating with the skin. Leave colored skins recognizable. Emit powder from the ground contact while moving. Cache size changes, halve nearby remote trails and cull them past 150 studs. Disable remote trails on Low graphics.
- **Smash.** At contact, throw a short fan of pooled splinters or ice chips in the direction of travel. Follow with powder and a truthful reward number. Let debris arc under gravity and fade within a second. Scale the local camera kick with prop radius, cap it and reduce it on Low. Keep [particle size and overlap](https://create.roblox.com/docs/effects/particle-emitters) low. Use [part pooling](https://devforum.roblox.com/t/246641) and avoid per-frame descendant scans.
- **Snowman.** Preserve `GiantSnowman.Head` and eye references. Add a loose red scarf end, mitten hands and an asymmetric hat. Cue the Blizzard with an eye glow, a lifted head and raised arms, then settle. Check that joining during the event and extending the timer keep the correct pose.

Repeat each framing on desktop and a landscape phone at normal and Low graphics. Verify the first roll, a small and large hit, full-ball messaging, respawn, gate transition, Blizzard start/end and menu dismissal. Capture real gameplay for the first thumbnail with a cabin breaking just off center and a clear view of the player for scale.
