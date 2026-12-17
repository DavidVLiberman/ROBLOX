# Snowball Fight update (Dec 16)

Throw snowballs at other players. Challenge anyone to a 1v1 duel in a sky arena, or join the server-wide
Red vs Blue Snowball Fight every 20 minutes. Your snowball's size becomes **Battle Power**, and Snow Buddies
add Battle % and walk speed. Buddies can be upgraded to Golden and Rainbow. Research and sources are in
[research-combat-pets.md](research-combat-pets.md).

## How it plays
| Piece | Where | Rules |
|---|---|---|
| Battle Power | `Formulas.battlePower`, shown in the stats pill and the ⚔️ Duels window | 40 × (1 + 0.75 × log₂(1 + carried snow ÷ 40)) × rebirth multiplier × (1 + Buddy Battle %), rounded down. Power locks at entry. A new player's empty ball gives 40 and a full one gives 70. The player keeps their snow. |
| Damage | `Formulas.hitDamage` | 10 × clamp(√(attacker ÷ defender), 0.6, 1.8) against a 100 shield. A knockout takes 6 to 17 hits, so nobody is one-shot and the weaker player can still win. |
| Practice | Duels → Practice | A 30-second drill against a snowman with 100 shield and 40 power. Hits use the same throw and cover checks as PvP. Breaking the shield resets it. Practice gives no coins, XP or PvP stats. |
| Throwing | `client/Fight.luau` → `Remotes.Throw` → `server/Combat.luau` | PC: click or F. Gamepad: R2. Phone: the THROW button (hold to repeat). There's aim assist toward the nearest enemy and a 0.6 s cooldown. The server simulates every snowball (gravity 60, 110 studs/s) and decides every hit; the client only draws them. |
| Knockout | `Combat.knockout` | The shield hits 0, or you get pushed off the island (RING OUT) or fall. It's a puff of snow, never a death. A knockout is credited to whoever hit you in the last 6 s. |
| Duels | `server/Duels.luau` | Hold G near a player, or use ⚔️ Duels → Challenge. The target gets Accept/No thanks with a 15 s timer. Best of 3 with 60 s rounds; at time-up the higher shield wins. Win pays 1× capacity, loss 0.35×, plus +10% per win streak. **Nothing is ever bet.** Requests can be turned off in the Duels window. |
| Snowball Fight | `server/FightEvent.luau` | Opens at :00, :20 and :40 UTC, the same on every server. JOIN within 45 s, and you're put on a team balanced by power. The match is 150 s; every knockout scores for the other team, and you respawn after 3 s with a 2 s safe shield. Players who finish receive coins. Winners and the MVP earn bonuses. If a whole team leaves, the match closes without rewards. |
| Arenas | `server/Arenas.luau` | Built at start-up, high above and away from the zones (Y 300, Z −1400): 4 duel rings with forts, plus a big event island. |
| Pet stats | `Config.Buddies` `Battle`/`Speed` | Pip +5% / +1 … Flake +18% / +4. Team caps are +40% Battle and +10 walk speed. |
| Training | Snow Buddies | Equipped species gain 1 XP per smash and 2 XP when selling a ball at least half full. Each level adds 1 percentage point of Battle and 0.1 speed, up to level 10 at 189 XP. The tier multiplier applies to base stats. XP survives crafting, unequipping and rebirth. |
| Best battle | Snow Buddies | Tries owned teams of up to three distinct species and compares capped Battle bonuses. Higher speed breaks ties. The selection changes only when you press the button. |
| Golden / Rainbow | `Buddies.craft`, the ✨ button on each Buddy card | Golden costs 4 spare duplicates and gives 1.5× Battle and Speed. Rainbow costs 8 more and gives 2×. Snow and coin bonuses don't change, so the economy is untouched. Golden pets get a gold body, shine and a crown; Rainbow pets cycle colour and wear a halo. Epic and up glow, Legendary and up sparkle, and your companions show their names and levels. The six original winter looks are built in Studio with native parts and sphere meshes. The Blender files serve as visual references. |

Fights pause rolling, sales, teleports, upgrades, rebirth, hatching and team edits. On a tie after seven rounds, a duel ends in a draw. Leave the team queue before starting a duel or practice.

## Kid-safety choices
- Mild, unrealistic violence only: snow puffs, "KNOCKED OUT!", no blood, no death. Answer the content
  questionnaire to match ("mild/unrealistic violence").
- No wagering of coins, pets or anything else, which Roblox bans at every age. Rewards come from the game.
- Duels are opt-in at both ends (Accept is required, and requests can be turned off). Joining the event is a button.
- Uneven matches are labelled ("⚠️ much stronger") so nobody is surprised.

## Test in Studio
1. **Solo:** Play. You should see the ⚔️ Duels tile in the menu, the "⚔️ power" in the rebirth pill, and the next
   Snowball Fight countdown in the Duels window. Enter Practice, aim at the snowman, hold F or THROW, then end practice. Check that your ball returns with its previous snow. On a Buddy you own ≥5 of, the ✨ Golden button crafts it.
2. **Two players:** Test → Clients and Servers → 2 players. Walk up to the other player, hold G, and accept on the
   other client. Check the countdown, throws (click), shield bars, the score dots, ring-outs, the reward card,
   and the return to the Meadow.
3. **Event now:** in the server command bar run
   `require(game.ServerScriptService.Server.FightEvent).openNow()`, press JOIN on both clients, and wait 45 s.
4. Tuning lives in `Config.Combat`, `Config.Duel`, `Config.FightEvent`, `Config.Arena`, `Config.BuddyTiers`.
   `tools/test/combat.luau` checks the damage curve, timing and layout. Run the fights suite for simulated multiplayer regressions and `tools/test/buddies.luau` checks crafting.
