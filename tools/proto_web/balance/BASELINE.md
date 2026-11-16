# BASELINE (build v44-1, defaults; `node tools/proto_web/balance/bench.js all`)

The full `all` output at the v44 defaults (2026-11-16), run with `--jobs 2`. A later pass runs the same command and diffs against this file (or `bench.js compare` against the JSON in the output folder). Raid cells are 10 seeds x 5 role lines (n = 50); expect about +-7 points of noise per cell (a role-line cell is 10 raids: +-15).

v44 (armoryRule 1, resupplyOffers 2, resupplyReroll 0, resupplyAuction 1, armoryCityOffers 3, armoryCityDevices 2, lockerMax 2, siteStockMax 3): the full raid shop is the Armory in round 1; from round 2 the Resupply (one weapon, one device, no reroll). The reference crews are the same loadouts; the bot still shops in the rounds after round 1, so its later buys shrink. Site alone Heat 50 moved 66 -> 56 in this table (150 raids per build: 76 -> 67; Heat 25 91 -> 89, Heat 75 51 -> 53), PURGE 4 / 3 / 2 recalled 92 / 74 / 62 -> 84 / 78 / 44 (target 85 / 65 / 40), campaign held 50 / 75 2 / 20 -> 6 / 20, PURGE held 12 / 20 -> 15 / 19, HQ damage 64 -> 32. The bot does not use the city armory. No size lever was changed (the moves are toward the targets or inside the noise).

Lever values that differ from v41: siteRaidRadius 6 (was 5), siteRaidHp50 90 (105), siteRaidHp75 80 (92), purgePct 500 (250), dockMax 0 (8), dockMaxHq 0 (12), slotRule 1, slotShare 0, openMaxLoss 4, openGuard 1.

## site (build v44-1, 10 seeds x 5 lines per cell)

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 |
|---|---|---|---|
| alone | 84% | 56% | 48% |
| +1 | 96% | 80% | 48% |
| +2 | 100% | 96% | 70% |
| dormant | 44% | 0% | 0% |
| target | 85 / 95 / 100 / <=50 (alone/+1/+2/dormant) | 65 / 85 / 92 / <=10 (alone/+1/+2/dormant) | 40 / 65 / 80 / 0 (alone/+1/+2/dormant) |

wall time 340 s

## spread (build v44-1, 10 seeds x 5 lines per cell)

Held %, crew strength WEAK

| config | Heat 25 | Heat 50 | Heat 75 |
|---|---|---|---|
| alone | 58% | 24% | 30% |
| +1 | 84% | 60% | 36% |
| +2 | 98% | 72% | 56% |
| dormant | 0% | 0% | 0% |

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 |
|---|---|---|---|
| alone | 84% | 56% | 48% |
| +1 | 96% | 80% | 48% |
| +2 | 100% | 96% | 70% |
| dormant | 44% | 0% | 0% |

Held %, crew strength STRONG

| config | Heat 25 | Heat 50 | Heat 75 |
|---|---|---|---|
| alone | 80% | 84% | 92% |
| +1 | 98% | 98% | 88% |
| +2 | 100% | 100% | 84% |
| dormant | 58% | 20% | 0% |

wall time 824 s

## role (build v44-1, 10 seeds x 5 lines per cell)

Held per role line (the line's weapons and operative; the table target: no role below 2 of 10 alone at Heat 50)

| role | config | Heat 25 | Heat 50 | Heat 75 |
|---|---|---|---|---|
| BOMBARD | alone | 5/10 (50%) | 1/10 (10%) | 3/10 (30%) |
| BOMBARD | +1 | 8/10 (80%) | 4/10 (40%) | 3/10 (30%) |
| SNIPE | alone | 8/10 (80%) | 8/10 (80%) | 5/10 (50%) |
| SNIPE | +1 | 10/10 (100%) | 8/10 (80%) | 4/10 (40%) |
| SHRED | alone | 10/10 (100%) | 7/10 (70%) | 4/10 (40%) |
| SHRED | +1 | 10/10 (100%) | 10/10 (100%) | 5/10 (50%) |
| REDIRECT | alone | 9/10 (90%) | 2/10 (20%) | 5/10 (50%) |
| REDIRECT | +1 | 10/10 (100%) | 8/10 (80%) | 4/10 (40%) |
| SUPPORT | alone | 10/10 (100%) | 10/10 (100%) | 7/10 (70%) |
| SUPPORT | +1 | 10/10 (100%) | 10/10 (100%) | 8/10 (80%) |

wall time 129 s

## purge (build v44-1, 10 seeds x 5 lines per cell)

| recalled | held % | HQ damage (mean) | target held |
|---|---|---|---|
| 4 recalled | 84% | 1.4 | 85% |
| 3 recalled | 78% | 1.9 | 65% |
| 2 recalled | 44% | 4.6 | 40% |

wall time 1383 s

## campaign (build v44-1, 20 campaign seeds)

| campaigns | won | held 25 (held/raids) | held 50 | held 75 | PURGE held | HQ damage | sites taken back | operatives lost | median | max seed | launches | remote launches | restation moves | no-legal-move states | mean Heat at raid 25/50/75 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 20 | 20 | 8/20 | 6/20 | 6/20 | 15/19 | 32 | 42 | 68 | 3 | 13 (seed 8) | 330 | 73 | 13 | 0 | 32.1/58.5/81.4 |

Per seed: 1:W/16l/2x 2:W/13l/0x 3:W/15l/3x 4:W/19l/5x 5:W/17l/3x 6:W/14l/2x 7:W/17l/2x 8:W/27l/13x 9:W/17l/3x 10:W/17l/5x 11:W/11l/0x 12:W/18l/5x 13:W/19l/7x 14:W/17l/4x 15:W/14l/1x 16:W/13l/0x 17:W/24l/10x 18:W/13l/0x 19:W/18l/3x 20:W/11l/0x

Crew strength at each raid (bot) against the OK reference crew (one fighting operative alone: weapons / stars / raid credits)

| raids at | n | mean fighting operatives | mean weapons held | mean stars held | weapons per operative | mean raid credits brought | OK reference |
|---|---|---|---|---|---|---|---|
| Heat 25 | 18 | 1.2 | 1.4 | 1.7 | 1.2 | 15.4 | 1 / 1 / 3 (1 operative) |
| Heat 50 | 17 | 1.4 | 1.8 | 2.2 | 1.4 | 12.7 | 1 / 1.4 / 3 (1 operative) |
| Heat 75 | 12 | 1.3 | 1.4 | 2 | 1.1 | 12.3 | 1 / 2.4 / 3 (1 operative) |
| PURGE | 19 | 3.4 | 6 | 7.9 | 1.8 | 14.5 | - / - / - (1 operative) |

Credits available before each raid: min 1, median 13, mean 14.2 (n 79)

wall time 1280 s
