# Group: single traps, roadblocks, units, works
## One skeleton, five gestures
Every close trap: **press, land, breath (0.1), strike, reach, still, leave**. The sticker lies flat under them; beads come on touch; nothing moves at the end. What differs:

| FOAM | CAR FIRE | JAM | FALSE ORDERS | BLACKOUT |
|---|---|---|---|---|
| swells up and out | stands up, shuts | closes in | turns about | takes away |
| held | nobody | held, or shut | walk back | slow |

The map version (0.8 s) is that gesture alone.

## Shared pieces
1. `strike` cues on FLASHOVER's cue player, a long and a repeat length each.
2. Framing: held units first; else the next one within 260 m; else the place. 230-300 m, never over 340.
3. **Holds:** colour of what holds, lime for walls and gates; one pull a step; crack at the end.
4. **Ticks:** arrow = goes, bar = its next corner is shut, swing = way changed.
5. **Wear:** what takes steps shows them: bites (scout), stripes (wall), bent bars (gate).
6. New data: `cut_left`, `smash_left`, `smash_of`, `freed`, gridlock steps.

## Rhythm of a raid
Recorded raids: 3 turns, 20-45 steps, 4-7 traps.

| Seen | How often | Length |
|---|---|---|
| Steps, holds, ticks | every STEP | 0 extra |
| Trap on the map | 2-4 | 0.8 s |
| Trap close | 2-3, one a turn at most | 2.6-3.4, repeats 2.0-2.3 |
| Truck breaks a wall, close | 0-2 | 3.2, repeat 2.3 |
| Scout cuts, commander frees | 0-2 | 0-0.15 s |

About 8 s of close look a raid. BLACKOUT opens 7 of 15 recorded turns (a bot played): its repeat matters most.

## Conflicts
- **Unnamed combos open the camera today** (`wants_close_look` asks for any combo). PINNED got a second close look with nobody in it. Named ones only.
- **Two facts in one step:** in `raid_wall` 5-6 a commander frees six while a truck breaks the wall. Order: ring on the map, 0.25 s, then the camera.
- First trap makes a named combo: only the combo's board plays.
- Fire here shuts, in FLASHOVER it holds: only there may flames touch a unit.
- ORDERS must stay calm, so that STAMPEDE can run.
- `smash` means wall, gate AND rubble: climbers would ram.

## Open rule questions (default)
1. Unnamed combos: no name, loop or camera of their own.
2. Beads over 6: one bead with the number.
3. A broken gate counts as a roadblock breaking: yes.
4. Truck after the crash: drives through in the film, stands at its corner on the map.
5. Bites show how long a scout needs: yes.

## Build order
1. **Data and marks, no camera:** bites, freed ring, bar tick, wall wear, lime beads. Cheapest; mends what cannot be understood today.
2. Holds: pull, rest, crack.
3. `strike` cues, framing, flat sticker; prove them on FOAM.
4. BLACKOUT, JAM, FIRE, ORDERS.
5. The truck through the wall; then the gate.
