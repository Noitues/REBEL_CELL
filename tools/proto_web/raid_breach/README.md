# Breach raid prototype (BR1)

Browser + Node prototype of the Breach raid. Rules: `docs/design/raid_breach/BREACH_SPEC.md`; scope and starting
numbers: `docs/design/raid_breach/PROTO_BRIEF.md`. Plain JS, no npm. No Godot, nothing outside this folder.

| File | Run |
|---|---|
| `index.html` | open in a browser (it loads `layouts.js` and `sim.js` by relative path). Pick Heat / layout / seed / raid credits, New raid. Click a defender, then a lit roof cell (perch), then a lit road/alley cell per stack. Briefing bonuses and talents are buttons in the panel; the kit split is a drop-down for level 3+ operatives. Hover any cell for stats. Send wave plays the ticks (tick the "instant playback" box to skip the animation). |
| `play.js` | CLI for agent playtesters: `node play.js new s.json --heat 50 --layout alley --seed 3`, `show`, `moves [word]`, `do s.json <number or move text>`, `stats`. |
| `checks.js` | `node checks.js` rule checks, exit 0 = all pass (includes a DOM-stub smoke of the page script). |
| `bench.js` | `node bench.js [--seeds 30] [--bots random,greedy,smart] [--heat 50] [--layout alley]` balance tables. Smart = hill-climb on exact one-wave rollouts of the real rules. |
| `sim.js` | the rules, pure and deterministic. `LEVERS`, `UNITS`, `CLASSES`, `HEATS` at the top hold every number. |
| `layouts.js` | the four layouts (ASCII maps, authored route waypoints, detours, boss intel moves). |
| `bots.js` | random / greedy / smart players used by bench and checks. |

## Readings and choices made where the brief was silent
- Routes are authored as waypoints; `sim.js` fills the cells between them with a shortest path over terrain the unit
  class may use, so a route is always a legal cell list. Entries are on the board edge, routes end on an intel spot.
- A Burning Car is lit on a road cell only if some unit of the next wave walks through it and every such unit's authored
  detour is legal and avoids the cell. The car stays for the raid and is re-checked each wave.
- Boss (Heat 100): after wave 1 the layout's `closeRoute` is closed (its routes switch to the detour); after wave 2
  every route's intel spot moves to the layout's authored second spot.
- Help (sit-out operative) and the one-raid +1 apply to stacks that already have that type. Level 5 x1.5 (round up) is
  applied to each type value after additive bonuses.
- Shield / Medic / Jammer do small chip damage to a blocking wall (`wallBreakDmg`) so a wall can never stall a wave
  forever; Shield also hits stacks for 1. A wave stops at `maxTicks`; leftover units then count as pulls.
- Walls refill at the start of each wave (stack HP stays damaged). A stack's statuses reset between waves.
- Our STATUS applies JAM (VIRUS with the HACKER talent); the corp Jammer applies JAM and the Boss CORRODE. EXPOSED,
  WEAKENED, TOXIN and HAYWIRE are implemented and tested but nothing applies them in a normal raid yet.
- The overpass layout: roofs beside the elevated road are perches, but stacks stand on ground cells (col 2) beside it
  and reach its units from there; the far-west roofs have no legal stack cell (a trap perch, left as is).
- Raid credits default 7 (bot 4 + boost 3). At 6 the smart bot holds noticeably less (see DECISIONS-style note in the
  hand-back): credits are the strongest single balance lever.
