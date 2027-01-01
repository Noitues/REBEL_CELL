# BASELINE (build v58-3 header; shield, campaign (40 seeds) and site tables run at v58-3; spread, role and route are carried and labelled with the build that produced them)


C5 (v65-1, 2026-12-01): `dmgTypeRule` / `shieldRule` / `behaviorRule` 1. `fights` equal to the v64-1 page on all 65 metrics; `shield` (20 seeds) at 000 equals v64-1, at 111 two cells move by more than 10 points (alone Heat 50 35 -> 55, one3 Heat 50 65 -> 80; cause: the Heat 50 unit swap and the KINETIC type step); `campaign` (20 seeds): won 10 -> 14, HQ damage 231 -> 120 (outside the noise band; with `dtStrongPct` 125: 13 / 158). Tables, per-unit kill tables and the suggested numbers in docs/design/v2/VS1_BALANCE.md (section C5); the tables below are the C4 ones, carried and labelled with the build that produced them (the shield and campaign tables below equal the C5 tables at lever 000).
C4 (v64-1, 2026-12-01): `implantRaid` 1. `fights` unchanged to the digit; `shield` (20 seeds) moves at most 5 points of site hold (noise); `campaign` (20 seeds): won 9 -> 10, HQ damage 239 -> 231, inside the noise band; `c4Price` 0 gives the same campaign table. Tables in docs/design/v2/VS1_BALANCE.md (section C4). Every other table below is carried and labelled with the build that produced it.
C2 (v63-1, 2026-12-01): the `fights`, `shield` and `campaign` tables of this file are unchanged at `talentBoth` 1 (fights and shield identical to the digit; the campaign inside the noise band of two seed sets); the C2 tables are in docs/design/v2/VS1_BALANCE.md. The tables below are carried and labelled with the build that produced them.

v58e (2026-11-30): the v58-3 tables (V58d levers: hqRaidCapPct 100, mixRule 1, soloSplit 0, siteRaidHp50 / 75 / 100 = 100 / 170 / 460). `shield`, `campaign` (40 seeds, default bot) and `site` (10 seeds x 5 lines) were re-run at v58-3. `spread`, `role` and `route` were NOT re-run (not enough time in V58e): they stay the v55-2 / v57 numbers below, whose Heat 50 / 75 / 100 columns do not reflect v58 or v58-3.

v58 (2026-11-30, designer targets 2026-11-30): `siteShield` 1 (a fallen site lets every breaching unit go on to the next stop) and six corp-side raid numbers (siteRaidHp50 130, siteRaidWavePct50 90, siteRaidHp75 200, siteRaidWavePct75 100, siteRaidHp100 320, siteRaidRounds100 5; see docs/design/v2/VS1_BALANCE.md "V58b"). New table `node tools/proto_web/balance/bench.js shield` (30 seeds per cell). The `site`, `spread`, `role` and `route` tables below were NOT re-run at v58-1 (their Heat 50 / 75 / 100 columns move with the six numbers); they stay v55-2 / v57 numbers.

## fights (build v59-1, defaults, 30 seeds per wheel x 3 builds; V59a; replaces the earlier fights tables as the current one, older ones below stay as history)

Reference decks (OK band; BLOCK / CHAIN / VIRUS) played by the fight search: win % and run health lost per strength cell

| cell | fights | won | health lost (mean) | turns (mean) |
|---|---|---|---|---|
| t1 | 540 | 100% | 0.1 | 4.5 |
| t2 | 540 | 94% | 9.1 | 13 |
| t3a | 540 | 86% | 13.7 | 11.6 |
| t3b | 540 | 86% | 15 | 13.7 |
| boss | 90 | 88% | 20.3 | 19.5 |

Per wheel

| cell | wheel | fights | won | health lost | turns |
|---|---|---|---|---|---|
| t1 | firewall | 90 | 100% | 0.1 | 5 |
| t1 | swarm | 90 | 100% | 0.1 | 4.6 |
| t1 | gyro | 90 | 100% | 0.4 | 5.5 |
| t1 | tracer | 90 | 100% | 0.1 | 3.8 |
| t1 | berserk | 90 | 100% | 0.1 | 3.8 |
| t1 | shatter | 90 | 100% | 0.1 | 4.3 |
| t2 | firewall | 90 | 97% | 5.1 | 13.3 |
| t2 | swarm | 90 | 89% | 7.7 | 13.6 |
| t2 | gyro | 90 | 87% | 14 | 14.5 |
| t2 | tracer | 90 | 98% | 10.6 | 12.3 |
| t2 | berserk | 90 | 96% | 9.3 | 13.1 |
| t2 | shatter | 90 | 100% | 8.1 | 11.2 |
| t3a | firewall | 90 | 91% | 9.9 | 15.7 |
| t3a | gyro | 90 | 92% | 15.5 | 12.9 |
| t3a | bunker | 90 | 98% | 8.9 | 12.8 |
| t3a | noise | 90 | 87% | 11.6 | 11.9 |
| t3a | piledriver | 90 | 71% | 18.7 | 8 |
| t3a | tsunami | 90 | 77% | 17.6 | 8.2 |
| t3b | firewall | 90 | 96% | 8.9 | 17.9 |
| t3b | gyro | 90 | 98% | 13.2 | 13.9 |
| t3b | bunker | 90 | 86% | 14.9 | 19.2 |
| t3b | noise | 90 | 92% | 16 | 12.2 |
| t3b | piledriver | 90 | 68% | 20.4 | 9.7 |
| t3b | tsunami | 90 | 78% | 16.7 | 9.6 |
| boss | boss | 90 | 88% | 20.3 | 19.5 |


Before (v58-3, same seeds): t1 100 / t2 100 / t3a 91 / t3b 89 / boss 100 (win %). Tables 2a / 2b before and after: docs/design/v2/VS1_BALANCE.md section V59a.

## shield (build v58-3, defaults, 30 seeds per cell; 5 role lines pooled; siteRaidRounds100 5)

Site hold % (stop 1: the site was not lost), 30 seeds per cell, crew OK, role line cycles through the five lines

| defense | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| Site assets only (no operative at the site) | 47% | 7% | 7% | 0% |
|   target | 50% | 25% | 0% | 0% |
| One operative alone (no bots) | 77% | 37% | 23% | 10% |
|   target | <=30% | <=30% | 0% | 0% |
| One operative + 2-3 bots | 67% | 40% | 17% | 10% |
|   target | 90% | 60% | 30% | 0% |
| Crew of 3, mixed roles (3 role lines) | 97% | 73% | 40% | 30% |
|   target | 95% | 85% | 50% | 15% |
| Crew of 3, two role lines | 100% | 60% | 33% | 33% |
|   target | < mix% | < mix% | < mix% | < mix% |
| Crew of 3, one role line | 97% | 63% | 33% | 33% |
|   target | < mix% | < mix% | < mix% | < mix% |

HQ integrity lost per raid: mean / median / share of raids with 0 HQ integrity lost / share of raids where a unit reached the HQ stop

| defense | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| Site assets only (no operative at the site) | 0.3 / 0 / 93% / 7% | 4.7 / 0 / 73% / 27% | 3.5 / 0 / 67% / 33% | 7.4 / 4 / 33% / 67% |
| One operative alone (no bots) | 1.3 / 0 / 90% / 10% | 4.7 / 0 / 67% / 33% | 6 / 0 / 63% / 37% | 8.7 / 8 / 30% / 70% |
| One operative + 2-3 bots | 0.9 / 0 / 93% / 7% | 5.4 / 0 / 57% / 43% | 7.1 / 0 / 53% / 47% | 1.9 / 0 / 83% / 17% |
| Crew of 3, mixed roles (3 role lines) | 0.5 / 0 / 97% / 3% | 2.6 / 0 / 83% / 17% | 5.9 / 0 / 63% / 37% | 7.4 / 2.5 / 47% / 53% |
| Crew of 3, two role lines | 0 / 0 / 100% / 0% | 2.9 / 0 / 80% / 20% | 5.9 / 0 / 63% / 37% | 5.6 / 1 / 50% / 50% |
| Crew of 3, one role line | 0.5 / 0 / 97% / 3% | 2.6 / 0 / 83% / 17% | 5.9 / 0 / 63% / 37% | 4.9 / 0 / 53% / 47% |

## campaign (build v58-3, 40 campaign seeds)

Routed raids (routeRule 1): HQ damage by raid tier 25: 72, 50: 60, 75: 276, 100: 103; raids that reached HQ (a unit got through) 37 of 139; HQ stops fought 76 (2 with nobody at HQ); sites lost on a route 144

| campaigns | won | held 25 (held/raids) | held 50 | held 75 | held 100 (routed) / PURGE held | HQ damage | sites taken back | operatives lost | median | max seed | launches | remote launches | restation moves | no-legal-move states | mean Heat at raid 25/50/75 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 40 | 20 | 10/40 | 14/38 | 8/37 | 0/24 / 0/0 | 511 | 144 | 57 | 1 | 5 (seed 27) | 500 | 0 | 80 | 0 | 31.6/56.6/81.1 |

Per seed: 1:L/9l/4x 2:W/17l/1x 3:L/8l/2x 4:W/16l/2x 5:L/4l/0x 6:W/18l/3x 7:L/7l/1x 8:W/18l/3x 9:W/18l/3x 10:L/7l/2x 11:W/19l/3x 12:W/15l/0x 13:L/7l/2x 14:W/17l/1x 15:W/17l/3x 16:L/8l/0x 17:L/7l/1x 18:W/18l/4x 19:W/17l/2x 20:W/18l/3x 21:L/14l/0x 22:L/8l/0x 23:L/3l/0x 24:W/16l/0x 25:W/17l/1x 26:W/15l/1x 27:W/21l/5x 28:W/17l/1x 29:L/8l/1x 30:L/11l/0x 31:L/8l/0x 32:L/7l/0x 33:L/9l/2x 34:W/17l/2x 35:W/17l/1x 36:L/10l/0x 37:W/15l/1x 38:L/7l/1x 39:L/8l/0x 40:L/7l/1x

Cell layer (cellRule 1): /root cracks per campaign (mean) 11.5, campaigns with a crack 28 of 40; netruns completed (mean) 9.6; milestones reached (mean) 4.9; stickers placed (mean) 4.9; site raids held 32; SCORCHED EARTH integrity banked 0. Doctrine picked (campaigns of 40 that placed it): discipline 27, entrench 35, ghost 40, hardline 36, open_source 40, scorched 17.

Crew strength at each raid (bot) against the OK reference crew (one fighting operative alone: weapons / stars / raid credits)

| raids at | n | mean fighting operatives | mean weapons held | mean stars held | weapons per operative | mean raid credits brought | OK reference |
|---|---|---|---|---|---|---|---|
| Heat 25 | 40 | 2.3 | 2.5 | 2.5 | 1.1 | 2.2 | 1 / 1 / 3 (1 operative) |
| Heat 50 | 37 | 1.9 | 2.2 | 2.5 | 1.2 | 4.9 | 1 / 1.4 / 3 (1 operative) |
| Heat 75 | 32 | 2.3 | 2.8 | 3.3 | 1.2 | 6.5 | 1 / 2.4 / 3 (1 operative) |
| Heat 100 | 21 | 2.1 | 2.4 | 3.1 | 1.2 | 6.5 | - / - / - (1 operative) |

Credits available before each raid: min 0, median 3, mean 4.7 (n 139)

## site (build v58-3 run; the v55-2 site table further down is the old one, 10 seeds x 5 lines per cell)

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 76% | 38% | 20% | 12% |
| +1 | 84% | 46% | 26% | 8% |
| +2 | 88% | 62% | 46% | 26% |
| dormant | 46% | 2% | 8% | 0% |
| target | 85 / 95 / 100 / <=50 (alone/+1/+2/dormant) | 65 / 85 / 92 / <=10 (alone/+1/+2/dormant) | 40 / 65 / 80 / 0 (alone/+1/+2/dormant) | - |

Held % by free cells at the stop (stop 1 of the raid; free cells = spot cells beside the road that are free for the first operative at the plan of round 1; every config and role line pooled)

| free cells | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| 1-2 | 8/30 (27%) | 9/30 (30%) | 17/30 (57%) | 4/30 (13%) |
| 3-4 | - (0 raids) | - (0 raids) | - (0 raids) | - (0 raids) |
| 5+ | 116/120 (97%) | 64/120 (53%) | 29/120 (24%) | 19/120 (16%) |
| free cells min / median / mean / max | 1 / 7 / 6.7 / 13 | 1 / 7 / 6.7 / 13 | 1 / 7 / 6.7 / 13 | 1 / 7 / 6.7 / 13 |

v57 (2026-11-30): gap content and second tuning (gap1129, see docs/design/v2/VS1_BALANCE.md V57); only the fight table (OK deck t3a 91 / t3b 89), the site raid table (alone 90 / 70 / 72 / 60, dormant 54 / 42 / 24 / 18) and the doctrine runs were re-run; every other table below is carried from v55-2 / v56 as labelled. v56 (2026-11-30): default `bossHpBase` 3 -> 10 (HQ boss integrity), new lever `botLevelStar` 1 (bot level adds weapon stars). Nothing else moved: the raid, campaign and v55 tables below are v55-2 numbers and still hold (a raid does not read the boss integrity; the campaign boss fight does, see docs/design/v2/VS1_BALANCE.md for the v56 fight, bot and 40-seed campaign tables, `cover.js`). Lever-old fingerprints need `bossHpBase 3` added.

v55 (2026-11-30): raids on the port's real-city grids (VS1 V55, port RGD1 / RR1 / RS1b / RC1 / RB2), the branching netrun street (port PNB1), the HQ wheel move `tal:OPID@A@B` (port PTT2a) and the port's proc names for wheel-talent damage. Levers: `gridSource` 1 (0 = v54 generated site-raid layout), `streetBranch` 1 (0 = v54 street; `streetStarts` 3, `streetMaxLinks` 2). Lever-old fingerprints with `gridSource 0, streetBranch 0, wheelRule 0, cellRule 0`: 934a3a19 (default roster) and f4075135 (`rosterRule 0`), equal to v54-1. The page build is v55-2 (v55-1 was the street commit alone). Not tuned.

HOW THIS FILE WAS MADE (2026-11-30): `site`, `spread`, `role`, `route` (10 seeds x 5 lines per cell) and `campaign` (20 seeds) on build v55-2, "before" with `--lever gridSource=0,streetBranch=0` (the v54 layouts and street), "after" with the defaults. The raid scenarios have campaign seeds 800 + 37 k, outside 1-12, so each hashes onto one of the 12 dumped seeds (ENGINE_ORDER section O item 1); target B2 = street row 1, column 2. `fights`, the raid bots, the doctrine tables and `wheel_power.js` did not run again (no input changed: fights do not read the street or the grids; carried below from the v54-1 file, labelled). The campaign bot now plays the branching street.

FREE CELLS. The table "Held % by free cells" counts, at the plan of round 1 of stop 1, the cells beside the road that the first operative may stand on and that are free (`AM.allSpots` filtered by `spotFree`). The port's rb1 number (min 1 / median 5 / mean 5.34 / max 11 over 180 raids, DECISIONS DENSE6) is the plan screen's FREE CELLS chip, a different count (legal cells of every piece less the cells a piece or a post takes); the two are not the same measure, so no match is claimed. The grids themselves are the port's, cell for cell (433 of 433 reconstruct equal), so the geometry matches; only the count differs.

## site (build v55-2): before (gridSource 0, streetBranch 0 = v54) / after (defaults)

Before:

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 80% | 42% | 58% | 68% |
| +1 | 98% | 76% | 64% | 64% |
| +2 | 100% | 98% | 76% | 58% |
| dormant | 44% | 0% | 0% | 0% |
| target | 85 / 95 / 100 / <=50 (alone/+1/+2/dormant) | 65 / 85 / 92 / <=10 (alone/+1/+2/dormant) | 40 / 65 / 80 / 0 (alone/+1/+2/dormant) | - |

Held % by free cells at the stop (stop 1 of the raid; free cells = spot cells beside the road that are free for the first operative at the plan of round 1; every config and role line pooled)

| free cells | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| 1-2 | - (0 raids) | - (0 raids) | - (0 raids) | - (0 raids) |
| 3-4 | - (0 raids) | - (0 raids) | - (0 raids) | - (0 raids) |
| 5+ | 139/150 (93%) | 108/150 (72%) | 99/150 (66%) | 95/150 (63%) |
| free cells min / median / mean / max | 15 / 16 / 15.9 / 16 | 17 / 18 / 17.9 / 18 | 17 / 18 / 17.9 / 18 | 17 / 18 / 17.9 / 18 |

wall time 221 s

After:

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 90% | 80% | 82% | 60% |
| +1 | 98% | 80% | 82% | 64% |
| +2 | 100% | 92% | 88% | 66% |
| dormant | 80% | 38% | 26% | 18% |
| target | 85 / 95 / 100 / <=50 (alone/+1/+2/dormant) | 65 / 85 / 92 / <=10 (alone/+1/+2/dormant) | 40 / 65 / 80 / 0 (alone/+1/+2/dormant) | - |

Held % by free cells at the stop (stop 1 of the raid; free cells = spot cells beside the road that are free for the first operative at the plan of round 1; every config and role line pooled)

| free cells | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| 1-2 | 28/30 (93%) | 24/30 (80%) | 23/30 (77%) | 16/30 (53%) |
| 3-4 | - (0 raids) | - (0 raids) | - (0 raids) | - (0 raids) |
| 5+ | 116/120 (97%) | 102/120 (85%) | 103/120 (86%) | 79/120 (66%) |
| free cells min / median / mean / max | 1 / 7 / 6.7 / 13 | 1 / 7 / 6.7 / 13 | 1 / 7 / 6.7 / 13 | 1 / 7 / 6.7 / 13 |

wall time 245 s

## spread (build v55-2): before (gridSource 0, streetBranch 0 = v54) / after (defaults)

Before:

Held %, crew strength WEAK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 44% | 24% | 32% | 12% |
| +1 | 88% | 50% | 36% | 22% |
| +2 | 94% | 74% | 58% | 44% |
| dormant | 0% | 0% | 0% | 0% |

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 80% | 42% | 58% | 68% |
| +1 | 98% | 76% | 64% | 64% |
| +2 | 100% | 98% | 76% | 58% |
| dormant | 44% | 0% | 0% | 0% |

Held %, crew strength STRONG

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 74% | 78% | 88% | 80% |
| +1 | 98% | 100% | 98% | 86% |
| +2 | 100% | 98% | 96% | 80% |
| dormant | 58% | 20% | 0% | 0% |

wall time 619 s

After:

Held %, crew strength WEAK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 66% | 56% | 50% | 52% |
| +1 | 94% | 58% | 58% | 52% |
| +2 | 98% | 76% | 70% | 60% |
| dormant | 10% | 0% | 0% | 0% |

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 90% | 80% | 82% | 60% |
| +1 | 98% | 80% | 82% | 64% |
| +2 | 100% | 92% | 88% | 66% |
| dormant | 80% | 38% | 26% | 18% |

Held %, crew strength STRONG

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 92% | 80% | 96% | 58% |
| +1 | 100% | 96% | 94% | 72% |
| +2 | 100% | 100% | 96% | 80% |
| dormant | 78% | 54% | 38% | 22% |

wall time 705 s

## role (build v55-2): before (gridSource 0, streetBranch 0 = v54) / after (defaults)

Before:

Held per role line (the line's weapons and operative; the table target: no role below 2 of 10 alone at Heat 50)

| role | config | Heat 25 | Heat 50 | Heat 75 |
|---|---|---|---|---|
| BOMBARD | alone | 3/10 (30%) | 1/10 (10%) | 3/10 (30%) |
| BOMBARD | +1 | 9/10 (90%) | 4/10 (40%) | 6/10 (60%) |
| SNIPE | alone | 7/10 (70%) | 1/10 (10%) | 6/10 (60%) |
| SNIPE | +1 | 10/10 (100%) | 7/10 (70%) | 6/10 (60%) |
| SHRED | alone | 10/10 (100%) | 7/10 (70%) | 4/10 (40%) |
| SHRED | +1 | 10/10 (100%) | 9/10 (90%) | 5/10 (50%) |
| REDIRECT | alone | 10/10 (100%) | 2/10 (20%) | 6/10 (60%) |
| REDIRECT | +1 | 10/10 (100%) | 8/10 (80%) | 5/10 (50%) |
| SUPPORT | alone | 10/10 (100%) | 10/10 (100%) | 10/10 (100%) |
| SUPPORT | +1 | 10/10 (100%) | 10/10 (100%) | 10/10 (100%) |

wall time 75 s

After:

Held per role line (the line's weapons and operative; the table target: no role below 2 of 10 alone at Heat 50)

| role | config | Heat 25 | Heat 50 | Heat 75 |
|---|---|---|---|---|
| BOMBARD | alone | 5/10 (50%) | 5/10 (50%) | 8/10 (80%) |
| BOMBARD | +1 | 9/10 (90%) | 6/10 (60%) | 10/10 (100%) |
| SNIPE | alone | 10/10 (100%) | 7/10 (70%) | 9/10 (90%) |
| SNIPE | +1 | 10/10 (100%) | 7/10 (70%) | 7/10 (70%) |
| SHRED | alone | 10/10 (100%) | 9/10 (90%) | 5/10 (50%) |
| SHRED | +1 | 10/10 (100%) | 8/10 (80%) | 8/10 (80%) |
| REDIRECT | alone | 10/10 (100%) | 9/10 (90%) | 9/10 (90%) |
| REDIRECT | +1 | 10/10 (100%) | 9/10 (90%) | 7/10 (70%) |
| SUPPORT | alone | 10/10 (100%) | 10/10 (100%) | 10/10 (100%) |
| SUPPORT | +1 | 10/10 (100%) | 10/10 (100%) | 9/10 (90%) |

wall time 150 s

## route (build v55-2): before (gridSource 0, streetBranch 0 = v54) / after (defaults)

Before:

Route [site, HQ] (B2, HQ): stopped at stop 1 (held), stopped later (fell, but no unit reached HQ), reached HQ (a unit got through), HQ damage per raid (mean), per raid that reached it, sites lost per raid

| Heat | target | at HQ | raids | stopped at stop 1 | stopped later | reached HQ | HQ dmg / raid | HQ dmg when reached | sites lost |
|---|---|---|---|---|---|---|---|---|---|
| 25 | alone | empty | 50 | 66% | 0% | 34% | 1.28 | 3.8 | 0.34 |
| 25 | alone | 1 OK | 50 | 66% | 22% | 12% | 0.3 | 2.5 | 0.34 |
| 25 | +1 | empty | 50 | 90% | 0% | 10% | 0.36 | 3.6 | 0.1 |
| 25 | +1 | 1 OK | 50 | 90% | 10% | 0% | 0 | - | 0.1 |
| 25 | +2 | empty | 50 | 100% | 0% | 0% | 0 | - | 0 |
| 25 | +2 | 1 OK | 50 | 100% | 0% | 0% | 0 | - | 0 |
| 50 | alone | empty | 50 | 38% | 0% | 62% | 2.48 | 4 | 0.62 |
| 50 | alone | 1 OK | 50 | 38% | 38% | 24% | 0.64 | 2.7 | 0.62 |
| 50 | +1 | empty | 50 | 62% | 0% | 38% | 1.36 | 3.6 | 0.38 |
| 50 | +1 | 1 OK | 50 | 62% | 24% | 14% | 0.26 | 1.9 | 0.38 |
| 50 | +2 | empty | 50 | 92% | 0% | 8% | 0.26 | 3.3 | 0.08 |
| 50 | +2 | 1 OK | 50 | 92% | 4% | 4% | 0.08 | 2 | 0.08 |
| 75 | alone | empty | 50 | 46% | 0% | 54% | 2.08 | 3.9 | 0.54 |
| 75 | alone | 1 OK | 50 | 46% | 30% | 24% | 0.8 | 3.3 | 0.54 |
| 75 | +1 | empty | 50 | 56% | 0% | 44% | 1.62 | 3.7 | 0.44 |
| 75 | +1 | 1 OK | 50 | 56% | 32% | 12% | 0.32 | 2.7 | 0.44 |
| 75 | +2 | empty | 50 | 90% | 0% | 10% | 0.3 | 3 | 0.1 |
| 75 | +2 | 1 OK | 50 | 90% | 8% | 2% | 0.08 | 4 | 0.1 |
| 100 | alone | empty | 50 | 42% | 0% | 58% | 2.32 | 4 | 0.58 |
| 100 | alone | 1 OK | 50 | 42% | 46% | 12% | 0.28 | 2.3 | 0.58 |
| 100 | +1 | empty | 50 | 60% | 0% | 40% | 1.6 | 4 | 0.4 |
| 100 | +1 | 1 OK | 50 | 60% | 36% | 4% | 0.04 | 1 | 0.4 |
| 100 | +2 | empty | 50 | 60% | 0% | 40% | 1.6 | 4 | 0.4 |
| 100 | +2 | 1 OK | 50 | 60% | 32% | 8% | 0.16 | 2 | 0.4 |

Route [site, site, HQ] (B2, C1, HQ): stopped at stop 1 (held), stopped later (fell, but no unit reached HQ), reached HQ (a unit got through), HQ damage per raid (mean), per raid that reached it, sites lost per raid

| Heat | target | at HQ | raids | stopped at stop 1 | stopped later | reached HQ | HQ dmg / raid | HQ dmg when reached | sites lost |
|---|---|---|---|---|---|---|---|---|---|
| 25 | alone | empty | 50 | 66% | 22% | 12% | 0.28 | 2.3 | 0.46 |
| 25 | alone | 1 OK | 50 | 66% | 34% | 0% | 0 | - | 0.46 |
| 25 | +1 | empty | 50 | 90% | 6% | 4% | 0.12 | 3 | 0.14 |
| 25 | +1 | 1 OK | 50 | 90% | 10% | 0% | 0 | - | 0.14 |
| 25 | +2 | empty | 50 | 100% | 0% | 0% | 0 | - | 0 |
| 25 | +2 | 1 OK | 50 | 100% | 0% | 0% | 0 | - | 0 |
| 50 | alone | empty | 50 | 38% | 42% | 20% | 0.72 | 3.6 | 0.84 |
| 50 | alone | 1 OK | 50 | 38% | 60% | 2% | 0.02 | 1 | 0.84 |
| 50 | +1 | empty | 50 | 62% | 26% | 12% | 0.4 | 3.3 | 0.5 |
| 50 | +1 | 1 OK | 50 | 62% | 34% | 4% | 0.14 | 3.5 | 0.5 |
| 50 | +2 | empty | 50 | 92% | 8% | 0% | 0 | - | 0.08 |
| 50 | +2 | 1 OK | 50 | 92% | 8% | 0% | 0 | - | 0.08 |
| 75 | alone | empty | 50 | 46% | 36% | 18% | 0.68 | 3.8 | 0.72 |
| 75 | alone | 1 OK | 50 | 46% | 48% | 6% | 0.06 | 1 | 0.72 |
| 75 | +1 | empty | 50 | 56% | 28% | 16% | 0.58 | 3.6 | 0.6 |
| 75 | +1 | 1 OK | 50 | 56% | 42% | 2% | 0.02 | 1 | 0.6 |
| 75 | +2 | empty | 50 | 90% | 8% | 2% | 0.06 | 3 | 0.12 |
| 75 | +2 | 1 OK | 50 | 90% | 10% | 0% | 0 | - | 0.12 |
| 100 | alone | empty | 50 | 42% | 12% | 46% | 1.78 | 3.9 | 1.04 |
| 100 | alone | 1 OK | 50 | 42% | 18% | 40% | 1.42 | 3.6 | 1.04 |
| 100 | +1 | empty | 50 | 60% | 4% | 36% | 1.38 | 3.8 | 0.76 |
| 100 | +1 | 1 OK | 50 | 60% | 18% | 22% | 0.88 | 4 | 0.76 |
| 100 | +2 | empty | 50 | 60% | 12% | 28% | 1.08 | 3.9 | 0.7 |
| 100 | +2 | 1 OK | 50 | 60% | 20% | 20% | 0.7 | 3.5 | 0.7 |

Targets (coordinator, provisional): stage 1 = the site table; HQ reached with one OK operative at HQ and the target alone about 5 / 15 / 25 / 40 % at Heat 25 / 50 / 75 / 100, damage when reached 1 to 4; never 100 % at any tier, never 0 % at Heat 75 / 100.

wall time 942 s

After:

Route [site, HQ] (B2, HQ): stopped at stop 1 (held), stopped later (fell, but no unit reached HQ), reached HQ (a unit got through), HQ damage per raid (mean), per raid that reached it, sites lost per raid

| Heat | target | at HQ | raids | stopped at stop 1 | stopped later | reached HQ | HQ dmg / raid | HQ dmg when reached | sites lost |
|---|---|---|---|---|---|---|---|---|---|
| 25 | alone | empty | 50 | 86% | 0% | 14% | 0.56 | 4 | 0.14 |
| 25 | alone | 1 OK | 50 | 86% | 8% | 6% | 0.14 | 2.3 | 0.14 |
| 25 | +1 | empty | 50 | 84% | 0% | 16% | 0.64 | 4 | 0.16 |
| 25 | +1 | 1 OK | 50 | 84% | 16% | 0% | 0 | - | 0.16 |
| 25 | +2 | empty | 50 | 100% | 0% | 0% | 0 | - | 0 |
| 25 | +2 | 1 OK | 50 | 100% | 0% | 0% | 0 | - | 0 |
| 50 | alone | empty | 50 | 64% | 0% | 36% | 1.44 | 4 | 0.36 |
| 50 | alone | 1 OK | 50 | 64% | 20% | 16% | 0.4 | 2.5 | 0.36 |
| 50 | +1 | empty | 50 | 68% | 0% | 32% | 1.22 | 3.8 | 0.32 |
| 50 | +1 | 1 OK | 50 | 68% | 22% | 10% | 0.26 | 2.6 | 0.32 |
| 50 | +2 | empty | 50 | 84% | 0% | 16% | 0.6 | 3.8 | 0.16 |
| 50 | +2 | 1 OK | 50 | 84% | 12% | 4% | 0.1 | 2.5 | 0.16 |
| 75 | alone | empty | 50 | 80% | 2% | 18% | 0.7 | 3.9 | 0.2 |
| 75 | alone | 1 OK | 50 | 80% | 14% | 6% | 0.16 | 2.7 | 0.2 |
| 75 | +1 | empty | 50 | 82% | 0% | 18% | 0.72 | 4 | 0.18 |
| 75 | +1 | 1 OK | 50 | 82% | 12% | 6% | 0.22 | 3.7 | 0.18 |
| 75 | +2 | empty | 50 | 86% | 0% | 14% | 0.46 | 3.3 | 0.14 |
| 75 | +2 | 1 OK | 50 | 86% | 10% | 4% | 0.14 | 3.5 | 0.14 |
| 100 | alone | empty | 50 | 76% | 0% | 24% | 0.96 | 4 | 0.24 |
| 100 | alone | 1 OK | 50 | 76% | 24% | 0% | 0 | - | 0.24 |
| 100 | +1 | empty | 50 | 80% | 0% | 20% | 0.8 | 4 | 0.2 |
| 100 | +1 | 1 OK | 50 | 80% | 18% | 2% | 0.04 | 2 | 0.2 |
| 100 | +2 | empty | 50 | 78% | 0% | 22% | 0.88 | 4 | 0.22 |
| 100 | +2 | 1 OK | 50 | 78% | 22% | 0% | 0 | - | 0.22 |

Route [site, site, HQ] (B2, C1, HQ): stopped at stop 1 (held), stopped later (fell, but no unit reached HQ), reached HQ (a unit got through), HQ damage per raid (mean), per raid that reached it, sites lost per raid

| Heat | target | at HQ | raids | stopped at stop 1 | stopped later | reached HQ | HQ dmg / raid | HQ dmg when reached | sites lost |
|---|---|---|---|---|---|---|---|---|---|
| 25 | alone | empty | 50 | 86% | 12% | 2% | 0.06 | 3 | 0.24 |
| 25 | alone | 1 OK | 50 | 86% | 14% | 0% | 0 | - | 0.24 |
| 25 | +1 | empty | 50 | 84% | 12% | 4% | 0.12 | 3 | 0.2 |
| 25 | +1 | 1 OK | 50 | 84% | 16% | 0% | 0 | - | 0.2 |
| 25 | +2 | empty | 50 | 100% | 0% | 0% | 0 | - | 0 |
| 25 | +2 | 1 OK | 50 | 100% | 0% | 0% | 0 | - | 0 |
| 50 | alone | empty | 50 | 64% | 14% | 22% | 0.46 | 2.1 | 0.58 |
| 50 | alone | 1 OK | 50 | 64% | 34% | 2% | 0.08 | 4 | 0.58 |
| 50 | +1 | empty | 50 | 68% | 24% | 8% | 0.14 | 1.8 | 0.44 |
| 50 | +1 | 1 OK | 50 | 68% | 32% | 0% | 0 | - | 0.44 |
| 50 | +2 | empty | 50 | 84% | 12% | 4% | 0.06 | 1.5 | 0.2 |
| 50 | +2 | 1 OK | 50 | 84% | 16% | 0% | 0 | - | 0.2 |
| 75 | alone | empty | 50 | 80% | 12% | 8% | 0.18 | 2.3 | 0.32 |
| 75 | alone | 1 OK | 50 | 80% | 18% | 2% | 0.08 | 4 | 0.32 |
| 75 | +1 | empty | 50 | 82% | 12% | 6% | 0.16 | 2.7 | 0.3 |
| 75 | +1 | 1 OK | 50 | 82% | 18% | 0% | 0 | - | 0.3 |
| 75 | +2 | empty | 50 | 86% | 6% | 8% | 0.22 | 2.8 | 0.22 |
| 75 | +2 | 1 OK | 50 | 86% | 14% | 0% | 0 | - | 0.22 |
| 100 | alone | empty | 50 | 76% | 4% | 20% | 0.74 | 3.7 | 0.46 |
| 100 | alone | 1 OK | 50 | 76% | 12% | 12% | 0.42 | 3.5 | 0.46 |
| 100 | +1 | empty | 50 | 80% | 2% | 18% | 0.7 | 3.9 | 0.4 |
| 100 | +1 | 1 OK | 50 | 80% | 12% | 8% | 0.26 | 3.3 | 0.4 |
| 100 | +2 | empty | 50 | 78% | 4% | 18% | 0.7 | 3.9 | 0.4 |
| 100 | +2 | 1 OK | 50 | 78% | 10% | 12% | 0.48 | 4 | 0.4 |

Targets (coordinator, provisional): stage 1 = the site table; HQ reached with one OK operative at HQ and the target alone about 5 / 15 / 25 / 40 % at Heat 25 / 50 / 75 / 100, damage when reached 1 to 4; never 100 % at any tier, never 0 % at Heat 75 / 100.

wall time 828 s

## campaign (build v55-2): before (gridSource 0, streetBranch 0 = v54) / after (defaults)

Before:

Routed raids (routeRule 1): HQ damage by raid tier 25: 0, 50: 1, 75: 8, 100: 4; raids that reached HQ (a unit got through) 4 of 78; HQ stops fought 20 (0 with nobody at HQ); sites lost on a route 49

| campaigns | won | held 25 (held/raids) | held 50 | held 75 | held 100 (routed) / PURGE held | HQ damage | sites taken back | operatives lost | median | max seed | launches | remote launches | restation moves | no-legal-move states | mean Heat at raid 25/50/75 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 20 | 20 | 8/20 | 9/20 | 11/20 | 9/18 / 0/0 | 13 | 49 | 18 | 1 | 3 (seed 7) | 282 | 0 | 53 | 0 | 32.1/57.5/79.6 |

Per seed: 1:W/10l/0x 2:W/11l/0x 3:W/15l/0x 4:W/11l/0x 5:W/12l/0x 6:W/13l/1x 7:W/18l/3x 8:W/14l/1x 9:W/14l/0x 10:W/12l/1x 11:W/18l/0x 12:W/15l/1x 13:W/17l/3x 14:W/18l/2x 15:W/17l/3x 16:W/15l/0x 17:W/12l/0x 18:W/14l/2x 19:W/14l/1x 20:W/12l/0x

Cell layer (cellRule 1): /root cracks per campaign (mean) 0.7, campaigns with a crack 4 of 20; netruns completed (mean) 11.4; milestones reached (mean) 5.8; stickers placed (mean) 5; site raids held 37; SCORCHED EARTH integrity banked 0. Doctrine picked (campaigns of 20 that placed it): discipline 20, ghost 20, hardline 20, open_source 20, scorched 20.

Crew strength at each raid (bot) against the OK reference crew (one fighting operative alone: weapons / stars / raid credits)

| raids at | n | mean fighting operatives | mean weapons held | mean stars held | weapons per operative | mean raid credits brought | OK reference |
|---|---|---|---|---|---|---|---|
| Heat 25 | 20 | 1.9 | 2 | 2 | 1.1 | 2.4 | 1 / 1 / 3 (1 operative) |
| Heat 50 | 19 | 1.6 | 2.2 | 2.5 | 1.4 | 3.9 | 1 / 1.4 / 3 (1 operative) |
| Heat 75 | 18 | 1.7 | 2.2 | 2.8 | 1.4 | 5.6 | 1 / 2.4 / 3 (1 operative) |
| Heat 100 | 17 | 1.6 | 2.1 | 2.5 | 1.4 | 5.4 | - / - / - (1 operative) |

Credits available before each raid: min 0, median 3, mean 4.2 (n 78)

wall time 473 s

After:

Routed raids (routeRule 1): HQ damage by raid tier 25: 0, 50: 0, 75: 20, 100: 13; raids that reached HQ (a unit got through) 10 of 78; HQ stops fought 27 (0 with nobody at HQ); sites lost on a route 58

| campaigns | won | held 25 (held/raids) | held 50 | held 75 | held 100 (routed) / PURGE held | HQ damage | sites taken back | operatives lost | median | max seed | launches | remote launches | restation moves | no-legal-move states | mean Heat at raid 25/50/75 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 20 | 20 | 7/20 | 8/20 | 6/20 | 6/18 / 0/0 | 33 | 58 | 16 | 0 | 4 (seed 18) | 291 | 0 | 44 | 0 | 30.8/56.8/79.4 |

Per seed: 1:W/16l/3x 2:W/13l/0x 3:W/17l/1x 4:W/15l/1x 5:W/15l/0x 6:W/15l/1x 7:W/14l/0x 8:W/13l/0x 9:W/13l/1x 10:W/12l/1x 11:W/14l/0x 12:W/15l/0x 13:W/17l/2x 14:W/16l/0x 15:W/11l/0x 16:W/12l/0x 17:W/18l/2x 18:W/19l/4x 19:W/15l/0x 20:W/11l/0x

Cell layer (cellRule 1): /root cracks per campaign (mean) 1.7, campaigns with a crack 7 of 20; netruns completed (mean) 12; milestones reached (mean) 5.6; stickers placed (mean) 5; site raids held 27; SCORCHED EARTH integrity banked 0. Doctrine picked (campaigns of 20 that placed it): discipline 20, ghost 20, hardline 20, open_source 20, scorched 20.

Crew strength at each raid (bot) against the OK reference crew (one fighting operative alone: weapons / stars / raid credits)

| raids at | n | mean fighting operatives | mean weapons held | mean stars held | weapons per operative | mean raid credits brought | OK reference |
|---|---|---|---|---|---|---|---|
| Heat 25 | 20 | 2 | 2.1 | 2.1 | 1.1 | 2.6 | 1 / 1 / 3 (1 operative) |
| Heat 50 | 19 | 1.6 | 2.1 | 2.3 | 1.3 | 4.9 | 1 / 1.4 / 3 (1 operative) |
| Heat 75 | 17 | 2.1 | 2.4 | 2.9 | 1.2 | 5.5 | 1 / 2.4 / 3 (1 operative) |
| Heat 100 | 17 | 1.6 | 2.2 | 2.9 | 1.4 | 5.5 | - / - / - (1 operative) |

Credits available before each raid: min 0, median 4, mean 5 (n 78)

wall time 537 s

# Carried from the v54-1 file (inputs unchanged for the tables not rerun above; the raid tables below are the v54 layout numbers)

## role (build v54-1, 10 seeds x 5 lines per cell): before (wheelRule 0 = v53) / after (defaults)

Before:

Held per role line (the line's weapons and operative; the table target: no role below 2 of 10 alone at Heat 50)

| role | config | Heat 25 | Heat 50 | Heat 75 |
|---|---|---|---|---|
| BOMBARD | alone | 5/10 (50%) | 1/10 (10%) | 3/10 (30%) |
| BOMBARD | +1 | 10/10 (100%) | 5/10 (50%) | 4/10 (40%) |
| SNIPE | alone | 8/10 (80%) | 8/10 (80%) | 5/10 (50%) |
| SNIPE | +1 | 10/10 (100%) | 9/10 (90%) | 5/10 (50%) |
| SHRED | alone | 10/10 (100%) | 7/10 (70%) | 4/10 (40%) |
| SHRED | +1 | 10/10 (100%) | 10/10 (100%) | 5/10 (50%) |
| REDIRECT | alone | 9/10 (90%) | 2/10 (20%) | 5/10 (50%) |
| REDIRECT | +1 | 10/10 (100%) | 10/10 (100%) | 4/10 (40%) |
| SUPPORT | alone | 10/10 (100%) | 10/10 (100%) | 7/10 (70%) |
| SUPPORT | +1 | 10/10 (100%) | 10/10 (100%) | 9/10 (90%) |

After:

Held per role line (the line's weapons and operative; the table target: no role below 2 of 10 alone at Heat 50)

| role | config | Heat 25 | Heat 50 | Heat 75 |
|---|---|---|---|---|
| BOMBARD | alone | 3/10 (30%) | 1/10 (10%) | 3/10 (30%) |
| BOMBARD | +1 | 9/10 (90%) | 4/10 (40%) | 6/10 (60%) |
| SNIPE | alone | 7/10 (70%) | 1/10 (10%) | 6/10 (60%) |
| SNIPE | +1 | 10/10 (100%) | 7/10 (70%) | 6/10 (60%) |
| SHRED | alone | 10/10 (100%) | 7/10 (70%) | 4/10 (40%) |
| SHRED | +1 | 10/10 (100%) | 9/10 (90%) | 5/10 (50%) |
| REDIRECT | alone | 10/10 (100%) | 2/10 (20%) | 6/10 (60%) |
| REDIRECT | +1 | 10/10 (100%) | 8/10 (80%) | 5/10 (50%) |
| SUPPORT | alone | 10/10 (100%) | 10/10 (100%) | 10/10 (100%) |
| SUPPORT | +1 | 10/10 (100%) | 10/10 (100%) | 10/10 (100%) |

## spread (build v54-1, 10 seeds x 5 lines per cell): before (wheelRule 0) / after (defaults)

Before:

Held %, crew strength WEAK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 58% | 24% | 30% | 8% |
| +1 | 100% | 52% | 44% | 12% |
| +2 | 100% | 82% | 58% | 32% |
| dormant | 0% | 0% | 0% | 0% |

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 84% | 56% | 48% | 64% |
| +1 | 100% | 88% | 54% | 58% |
| +2 | 100% | 98% | 76% | 54% |
| dormant | 44% | 0% | 0% | 0% |

Held %, crew strength STRONG

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 80% | 84% | 92% | 68% |
| +1 | 98% | 100% | 96% | 86% |
| +2 | 100% | 100% | 96% | 58% |
| dormant | 58% | 20% | 0% | 0% |

After:

Held %, crew strength WEAK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 44% | 24% | 32% | 12% |
| +1 | 88% | 50% | 36% | 22% |
| +2 | 94% | 74% | 58% | 44% |
| dormant | 0% | 0% | 0% | 0% |

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 80% | 42% | 58% | 68% |
| +1 | 98% | 76% | 64% | 64% |
| +2 | 100% | 98% | 76% | 58% |
| dormant | 44% | 0% | 0% | 0% |

Held %, crew strength STRONG

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 74% | 78% | 88% | 80% |
| +1 | 98% | 100% | 98% | 86% |
| +2 | 100% | 98% | 96% | 80% |
| dormant | 58% | 20% | 0% | 0% |

## site (build v54-1, 10 seeds x 5 lines per cell): before (wheelRule 0) / after (defaults)

Before:

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 84% | 56% | 48% | 64% |
| +1 | 100% | 88% | 54% | 58% |
| +2 | 100% | 98% | 76% | 54% |
| dormant | 44% | 0% | 0% | 0% |
| target | 85 / 95 / 100 / <=50 (alone/+1/+2/dormant) | 65 / 85 / 92 / <=10 (alone/+1/+2/dormant) | 40 / 65 / 80 / 0 (alone/+1/+2/dormant) | - |

After:

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 80% | 42% | 58% | 68% |
| +1 | 98% | 76% | 64% | 64% |
| +2 | 100% | 98% | 76% | 58% |
| dormant | 44% | 0% | 0% | 0% |
| target | 85 / 95 / 100 / <=50 (alone/+1/+2/dormant) | 65 / 85 / 92 / <=10 (alone/+1/+2/dormant) | 40 / 65 / 80 / 0 (alone/+1/+2/dormant) | - |

## campaign (build v54-1, 20 campaign seeds): before (wheelRule 0 = v53) / after (defaults)

Before (wheelRule 0):

Routed raids (routeRule 1): HQ damage by raid tier 25: 0, 50: 1, 75: 8, 100: 0; raids that reached HQ (a unit got through) 3 of 78; HQ stops fought 22 (0 with nobody at HQ); sites lost on a route 50

| campaigns | won | held 25 (held/raids) | held 50 | held 75 | held 100 (routed) / PURGE held | HQ damage | sites taken back | operatives lost | median | max seed | launches | remote launches | restation moves | no-legal-move states | mean Heat at raid 25/50/75 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 20 | 20 | 8/20 | 9/20 | 10/20 | 10/18 / 0/0 | 9 | 50 | 18 | 1 | 3 (seed 7) | 283 | 0 | 48 | 0 | 32.1/57.5/80.2 |

Per seed: 1:W/10l/0x 2:W/12l/0x 3:W/16l/0x 4:W/11l/0x 5:W/12l/0x 6:W/13l/1x 7:W/18l/3x 8:W/14l/1x 9:W/14l/0x 10:W/12l/1x 11:W/17l/1x 12:W/15l/1x 13:W/17l/3x 14:W/19l/1x 15:W/17l/3x 16:W/14l/0x 17:W/12l/0x 18:W/14l/2x 19:W/14l/1x 20:W/12l/0x

Cell layer (cellRule 1): /root cracks per campaign (mean) 0.5, campaigns with a crack 3 of 20; netruns completed (mean) 11.5; milestones reached (mean) 5.7; stickers placed (mean) 5; site raids held 37; SCORCHED EARTH integrity banked 0. Doctrine picked (campaigns of 20 that placed it): discipline 20, ghost 20, hardline 20, open_source 20, scorched 20.

After (defaults; the bot places every sheet by raid power):

Routed raids (routeRule 1): HQ damage by raid tier 25: 0, 50: 1, 75: 8, 100: 4; raids that reached HQ (a unit got through) 4 of 78; HQ stops fought 20 (0 with nobody at HQ); sites lost on a route 49

| campaigns | won | held 25 (held/raids) | held 50 | held 75 | held 100 (routed) / PURGE held | HQ damage | sites taken back | operatives lost | median | max seed | launches | remote launches | restation moves | no-legal-move states | mean Heat at raid 25/50/75 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 20 | 20 | 8/20 | 9/20 | 11/20 | 9/18 / 0/0 | 13 | 49 | 18 | 1 | 3 (seed 7) | 282 | 0 | 53 | 0 | 32.1/57.5/79.6 |

Per seed: 1:W/10l/0x 2:W/11l/0x 3:W/15l/0x 4:W/11l/0x 5:W/12l/0x 6:W/13l/1x 7:W/18l/3x 8:W/14l/1x 9:W/14l/0x 10:W/12l/1x 11:W/18l/0x 12:W/15l/1x 13:W/17l/3x 14:W/18l/2x 15:W/17l/3x 16:W/15l/0x 17:W/12l/0x 18:W/14l/2x 19:W/14l/1x 20:W/12l/0x

Cell layer (cellRule 1): /root cracks per campaign (mean) 0.7, campaigns with a crack 4 of 20; netruns completed (mean) 11.4; milestones reached (mean) 5.8; stickers placed (mean) 5; site raids held 37; SCORCHED EARTH integrity banked 0. Doctrine picked (campaigns of 20 that placed it): discipline 20, ghost 20, hardline 20, open_source 20, scorched 20.

## Raid power per level 1-5, flat list against wheel (`wheel_power.js 20`)

Raid power per level (AM.WH.power = static damage per round + reach + wall-hp auras of the operative's calcs; mean of 20 seeds; one operative, class starter weapon {"SAPPER":"SMG","HACKER":"LANCE","GUNNER":"RAIL","FIXER":"BARRIER"}, no traits)

| class | level | flat list | wheel, bot placement | wheel, best placement | wheel (bot) - flat |
|---|---|---|---|---|---|
| SAPPER | 1 | 3.00 | 3.00 | 3.00 | +0.00 |
| SAPPER | 2 | 3.85 | 8.00 | 8.10 | +4.15 |
| SAPPER | 3 | 4.50 | 16.65 | 16.80 | +12.15 |
| SAPPER | 4 | 5.55 | 27.15 | 27.35 | +21.60 |
| SAPPER | 5 | 6.45 | 37.10 | 37.20 | +30.65 |
| HACKER | 1 | 3.00 | 3.00 | 3.00 | +0.00 |
| HACKER | 2 | 3.85 | 5.00 | 5.00 | +1.15 |
| HACKER | 3 | 4.60 | 8.95 | 8.95 | +4.35 |
| HACKER | 4 | 5.45 | 18.10 | 18.10 | +12.65 |
| HACKER | 5 | 6.20 | 24.85 | 24.85 | +18.65 |
| GUNNER | 1 | 4.00 | 4.00 | 4.00 | +0.00 |
| GUNNER | 2 | 5.05 | 6.00 | 6.00 | +0.95 |
| GUNNER | 3 | 6.00 | 11.10 | 11.10 | +5.10 |
| GUNNER | 4 | 6.95 | 21.95 | 21.95 | +15.00 |
| GUNNER | 5 | 7.90 | 30.05 | 30.05 | +22.15 |
| FIXER | 1 | 8.00 | 8.00 | 8.00 | +0.00 |
| FIXER | 2 | 8.70 | 10.00 | 10.30 | +1.30 |
| FIXER | 3 | 9.40 | 12.95 | 13.25 | +3.55 |
| FIXER | 4 | 10.15 | 13.95 | 14.25 | +3.80 |
| FIXER | 5 | 10.90 | 14.45 | 14.45 | +3.55 |

Reference crews (the 5 role lines pooled, sum of the 3 operatives' raid power; flat list -> wheel)

| Heat | strength | flat | wheel | difference |
|---|---|---|---|---|
| 25 | weak | 15.80 | 20.00 | +4.20 |
| 25 | ok | 15.80 | 20.00 | +4.20 |
| 25 | strong | 19.20 | 23.40 | +4.20 |
| 50 | weak | 15.80 | 20.00 | +4.20 |
| 50 | ok | 19.20 | 23.40 | +4.20 |
| 50 | strong | 34.00 | 38.60 | +4.60 |
| 75 | weak | 20.60 | 40.80 | +20.20 |
| 75 | ok | 39.40 | 72.20 | +32.80 |
| 75 | strong | 58.00 | 107.00 | +49.00 |
| 100 | weak | 25.60 | 46.20 | +20.60 |
| 100 | ok | 43.00 | 77.80 | +34.80 |
| 100 | strong | 58.00 | 107.00 | +49.00 |

# Carried from the v53-1 BASELINE.md (not run again in v54; section titles name the build that produced them)

## campaign (build v53-1, 20 campaign seeds): before (cellRule 0 = v52) / after (defaults) [v53-1 run, carried]

Before (cellRule 0):

Routed raids (routeRule 1): HQ damage by raid tier 25: 0, 50: 4, 75: 16, 100: 4; raids that reached HQ (a unit got through) 7 of 77; HQ stops fought 28 (0 with nobody at HQ); sites lost on a route 56

| campaigns | won | held 25 (held/raids) | held 50 | held 75 | held 100 (routed) / PURGE held | HQ damage | sites taken back | operatives lost | median | max seed | launches | remote launches | restation moves | no-legal-move states | mean Heat at raid 25/50/75 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 20 | 19 | 7/20 | 10/20 | 8/20 | 7/17 / 0/0 | 24 | 56 | 29 | 1 | 6 (seed 18) | 289 | 0 | 45 | 0 | 31.6/54.9/81.3 |

Per seed: 1:W/10l/0x 2:W/12l/0x 3:W/14l/1x 4:W/14l/1x 5:W/12l/0x 6:W/16l/2x 7:W/18l/3x 8:W/14l/1x 9:W/18l/3x 10:W/16l/3x 11:W/15l/0x 12:W/10l/0x 13:W/15l/1x 14:W/20l/2x 15:W/11l/0x 16:W/15l/0x 17:W/16l/2x 18:L/12l/6x 19:W/19l/4x 20:W/12l/0x

After (defaults; the bot takes the doctrine stickers in its fixed order, aims a repair at the lowest cracked wedge that holds a sticker):

Routed raids (routeRule 1): HQ damage by raid tier 25: 0, 50: 1, 75: 8, 100: 0; raids that reached HQ (a unit got through) 3 of 78; HQ stops fought 22 (0 with nobody at HQ); sites lost on a route 50

| campaigns | won | held 25 (held/raids) | held 50 | held 75 | held 100 (routed) / PURGE held | HQ damage | sites taken back | operatives lost | median | max seed | launches | remote launches | restation moves | no-legal-move states | mean Heat at raid 25/50/75 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 20 | 20 | 8/20 | 9/20 | 10/20 | 10/18 / 0/0 | 9 | 50 | 18 | 1 | 3 (seed 7) | 283 | 0 | 48 | 0 | 32.1/57.5/80.2 |

Per seed: 1:W/10l/0x 2:W/12l/0x 3:W/16l/0x 4:W/11l/0x 5:W/12l/0x 6:W/13l/1x 7:W/18l/3x 8:W/14l/1x 9:W/14l/0x 10:W/12l/1x 11:W/17l/1x 12:W/15l/1x 13:W/17l/3x 14:W/19l/1x 15:W/17l/3x 16:W/14l/0x 17:W/12l/0x 18:W/14l/2x 19:W/14l/1x 20:W/12l/0x

Cell layer (cellRule 1): /root cracks per campaign (mean) 0.5, campaigns with a crack 3 of 20; netruns completed (mean) 11.5; milestones reached (mean) 5.7; stickers placed (mean) 5; site raids held 37; SCORCHED EARTH integrity banked 0. Doctrine picked (campaigns of 20 that placed it): discipline 20, ghost 20, hardline 20, open_source 20, scorched 20.

The cell layer rules are not the only change in the "after" run: OPEN SOURCE gives a fourth reward card, HARDLINE +1 barricade hp, GHOST PROTOCOL a free wedge in the first fight of every netrun, so the campaign moves (HQ damage 24 -> 9, operatives lost 29 -> 18, 19 -> 20 won). Chaotic per seed; read the table, not single seeds. Every campaign places all 5 pick stickers (the pool is 5 pick stickers for 6 milestones, so the 6th milestone offers nothing), so the order is the only thing the bot's policy decides.

## Doctrine: how often the bot picked it, and the campaign with it forced first (10 seeds each; `botCellFirst`) [v53-1 run, carried]

Default policy (20 seeds): picked in 20 of 20 campaigns each: OPEN SOURCE, GHOST PROTOCOL, HARDLINE, CELL DISCIPLINE, SCORCHED EARTH (LEAK is a combo and is never offered; it is on while GHOST PROTOCOL and OPEN SOURCE sit on touching wedges, which the bot does by filling the lowest free wedge). "Forced first" = the bot takes that sticker at the first offer that contains it, else the default order; LEAK forced = GHOST PROTOCOL and OPEN SOURCE first.

| forced first | won (of 10) | held 25 | held 50 | held 75 | held 100 (routed) | HQ damage | sites taken back | operatives lost | /root cracks (mean per campaign) | campaigns with a crack | site raids held |
|---|---|---|---|---|---|---|---|---|---|---|---|
| OPEN SOURCE | 10 | 4/10 | 6/10 | 6/10 | 4/8 / 0/0 | 1 | 20 | 6 | 0.1 | 1 | 20 |
| GHOST PROTOCOL | 10 | 4/10 | 5/10 | 5/10 | 4/9 / 0/0 | 5 | 26 | 12 | 0.5 | 2 | 18 |
| HARDLINE | 10 | 4/10 | 5/10 | 6/10 | 6/9 / 0/0 | 5 | 21 | 11 | 0.5 | 2 | 21 |
| CELL DISCIPLINE | 10 | 3/10 | 7/10 | 4/10 | 4/9 / 0/0 | 4 | 22 | 9 | 0.4 | 1 | 18 |
| SCORCHED EARTH | 9 | 4/10 | 6/10 | 5/10 | 2/9 / 0/0 | 4 | 23 | 9 | 0.4 | 1 | 17 |
| LEAK (ghost + open source first) | 10 | 4/10 | 5/10 | 5/10 | 4/9 / 0/0 | 5 | 26 | 12 | 0.5 | 2 | 18 |

Default (all five, order OPEN SOURCE first): see the 20-seed table above (20 won, HQ damage 9). SCORCHED EARTH banked 0 integrity in every run: no site raid was lost while it was on /root (site raids are the small raids on a claimed site; the bot rarely loses one). The doctrine mostly changes WHEN a sticker is on, not whether: 10 seeds cannot separate the orders (a win count of 9 to 10 of 10 everywhere; HQ damage 1 to 5); the one lost campaign (SCORCHED first, seed 6) is a single campaign.

Per seed, forced first: OPEN 1:W/10l/0x 2:W/12l/0x 3:W/16l/0x 4:W/11l/0x 5:W/12l/0x 6:W/13l/1x 7:W/18l/3x 8:W/14l/1x 9:W/14l/0x 10:W/12l/1x | GHOST 1:W/10l/0x 2:W/12l/0x 3:W/16l/0x 4:W/20l/3x 5:W/12l/0x 6:W/13l/1x 7:W/18l/3x 8:W/14l/1x 9:W/15l/2x 10:W/14l/2x | HARDLINE 1:W/10l/0x 2:W/13l/0x 3:W/14l/0x 4:W/20l/3x 5:W/12l/0x 6:W/13l/1x 7:W/18l/3x 8:W/14l/1x 9:W/15l/2x 10:W/12l/1x | CELL 1:W/10l/0x 2:W/13l/0x 3:W/16l/0x 4:W/16l/2x 5:W/14l/0x 6:W/16l/2x 7:W/18l/3x 8:W/14l/1x 9:W/12l/0x 10:W/12l/1x | SCORCHED 1:W/10l/0x 2:W/12l/0x 3:W/14l/0x 4:W/16l/2x 5:W/14l/0x 6:L/16l/2x 7:W/18l/3x 8:W/14l/1x 9:W/14l/0x 10:W/12l/1x | LEAK 1:W/10l/0x 2:W/12l/0x 3:W/16l/0x 4:W/20l/3x 5:W/12l/0x 6:W/13l/1x 7:W/18l/3x 8:W/14l/1x 9:W/15l/2x 10:W/14l/2x

## site (build v53-1, 10 seeds x 5 lines per cell): HARDLINE off (devBarHp 6) / on (devBarHp 7) [v53-1 run, carried]

Off:

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 84% | 56% | 48% | 64% |
| +1 | 100% | 88% | 54% | 58% |
| +2 | 100% | 98% | 76% | 54% |
| dormant | 44% | 0% | 0% | 0% |
| target | 85 / 95 / 100 / <=50 (alone/+1/+2/dormant) | 65 / 85 / 92 / <=10 (alone/+1/+2/dormant) | 40 / 65 / 80 / 0 (alone/+1/+2/dormant) | - |

On (`--lever devBarHp=7`, the HARDLINE sticker's +1 barricade hp):

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 82% | 74% | 50% | 72% |
| +1 | 100% | 92% | 66% | 60% |
| +2 | 100% | 98% | 78% | 62% |
| dormant | 42% | 0% | 0% | 0% |
| target | 85 / 95 / 100 / <=50 (alone/+1/+2/dormant) | 65 / 85 / 92 / <=10 (alone/+1/+2/dormant) | 40 / 65 / 80 / 0 (alone/+1/+2/dormant) | - |

Held rises where barricades matter: alone at Heat 50 56% -> 74%, +1 at Heat 75 54% -> 66%, +2 at Heat 100 54% -> 62%; the Heat 25 cells (84 / 100 / 100) do not move (noise of -2 points). 50 raids per cell.

## fights (20 seeds per wheel x 3 builds, all five cells): cell effects off / on (GHOST PROTOCOL: one corp wedge ours at the start of the first fight; SCORCHED EARTH: the HQ boss integrity bonus drops by 2) [v53-1 run, carried]

Reference crew at the boss: OK band decks (BLOCK / CHAIN / VIRUS), the fight search. A real campaign has GHOST PROTOCOL in the first fight of each netrun only; this table puts it in every fight (the upper bound of its effect).

Off:

| cell | fights | won | health lost (mean) | turns (mean) |
|---|---|---|---|---|
| t1 | 360 | 100% | 0.1 | 4.5 |
| t2 | 360 | 100% | 0.3 | 5.6 |
| t3a | 360 | 95% | 7.8 | 8.1 |
| t3b | 360 | 94% | 9.2 | 9.7 |
| boss | 60 | 100% | 11.1 | 12.6 |

On:

| cell | fights | won | health lost (mean) | turns (mean) |
|---|---|---|---|---|
| t1 | 360 | 100% | 0.3 | 3.6 |
| t2 | 360 | 100% | 0.8 | 4.8 |
| t3a | 360 | 97% | 7.8 | 7.1 |
| t3b | 360 | 96% | 9.1 | 8.8 |
| boss | 60 | 100% | 9.3 | 10.7 |

The boss gets easier by about 1.8 health (11.1 -> 9.3) and 2 turns; every cell ends about 1 turn sooner; t1 / t2 health lost rises slightly (0.1 -> 0.3, 0.3 -> 0.8; not explained, within what a one-point-of-win-rate sample shows). Win % within a point or two in t3a / t3b (the sample is 360 fights per cell).

Per wheel, off then on:

| cell | wheel | fights | won | health lost | turns |
|---|---|---|---|---|---|
| t1 | firewall | 60 | 100% | 0.1 | 5.1 |
| t1 | swarm | 60 | 100% | 0.1 | 4.6 |
| t1 | gyro | 60 | 100% | 0.4 | 5.5 |
| t1 | tracer | 60 | 100% | 0.1 | 3.9 |
| t1 | berserk | 60 | 100% | 0.1 | 3.8 |
| t1 | shatter | 60 | 100% | 0 | 4.2 |
| t2 | firewall | 60 | 100% | 0.1 | 5.9 |
| t2 | swarm | 60 | 100% | 0.2 | 5.9 |
| t2 | gyro | 60 | 100% | 0.8 | 6.4 |
| t2 | tracer | 60 | 100% | 0 | 5.1 |
| t2 | berserk | 60 | 100% | 0.2 | 5.2 |
| t2 | shatter | 60 | 100% | 0.2 | 5.4 |
| t3a | firewall | 60 | 100% | 3.1 | 8.7 |
| t3a | gyro | 60 | 100% | 5.5 | 8 |
| t3a | bunker | 60 | 100% | 4 | 9.3 |
| t3a | noise | 60 | 100% | 5.6 | 8.5 |
| t3a | piledriver | 60 | 77% | 14.8 | 7.2 |
| t3a | tsunami | 60 | 92% | 13.6 | 6.9 |
| t3b | firewall | 60 | 100% | 4 | 10.9 |
| t3b | gyro | 60 | 100% | 5.4 | 8.9 |
| t3b | bunker | 60 | 98% | 6.9 | 11.8 |
| t3b | noise | 60 | 100% | 8.9 | 9.5 |
| t3b | piledriver | 60 | 73% | 18 | 8.8 |
| t3b | tsunami | 60 | 93% | 11.9 | 8.3 |
| boss | boss | 60 | 100% | 11.1 | 12.6 |

| cell | wheel | fights | won | health lost | turns |
|---|---|---|---|---|---|
| t1 | firewall | 60 | 100% | 0.2 | 3.9 |
| t1 | swarm | 60 | 100% | 0.4 | 3.8 |
| t1 | gyro | 60 | 100% | 0.4 | 4.2 |
| t1 | tracer | 60 | 100% | 0.1 | 3.3 |
| t1 | berserk | 60 | 100% | 0.1 | 3 |
| t1 | shatter | 60 | 100% | 0.5 | 3.4 |
| t2 | firewall | 60 | 100% | 0.5 | 4.9 |
| t2 | swarm | 60 | 100% | 0.8 | 4.5 |
| t2 | gyro | 60 | 100% | 2.1 | 5.7 |
| t2 | tracer | 60 | 100% | 0.1 | 4.5 |
| t2 | berserk | 60 | 100% | 0.4 | 4.4 |
| t2 | shatter | 60 | 100% | 0.6 | 4.6 |
| t3a | firewall | 60 | 100% | 3.8 | 7.6 |
| t3a | gyro | 60 | 100% | 6 | 7.2 |
| t3a | bunker | 60 | 100% | 5.1 | 7.6 |
| t3a | noise | 60 | 100% | 6.2 | 7.6 |
| t3a | piledriver | 60 | 88% | 13.8 | 6 |
| t3a | tsunami | 60 | 95% | 12.2 | 6.4 |
| t3b | firewall | 60 | 100% | 5 | 10.2 |
| t3b | gyro | 60 | 100% | 4.9 | 8.4 |
| t3b | bunker | 60 | 100% | 6.3 | 10 |
| t3b | noise | 60 | 98% | 10 | 8.7 |
| t3b | piledriver | 60 | 82% | 17 | 7.6 |
| t3b | tsunami | 60 | 95% | 11.3 | 7.8 |
| boss | boss | 60 | 100% | 9.3 | 10.7 |

## Carried unchanged from v52-1 (inputs did not change; their scenarios are built with cellRule 0)

## Raid bots (build v52-1 (2026-11-29)): site raids, crew OK, short crew

## With and without bots (10 raids per cell: seeds x the five role lines; default bots count 2, level 1, GUNNER, PISTOL x1)

| crew | bots | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|---|
| 1 operative | none | 8/10 (80%) | 6/10 (60%) | 4/10 (40%) | 7/10 (70%) |
| 1 operative | 2 x L1 (fill 2) | 10/10 (100%) | 9/10 (90%) | 5/10 (50%) | 6/10 (60%) |
| 2 operatives | none | 10/10 (100%) | 10/10 (100%) | 7/10 (70%) | 6/10 (60%) |
| 2 operatives | 2 x L1 (fill 2) | 10/10 (100%) | 7/10 (70%) | 6/10 (60%) | 3/10 (30%) |

## Curve: bot_count x bot_level, crew 1 operative (30 raids per cell; held / n, mean bots in the raid)

| bot_count | bot_level | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|---|
| 0 | - | 27/30 (90%) b0 | 19/30 (63%) b0 | 14/30 (47%) b0 | 17/30 (57%) b0 |
| 1 | 1 | 29/30 (97%) b1 | 26/30 (87%) b1 | 15/30 (50%) b1 | 19/30 (63%) b1 |
| 1 | 2 | 29/30 (97%) b1 | 26/30 (87%) b1 | 15/30 (50%) b1 | 19/30 (63%) b1 |
| 2 | 1 | 30/30 (100%) b2 | 25/30 (83%) b2 | 14/30 (47%) b2 | 16/30 (53%) b2 |
| 2 | 2 | 30/30 (100%) b2 | 25/30 (83%) b2 | 14/30 (47%) b2 | 16/30 (53%) b2 |


## fights (v51-1 run, unchanged inputs, 20 seeds per wheel x 3 builds): before (levers old = v50) / after (defaults)

| cell | before: won / health lost / turns | after: won / health lost / turns |
|---|---|---|
| t1 | 100% / 0.4 / 5.4 | 100% / 0.1 / 4.5 |
| t2 | 100% / 0.4 / 6.4 | 100% / 0.3 / 5.6 |
| t3a | 94% / 11.2 / 9.4 | 95% / 7.8 / 8.1 |
| t3b | 89% / 12.8 / 11.2 | 94% / 9.2 / 9.7 |
| boss | 90% / 14.9 / 15.8 | 100% / 11.1 / 12.6 |

After (defaults), full table:


Reference decks (OK band; BLOCK / CHAIN / VIRUS) played by the fight search: win % and run health lost per strength cell

| cell | fights | won | health lost (mean) | turns (mean) |
|---|---|---|---|---|
| t1 | 360 | 100% | 0.1 | 4.5 |
| t2 | 360 | 100% | 0.3 | 5.6 |
| t3a | 360 | 95% | 7.8 | 8.1 |
| t3b | 360 | 94% | 9.2 | 9.7 |
| boss | 60 | 100% | 11.1 | 12.6 |

Per wheel

| cell | wheel | fights | won | health lost | turns |
|---|---|---|---|---|---|
| t1 | firewall | 60 | 100% | 0.1 | 5.1 |
| t1 | swarm | 60 | 100% | 0.1 | 4.6 |
| t1 | gyro | 60 | 100% | 0.4 | 5.5 |
| t1 | tracer | 60 | 100% | 0.1 | 3.9 |
| t1 | berserk | 60 | 100% | 0.1 | 3.8 |
| t1 | shatter | 60 | 100% | 0 | 4.2 |
| t2 | firewall | 60 | 100% | 0.1 | 5.9 |
| t2 | swarm | 60 | 100% | 0.2 | 5.9 |
| t2 | gyro | 60 | 100% | 0.8 | 6.4 |
| t2 | tracer | 60 | 100% | 0 | 5.1 |
| t2 | berserk | 60 | 100% | 0.2 | 5.2 |
| t2 | shatter | 60 | 100% | 0.2 | 5.4 |
| t3a | firewall | 60 | 100% | 3.1 | 8.7 |
| t3a | gyro | 60 | 100% | 5.5 | 8 |
| t3a | bunker | 60 | 100% | 4 | 9.3 |
| t3a | noise | 60 | 100% | 5.6 | 8.5 |
| t3a | piledriver | 60 | 77% | 14.8 | 7.2 |
| t3a | tsunami | 60 | 92% | 13.6 | 6.9 |
| t3b | firewall | 60 | 100% | 4 | 10.9 |
| t3b | gyro | 60 | 100% | 5.4 | 8.9 |
| t3b | bunker | 60 | 98% | 6.9 | 11.8 |
| t3b | noise | 60 | 100% | 8.9 | 9.5 |
| t3b | piledriver | 60 | 73% | 18 | 8.8 |
| t3b | tsunami | 60 | 93% | 11.9 | 8.3 |
| boss | boss | 60 | 100% | 11.1 | 12.6 |

wall time 116 s


## Against the designer targets (OK crew; the HQ rows are the route table, target alone, one OK operative at HQ)

| row | Heat 25 | Heat 50 | Heat 75 | Heat 100 | target |
|---|---|---|---|---|---|
| site, alone | 84 | 56 | 48 | 64 | 85 / 65 / 40 (Heat 100 has no target) |
| site, +1 | 100 | 88 | 54 | 58 | 95 / 85 / 65 |
| site, +2 | 100 | 98 | 76 | 54 | 100 / 92 / 80 |
| site, dormant | 44 | 0 | 0 | 0 | <=50 / <=10 / 0 |
| HQ reached % (alone, 1 OK at HQ) | 10 | 23 | 33 | 17 | about 5 / 15 / 25 / 40 |
| HQ damage when reached | 3.3 | 2.3 | 3 | 2.2 | 1 to 4 |

v49-1 for comparison (site OK): alone 84 / 56 / 48 / 64, +1 98 / 90 / 58 / 58, +2 100 / 98 / 76 / 42, dormant 44 / 0 / 0 / 0.

Read (v50): see "v50 against v49" below. Heat 25 / 50 / 75 are where they were (within the +-7 point noise of 50 raids); Heat 100 no longer falls as supporters are added (150 raids per cell, 5 lines x 30 seeds: v49 61 / 58 / 49 alone / +1 / +2, v50 61 / 63 / 61).

## v50 against v49 (what the override did; OK crew, held %, 10 seeds x 5 lines = 50 raids per cell; 30 seeds x 5 lines = 150 where stated)

| table cell | v49-1 | v50-1 |
|---|---|---|
| site Heat 100 alone / +1 / +2 (50 raids) | 64 / 58 / 42 | 64 / 58 / 54 |
| site Heat 100 alone / +1 / +2 (150 raids, h100.js) | 61 / 58 / 49 | 61 / 63 / 61 |
| site Heat 75 alone / +1 / +2 (150 raids) | 53 / 65 / 79 | 53 / 61 / 77 |
| site Heat 25 / 50 / 75 +1 (50 raids) | 98 / 90 / 58 | 100 / 88 / 54 |
| WEAK crew +1 Heat 25 / 50 / 75 / 100 | 96 / 46 / 34 / 14 | see the spread table (not worse beyond noise) |
| defender weapons docked at round 2 / 3 at Heat 100, +1 | 1.46 / 1.53 | 1.93 / 2.04 (alone 2.03 / 2.07; D:/rc_tmp/v50/p9_v50.txt, 30 raids per row) |

Why: in v49 a supporter's weapon (25% damage) held one of the 4 sockets and the defender's full-strength weapons were pushed to worse sockets or off the map; now the defender docks first and may take any socket. The cost of a supporter is small: street pieces (devices) lose a socket to a supporter weapon (street devices per round 0.57 alone, 0.27 with +1 at Heat 100). Support still does not guarantee a hold (Heat 100 +2 is 54%, Heat 75 +2 76%).

## site (v50-1 run, unchanged inputs, 10 seeds x 5 lines per cell)

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 84% | 56% | 48% | 64% |
| +1 | 100% | 88% | 54% | 58% |
| +2 | 100% | 98% | 76% | 54% |
| dormant | 44% | 0% | 0% | 0% |
| target | 85 / 95 / 100 / <=50 (alone/+1/+2/dormant) | 65 / 85 / 92 / <=10 (alone/+1/+2/dormant) | 40 / 65 / 80 / 0 (alone/+1/+2/dormant) | - |

wall time 434 s

## route (v50-1 run, unchanged inputs, 6 seeds x 5 lines per cell)

Route [site, HQ] (B2, HQ): stopped at stop 1 (held), stopped later (fell, but no unit reached HQ), reached HQ (a unit got through), HQ damage per raid (mean), per raid that reached it, sites lost per raid

| Heat | target | at HQ | raids | stopped at stop 1 | stopped later | reached HQ | HQ dmg / raid | HQ dmg when reached | sites lost |
|---|---|---|---|---|---|---|---|---|---|
| 25 | alone | empty | 30 | 70% | 0% | 30% | 1.1 | 3.7 | 0.3 |
| 25 | alone | 1 OK | 30 | 70% | 20% | 10% | 0.33 | 3.3 | 0.3 |
| 25 | +1 | empty | 30 | 93% | 0% | 7% | 0.27 | 4 | 0.07 |
| 25 | +1 | 1 OK | 30 | 93% | 7% | 0% | 0 | - | 0.07 |
| 25 | +2 | empty | 30 | 100% | 0% | 0% | 0 | - | 0 |
| 25 | +2 | 1 OK | 30 | 100% | 0% | 0% | 0 | - | 0 |
| 50 | alone | empty | 30 | 47% | 0% | 53% | 2.13 | 4 | 0.53 |
| 50 | alone | 1 OK | 30 | 47% | 30% | 23% | 0.53 | 2.3 | 0.53 |
| 50 | +1 | empty | 30 | 67% | 0% | 33% | 1.3 | 3.9 | 0.33 |
| 50 | +1 | 1 OK | 30 | 67% | 23% | 10% | 0.3 | 3 | 0.33 |
| 50 | +2 | empty | 30 | 93% | 0% | 7% | 0.23 | 3.5 | 0.07 |
| 50 | +2 | 1 OK | 30 | 93% | 7% | 0% | 0 | - | 0.07 |
| 75 | alone | empty | 30 | 50% | 0% | 50% | 2 | 4 | 0.5 |
| 75 | alone | 1 OK | 30 | 50% | 17% | 33% | 1 | 3 | 0.5 |
| 75 | +1 | empty | 30 | 50% | 0% | 50% | 1.93 | 3.9 | 0.5 |
| 75 | +1 | 1 OK | 30 | 50% | 30% | 20% | 0.67 | 3.3 | 0.5 |
| 75 | +2 | empty | 30 | 87% | 0% | 13% | 0.4 | 3 | 0.13 |
| 75 | +2 | 1 OK | 30 | 87% | 7% | 7% | 0.23 | 3.5 | 0.13 |
| 100 | alone | empty | 30 | 33% | 0% | 67% | 2.67 | 4 | 0.67 |
| 100 | alone | 1 OK | 30 | 33% | 50% | 17% | 0.37 | 2.2 | 0.67 |
| 100 | +1 | empty | 30 | 50% | 0% | 50% | 2 | 4 | 0.5 |
| 100 | +1 | 1 OK | 30 | 50% | 37% | 13% | 0.43 | 3.3 | 0.5 |
| 100 | +2 | empty | 30 | 60% | 0% | 40% | 1.6 | 4 | 0.4 |
| 100 | +2 | 1 OK | 30 | 60% | 23% | 17% | 0.27 | 1.6 | 0.4 |

Route [site, site, HQ] (B2, C1, HQ): stopped at stop 1 (held), stopped later (fell, but no unit reached HQ), reached HQ (a unit got through), HQ damage per raid (mean), per raid that reached it, sites lost per raid

| Heat | target | at HQ | raids | stopped at stop 1 | stopped later | reached HQ | HQ dmg / raid | HQ dmg when reached | sites lost |
|---|---|---|---|---|---|---|---|---|---|
| 25 | alone | empty | 30 | 70% | 17% | 13% | 0.37 | 2.8 | 0.43 |
| 25 | alone | 1 OK | 30 | 70% | 30% | 0% | 0 | - | 0.43 |
| 25 | +1 | empty | 30 | 93% | 3% | 3% | 0.1 | 3 | 0.1 |
| 25 | +1 | 1 OK | 30 | 93% | 7% | 0% | 0 | - | 0.1 |
| 25 | +2 | empty | 30 | 100% | 0% | 0% | 0 | - | 0 |
| 25 | +2 | 1 OK | 30 | 100% | 0% | 0% | 0 | - | 0 |
| 50 | alone | empty | 30 | 47% | 37% | 17% | 0.57 | 3.4 | 0.7 |
| 50 | alone | 1 OK | 30 | 47% | 50% | 3% | 0.03 | 1 | 0.7 |
| 50 | +1 | empty | 30 | 67% | 23% | 10% | 0.37 | 3.7 | 0.43 |
| 50 | +1 | 1 OK | 30 | 67% | 30% | 3% | 0.03 | 1 | 0.43 |
| 50 | +2 | empty | 30 | 93% | 7% | 0% | 0 | - | 0.07 |
| 50 | +2 | 1 OK | 30 | 93% | 7% | 0% | 0 | - | 0.07 |
| 75 | alone | empty | 30 | 50% | 27% | 23% | 0.93 | 4 | 0.73 |
| 75 | alone | 1 OK | 30 | 50% | 43% | 7% | 0.17 | 2.5 | 0.73 |
| 75 | +1 | empty | 30 | 50% | 27% | 23% | 0.93 | 4 | 0.73 |
| 75 | +1 | 1 OK | 30 | 50% | 43% | 7% | 0.17 | 2.5 | 0.73 |
| 75 | +2 | empty | 30 | 87% | 7% | 7% | 0.27 | 4 | 0.2 |
| 75 | +2 | 1 OK | 30 | 87% | 10% | 3% | 0.07 | 2 | 0.2 |
| 100 | alone | empty | 30 | 33% | 20% | 47% | 1.87 | 4 | 1.13 |
| 100 | alone | 1 OK | 30 | 33% | 27% | 40% | 1.53 | 3.8 | 1.13 |
| 100 | +1 | empty | 30 | 50% | 13% | 37% | 1.47 | 4 | 0.87 |
| 100 | +1 | 1 OK | 30 | 50% | 23% | 27% | 1 | 3.8 | 0.87 |
| 100 | +2 | empty | 30 | 60% | 3% | 37% | 1.4 | 3.8 | 0.77 |
| 100 | +2 | 1 OK | 30 | 60% | 13% | 27% | 0.77 | 2.9 | 0.77 |

Targets (coordinator, provisional): stage 1 = the site table; HQ reached with one OK operative at HQ and the target alone about 5 / 15 / 25 / 40 % at Heat 25 / 50 / 75 / 100, damage when reached 1 to 4; never 100 % at any tier, never 0 % at Heat 75 / 100.

wall time 2048 s

## spread (v50-1 run, unchanged inputs, 10 seeds x 5 lines per cell)

Held %, crew strength WEAK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 58% | 24% | 30% | 8% |
| +1 | 100% | 52% | 44% | 12% |
| +2 | 100% | 82% | 58% | 32% |
| dormant | 0% | 0% | 0% | 0% |

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 84% | 56% | 48% | 64% |
| +1 | 100% | 88% | 54% | 58% |
| +2 | 100% | 98% | 76% | 54% |
| dormant | 44% | 0% | 0% | 0% |

Held %, crew strength STRONG

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 80% | 84% | 92% | 68% |
| +1 | 98% | 100% | 96% | 86% |
| +2 | 100% | 100% | 96% | 58% |
| dormant | 58% | 20% | 0% | 0% |

wall time 1863 s

## role (v50-1 run, unchanged inputs, 10 seeds x 5 lines per cell)

Held per role line (the line's weapons and operative; the table target: no role below 2 of 10 alone at Heat 50)

| role | config | Heat 25 | Heat 50 | Heat 75 |
|---|---|---|---|---|
| BOMBARD | alone | 5/10 (50%) | 1/10 (10%) | 3/10 (30%) |
| BOMBARD | +1 | 10/10 (100%) | 5/10 (50%) | 4/10 (40%) |
| SNIPE | alone | 8/10 (80%) | 8/10 (80%) | 5/10 (50%) |
| SNIPE | +1 | 10/10 (100%) | 9/10 (90%) | 5/10 (50%) |
| SHRED | alone | 10/10 (100%) | 7/10 (70%) | 4/10 (40%) |
| SHRED | +1 | 10/10 (100%) | 10/10 (100%) | 5/10 (50%) |
| REDIRECT | alone | 9/10 (90%) | 2/10 (20%) | 5/10 (50%) |
| REDIRECT | +1 | 10/10 (100%) | 10/10 (100%) | 4/10 (40%) |
| SUPPORT | alone | 10/10 (100%) | 10/10 (100%) | 7/10 (70%) |
| SUPPORT | +1 | 10/10 (100%) | 10/10 (100%) | 9/10 (90%) |

wall time 285 s


## Levers that would move HQ reach and damage-when-reached (not turned; n = 30 raids per point, route [B2, HQ], target alone, one OK operative at HQ)

(v48-1 run on the v48 bot and rules; NOT re-run in v50 (the override moves the stop-1 verdict, not the carry levers). The row marked default 60 is the v48 default; 20 is the v49 default and matches the route table above.)

HQ reached % (target about 5 / 15 / 25 / 40 at Heat 25 / 50 / 75 / 100) is moved by `routeLeakCarry` (percent of a leaking unit's health that carries to the next stop; default 30). Damage when reached (target 1 to 4) is bounded by `hqRaidCapPct` (one raid takes at most this percent of the max HQ, 20 -> 10% = 2, 20% = 4, 60% = 12; default 60, the cap is what bounds the Heat 25 / 75 mass walk-in: 11.6 when HQ is empty at Heat 75). `routeHqDmg` (1 per unit) cannot go below 1 as an integer, so the cap is the lever.

| routeLeakCarry | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| 0: reached HQ % | 3 | 7 | 23 | 13 |
| 0: HQ damage when reached | 4.0 | 2.5 | 5.9 | 4.8 |
| 0: HQ damage per raid | 0.13 | 0.17 | 1.37 | 0.63 |
| 30 (default): reached HQ % | 10 | 23 | 33 | 17 |
| 30 (default): HQ damage when reached | 5.7 | 2.6 | 5.6 | 3.8 |
| 30 (default): HQ damage per raid | 0.57 | 0.6 | 1.87 | 0.63 |
| 60: reached HQ % | 10 | 23 | 37 | 20 |
| 60: HQ damage when reached | 7.0 | 5.6 | 7.0 | 4.2 |
| 60: HQ damage per raid | 0.7 | 1.3 | 2.57 | 0.83 |

| hqRaidCapPct | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| 10: reached HQ % | 10 | 23 | 33 | 17 |
| 10: HQ damage when reached | 2.0 | 1.6 | 1.9 | 1.6 |
| 10: HQ damage per raid | 0.2 | 0.37 | 0.63 | 0.27 |
| 20: reached HQ % | 10 | 23 | 33 | 17 |
| 20: HQ damage when reached | 3.3 | 2.3 | 3.0 | 2.2 |
| 20: HQ damage per raid | 0.33 | 0.53 | 1 | 0.37 |
| 60 (default): reached HQ % | 10 | 23 | 33 | 17 |
| 60 (default): HQ damage when reached | 5.7 | 2.6 | 5.6 | 3.8 |
| 60 (default): HQ damage per raid | 0.57 | 0.6 | 1.87 | 0.63 |

Read: `routeLeakCarry` moves reach only at Heat 75 / 100 (3 to 10 at Heat 25, 7 to 23 at Heat 50, 23 to 37 at Heat 75, 13 to 20 at Heat 100 from 0 to 60) and damage when reached up with it; it cannot reach 40 at Heat 100 inside its range. `hqRaidCapPct` leaves reach unchanged and sets damage when reached: 20 puts every tier at 2.2 to 3.3 (inside 1 to 4), 10 at 1.6 to 2.0. The two together: raise `routeLeakCarry` for Heat 100 reach, set `hqRaidCapPct` 20 for the damage band. Nothing was changed.


