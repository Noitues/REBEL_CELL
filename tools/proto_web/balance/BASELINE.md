# BASELINE (build v48-1, defaults; `node tools/proto_web/balance/bench.js all` and `bench.js fights`)

v48 (2026-11-16): no game rule changed since v47 (`routeRule` 1: raids route through claimed sites and end at our HQ; no PURGE). Bot only: it now stations a cell forward under `remoteReach` 1 and keeps one operative at HQ.

HOW THIS FILE WAS MADE (2026-11-16, build v48-1, every number from a real run of this build, none copied): `site` 10 seeds x 5 lines per cell (50 raids per cell: +-7 points), `spread` 10 seeds, `role` 10 seeds, `route` 6 seeds x 5 lines per cell (30 raids per cell: +-9 points), `fights` 20 seeds per wheel x 3 builds, `campaign` 20 seeds. The two response curves are `D:/rc_tmp/v48/reach.js` (route cell: target alone, route [B2, HQ], one OK operative at HQ, 30 raids per Heat), same seeds as the route table. `purge` was not run (`--lever routeRule=0` only, not in `all`). The "sites taken back" column of the campaign table now counts every fallen stop of a route (v47 counted only the raid's last site and read 0); the crew table's Heat 100 row is labelled "Heat 100" (it read "PURGE").

## Against the designer targets (OK crew; the HQ rows are the route table, target alone, one OK operative at HQ)

| row | Heat 25 | Heat 50 | Heat 75 | Heat 100 | target |
|---|---|---|---|---|---|
| site, alone | 84 | 56 | 48 | 64 | 85 / 65 / 40 (Heat 100 has no target) |
| site, +1 | 98 | 90 | 58 | 58 | 95 / 85 / 65 |
| site, +2 | 100 | 98 | 76 | 42 | 100 / 92 / 80 |
| site, dormant | 44 | 0 | 0 | 0 | <=50 / <=10 / 0 |
| HQ reached % (alone, 1 OK at HQ) | 10 | 23 | 33 | 17 | about 5 / 15 / 25 / 40 |
| HQ damage when reached | 5.7 | 2.6 | 5.6 | 3.8 | 1 to 4 |

Read: stop 1 (the site table) is at target at Heat 25 and close at 50 / 75 (alone 56 against 65 at Heat 50; +1 58 against 65 at Heat 75; +2 76 against 80). Heat 100 is NOT monotone in supporters: held falls as supporters are added (64 / 58 / 42, 50 raids per cell; v47 saw 60 / 27 / 20 with fewer raids): real, see the cause note under the site table. HQ reached is above target at Heat 25 / 50 / 75 and below at Heat 100 (17 against 40). HQ damage when reached is above the 1 to 4 band at Heat 25 and 75 (the walk-in is a mass of units: empty HQ alone at Heat 75 reaches 50% with 11.6 per reached raid).

## site (build v48-1, 10 seeds x 5 lines per cell)

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 84% | 56% | 48% | 64% |
| +1 | 98% | 90% | 58% | 58% |
| +2 | 100% | 98% | 76% | 42% |
| dormant | 44% | 0% | 0% | 0% |
| target | 85 / 95 / 100 / <=50 (alone/+1/+2/dormant) | 65 / 85 / 92 / <=10 (alone/+1/+2/dormant) | 40 / 65 / 80 / 0 (alone/+1/+2/dormant) | - |

Heat 100 cause (v48 investigation, not fixed): the Heat 100 raid is the same raid whatever the crew (46 units in 3 waves, 3 rounds, core 8, one lane: identical for alone, +1 and +2, so it is NOT the corp scaling off the roster). With the stop-1 verdict of 20 raids (SNIPE and the other lines, 4 seeds each): alone 12 held, +1 6 held, +1 with the supporter's weapons removed 13 held. So the extra operative's weapons cost the hold at Heat 100 (the site fell in round 3 with the core at 0 against 2 alone). Why a second operative's weapons hurt (the bot's placement or a rule of how supporters' weapons dock) was not isolated; at Heats 25 / 50 / 75 the same supporters help. Designer decision / next investigation.

wall time 674 s

## route (build v48-1, 6 seeds x 5 lines per cell)

Route [site, HQ] (B2, HQ): stopped at stop 1 (held), stopped later (fell, but no unit reached HQ), reached HQ (a unit got through), HQ damage per raid (mean), per raid that reached it, sites lost per raid

| Heat | target | at HQ | raids | stopped at stop 1 | stopped later | reached HQ | HQ dmg / raid | HQ dmg when reached | sites lost |
|---|---|---|---|---|---|---|---|---|---|
| 25 | alone | empty | 30 | 70% | 0% | 30% | 2.13 | 7.1 | 0.3 |
| 25 | alone | 1 OK | 30 | 70% | 20% | 10% | 0.57 | 5.7 | 0.3 |
| 25 | +1 | empty | 30 | 93% | 0% | 7% | 0.37 | 5.5 | 0.07 |
| 25 | +1 | 1 OK | 30 | 93% | 7% | 0% | 0 | - | 0.07 |
| 25 | +2 | empty | 30 | 100% | 0% | 0% | 0 | - | 0 |
| 25 | +2 | 1 OK | 30 | 100% | 0% | 0% | 0 | - | 0 |
| 50 | alone | empty | 30 | 47% | 0% | 53% | 4.53 | 8.5 | 0.53 |
| 50 | alone | 1 OK | 30 | 47% | 30% | 23% | 0.6 | 2.6 | 0.53 |
| 50 | +1 | empty | 30 | 67% | 0% | 33% | 2.53 | 7.6 | 0.33 |
| 50 | +1 | 1 OK | 30 | 67% | 23% | 10% | 0.6 | 6 | 0.33 |
| 50 | +2 | empty | 30 | 90% | 0% | 10% | 0.5 | 5 | 0.1 |
| 50 | +2 | 1 OK | 30 | 90% | 7% | 3% | 0.07 | 2 | 0.1 |
| 75 | alone | empty | 30 | 50% | 0% | 50% | 5.8 | 11.6 | 0.5 |
| 75 | alone | 1 OK | 30 | 50% | 17% | 33% | 1.87 | 5.6 | 0.5 |
| 75 | +1 | empty | 30 | 43% | 0% | 57% | 5.2 | 9.2 | 0.57 |
| 75 | +1 | 1 OK | 30 | 43% | 33% | 23% | 1.23 | 5.3 | 0.57 |
| 75 | +2 | empty | 30 | 77% | 0% | 23% | 1.93 | 8.3 | 0.23 |
| 75 | +2 | 1 OK | 30 | 77% | 3% | 20% | 1.4 | 7 | 0.23 |
| 100 | alone | empty | 30 | 33% | 0% | 67% | 8 | 12 | 0.67 |
| 100 | alone | 1 OK | 30 | 33% | 50% | 17% | 0.63 | 3.8 | 0.67 |
| 100 | +1 | empty | 30 | 47% | 0% | 53% | 6.23 | 11.7 | 0.53 |
| 100 | +1 | 1 OK | 30 | 47% | 40% | 13% | 0.9 | 6.8 | 0.53 |
| 100 | +2 | empty | 30 | 57% | 0% | 43% | 5.03 | 11.6 | 0.43 |
| 100 | +2 | 1 OK | 30 | 57% | 40% | 3% | 0.03 | 1 | 0.43 |

Route [site, site, HQ] (B2, C1, HQ): stopped at stop 1 (held), stopped later (fell, but no unit reached HQ), reached HQ (a unit got through), HQ damage per raid (mean), per raid that reached it, sites lost per raid

| Heat | target | at HQ | raids | stopped at stop 1 | stopped later | reached HQ | HQ dmg / raid | HQ dmg when reached | sites lost |
|---|---|---|---|---|---|---|---|---|---|
| 25 | alone | empty | 30 | 70% | 17% | 13% | 0.37 | 2.8 | 0.43 |
| 25 | alone | 1 OK | 30 | 70% | 30% | 0% | 0 | - | 0.43 |
| 25 | +1 | empty | 30 | 93% | 7% | 0% | 0 | - | 0.07 |
| 25 | +1 | 1 OK | 30 | 93% | 7% | 0% | 0 | - | 0.07 |
| 25 | +2 | empty | 30 | 100% | 0% | 0% | 0 | - | 0 |
| 25 | +2 | 1 OK | 30 | 100% | 0% | 0% | 0 | - | 0 |
| 50 | alone | empty | 30 | 47% | 37% | 17% | 0.6 | 3.6 | 0.7 |
| 50 | alone | 1 OK | 30 | 47% | 50% | 3% | 0.03 | 1 | 0.7 |
| 50 | +1 | empty | 30 | 67% | 23% | 10% | 0.4 | 4 | 0.43 |
| 50 | +1 | 1 OK | 30 | 67% | 33% | 0% | 0 | - | 0.43 |
| 50 | +2 | empty | 30 | 90% | 10% | 0% | 0 | - | 0.1 |
| 50 | +2 | 1 OK | 30 | 90% | 10% | 0% | 0 | - | 0.1 |
| 75 | alone | empty | 30 | 50% | 27% | 23% | 1.17 | 5 | 0.73 |
| 75 | alone | 1 OK | 30 | 50% | 43% | 7% | 0.2 | 3 | 0.73 |
| 75 | +1 | empty | 30 | 43% | 27% | 30% | 1.27 | 4.2 | 0.87 |
| 75 | +1 | 1 OK | 30 | 43% | 50% | 7% | 0.17 | 2.5 | 0.87 |
| 75 | +2 | empty | 30 | 77% | 10% | 13% | 0.5 | 3.8 | 0.37 |
| 75 | +2 | 1 OK | 30 | 77% | 20% | 3% | 0.07 | 2 | 0.37 |
| 100 | alone | empty | 30 | 33% | 20% | 47% | 4.5 | 9.6 | 1.13 |
| 100 | alone | 1 OK | 30 | 33% | 27% | 40% | 3.43 | 8.6 | 1.13 |
| 100 | +1 | empty | 30 | 47% | 13% | 40% | 3.5 | 8.8 | 0.93 |
| 100 | +1 | 1 OK | 30 | 47% | 27% | 27% | 2.67 | 10 | 0.93 |
| 100 | +2 | empty | 30 | 57% | 7% | 37% | 2.6 | 7.1 | 0.8 |
| 100 | +2 | 1 OK | 30 | 57% | 17% | 27% | 1.57 | 5.9 | 0.8 |

Targets (coordinator, provisional): stage 1 = the site table; HQ reached with one OK operative at HQ and the target alone about 5 / 15 / 25 / 40 % at Heat 25 / 50 / 75 / 100, damage when reached 1 to 4; never 100 % at any tier, never 0 % at Heat 75 / 100.

wall time 1389 s

## spread (build v48-1, 10 seeds x 5 lines per cell)

Held %, crew strength WEAK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 58% | 24% | 30% | 8% |
| +1 | 98% | 64% | 38% | 12% |
| +2 | 100% | 86% | 60% | 28% |
| dormant | 0% | 0% | 0% | 0% |

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 84% | 56% | 48% | 64% |
| +1 | 98% | 90% | 58% | 58% |
| +2 | 100% | 98% | 76% | 42% |
| dormant | 44% | 0% | 0% | 0% |

Held %, crew strength STRONG

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 80% | 84% | 92% | 68% |
| +1 | 98% | 100% | 94% | 82% |
| +2 | 100% | 100% | 94% | 58% |
| dormant | 58% | 20% | 0% | 0% |

wall time 1284 s

## role (build v48-1, 10 seeds x 5 lines per cell)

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

wall time 145 s

## fights (build v48-1, 20 seeds per wheel x 3 builds)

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

wall time 211 s

## campaign v48 (build v48-1, routeRule 1; 20 seeds)

Routed raids (routeRule 1): HQ damage by raid tier 25: 0, 50: 0, 75: 13, 100: 13; raids that reached HQ (a unit got through) 4 of 79; HQ stops fought 30 (0 with nobody at HQ); sites lost on a route 56

| campaigns | won | held 25 (held/raids) | held 50 | held 75 | held 100 (routed) / PURGE held | HQ damage | sites taken back | operatives lost | median | max seed | launches | remote launches | restation moves | no-legal-move states | mean Heat at raid 25/50/75 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 20 | 20 | 10/20 | 10/20 | 8/20 | 7/19 / 0/0 | 26 | 56 | 42 | 2 | 6 (seed 3) | 317 | 0 | 62 | 0 | 31.2/56.7/82.1 |

Per seed: 1:W/12l/0x 2:W/17l/0x 3:W/20l/6x 4:W/15l/2x 5:W/15l/1x 6:W/15l/0x 7:W/15l/3x 8:W/17l/4x 9:W/15l/0x 10:W/15l/3x 11:W/17l/2x 12:W/10l/0x 13:W/19l/4x 14:W/18l/3x 15:W/13l/1x 16:W/19l/4x 17:W/17l/2x 18:W/18l/2x 19:W/16l/3x 20:W/14l/2x

Crew strength at each raid (bot) against the OK reference crew (one fighting operative alone: weapons / stars / raid credits)

| raids at | n | mean fighting operatives | mean weapons held | mean stars held | weapons per operative | mean raid credits brought | OK reference |
|---|---|---|---|---|---|---|---|
| Heat 25 | 20 | 2 | 2.3 | 2.5 | 1.2 | 9.9 | 1 / 1 / 3 (1 operative) |
| Heat 50 | 17 | 1.5 | 2.2 | 2.7 | 1.6 | 9.4 | 1 / 1.4 / 3 (1 operative) |
| Heat 75 | 20 | 1.7 | 2.3 | 3.3 | 1.4 | 9.6 | 1 / 2.4 / 3 (1 operative) |
| Heat 100 | 18 | 1.6 | 2 | 3 | 1.3 | 7.9 | - / - / - (1 operative) |

Credits available before each raid: min 0, median 9, mean 9.2 (n 79)

wall time 989 s

## campaign v47 (build v47-1, the same bench against the v47 page, run 2026-11-16 for the comparison)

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

### v47 against v48 (campaign, 20 seeds)

| | v47 | v48 |
|---|---|---|
| won | 19 / 20 (seed 4 stuck on the map: everything claimed next to HQ, nothing runnable from HQ under remoteReach 1) | 20 / 20 (0 stalled) |
| HQ damage total | 3 | 26 (tier 75: 13, tier 100: 13) |
| raids that reached HQ | 1 of 79 | 4 of 79 |
| sites taken back | 0 (column counted only the last site; the line above the table said 46) | 56 (every fallen stop; v47 line: 46) |
| operatives lost | 31 | 42 |
| restation moves | 34 | 62 |
| held 25 / 50 / 75 / 100 | 9/20, 13/20, 3/20, 12/19 | 10/20, 10/20, 8/20, 7/19 |
| no-legal-move states | 0 | 0 |

The bot now stations forward, so its cells sit away from HQ more often (restation moves 34 to 62) and more raids reach HQ; the campaigns are still won. The held / lost differences are the bot's changed positions, not a rule change (the 42-raid scenario fingerprint is equal to v47: 290f79c7...).

## Levers that would move HQ reach and damage-when-reached (not turned; n = 30 raids per point, route [B2, HQ], target alone, one OK operative at HQ)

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
