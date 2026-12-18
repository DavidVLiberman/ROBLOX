# Research: eggs and Buddies (pets)

Owner's ask: make pets harder to get, give one free egg on join, let coins buy eggs, add many
more pets, and add Rare, Legendary, Mythic and Secret eggs that feel great.

This doc covers genre conventions only. Snowball Smash does not copy any game's names, pets, art
or screens. The numbers in "What we build" are ours, tuned against `tools/test/pacing.luau`.

## 1. What the popular pet simulators do

### 1.1 Egg ladder and prices
- Eggs sit on a ladder tied to zones or worlds. Each new area sells a new egg. The first egg is
  free or almost free, and prices then climb steeply. Guides list ladders that grow by about
  1,000x between tiers, for example 25M, 25B, 10T, or 100 to 125 billion over a run. [5][6][7]
- An egg costs more than the area it sits in pays at first. Players wait until their income
  catches up, so a new egg is a goal and an old egg becomes cheap filler. Guides point out that
  the last egg of a world can be better value per coin than the first eggs of the next one. [7]
- Prices almost never drop, even when pools change between updates. [7]
- Rule of thumb from these ladders: a new egg costs about 20 to 40 minutes of that stage's
  income when it unlocks, and falls to a few minutes per egg by the next area (income keeps
  growing about 10x per area). That makes the first hatches of a new egg a real coin sink. Bulk
  hatching becomes affordable later.

### 1.2 Odds per egg
- Every egg has its own weighted table. The server sums the weights, rolls a number and walks the
  table (the standard DevForum pattern). [2][3]
- Common-to-legendary weights are usually shown as percentages that add up to 100%. Rare tiers in
  big games go from about 1% (legendary) down to 0.01% and lower (mythic). [1][3]
- Secret pets are much rarer than anything else: guides quote 1 in 50,000 up to 1 in billions,
  usually several in one egg at different steps (for example 1 in 50K, 1 in 666K and 1 in 500M in
  one event pool). [1][8][9]
- Luck boosts (potions, server events) multiply the rare weights and leave the common ones alone.
  Odds shown in the game must update while a boost is active. [4][10]

### 1.3 Pets per egg and stat scaling
- Eggs usually hold 5 to 8 pets, one or two at each rarity. [2][7]
- Each new egg's commons are better than the last egg's rares, so moving up the ladder always
  helps. The gap from the first to the last pet of a run is huge (one guide: a 7/s pet against a
  914/s pet). [6]
- Merging duplicates into the next tier (golden, rainbow) gives a use for spare copies. [11]
  Snowball Smash already has this (Golden and Rainbow crafting).

### 1.4 Hatch feel
- The egg shakes harder and harder, bursts in the rarity colour, and the pet grows out and spins.
  The flash before the reveal sells the moment. [12][13]
- Rarity colours follow a near-universal ladder: grey or white, green, blue, purple, gold or
  orange, then red or pink. Above that (secret), games use dark colours, gradients or animated
  colours. [14][15]
- Multi-hatch (x3) and auto-hatch are standard. Many games sell them as passes; some give them
  away. The x3 hatch usually came with a new, quicker opening animation. [11][16]
- Skipping the animation is common for players who hatch a lot.
- A server-wide message for very rare hatches is common and makes other players want to hatch.
- An index (collection book) turns hatching into a goal: it shows which pets you have found. [2]

### 1.5 Kid safety and Roblox rules
- Roblox's paid random items policy covers random items bought with Robux, directly or
  indirectly, and includes random items bought with paid in-game currency. [4]
- What it requires: show every possible outcome with its actual odds as percentages that add up
  to exactly 100% before purchase; label odds with words (an "(i)" icon alone is not enough);
  explain luck boosts and show their live effect; and respect
  `PolicyService:GetPolicyInfoForPlayerAsync().ArePaidRandomItemsRestricted`, where restricted
  players must not use paid random generators. [4][10]
- Snowball Smash sells coin packs for Robux (`Config.Products.Coins*`). So coin eggs count as
  indirect paid random items. Free eggs (the join egg and converted snow globes) do not.
- Rewards from paid random items must not be tradable for anything of value. We have no trading
  and no wagering.

## 2. What we build

### 2.1 Rules
- Five eggs bought with coins, each gated by a zone. Zones need rebirths, so eggs follow rebirth
  progress too. Prices are about 20 to 45 minutes of a free player's income when the egg unlocks.
- Rolls and charges happen only on the server. The client sends an egg id and a count; the server
  checks the unlock, the price and the count, and rolls.
- Odds are shown in the egg shop for every egg, as percentages that add up to 100%. During a luck
  event the shown odds switch to the boosted odds.
- World-event luck (2x Luck, admin 3x Luck) multiplies the weight of every Buddy that is Rare or
  up and rarer than its egg's lowest rarity. Common and Uncommon never get luck. The "rarer than
  the egg's lowest" part matters because the Legendary, Mythic and Secret eggs hold no Common or
  Uncommon: multiplying every weight in them would change nothing. In the Basic egg this is the
  old rule exactly (Rare and up).
- No free globe every 10 smashes any more. Existing players keep every Buddy. Globes they had
  earned but not opened become Basic eggs. Every player gets one free Basic egg once.
- Owned eggs (free or converted) can always be opened. Buying eggs with coins needs the egg's
  zone. Players with `ArePaidRandomItemsRestricted` can still open free eggs, but cannot buy
  eggs with coins.
- Hatch x3 unlocks at rebirth 1. It costs 3 eggs (free eggs first) and rolls 3 times.
- Mythic and Secret hatches are announced to the whole server.
- Settings has "Skip hatch animation".
- The Buddies window shows an index counter (found / total).
- No Robux eggs, no trading, no wagering.

### 2.2 Eggs

Income is the free player's coins per second when the egg unlocks
(`lune run tools/test/pacing.luau -v`, no pets).

| Egg | Unlocks with | Price | Income at unlock | Minutes per egg at unlock |
|---|---|---|---|---|
| Basic Egg | always (zone 1) | 2,500 | 2-33/s (zones 2-3) | 1-20 |
| Rare Egg | zone 4 Glacier Peaks | 2.5M | 1.75K/s | 24 |
| Legendary Egg | zone 8 Frostfang Fjord (rebirth 1) | 1.5B | 763K/s | 33 |
| Mythic Egg | zone 12 Sugarfrost Hills (rebirth 3) | 5T | 2.49B/s | 33 |
| Secret Egg | zone 16 Starfall Snowfield (rebirth 6) | 50Qa | 18.6T/s | 45 |

### 2.3 Odds and pets

Snow and Coins are % bonuses (the team total is capped at `BuddyBonusCap`). Battle is % Battle
Power (team cap 40%, unchanged). Speed is walk speed outside fights (team cap 10, unchanged).
Golden and Rainbow multiply Battle and Speed only.

Basic Egg (weights out of 100, the six original Buddies, unchanged)

| Buddy | Rarity | Odds | Snow | Coins | Battle | Speed |
|---|---|---|---|---|---|---|
| Pip | Common | 45% | 2 | 1 | 5 | 1 |
| Tuck | Uncommon | 28% | 1 | 2 | 6 | 1 |
| Bramble | Rare | 15% | 2 | 2 | 8 | 3 |
| Sleet | Epic | 8% | 3 | 2 | 10 | 3 |
| Lumi | Legendary | 3% | 2 | 3 | 14 | 2 |
| Flake | Mythic | 1% | 3 | 3 | 18 | 4 |

Rare Egg (weights out of 1,000)

| Buddy | Rarity | Odds | Snow | Coins | Battle | Speed |
|---|---|---|---|---|---|---|
| Mitten | Uncommon | 40% | 3 | 3 | 8 | 1 |
| Snowdrop | Rare | 30% | 4 | 3 | 9 | 2 |
| Icicle | Rare | 18% | 3 | 4 | 10 | 2 |
| Cocoa | Epic | 9% | 5 | 4 | 12 | 2 |
| Glimmer | Legendary | 2.5% | 5 | 6 | 15 | 3 |
| Squall | Mythic | 0.5% | 7 | 7 | 19 | 4 |

Legendary Egg (weights out of 10,000)

| Buddy | Rarity | Odds | Snow | Coins | Battle | Speed |
|---|---|---|---|---|---|---|
| Pinecone | Rare | 40% | 6 | 5 | 11 | 2 |
| Mallow | Epic | 28% | 7 | 6 | 13 | 3 |
| Chillpaw | Epic | 18% | 6 | 7 | 13 | 3 |
| Hailstone | Legendary | 10% | 8 | 8 | 16 | 3 |
| Wintergleam | Legendary | 3.5% | 9 | 9 | 18 | 4 |
| Polaris | Mythic | 0.5% | 11 | 11 | 22 | 5 |

Mythic Egg (weights out of 100,000)

| Buddy | Rarity | Odds | Snow | Coins | Battle | Speed |
|---|---|---|---|---|---|---|
| Snowquill | Epic | 45% | 9 | 9 | 14 | 3 |
| Frostmane | Legendary | 30% | 10 | 11 | 17 | 3 |
| Crystalwing | Legendary | 16% | 11 | 10 | 18 | 4 |
| Solstice | Mythic | 6.5% | 13 | 13 | 21 | 4 |
| Everfrost | Mythic | 2.2% | 14 | 14 | 23 | 5 |
| Starflurry | Mythic | 0.3% | 16 | 16 | 26 | 5 |

Secret Egg (weights out of 1,000,000)

| Buddy | Rarity | Odds | Snow | Coins | Battle | Speed |
|---|---|---|---|---|---|---|
| Iceheart | Legendary | 50% | 13 | 13 | 17 | 4 |
| Rimeclaw | Legendary | 30% | 14 | 14 | 19 | 4 |
| Northwind | Mythic | 14% | 16 | 16 | 22 | 5 |
| Glacia | Mythic | 4.9% | 17 | 17 | 24 | 5 |
| Frostcrown | Mythic | 1.0989% | 19 | 19 | 26 | 5 |
| Yulelight | Secret | 0.001% (1 in 100,000) | 25 | 25 | 30 | 6 |
| Wintermoon | Secret | 0.0001% (1 in 1,000,000) | 30 | 30 | 34 | 7 |

31 Buddies in all. Each egg's commons beat the previous egg's best regular pets on Snow and
Coins, so a new egg is always an upgrade.

### 2.4 Team bonus cap
`BuddyBonusCap` went from 6% to 50% (Snow and Coins, each). A typical team by egg, with median
luck after about 12 hatches of that egg: Basic +7/+5%, Rare +12/+11%, Legendary +21%, Mythic
+34%, Secret +43%. Lucky teams and Secret Buddies reach the 50% cap. Battle (40%) and Speed (+10)
caps are unchanged, so 1v1 fights stay as fair as before.

## 3. Pacing before and after

`tools/test/pacing.luau` now simulates eggs. The pet player starts with the free Basic egg, buys
the newest unlocked egg whenever one costs no more than 2 sells, hatches 12 of each, and equips
the best three Buddies they would own with median luck (owned once the chance of having hatched
at least one is 50% or more). The old simulation had no pets at all, even though the old game
gave +6% from free globes.

With stronger Buddies and no other change, the free player reached zone 20 in 139 hours instead
of 181 (23% faster): the late grind is mostly waiting at capped upgrades, so income bonuses cut
it a lot. The owner wants a longer grind, not a shorter one, so we re-tuned:
- Rebirths 2 to 8 cost twice as much (`Config.Rebirth.Costs`: 78B, 7.8T, 520T, 36Qa, 440Qa,
  30Qi, 1.92Sx). Rebirth 1 is unchanged (72M), so the first session is not touched.
- Bigger Ball and Roll Power from level 35 grow 1.57x per level instead of 1.54x.
- Zone prices are unchanged (they are printed on the map's gate signs).

Free player, hours of active play:

| Milestone | Before eggs (no pets) | Eggs, before re-tune | Eggs, after re-tune | Never buys an egg (after) |
|---|---|---|---|---|
| 1M | 0.47 | 0.54 | 0.54 | 0.47 |
| 30M | 2.40 | 2.31 | 2.31 | 2.40 |
| Rebirth 1 | 3.49 | 3.30 | 3.30 | 3.49 |
| 1T | 24.0 | 21.5 | 22.9 | 25.5 |
| 1Qi | 104.8 | 84.3 | 104.2 | 130.3 |
| Zone 20 | 180.6 | 138.8 | 182.7 | 239.5 |

All passes and 3 friends: rebirth 1 at 0.37 h before and 0.40 h after; zone 20 at 16.3 h
before and 16.4 h after.

The first three hours are a little faster than the old simulation (rebirth 1 at 3.3 h instead of
3.5 h). That comes from the Basic egg team, worth about what the old free globes gave, which the
old simulation left out. Targets changed in `tools/test/pacing.luau`, with the reason written
next to them:
- 1T floor 12 h -> 20 h, 1Qi floor 60 h -> 95 h, zone 20 floor 120 h -> 170 h. A player who buys
  eggs must be no faster than the player before eggs.
- New checks: the pet player buys every egg from Rare to Secret on the way, a late team gives
  at least +30% snow and coins, and a player who never buys an egg is slower but still reaches
  zone 20.

## 4. Buddy mutations

Idea 3 in [research-engagement-2026.md](research-engagement-2026.md). Popular 2026 pet games let
a pet hatch with a mutation that multiplies its income, and tie some mutations to weather or
events. Ours are tied to our own events, so every event gives a reason to hatch right now.

### 4.1 Rules
- Every hatch rolls one mutation on the server (`Buddies.hatch`, `Buddies.cartBuy`). The client
  only shows the result.
- Buddies are counted per species, so the save keeps the best mutation each species has hatched:
  `Buddies.Mutation[id] = "Molten"` (a new key). A better mutation upgrades it; a worse one, or
  none, changes nothing. Owned, Tier, XP and the team are never touched.
- A mutation multiplies that species' Snow and Coins % by its Mult, and its Battle % by a little.
  It stacks with Golden and Rainbow (those multiply Battle and Speed). The team caps still apply:
  Snow and Coins 50%, Battle 40%, Speed +10.
- If two events overlap (a blizzard during Lava Snow), both mutations can roll; the best one is
  checked first. Odds never add up to more than 100%.
- Aurora hatches are announced to the whole server. Mythic and Secret hatches still are, with
  their mutation in the text.
- The egg cards show the mutation odds that apply right now, and "Hatch now for a chance at Molten
  Buddies!" while the matching event runs. Event banners say the same.
- Looks (cheap on phones, a few parts each): Frosted = icy blue tint and ice crystals; Molten =
  orange tint and glowing embers; Prismatic = colour-shifting body and shards; Aurora = a green and
  purple ring of light. Followers also get a coloured light and a name tag ("Molten Golden Pip").
- Admin: `/mutate <buddy|all> <frosted|molten|prismatic|aurora|none>`.

### 4.2 Numbers

| Mutation | When | Chance per hatch | Snow and Coins | Battle |
|---|---|---|---|---|
| Frosted | Giant Snowman blizzard (`Event.active()`) | 20% | x1.5 | x1.05 |
| Molten | Lava Snow world event | 20% | x1.75 | x1.1 |
| Prismatic | Rainbow Snow world event | 15% | x2 | x1.1 |
| Aurora | any time | 1% (2% during 2x or 3x Luck) | x3 | x1.15 |

These are the owner's numbers, unchanged. Battle gets at most +15% so 1v1 fights stay fair (and the
team's Battle cap still holds).

### 4.3 Pacing

`tools/test/pacing.luau` now gives mutations to the pet routes with the same median-luck rule it
uses for Buddies: a species counts as mutated once the chance that one of its hatches rolled the
mutation is 50% or more.

- A player who hatches whenever they like meets event mutations only while the event runs: each
  world event is 15 minutes out of every 6 hours, and blizzards are taken as 10% of play time.
  That leaves about 1% per hatch for each mutation, too little to count under the median rule, so
  the normal routes are unchanged.
- The "event hatcher" saves every egg for Lava Snow (Molten 20%, Aurora 1%). This is the player
  the feature is meant to reward.

Free player, hours of active play:

| Milestone | Before mutations | Hatches whenever (after) | Event hatcher (after) | Floor |
|---|---|---|---|---|
| 1T | 22.9 | 22.9 | 22.2 | 20 |
| 1Qi | 104.2 | 104.2 | 98.9 | 95 |
| Zone 20 | 182.7 | 182.7 | 172.2 | 170 |

The event hatcher's late team reaches the 50% cap (+43% without mutations), so the cap limits how
much mutations can help late on. The test now checks that the event hatcher stays inside the same
floors as everyone else, is faster than the player who ignores events, and stays capped.

Other routes, worked out once (not in the test): a Rainbow Snow hatcher (Prismatic) reaches zone 20
in 175.0 h, a blizzard hatcher in 175.3 h. Upper bounds: if every Buddy on the team were Molten,
165.7 h; if every one were Aurora, 160.0 h. Those bounds sit below the 170 h floor, but they need
far more luck than the median player gets. The closest real case is a player who also buys many
Frost-touched eggs from the Egg Cart. Even an all-x1.5 team gives 167.9 h: late on, the 50% team
cap decides more than the multiplier does. Levers if live players get through the late game much
faster than this: Molten 1.75 to 1.5 moves the event hatcher from 172.2 h to 175.3 h; past that,
raise rebirth costs or keep `BuddyBonusCap` where it is rather than cutting chances, so mutations
stay common enough to feel good.

## 5. Egg Cart

Idea 2 in [research-engagement-2026.md](research-engagement-2026.md): a shop that restocks every 5
minutes, with rare restocks announced. It gives players a reason to check back often.

### 5.1 Rules
- The stock comes from the UTC clock (`Formulas.cartSlot`, `Formulas.cartAt`), like the world
  events: every server and every client works out the same offers and countdown, with no messages
  between servers. The random numbers are plain integer maths (`Formulas.cartRandom`), so they
  match on every machine.
- Each restock has 3 offers, each on a different egg. Early eggs are weighted to appear more often
  (Basic 30, Rare 25, Legendary 20, Mythic 15, Secret 10), so new players usually see something
  they can buy. Offers for eggs the player hasn't unlocked show as locked.
- Each offer has its own stock per player (1 to 3 buys). The save keeps `EggCart = { Slot, Bought }`
  (a new key); a new restock resets it. It is saved so hopping servers can't refill it.
- Buying hatches the egg at once. The server checks the restock is still running, the offer, the
  unlock, the stock and the coins, then charges and rolls, with no yield in between. The client
  only sends the restock key and the offer number; the price always comes from the server.
- Every offer is a random egg, and coins can be bought with Robux. Players with
  `ArePaidRandomItemsRestricted` can't buy from the cart. Each card shows every Buddy's odds (with
  the offer's luck) and the mutation odds before buying. No Robux in the cart.
- A rare restock shows a banner on every client: "The Egg Cart has an AURORA EGG for 4:59!", and
  the tab says "Egg Cart (Aurora!)". The tab shows the countdown to the next restock.
- Admin: `/cart restock` gives this server a new stock for 5 minutes (clients follow through
  ReplicatedStorage attributes); other servers keep the UTC stock.

### 5.2 Offers

| Offer | Chance | Price | Effect | Stock per player |
|---|---|---|---|---|
| Sale | weight 60 | 25, 30, 35 or 40% off | the normal egg | 3 |
| Lucky | weight 25 | 1.5x | hatches with 2x luck (times any world luck) | 2 |
| Frost-touched | weight 15 | 3x | always mutates: Frosted 60%, Molten 25%, Prismatic 13%, Aurora 2% | 1 |
| Aurora-blessed | 2% of restocks (then always the first offer) | 5x | Aurora 25%, plus the event mutations as normal | 1 |

Over 20,000 restocks in `tools/test/cart.luau` the Aurora egg shows up in 1.9% of them, about once
every 4 hours of restocks.

Pacing: the cart is optional and never needed, so the pacing routes don't buy from it. Sale eggs
save at most 40% on 3 eggs per restock. Frost-touched eggs are the strongest offer; see the upper
bounds in 4.3.

## Sources
1. Sportskeeda, secret pets and published odds in a bubble-blowing pet simulator (1 in 40M,
   1 in 66.66M): https://www.sportskeeda.com/roblox-news/what-secret-pets-bubble-gum-simulator-infinity
2. DevForum, "[NEW] How to make a Pet System in ROBLOX 2025" (egg config shared by client and
   server, weighted roll, single and triple hatch, server checks and charges):
   https://devforum.roblox.com/t/new-how-to-make-a-pet-system-in-roblox-2025-high-effort-post/3792525
3. DevForum, "Help on a random chance feature [Egg hatching system]" (weights, very small secret
   percentages): https://devforum.roblox.com/t/help-on-a-random-chance-feature-egg-hatching-system/873006
4. Roblox Creator Hub, Paid random items policy:
   https://create.roblox.com/docs/production/monetization/paid-random-items
5. All Things How, egg and hatch cost guides (price ladders such as 100 wins to 125B):
   https://allthings.how/1-muscle-evolution-every-egg-pet-and-hatch-cost/
6. All Things How, pets guide (pet income from 7/s to 914/s across a run):
   https://allthings.how/pets-guide-how-to-break-and-steal-an-egg-from-egg-to-pen/
7. ProPel RC, all eggs in a large pet simulator, December 2026 (prices rise per area, late eggs
   of a world give better value per coin, prices rarely drop):
   https://www.propelrc.com/all-eggs-in-pet-simulator-99/
8. Pro Game Guides, secret pets in a clicker simulator (1 in a million to 1 in 100 million):
   https://progameguides.com/roblox/how-to-get-secret-pets-in-roblox-clicker-simulator/
9. Sportskeeda, egg hatch rates and secret odds (1 in 50K aura egg, 1 in 100M):
   https://www.sportskeeda.com/roblox-news/infinity-egg-bubble-gum-simulator-infinity-how-hatch-hatch-rates
10. DevForum, "Guidelines around users paying for random virtual items":
    https://devforum.roblox.com/t/guidelines-around-users-paying-for-random-virtual-items/307189
11. DevForum, plug-and-play pet system (single and triple hatch, auto-hatch, merge 3 into the next
    tier): https://devforum.roblox.com/t/easy-pet-system-plug-play-roblox-pet-system-hatch-equip-merge-multipliers/4535541
12. DevForum, "How can I make my egg hatching system with this effect" (viewport shake, flash
    before the reveal): https://devforum.roblox.com/t/how-can-i-make-my-egg-hatching-system-with-this-effect/625278
13. DevForum, "Making an egg hatching animation":
    https://devforum.roblox.com/t/making-an-egg-hatching-animation/950756
14. DevForum, "Need help on selecting value colors" (grey, green, blue, purple, gold, violet):
    https://devforum.roblox.com/t/need-help-on-selecting-value-colors/793985
15. TV Tropes, Color Coded Item Tiers: https://tvtropes.org/pmwiki/pmwiki.php/Main/ColorCodedItemTiers
16. DevForum, a pet game's update notes (triple egg pass with a new opening animation):
    https://devforum.roblox.com/t/pet-simulator-update-12/204379
