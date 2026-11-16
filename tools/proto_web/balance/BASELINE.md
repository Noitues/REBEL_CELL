# BASELINE (build v47-1, defaults; `node tools/proto_web/balance/bench.js all` and `bench.js fights`)

v47 (designer 2026-11-16): raids route through claimed sites and end at our HQ; no special PURGE (`routeRule` 1). `all` is now site, spread, role, route, campaign (the `purge` table stays runnable under `--lever routeRule=0` and left `all`).

HOW THIS FILE WAS MADE (2026-11-16, build v47-1): `site` 3 seeds x 5 lines per cell (15 raids per cell: read it as +-12 points), `route` 2 seeds x 5 lines per cell (10 raids per cell: +-15 points), `campaign` 20 seeds (v47 and, for the comparison, the v46 page `HTML=<v46 copy>`). `spread`, `role`, `purge` and `fights` were NOT re-run: stage 1 of a route is round-by-round identical to the v46 site raid (36 raids, every round digest and the lost flag equal, 2026-11-16), so the v45-1 tables below still describe stage 1 at Heats 25 / 50 / 75; `purge` and `fights` are v45-1 numbers and the v47 change does not touch fights.

v47 changes against v46: `routeRule` 1, `routeMaxStops` 2, `routeCarryPct` 100, `routeNextWavePct` 100, `routeLeakCarry` 30 (added), `routeMinRounds` 2 (added), `routeFallbackFight` 0 (added), `routeSupOnce` 1, `routeHqPerUnit` 1, `routeHqDmg` 1, `siteRaidWavePct100` 100, `siteRaidHp100` 180, `siteRaidRounds100` 0 (= 3). Heat 100 is a routed raid (stage 1 about as hard as the v45 PURGE with 2 recalled: 42% held alone against 44%, 45 raids).

## site (build v47-1, Heat 100 column is new, 3 seeds x 5 lines per cell)

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 80% | 47% | 33% | 60% |
| +1 | 93% | 93% | 53% | 27% |
| +2 | 100% | 100% | 67% | 20% |
| dormant | 60% | 0% | 0% | 0% |
| target | 85 / 95 / 100 / <=50 (alone/+1/+2/dormant) | 65 / 85 / 92 / <=10 (alone/+1/+2/dormant) | 40 / 65 / 80 / 0 (alone/+1/+2/dormant) | - |

wall time 454 s

## route (build v47-1, 2 seeds x 5 lines per cell)

Route [site, HQ] (B2, HQ): stopped at stop 1 (held), stopped later (fell, but no unit reached HQ), reached HQ (a unit got through), HQ damage per raid (mean), per raid that reached it, sites lost per raid

| Heat | target | at HQ | raids | stopped at stop 1 | stopped later | reached HQ | HQ dmg / raid | HQ dmg when reached | sites lost |
|---|---|---|---|---|---|---|---|---|---|
| 25 | alone | empty | 10 | 80% | 0% | 20% | 1.4 | 7 | 0.2 |
| 25 | alone | 1 OK | 10 | 80% | 10% | 10% | 1.1 | 11 | 0.2 |
| 25 | +1 | empty | 10 | 100% | 0% | 0% | 0 | - | 0 |
| 25 | +1 | 1 OK | 10 | 100% | 0% | 0% | 0 | - | 0 |
| 25 | +2 | empty | 10 | 100% | 0% | 0% | 0 | - | 0 |
| 25 | +2 | 1 OK | 10 | 100% | 0% | 0% | 0 | - | 0 |
| 50 | alone | empty | 10 | 30% | 0% | 70% | 5.2 | 7.4 | 0.7 |
| 50 | alone | 1 OK | 10 | 30% | 40% | 30% | 1 | 3.3 | 0.7 |
| 50 | +1 | empty | 10 | 50% | 0% | 50% | 3.2 | 6.4 | 0.5 |
| 50 | +1 | 1 OK | 10 | 50% | 40% | 10% | 0.5 | 5 | 0.5 |
| 50 | +2 | empty | 10 | 80% | 0% | 20% | 1.3 | 6.5 | 0.2 |
| 50 | +2 | 1 OK | 10 | 80% | 20% | 0% | 0 | - | 0.2 |
| 75 | alone | empty | 10 | 50% | 0% | 50% | 6 | 12 | 0.5 |
| 75 | alone | 1 OK | 10 | 50% | 20% | 30% | 3.1 | 10.3 | 0.5 |
| 75 | +1 | empty | 10 | 40% | 0% | 60% | 4.3 | 7.2 | 0.6 |
| 75 | +1 | 1 OK | 10 | 40% | 40% | 20% | 0.9 | 4.5 | 0.6 |
| 75 | +2 | empty | 10 | 90% | 0% | 10% | 0.4 | 4 | 0.1 |
| 75 | +2 | 1 OK | 10 | 90% | 0% | 10% | 0.1 | 1 | 0.1 |
| 100 | alone | empty | 10 | 50% | 0% | 50% | 6 | 12 | 0.5 |
| 100 | alone | 1 OK | 10 | 50% | 30% | 20% | 0.5 | 2.5 | 0.5 |
| 100 | +1 | empty | 10 | 70% | 0% | 30% | 3.6 | 12 | 0.3 |
| 100 | +1 | 1 OK | 10 | 70% | 30% | 0% | 0 | - | 0.3 |
| 100 | +2 | empty | 10 | 80% | 0% | 20% | 2.4 | 12 | 0.2 |
| 100 | +2 | 1 OK | 10 | 80% | 20% | 0% | 0 | - | 0.2 |

Route [site, site, HQ] (B2, C1, HQ): stopped at stop 1 (held), stopped later (fell, but no unit reached HQ), reached HQ (a unit got through), HQ damage per raid (mean), per raid that reached it, sites lost per raid

| Heat | target | at HQ | raids | stopped at stop 1 | stopped later | reached HQ | HQ dmg / raid | HQ dmg when reached | sites lost |
|---|---|---|---|---|---|---|---|---|---|
| 25 | alone | empty | 10 | 80% | 10% | 10% | 0.4 | 4 | 0.3 |
| 25 | alone | 1 OK | 10 | 80% | 20% | 0% | 0 | - | 0.3 |
| 25 | +1 | empty | 10 | 100% | 0% | 0% | 0 | - | 0 |
| 25 | +1 | 1 OK | 10 | 100% | 0% | 0% | 0 | - | 0 |
| 25 | +2 | empty | 10 | 100% | 0% | 0% | 0 | - | 0 |
| 25 | +2 | 1 OK | 10 | 100% | 0% | 0% | 0 | - | 0 |
| 50 | alone | empty | 10 | 30% | 70% | 0% | 0 | - | 0.7 |
| 50 | alone | 1 OK | 10 | 30% | 70% | 0% | 0 | - | 0.7 |
| 50 | +1 | empty | 10 | 50% | 50% | 0% | 0 | - | 0.5 |
| 50 | +1 | 1 OK | 10 | 50% | 50% | 0% | 0 | - | 0.5 |
| 50 | +2 | empty | 10 | 80% | 20% | 0% | 0 | - | 0.2 |
| 50 | +2 | 1 OK | 10 | 80% | 20% | 0% | 0 | - | 0.2 |
| 75 | alone | empty | 10 | 50% | 10% | 40% | 2.2 | 5.5 | 0.9 |
| 75 | alone | 1 OK | 10 | 50% | 30% | 20% | 0.6 | 3 | 0.9 |
| 75 | +1 | empty | 10 | 40% | 40% | 20% | 1 | 5 | 0.8 |
| 75 | +1 | 1 OK | 10 | 40% | 40% | 20% | 0.5 | 2.5 | 0.8 |
| 75 | +2 | empty | 10 | 90% | 10% | 0% | 0 | - | 0.1 |
| 75 | +2 | 1 OK | 10 | 90% | 10% | 0% | 0 | - | 0.1 |
| 100 | alone | empty | 10 | 50% | 30% | 20% | 1.8 | 9 | 0.7 |
| 100 | alone | 1 OK | 10 | 50% | 30% | 20% | 1.8 | 9 | 0.7 |
| 100 | +1 | empty | 10 | 70% | 0% | 30% | 3.1 | 10.3 | 0.6 |
| 100 | +1 | 1 OK | 10 | 70% | 10% | 20% | 2.4 | 12 | 0.6 |
| 100 | +2 | empty | 10 | 80% | 0% | 20% | 1.7 | 8.5 | 0.4 |
| 100 | +2 | 1 OK | 10 | 80% | 0% | 20% | 1.6 | 8 | 0.4 |

Targets (coordinator, provisional): stage 1 = the site table; HQ reached with one OK operative at HQ and the target alone about 5 / 15 / 25 / 40 % at Heat 25 / 50 / 75 / 100, damage when reached 1 to 4; never 100 % at any tier, never 0 % at Heat 75 / 100.

wall time 1216 s

## spread (v45-1, not re-run in v47: stage 1 is unchanged, 10 seeds x 5 lines per cell)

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

## role (v45-1, not re-run in v47: stage 1 is unchanged, 10 seeds x 5 lines per cell)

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

## purge (v45-1, not re-run: routeRule 0 only, no longer in `all`, 10 seeds x 5 lines per cell)

| recalled | held % | HQ damage (mean) | target held |
|---|---|---|---|
| 4 recalled | 84% | 1.4 | 85% |
| 3 recalled | 78% | 1.9 | 65% |
| 2 recalled | 44% | 4.6 | 40% |

wall time 1322 s

## campaign v47 (build v47-1, routeRule 1)

In the v47 rows below the column "sites taken back" counts only the site a raid ended on (0 here); the sites lost along routes are the line above the table (46). v46 against v47, 20 seeds: won 19 / 19; HQ damage 16 / 3; raids that reached HQ - / 1 of 79; operatives lost 25 / 31; no-legal-move states 0 / 0; HQ damage by tier in v47: Heat 25 0, 50 0, 75 3, 100 0.

Routed raids (routeRule 1): HQ damage by raid tier 25: 0, 50: 0, 75: 3, 100: 0; raids that reached HQ (a unit got through) 1 of 79; HQ stops fought 19 (0 with nobody at HQ); sites lost on a route 46

| campaigns | won | held 25 (held/raids) | held 50 | held 75 | held 100 (routed) / PURGE held | HQ damage | sites taken back | operatives lost | median | max seed | launches | remote launches | restation moves | no-legal-move states | mean Heat at raid 25/50/75 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 20 | 19 | 9/20 | 13/20 | 3/20 | 12/19 / 0/0 | 3 | 0 | 31 | 2 | 4 (seed 10) | 315 | 0 | 34 | 0 | 31.2/55.8/82.3 |

Per seed: 1:W/13l/1x 2:W/15l/0x 3:W/18l/3x 4:L/15l/2x 5:W/17l/1x 6:W/12l/0x 7:W/14l/1x 8:W/19l/3x 9:W/18l/0x 10:W/18l/4x 11:W/11l/0x 12:W/12l/0x 13:W/19l/3x 14:W/17l/2x 15:W/14l/1x 16:W/17l/3x 17:W/17l/2x 18:W/19l/2x 19:W/17l/2x 20:W/13l/1x

Crew strength at each raid (bot) against the OK reference crew (one fighting operative alone: weapons / stars / raid credits)

| raids at | n | mean fighting operatives | mean weapons held | mean stars held | weapons per operative | mean raid credits brought | OK reference |
|---|---|---|---|---|---|---|---|
| Heat 25 | 20 | 1.9 | 2.2 | 2.4 | 1.2 | 9.1 | 1 / 1 / 3 (1 operative) |
| Heat 50 | 18 | 1.4 | 2.2 | 2.8 | 1.7 | 12.2 | 1 / 1.4 / 3 (1 operative) |
| Heat 75 | 18 | 1.4 | 1.9 | 2.9 | 1.5 | 7.9 | 1 / 2.4 / 3 (1 operative) |
| PURGE | 16 | 1.6 | 2.5 | 3.9 | 1.6 | 13.1 | - / - / - (1 operative) |

Credits available before each raid: min 0, median 9, mean 10 (n 79)

wall time 2129 s

## campaign v46 (the same bench against the v46 page, for the comparison)

Routed raids (routeRule 1): HQ damage by raid tier 25: 0, 50: 0, 75: 0, 100: 0; raids that reached HQ (a unit got through) 0 of 0; HQ stops fought 0 (0 with nobody at HQ); sites lost on a route 0

| campaigns | won | held 25 (held/raids) | held 50 | held 75 | held 100 (routed) / PURGE held | HQ damage | sites taken back | operatives lost | median | max seed | launches | remote launches | restation moves | no-legal-move states | mean Heat at raid 25/50/75 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 20 | 19 | 9/20 | 9/20 | 6/20 | 0/0 / 18/19 | 16 | 37 | 25 | 1 | 4 (seed 8) | 291 | 0 | 24 | 0 | 31.2/56.3/82.6 |

Per seed: 1:W/13l/1x 2:W/14l/0x 3:W/14l/1x 4:L/15l/2x 5:W/17l/3x 6:W/12l/0x 7:W/13l/0x 8:W/21l/4x 9:W/15l/1x 10:W/16l/2x 11:W/11l/0x 12:W/12l/0x 13:W/16l/2x 14:W/17l/3x 15:W/14l/1x 16:W/14l/2x 17:W/16l/2x 18:W/14l/0x 19:W/12l/0x 20:W/15l/1x

Crew strength at each raid (bot) against the OK reference crew (one fighting operative alone: weapons / stars / raid credits)

| raids at | n | mean fighting operatives | mean weapons held | mean stars held | weapons per operative | mean raid credits brought | OK reference |
|---|---|---|---|---|---|---|---|
| Heat 25 | 17 | 1.2 | 1.5 | 1.7 | 1.3 | 13.8 | 1 / 1 / 3 (1 operative) |
| Heat 50 | 13 | 1.3 | 2.2 | 2.8 | 1.7 | 14.8 | 1 / 1.4 / 3 (1 operative) |
| Heat 75 | 11 | 1.4 | 1.7 | 2.4 | 1.3 | 16.5 | 1 / 2.4 / 3 (1 operative) |
| PURGE | 19 | 3.8 | 5.9 | 8.5 | 1.5 | 18.2 | - / - / - (1 operative) |

Credits available before each raid: min 0, median 16, mean 15.5 (n 79)

wall time 2284 s

## fights (v45-1, not re-run in v47, 20 seeds per wheel x 3 builds)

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

