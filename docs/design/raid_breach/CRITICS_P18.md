# Critics on Mock P round 18 (2026-12-19): third stall, the loop ends

Reviews: D:/rc_tmp/critics_p18/c1..c3/REVIEW.md. Loop rules: LOOP.md. No round 19 was specified.

| | decisions | identity | counterplay | growth | clarity | tension | readability | fun |
|---|---|---|---|---|---|---|---|---|
| c1 TD | 8.5 | 8 | 7.5 | 8.5 | 7 | 7 | 7 | 8 |
| c2 deck | 6.5 | 6.5 | 5 | 7.5 | 6 | 5.5 | 6 | 6.5 |
| c3 auto | 6 | 6.5 | 5.5 | 7.5 | 6 | 5.5 | 5.5 | 6.5 |

**Mean fun 7.0** (best 7.17, round 15): **third stall.** Street work won the tower-defense critic (6.5 to 8, the highest single
score of the loop) and cost the other two (7 and 7.5 to 6.5), because the streets can now be solved once.

## Findings
- **Surplus burn killed the HARD wave (all three):** it raises the PLAIN prize to the HARD one (309 of 309 raids that banked
  three prizes, c1; best exit at the last pause LEAVE 2 / PLAIN 49 / HARD 2, c2). Added in round 18.
- **The board is solved once (c2, c3):** two street works and 8 fixed rooftops are 99% clean on RIVER with Terror picks, 65%
  with random picks; a searched fixed board gets 90% on GRID and 83% on PLAZA (c3). Every multi-route pause can be funneled into
  one street (c2).
- **The burn is met too early (all three):** 87 of 126 raids that met it had it by the first exit pause (c3). Nothing is at
  stake afterward.
- **Counters do not change the plan (all three):** Trapper 96% clean against SIEGE (c1), Stasis 12 of 12 against LOCKDOWN (c2).
- **Terror leads (all three):** 84% against 60-69% for the others (c3).
- **A fusion is always right (c1, c3):** never a decision.
- **One straggler ends the raid (c1):** 12 of 25 arrivals had 27% morale or less.
- Keep: BLOCK / BAIT with exact route lengths, the two-stage fight, the outpost waves, WIDE / TALL, act two, fusions.

## What caps the idea
All three name the same gap in different words: **the player never gives anything up.** c1: sacrifice an installation as one
armed trap a wave. c2: a kill street is used up and the raid becomes a retreat through 2-3 last stands. c3: two live slots per
installation, a new pick burns an old one for evidence. Their estimates with such a change: 8.5-9, 8, 8-8.5. Critics'
estimates have run high in this loop.

## Ideas recorded, not built
Second evidence rooftop; feed the commander a false street; raid scars on the city map (c1). Named files on rooftops; blow up an
installation for one huge wave; the corp drafts a visible doctrine (c2). The busiest street sets the next raid's counter;
SCUTTLE an installation to burn 3; HARD waves led by a copy of your earlier board (c3).

## Outside check: Gemini (2026-12-19), fun 6
Full review: GEMINI_P18.md. Checked: the game files it used match ours, its three hand raids replay to the results it reports
(all clean, burn met after waves 6, 5 and 4), and its last bot script reproduces its figures. Its other two scripts were not rerun.
- **Agrees with the critics:** surplus burn kills the final HARD wave; gunner builds lead; the burn is met too early; commanders
  barely matter; a fusion beats the plain offer beside it. One of its ideas also gives something up (extract an
  installation early for loot).
- **New:** COVER FIRE reaches the whole map and ends waves near the entries in 3-10 ticks, so streets stop mattering; a held wave ends
  the moment the unit total is routed, even with a rider still walking; LOCKDOWN is easy because SHIELD protects the same gunner every wave;
  five rules it could not follow (STOP SPENT, FORENSICS, step scaling, fusion brackets, early end).
- **Discount:** its last script plays a fixed board, works one street, never relocates and prefers HARD. Build gaps such as
  LOCKJAW 15% against our bots' 61% for Stasis say more about that play style than about the build. Its demolition idea seals a
  street, which the rules forbid.
