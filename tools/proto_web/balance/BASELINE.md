# BASELINE (build v45-1, defaults; `node tools/proto_web/balance/bench.js all` and `bench.js fights`)

The full `all` output at the v45 defaults (2026-11-16), run with `--jobs 2`, plus the new `fights` table (reference decks against the fixed fight plans; 20 seeds, 3 builds). A later pass runs the same commands and diffs against this file (or `bench.js compare` against the JSON in the output folder). Raid cells are 10 seeds x 5 role lines (n = 50); expect about +-7 points of noise per cell (a role-line cell is 10 raids: +-15).

v45 changes against v44: fixed fight plans (`planRule` 1: opening, loop, enrage per wheel x strength row), remote runs off (`remoteReach` 1), `dockSupPct` 15 -> 25 (supporter damage in a neighbor's fight; site rows alone and dormant did not move, +1 / +2 rose), Solace only. Raids are otherwise untouched: PURGE 84 / 78 / 44 % held, HQ damage 1.4 / 1.9 / 4.6, the same as v44; site alone 84 / 56 / 48 and dormant 44 / 0 / 0 unchanged. Targets are unchanged.


## site (build v45-1, 10 seeds x 5 lines per cell)

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 |
|---|---|---|---|
| alone | 84% | 56% | 48% |
| +1 | 98% | 90% | 58% |
| +2 | 100% | 98% | 76% |
| dormant | 44% | 0% | 0% |
| target | 85 / 95 / 100 / <=50 (alone/+1/+2/dormant) | 65 / 85 / 92 / <=10 (alone/+1/+2/dormant) | 40 / 65 / 80 / 0 (alone/+1/+2/dormant) |

wall time 280 s

## spread (build v45-1, 10 seeds x 5 lines per cell)

Held %, crew strength WEAK

| config | Heat 25 | Heat 50 | Heat 75 |
|---|---|---|---|
| alone | 58% | 24% | 30% |
| +1 | 98% | 64% | 38% |
| +2 | 100% | 86% | 60% |
| dormant | 0% | 0% | 0% |

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 |
|---|---|---|---|
| alone | 84% | 56% | 48% |
| +1 | 98% | 90% | 58% |
| +2 | 100% | 98% | 76% |
| dormant | 44% | 0% | 0% |

Held %, crew strength STRONG

| config | Heat 25 | Heat 50 | Heat 75 |
|---|---|---|---|
| alone | 80% | 84% | 92% |
| +1 | 98% | 100% | 94% |
| +2 | 100% | 100% | 94% |
| dormant | 58% | 20% | 0% |

wall time 717 s

## role (build v45-1, 10 seeds x 5 lines per cell)

Held per role line (the line's weapons and operative; the table target: no role below 2 of 10 alone at Heat 50)

| role | config | Heat 25 | Heat 50 | Heat 75 |
|---|---|---|---|---|
| BOMBARD | alone | 5/10 (50%) | 1/10 (10%) | 3/10 (30%) |
| BOMBARD | +1 | 9/10 (90%) | 6/10 (60%) | 5/10 (50%) |
| SNIPE | alone | 8/10 (80%) | 8/10 (80%) | 5/10 (50%) |
| SNIPE | +1 | 10/10 (100%) | 9/10 (90%) | 4/10 (40%) |
| SHRED | alone | 10/10 (100%) | 7/10 (70%) | 4/10 (40%) |
| SHRED | +1 | 10/10 (100%) | 10/10 (100%) | 6/10 (60%) |
| REDIRECT | alone | 9/10 (90%) | 2/10 (20%) | 5/10 (50%) |
| REDIRECT | +1 | 10/10 (100%) | 10/10 (100%) | 4/10 (40%) |
| SUPPORT | alone | 10/10 (100%) | 10/10 (100%) | 7/10 (70%) |
| SUPPORT | +1 | 10/10 (100%) | 10/10 (100%) | 10/10 (100%) |

wall time 160 s

## purge (build v45-1, 10 seeds x 5 lines per cell)

| recalled | held % | HQ damage (mean) | target held |
|---|---|---|---|
| 4 recalled | 84% | 1.4 | 85% |
| 3 recalled | 78% | 1.9 | 65% |
| 2 recalled | 44% | 4.6 | 40% |

wall time 1322 s

## campaign (build v45-1, 20 campaign seeds)

| campaigns | won | held 25 (held/raids) | held 50 | held 75 | PURGE held | HQ damage | sites taken back | operatives lost | median | max seed | launches | remote launches | restation moves | no-legal-move states | mean Heat at raid 25/50/75 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 20 | 19 | 9/20 | 9/20 | 6/20 | 18/19 | 16 | 37 | 25 | 1 | 4 (seed 8) | 291 | 0 | 24 | 0 | 31.2/56.3/82.6 |

Per seed: 1:W/13l/1x 2:W/14l/0x 3:W/14l/1x 4:L/15l/2x 5:W/17l/3x 6:W/12l/0x 7:W/13l/0x 8:W/21l/4x 9:W/15l/1x 10:W/16l/2x 11:W/11l/0x 12:W/12l/0x 13:W/16l/2x 14:W/17l/3x 15:W/14l/1x 16:W/14l/2x 17:W/16l/2x 18:W/14l/0x 19:W/12l/0x 20:W/15l/1x

Crew strength at each raid (bot) against the OK reference crew (one fighting operative alone: weapons / stars / raid credits)

| raids at | n | mean fighting operatives | mean weapons held | mean stars held | weapons per operative | mean raid credits brought | OK reference |
|---|---|---|---|---|---|---|---|
| Heat 25 | 17 | 1.2 | 1.5 | 1.7 | 1.3 | 13.8 | 1 / 1 / 3 (1 operative) |
| Heat 50 | 13 | 1.3 | 2.2 | 2.8 | 1.7 | 14.8 | 1 / 1.4 / 3 (1 operative) |
| Heat 75 | 11 | 1.4 | 1.7 | 2.4 | 1.3 | 16.5 | 1 / 2.4 / 3 (1 operative) |
| PURGE | 19 | 3.8 | 5.9 | 8.5 | 1.5 | 18.2 | - / - / - (1 operative) |

Credits available before each raid: min 0, median 16, mean 15.5 (n 79)

wall time 1143 s

## fights (build v45-1, 20 seeds per wheel x 3 builds)

Reference decks (OK band; BLOCK / CHAIN / VIRUS) played by the fight search: win % and run health lost per strength cell

| cell | fights | won | health lost (mean) | turns (mean) |
|---|---|---|---|---|
| t1 | 360 | 100% | 0.4 | 5.4 |
| t2 | 360 | 100% | 0.4 | 6.4 |
| t3a | 360 | 94% | 11.2 | 9.4 |
| t3b | 360 | 89% | 12.8 | 11.2 |
| boss | 60 | 90% | 14.9 | 15.8 |

Per wheel

| cell | wheel | fights | won | health lost | turns |
|---|---|---|---|---|---|
| t1 | firewall | 60 | 100% | 0.2 | 6 |
| t1 | swarm | 60 | 100% | 0.3 | 5.7 |
| t1 | gyro | 60 | 100% | 1.3 | 6.9 |
| t1 | tracer | 60 | 100% | 0.3 | 4.6 |
| t1 | berserk | 60 | 100% | 0.2 | 4.4 |
| t1 | shatter | 60 | 100% | 0.1 | 4.9 |
| t2 | firewall | 60 | 100% | 0.1 | 6.5 |
| t2 | swarm | 60 | 100% | 0.2 | 6.7 |
| t2 | gyro | 60 | 100% | 1 | 7.3 |
| t2 | tracer | 60 | 100% | 0.1 | 5.9 |
| t2 | berserk | 60 | 100% | 0.3 | 5.9 |
| t2 | shatter | 60 | 100% | 0.6 | 6.2 |
| t3a | firewall | 60 | 100% | 4.6 | 10 |
| t3a | gyro | 60 | 100% | 8.3 | 9.7 |
| t3a | bunker | 60 | 100% | 8.6 | 10.2 |
| t3a | noise | 60 | 100% | 10 | 9.9 |
| t3a | piledriver | 60 | 80% | 17.2 | 8.2 |
| t3a | tsunami | 60 | 85% | 18.4 | 8.6 |
| t3b | firewall | 60 | 97% | 7.1 | 13.5 |
| t3b | gyro | 60 | 100% | 8 | 10.3 |
| t3b | bunker | 60 | 93% | 10.6 | 13.4 |
| t3b | noise | 60 | 97% | 13.2 | 10.5 |
| t3b | piledriver | 60 | 70% | 20.7 | 10.1 |
| t3b | tsunami | 60 | 80% | 17.3 | 9.7 |
| boss | boss | 60 | 90% | 14.9 | 15.8 |

wall time 215 s

### fights, v44 (`--lever planRule=0`, the seeded fights) against v45 (plans), same 20 seeds, same reference decks
| cell | v44 won | v45 won | v44 health lost | v45 health lost | v44 turns | v45 turns |
|---|---|---|---|---|---|---|
| t1 | 100% | 100% | 0.3 | 0.4 | 5.3 | 5.4 |
| t2 | 100% | 100% | 0.3 | 0.4 | 6.5 | 6.4 |
| t3a | 94% | 94% | 9.9 | 11.2 | 9.6 | 9.4 |
| t3b | 88% | 89% | 13.5 | 12.8 | 13.2 | 11.2 |
| boss | 97% | 90% | 14.6 | 14.9 | 18.9 | 15.8 |

Largest per-wheel moves (60 fights each): t3b BUNKER 78 -> 93 % (the v44 plan row had fights of 23.7 turns; the loop window of bunker:6 was moved to the 4th window, `plan_overrides.json`), t3a BUNKER 92 -> 100 %, t3b FIREWALL 92 -> 97 %, t3b PILEDRIVER 83 -> 70 %, t3a TSUNAMI 92 -> 85 % (health lost 11.6 -> 18.4).
