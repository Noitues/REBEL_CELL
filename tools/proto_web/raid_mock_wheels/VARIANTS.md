# Mock K round 4: variant table (MOCKK4)

Evidence lost of 10, lower is better. Bots from `bal.js` (random, greedy busiest-rooftops, smart = sweeps, best = smart + randomized variants). Targets (MOCKS.md): random 6+, smart 1-3, best 0 in some deals, smart-minus-random gap at least V1's (4.75). Noise is cut in all variants. Levers per variant are `VARIANTS[v].lev` in `wheels_sim.js`.

| | V1 Base | V2 Big district | V3 Two fronts | V4 Two caches | V5 Long raid |
|---|---|---|---|---|---|
| Map | 4x4 blocks, river | 6x6 blocks, river, 2 bridges | 5x5 blocks | 4x4 blocks | as V2 |
| Entries / caches | 3 / 1 | 4 / 1 | 2 fronts, 4 entries / 1 | 3 / 2 | 4 / 1 |
| Pauses, squad size | 3, 3 | 4, 3 | 3, 4 | 3, 3 | 6, 2 |
| Operatives | 4 | 6 | 6 | 4 | 6 |
| Levers changed | none | SCRUB_N 10, HACKS 1/2/3/3 | SCRUB_N 9, SQUAD_SIZE 4 | SCRUB_N 16, PIN/JAM 8/10/13, walls x1.3 | SCRUB_N 12, 6 pauses every 8 ticks |
| Deals / bestTries | 12 / 4 | 6 / 2 | 6 / 2 | 6 / 2 | 3 / 1 (bounded, V5 is slow) |
| random | 6.42 | 6.67 | 6.83 | 6.83 | 6.33 |
| greedy | 5.25 | 4.33 | 6.00 | 4.50 | 6.00 |
| smart | 1.67 | 2.00 | 3.00 | 2.33 | 3.00 |
| best | 1.42 | 1.33 | 1.17 | 2.33 | 2.67 |
| zero-loss deals (best) | 5/12 | 2/6 | 3/6 | 1/6 | 1/3 |
| gap (random - smart) | 4.75 | 4.67 | 3.83 | 4.50 | 3.33 |
| distinct winning layouts / deal | 3.08 | 1.67 | 1.83 | 1.83 | 1.33 |
| combos fired per raid (smart) | 3.33 | 4.00 | 2.50 | 3.83 | 3.33 |
| extra loss per corp hack | -0.02 | 0.05 | 0.11 | -0.08 | 0.09 |
| random 6+ | met | met | met | met | met |
| smart 1-3 | met | met | met (3.00, edge) | met | met (3.00, edge) |
| best 0 in some deals | met | met | met | met | met |
| gap >= V1 | (baseline) | 4.67 vs 4.75: just short | missed | missed (4.50) | missed |

Reading: all variants meet the three level targets; none beats V1's gap, V2 and V4 come within 0.3. The small deal counts on V2-V5 (the 12-deal bot runs take minutes on the big maps; bounded as the brief asked) make every number there rough: one deal moves a mean by 0.5-1.0. Winning layouts per deal are fewer on the bigger maps because the bots only try the 14 busiest rooftops. The hack cost is near zero for the smart bot: it re-places after the hacks, so hacks hurt random play and the respin token more than the planner. Briefing gain was not re-measured this round (`--brief` flag exists, slow on 6 operatives). Not tuned further: widening the gap on V3 and V5, a 12-deal re-run of V2-V5.
