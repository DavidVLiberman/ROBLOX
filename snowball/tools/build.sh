#!/usr/bin/env bash
# Rebuilds everything: sounds -> map -> place file -> baked lighting -> checks.
# Needs: python3 + numpy + ffmpeg (sounds), lune, rojo.
set -euo pipefail
cd "$(dirname "$0")/.."
LUNE=${LUNE:-lune}; ROJO=${ROJO:-rojo}
[ "${SKIP_SFX:-0}" = 1 ] || python3 tools/sfx/make_sfx.py
# The Studio map is authoritative. Never overwrite it with the old generator.
# Zones 6-20 (and zone 1-5 decoration) are generated into map/Map.rbxm by
# tools/map/build_zones.luau and committed; re-run it by hand after changing it:
#   $LUNE run tools/map/build_zones.luau
$LUNE run tools/test/compile.luau
$LUNE run tools/test/format.luau
$LUNE run tools/test/pacing.luau # economy targets: docs/research-grind-pacing.md
$ROJO build default.project.json -o SnowballSmash.rbxl
$LUNE run tools/postbuild.luau
$LUNE run tools/test/inspect.luau
$LUNE run tools/test/quests.luau
$LUNE run tools/test/buddies.luau
$LUNE run tools/test/eggs.luau # eggs: odds, prices, unlocks, free egg, globe migration, luck
$LUNE run tools/test/mutations.luau # Buddy mutations: odds per event, best only, stats and caps, migration
$LUNE run tools/test/cart.luau # Egg Cart: UTC stock, offers, discounts, per-player stock, policy, coins
$LUNE run tools/test/spirit.luau
$LUNE run tools/test/session.luau
$LUNE run tools/test/events.luau
$LUNE run tools/test/combat.luau
$LUNE run tools/test/fights.luau
$LUNE run tools/test/living.luau
$LUNE run tools/test/worldevents.luau # hourly world events, luck odds, harder later snowmen
$LUNE run tools/test/raid.luau # boss raids: health, hits, rewards, schedule
$LUNE run tools/test/eggchase.luau # Golden Snow Egg chase: grab, knock loose, deliver, schedule
$LUNE run tools/test/zones.luau # all 20 zones: gates, pads, props per tier, bosses, part budget
$LUNE run tools/test/admin.luau
$LUNE run tools/test/hud.luau # phone HUD sizes; pictures: python3 tools/hud/coverage.py
