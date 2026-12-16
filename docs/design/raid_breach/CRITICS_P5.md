# Mock P round 5: expert critics (2026-12-16)

Three fresh critics (no prior reviews), strong players, played round 5 only through `node_api.js`. Full reviews and
logs: `D:/rc_tmp/critics_p5/c1|c2|c3/REVIEW.md`.

| critic (lens) | raids | result |
|---|---|---|
| C1 tower defense | 84 | 38 of 72 won; half the losses in the final push, 16 at 9.5+/10 burned |
| C2 roguelike deckbuilder | 1 by hand + ~1,100 scripted | best pick rule 34/48; levels 1/2/3 = 19/71/90% |
| C3 autobattler | 96 | best routine 39/48 |

Scores /10 (C1 / C2 / C3): decisions 5 / 5 / 7; build identity 4 (C2); counterplay 4 (C1); power growth 3 / 5;
campaign growth 6 (C2); clarity / information 6 / - / 6; tension 5 (C3); readability 6 (C3); fun 6 / 6 / 6.
Round 4 for comparison: fun 6 / 5 / 5, decisions 6 / 3 / 6.

## Agreed
- Keep: the final push (endings within a tick, 9.93/10), steep stacks against a fixed corp curve, free moves with
  instant route redraws, "N streets to site", the per-source burn summary and honest spoof lines.
- The pick has one answer: take a burn family for a class you own (C2 34/48 vs 18-21 for delay, counter or combo
  play; C3 27 vs 23 on the same deals). Spreading equals stacking.
- The climax is skipped or squashed: some wins finish before the push spawns (C3 6 of 27), and it lasts 4-5 ticks.
- Combos are traps or never happen (C3: live in 2 of 306 pauses; C2: combo hunting 19/48).
- Squads of one corp type collapse the counter cycle (80-90% DEFEND, so HACKER), and a whole-class LOCKDOWN on the
  counter class is a coin flip (C3: LOCKDOWN caused 5 of 9 losses).
- Dominant routine: seal the site doors with both SAPPERs, GUNNERs on the doors, spoof upstream, FIXERs on quiet
  rooftops, stack the burn family. Mazing further out never pays.

## Decision sheet (designer)
1. Climax. A (default): the final push launches at its tick or at 75% burned, whichever comes first, with a fixed 75%
   mark on the burn bar (a threshold, not a prediction). B: 80% burned only. C: keep the fixed tick.
2. Burn-first dominates picks. A (default): each delay family also burns, at about half a burn family's rate per unit
   it holds. B: burn families offered at the early pauses, delay families only at the final-push pause.
3. Combos. A (default): one combo per burn family (SMOKE+BLAST, THERMITE+REFLECT, WIPE+HAYWIRE, SCORCH+REWIRE), live
   when the two zones share a junction. B: keep today's combos, loosen "share a street" to "share a junction".
4. Late picks barely act. A (default): a family's 3rd pick is a capstone that changes the base action (e.g. THERMITE x3:
   walls regrow once; SCORCH x3: the FIXER burns even with units in its zone). B: no capstones.
5. Corp types. A (default): from squad 2 on, every squad mixes at least two types and its majority type rotates
   (fixed per layout, never reading the build). B: keep single-type squads.
6. DECOY does nothing with free moves. A (default): the false route belongs to the squad spawning this pause and is
   crossed out when its unit passes the first junction. B: replace DECOY with another commander.
7. Walls reset to full HP each pause. A (default): damage carries over; only the FIXER repairs. B: keep the reset.

## Fixes unless the designer objects
- Aimed spoof fires one direction only and never onto a branch closer to the site (it still backfired, C1).
- LEAD and tags rank by walking distance ("2 streets, 18 long"; a distance, not a time); LEAD was wrong in 5 of 12
  C3 losses.
- Log and draw reroutes around walls ("#6 turns from the wall on v5_3"); trim the MEND log noise.
- Pause summary lists every live unit by distance to the site (stats only), against leftover-unit "gotcha" losses.
- A locked SAPPER's walls drop too, so every lock weighs the same.
- Later, for the campaign sim: a tier lever (early raids one squad shorter) against the level-1 cliff (9/48 at
  level 1); never keyed to the build.
