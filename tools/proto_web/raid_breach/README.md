# Breach raid prototype (BR1)

Browser + Node prototype of the Breach raid. Rules: `docs/design/raid_breach/BREACH_SPEC.md`; scope and starting
numbers: `docs/design/raid_breach/PROTO_BRIEF.md`. Plain JS, no npm. No Godot, nothing outside this folder.

| File | Run |
|---|---|
| `index.html` | open in a browser (it loads `layouts.js` and `sim.js` by relative path). Pick Heat / layout / seed / raid credits, New raid. Click a defender, then a lit roof cell (perch), then a lit road/alley cell per stack. Briefing bonuses and talents are buttons in the panel; the kit split is a drop-down for level 3+ operatives. Hover any cell for stats. Send wave plays the ticks (tick the "instant playback" box to skip the animation). |
| `play.js` | CLI for agent playtesters: `node play.js new s.json --heat 50 --layout alley --seed 3`, `show`, `moves [word]`, `do s.json <number or move text>`, `stats`. |
| `checks.js` | `node checks.js` rule checks, exit 0 = all pass (includes a DOM-stub smoke of the page script). |
| `mc.js` | `node mc.js [--n 2000] [--heat 50,75] [--layout L] [--bots random,greedy,planner,smart] [--credits 7] [--iters 8] [--seed0 1000] [--sweep lever=a,b,c]`: Monte Carlo, N seeded raids (Heat x layout x crew roll x bot x one-raid bonus package), 2000 raids in about 25 s. Per Heat: held % per bot, pull histogram 0..5+, mean HQ loss, fell %, per-class damage share, held % with / without each bonus, top-3 perch share. `--sweep wallPerDefend=4,6,8` (or `heatMult.50`, `UNITS.B.hp`) reruns per value and prints one compact table. |
| `bench.js` | `node bench.js [--seeds 30] [--bots random,greedy,smart] [--heat 50] [--layout alley]` balance tables. Bots: random; greedy (plans once, keeps it); planner (RE-PLACES every wave against that wave's routes); smart (planner + hill-climb on exact one-wave rollouts of the real rules). |
| `sim.js` | the rules, pure and deterministic. `LEVERS`, `UNITS`, `CLASSES`, `HEATS` at the top hold every number. |
| `layouts.js` | the four layouts (ASCII maps; a POOL of 6 to 8 authored roads each, with detours; the boss's one intel move). |
| `bots.js` | random / greedy / smart players used by bench and checks. |

## Readings and choices made where the brief was silent
- Each wave draws its roads from the layout's pool (seeded from the raid seed; 1 road at Heat 25, 2 later; every wave differs from the previous one in at least one road; at Heat 100 wave 2 uses the road the boss closes). `node play.js roads --heat 50 --layout L --seed 2` lists them (dev view; the player sees only the next wave).
- A unit pulls at the FIRST intel spot it reaches: every route (base, detour, small/big/boss, boss-shifted) ends at its first spot (checked). Detours and single-type variants may end at a different spot.
- Routes are authored as waypoints; `sim.js` fills the cells between them with a shortest path over terrain the unit
  class may use, so a route is always a legal cell list. Entries are on the board edge, routes end on an intel spot.
- A Burning Car is lit on a road cell only if some unit of the next wave walks through it and every such unit's authored
  detour is legal and avoids the cell. The car stays for the raid and is re-checked each wave.
- Boss (Heat 100): after wave 1 the layout's `closeRoute` is closed (its routes switch to the detour); after wave 2
  one intel spot moves (`intelShift` {from, to}; routes that ended at `from` now end at `to`).
- Help (sit-out operative) and the one-raid +1 apply to stacks that already have that type. Level 5 x1.5 (round up) is
  applied to each type value after additive bonuses.
- Shield / Medic / Jammer do small chip damage to a blocking wall (`wallBreakDmg`) so a wall can never stall a wave
  forever; Shield also hits stacks for 1. A wave stops at its retreat clock (`LEVERS.retreatTicks[heat][wave]`, ticks): units still on the board then fall back (held off by the clock, no pull). The page shows the clock in the next-wave panel, as a countdown on the board (red in the last 5 ticks) and in the recap.
- R4 (BR5): FIXER kit is HEAL 1 + DEFEND 1 (level 3 adds ATTACK). `node mc.js` also prints units held off by the clock per raid; `--sweep retreatTicks.50=28/30/34,22/24/28` sweeps an array lever.
- Walls refill at the start of each wave (stack HP stays damaged). A stack's statuses reset between waves.
- Status sources (every status is reachable in a raid): our STATUS applies JAM; HACKER talent level 2 = VIRUS or TOXIN instead of JAM, level 4 = EXPOSED or WEAKENED applied on top; MARK = GUNNER talent; THORNS = SAPPER; corp Jammer JAM (HAYWIRE from Heat 75), corp Shield also puts CORRODE on the wall it hits from Heat 75, Boss CORRODE.
- A roof is a perch only if a legal stack cell is within reach (no trap perches; the overpass-only roofs are gone).
- The overpass layout: roofs beside the elevated road are perches, but stacks stand on ground cells (col 2) beside it
  and reach its units from there; the far-west roofs have no stack cell in reach and are not perches.
- Raid credits default 7 (bot 4 + boost 3). At 6 the smart bot holds noticeably less (see DECISIONS-style note in the
  hand-back): credits are the strongest single balance lever.
- R3 (BR4): level 3+ kits start split in two stacks (merge back with the kit selector); from Heat 50 each wave's units end at 2+ different intel spots (LEVERS.multiSpotHeat); wave HP x LEVERS.waveMult per Heat shapes the wave 1/2/3 pulls (node mc.js prints pulls per wave; smart targets 0.1-0.3 / 0.3-0.8 / 0.6-1.5, falls under 15 percent); the page shows per-road numbers, a post-wave recap with the pulled units drawn, a replay scrub, no result text until the playback ends (or Skip), and its own amber-to-red threat tint.
- R5 (BR6, designer 2026-12-12 "B"): **roads are two lanes wide** (alleys one), boards are 14 x 14, routes are authored on one lane each. A unit whose next route cell holds a live wall steps into the other lane of the same road when BOTH the cell beside it and the cell beside the walled one are open (no live wall; same surface, never an alley, never off the road), then follows its route shifted by one lane (`laneShiftPath` in sim.js; cells where the shift leaves the road are bridged back to the old route, the end stays the intel spot). Units never block each other, so processing in unit id order is the tie-break. A lane change costs the move step; the playback shows an arrow and LANE (frame event `lane`) and the recap path is the shifted one. A DEFEND blocks only its own cell, so sealing a road takes two DEFEND stacks, one per lane, from two operatives on opposite sides (a perch reaches one lane only at reach 1). Overpass: two lanes (columns 0 and 1) with the layout's `ramps` list.
- R5 bots: `planner` and `smart` also try the seal (two DEFEND stacks across both lanes of a route cell pair, rollout-scored) next to the greedy placement. R5 retune (HP multipliers only): `heatMult` 1.0 / 0.9 / 2.05 / 3.5 (was 1.0 / 1.2 / 1.4 / 1.6); the waveMult table is unchanged. Numbers before and after are in the BR6 hand-back.
