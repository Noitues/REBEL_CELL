# BASELINE (build v42-1, defaults; `node tools/proto_web/balance/bench.js all`)

The full `all` output at the v42 defaults (2026-11-15), run with `--jobs 3`. A later pass runs the same command and diffs against this file (or `bench.js compare` against the JSON in the output folder). Raid cells are 10 seeds x 5 role lines (n = 50); expect about +-7 points of noise per cell.

Lever values that differ from v41: siteRaidRadius 6 (was 5), siteRaidHp50 90 (105), siteRaidHp75 80 (92), purgePct 500 (250), dockMax 0 (8), dockMaxHq 0 (12), slotRule 1, slotShare 0, openMaxLoss 4, openGuard 1.


## site (build v42-1, 10 seeds x 5 lines per cell)

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 |
|---|---|---|---|
| alone | 90% | 66% | 44% |
| +1 | 94% | 78% | 54% |
| +2 | 100% | 100% | 68% |
| dormant | 50% | 4% | 0% |
| target | 85 / 95 / 100 / <=50 (alone/+1/+2/dormant) | 65 / 85 / 92 / <=10 (alone/+1/+2/dormant) | 40 / 65 / 80 / 0 (alone/+1/+2/dormant) |

wall time 282 s

## spread (build v42-1, 10 seeds x 5 lines per cell)

Held %, crew strength WEAK

| config | Heat 25 | Heat 50 | Heat 75 |
|---|---|---|---|
| alone | 78% | 38% | 18% |
| +1 | 82% | 66% | 22% |
| +2 | 96% | 78% | 44% |
| dormant | 0% | 0% | 0% |

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 |
|---|---|---|---|
| alone | 90% | 66% | 44% |
| +1 | 94% | 78% | 54% |
| +2 | 100% | 100% | 68% |
| dormant | 50% | 4% | 0% |

Held %, crew strength STRONG

| config | Heat 25 | Heat 50 | Heat 75 |
|---|---|---|---|
| alone | 80% | 80% | 88% |
| +1 | 98% | 98% | 90% |
| +2 | 100% | 100% | 88% |
| dormant | 60% | 20% | 0% |

wall time 765 s

## role (build v42-1, 10 seeds x 5 lines per cell)

Held per role line (the line's weapons and operative; the table target: no role below 2 of 10 alone at Heat 50)

| role | config | Heat 25 | Heat 50 | Heat 75 |
|---|---|---|---|---|
| BOMBARD | alone | 6/10 (60%) | 2/10 (20%) | 1/10 (10%) |
| BOMBARD | +1 | 7/10 (70%) | 5/10 (50%) | 3/10 (30%) |
| SNIPE | alone | 9/10 (90%) | 8/10 (80%) | 3/10 (30%) |
| SNIPE | +1 | 10/10 (100%) | 7/10 (70%) | 4/10 (40%) |
| SHRED | alone | 10/10 (100%) | 8/10 (80%) | 5/10 (50%) |
| SHRED | +1 | 10/10 (100%) | 9/10 (90%) | 6/10 (60%) |
| REDIRECT | alone | 10/10 (100%) | 5/10 (50%) | 3/10 (30%) |
| REDIRECT | +1 | 10/10 (100%) | 8/10 (80%) | 5/10 (50%) |
| SUPPORT | alone | 10/10 (100%) | 10/10 (100%) | 10/10 (100%) |
| SUPPORT | +1 | 10/10 (100%) | 10/10 (100%) | 9/10 (90%) |

wall time 117 s

## purge (build v42-1, 10 seeds x 5 lines per cell)

| recalled | held % | HQ damage (mean) | target held |
|---|---|---|---|
| 4 recalled | 92% | 0.8 | 85% |
| 3 recalled | 74% | 2.1 | 65% |
| 2 recalled | 62% | 3.5 | 40% |

wall time 1035 s

## campaign (build v42-1, 20 campaign seeds)

| campaigns | won | held 25 (held/raids) | held 50 | held 75 | PURGE held | HQ damage | sites taken back | operatives lost | median | max seed | launches | remote launches | restation moves | no-legal-move states | mean Heat at raid 25/50/75 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 20 | 20 | 7/20 | 4/20 | 2/20 | 12/20 | 64 | 51 | 74 | 2 | 13 (seed 8) | 345 | 79 | 9 | 0 | 32.1/58.3/81.6 |

Per seed: 1:W/16l/2x 2:W/14l/0x 3:W/14l/0x 4:W/24l/10x 5:W/17l/3x 6:W/14l/0x 7:W/16l/2x 8:W/27l/13x 9:W/17l/3x 10:W/21l/8x 11:W/11l/0x 12:W/14l/1x 13:W/21l/7x 14:W/17l/4x 15:W/15l/1x 16:W/13l/0x 17:W/22l/8x 18:W/14l/0x 19:W/24l/10x 20:W/14l/2x

wall time 1115 s
