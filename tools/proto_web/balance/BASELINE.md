# BASELINE (build v49-1, defaults; `node tools/proto_web/balance/bench.js all` and `bench.js fights`)

v49 (2026-11-16): the only change since v48-1 is `hqRaidCapPct` 60 -> 20 (one raid takes at most 4 of 20 HQ integrity). No rule and no bot changed. Held / stopped / reached columns of the route table and every site, spread, role and fights number are therefore the v48-1 run (same seeds, same code path), copied and labelled; the route table (HQ damage columns) and the campaign table were re-run on v49-1.

HOW THIS FILE WAS MADE (2026-11-16): `route` 6 seeds x 5 lines per cell (30 raids per cell: +-9 points) and `campaign` 20 seeds were run on build v49-1 (D:/rc_tmp/v49/b_route49b, b_camp49b); `site` / `spread` / `role` (10 seeds), `fights` (20 seeds per wheel x 3 builds) are the v48-1 run (also re-run once on a bot variant that was not kept: D:/rc_tmp/v49/b_site49, b_spread49, b_role49). The candidate-lever curves are `D:/rc_tmp/v49/p8.js` (30 raids per point; 50 where stated). `purge` was not run.

## Against the designer targets (OK crew; the HQ rows are the route table, target alone, one OK operative at HQ)

| row | Heat 25 | Heat 50 | Heat 75 | Heat 100 | target |
|---|---|---|---|---|---|
| site, alone | 84 | 56 | 48 | 64 | 85 / 65 / 40 (Heat 100 has no target) |
| site, +1 | 98 | 90 | 58 | 58 | 95 / 85 / 65 |
| site, +2 | 100 | 98 | 76 | 42 | 100 / 92 / 80 |
| site, dormant | 44 | 0 | 0 | 0 | <=50 / <=10 / 0 |
| HQ reached % (alone, 1 OK at HQ) | 10 | 23 | 33 | 17 | about 5 / 15 / 25 / 40 |
| HQ damage when reached | 3.3 | 2.3 | 3.0 | 2.2 | 1 to 4 |

Read: stop 1 (the site table) is at target at Heat 25 and close at 50 / 75. Heat 100 is NOT monotone in supporters (64 / 58 / 42): cause and candidate levers under the site table (class 3, not changed). HQ reached is above target at Heat 25 / 50 / 75 and below at Heat 100 (17 against 40). HQ damage when reached is now inside the 1 to 4 band at every tier (v48: 5.7 / 2.6 / 5.6 / 3.8).

## site (v48-1 run, unchanged inputs; 10 seeds x 5 lines per cell)

Held %, crew strength OK

| config | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| alone | 84% | 56% | 48% | 64% |
| +1 | 98% | 90% | 58% | 58% |
| +2 | 100% | 98% | 76% | 42% |
| dormant | 44% | 0% | 0% | 0% |
| target | 85 / 95 / 100 / <=50 (alone/+1/+2/dormant) | 65 / 85 / 92 / <=10 (alone/+1/+2/dormant) | 40 / 65 / 80 / 0 (alone/+1/+2/dormant) | - |

Heat 100 cause (v49 investigation; class 3, a real rule consequence of one-piece sockets, NOT changed). The Heat 100 raid is the same raid whatever the crew (46 units in 3 waves, 3 rounds, core 8, one lane), so the corp does not scale off the roster. Each beacon has 4 sockets here ([27, 28, 29, 30] at B2) and a socket holds ONE piece (`dockPerSocket` 1, `slotRule` 1). A supporter's weapon (`dockSupPct` 25, any socket: `dockSupSide` 0) sits on one of those 4 and keeps a defender weapon (100%) off it. Evidence (D:/rc_tmp/v49/p9_v48.txt, 50 raids per row, the bot's last setup of each round): defender weapons docked at round 2 / 3 = 2.02 / 2.04 alone, 1.46 / 1.53 with +1, 1.18 / 1.16 with +2; stars 3.42 / 2.54 / 2.14. Smallest raid: SNIPE line, seed index 0 (spec: `siteSpec(100, n, {k: 0, ln: "SNIPE"})` in D:/rc_tmp/v49/h.js): alone, round 2 front 7 -> 14 with 1 kill, round 3 core 8 -> 2, HELD; +1, the supporter's RAIL3 sits on socket 27 from round 1, the defender's weapons move to 30 / 28, round 2 front 7 -> 17 with 5 kills, round 3 core 8 -> 0, LOST. Controls (n = 50 raids, Heat 100, alone / +1 / +2 held): default 32 / 29 / 21; `dockPerSocket` 2 (a supporter's weapon can share a socket) 32 / 36 / 31; with the supporter's weapons removed +1 holds like alone (v48 probe 13 against 12 of 20); `dockRadius` 5 (more sockets) 35 / 33 / 28 (still falls: the good sockets are the scarce ones). Bot side (two quirks found, tried, NOT shipped: patch in D:/rc_tmp/v49/bot_patch_A_plus_B.diff): in v48 the supporter, first in the dock order, is handed the defender's own weapon (SNIPE seed 0 round 2: BARRIER2 moved to the supporter at 25%), and the draft counts the supporter's slots as demand (round 3 bought JAMMER1 where alone it fortified). Fixing both: Heat 100 alone / +1 / +2 held 32 / 29 / 26 (n = 50: +2 up 5, +1 unchanged), but the WEAK crew at Heat 50 +1 fell 64 -> 46 and Heat 25 / 50 / 75 OK cells moved by up to 6, so it was not kept. A socket-reserve rule for supporters was also tried and was worse (+1 28 of 50 against 36).

Candidate levers for the designer (curves: held of 30 raids, alone / +1 / +2, v48 bot; the first row is the default):

| lever | Heat 25 | Heat 50 | Heat 75 | Heat 100 |
|---|---|---|---|---|
| default | 25 / 29 / 30 | 16 / 26 / 30 | 14 / 17 / 23 | 19 / 14 / 12 |
| `dockPerSocket` 2 | 25 / 29 / 30 | 16 / 25 / 29 | 14 / 16 / 26 | 19 / 22 / 19 |
| `dockSupPct` 50 | 25 / 30 / 30 | 16 / 29 / 30 | 14 / 26 / 28 | 19 / 14 / 16 |
| `dockSupMax` 1 | 25 / 29 / 30 | 16 / 26 / 30 | 14 / 17 / 23 | 19 / 16 / 12 |

`dockPerSocket` 2 is the only one that removes the decline at Heat 100 without moving Heat 25 / 50 / 75 (n = 50: Heat 100 32 / 36 / 31, Heat 75 24 / 29 / 43 against 24 / 29 / 38, Heat 50 28 / 44 / 49 against 28 / 45 / 49). `dockSupPct` 50 lifts +1 / +2 far past target at Heat 50 / 75 (+1 29 of 30 at Heat 50) and does not fix Heat 100; `dockSupMax` 1 does nothing. Support must not guarantee a hold: `dockPerSocket` 2 keeps Heat 75 +1 at 16 of 30.

wall time 674 s

## route (build v49-1, hqRaidCapPct 20, 6 seeds x 5 lines per cell)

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
| 50 | +1 | empty | 30 | 67% | 0% | 33% | 1.23 | 3.7 | 0.33 |
| 50 | +1 | 1 OK | 30 | 67% | 23% | 10% | 0.3 | 3 | 0.33 |
| 50 | +2 | empty | 30 | 90% | 0% | 10% | 0.33 | 3.3 | 0.1 |
| 50 | +2 | 1 OK | 30 | 90% | 7% | 3% | 0.07 | 2 | 0.1 |
| 75 | alone | empty | 30 | 50% | 0% | 50% | 2 | 4 | 0.5 |
| 75 | alone | 1 OK | 30 | 50% | 17% | 33% | 1 | 3 | 0.5 |
| 75 | +1 | empty | 30 | 43% | 0% | 57% | 2.27 | 4 | 0.57 |
| 75 | +1 | 1 OK | 30 | 43% | 33% | 23% | 0.8 | 3.4 | 0.57 |
| 75 | +2 | empty | 30 | 77% | 0% | 23% | 0.87 | 3.7 | 0.23 |
| 75 | +2 | 1 OK | 30 | 77% | 3% | 20% | 0.67 | 3.3 | 0.23 |
| 100 | alone | empty | 30 | 33% | 0% | 67% | 2.67 | 4 | 0.67 |
| 100 | alone | 1 OK | 30 | 33% | 50% | 17% | 0.37 | 2.2 | 0.67 |
| 100 | +1 | empty | 30 | 47% | 0% | 53% | 2.13 | 4 | 0.53 |
| 100 | +1 | 1 OK | 30 | 47% | 40% | 13% | 0.47 | 3.5 | 0.53 |
| 100 | +2 | empty | 30 | 57% | 0% | 43% | 1.73 | 4 | 0.43 |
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
| 50 | alone | empty | 30 | 47% | 37% | 17% | 0.57 | 3.4 | 0.7 |
| 50 | alone | 1 OK | 30 | 47% | 50% | 3% | 0.03 | 1 | 0.7 |
| 50 | +1 | empty | 30 | 67% | 23% | 10% | 0.4 | 4 | 0.43 |
| 50 | +1 | 1 OK | 30 | 67% | 33% | 0% | 0 | - | 0.43 |
| 50 | +2 | empty | 30 | 90% | 10% | 0% | 0 | - | 0.1 |
| 50 | +2 | 1 OK | 30 | 90% | 10% | 0% | 0 | - | 0.1 |
| 75 | alone | empty | 30 | 50% | 27% | 23% | 0.93 | 4 | 0.73 |
| 75 | alone | 1 OK | 30 | 50% | 43% | 7% | 0.17 | 2.5 | 0.73 |
| 75 | +1 | empty | 30 | 43% | 27% | 30% | 1.07 | 3.6 | 0.87 |
| 75 | +1 | 1 OK | 30 | 43% | 50% | 7% | 0.17 | 2.5 | 0.87 |
| 75 | +2 | empty | 30 | 77% | 10% | 13% | 0.47 | 3.5 | 0.37 |
| 75 | +2 | 1 OK | 30 | 77% | 20% | 3% | 0.07 | 2 | 0.37 |
| 100 | alone | empty | 30 | 33% | 20% | 47% | 1.87 | 4 | 1.13 |
| 100 | alone | 1 OK | 30 | 33% | 27% | 40% | 1.53 | 3.8 | 1.13 |
| 100 | +1 | empty | 30 | 47% | 13% | 40% | 1.6 | 4 | 0.93 |
| 100 | +1 | 1 OK | 30 | 47% | 27% | 27% | 1 | 3.8 | 0.93 |
| 100 | +2 | empty | 30 | 57% | 7% | 37% | 1.43 | 3.9 | 0.8 |
| 100 | +2 | 1 OK | 30 | 57% | 17% | 27% | 0.83 | 3.1 | 0.8 |

Targets (coordinator, provisional): stage 1 = the site table; HQ reached with one OK operative at HQ and the target alone about 5 / 15 / 25 / 40 % at Heat 25 / 50 / 75 / 100, damage when reached 1 to 4; never 100 % at any tier, never 0 % at Heat 75 / 100.

wall time 1484 s

## spread (v48-1 run, unchanged inputs: the page's raid rules and bot did not change in v49; 10 seeds x 5 lines per cell)

Copied from the v48-1 run; the v49 change (`hqRaidCapPct` 60 -> 20) does not feed this table (stop-1 verdict / fights), and the bot and dock rules are the same.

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

## role (v48-1 run, unchanged inputs: the page's raid rules and bot did not change in v49; 10 seeds x 5 lines per cell)

Copied from the v48-1 run; the v49 change (`hqRaidCapPct` 60 -> 20) does not feed this table (stop-1 verdict / fights), and the bot and dock rules are the same.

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

## fights (v48-1 run, unchanged inputs: the page's raid rules and bot did not change in v49; 20 seeds per wheel x 3 builds)

Copied from the v48-1 run; the v49 change (`hqRaidCapPct` 60 -> 20) does not feed this table (stop-1 verdict / fights), and the bot and dock rules are the same.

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

## campaign v49 (build v49-1, routeRule 1; 20 seeds)

Routed raids (routeRule 1): HQ damage by raid tier 25: 0, 50: 0, 75: 7, 100: 5; raids that reached HQ (a unit got through) 4 of 79; HQ stops fought 30 (0 with nobody at HQ); sites lost on a route 56

| campaigns | won | held 25 (held/raids) | held 50 | held 75 | held 100 (routed) / PURGE held | HQ damage | sites taken back | operatives lost | median | max seed | launches | remote launches | restation moves | no-legal-move states | mean Heat at raid 25/50/75 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 20 | 20 | 10/20 | 10/20 | 8/20 | 7/19 / 0/0 | 12 | 56 | 42 | 2 | 6 (seed 3) | 317 | 0 | 62 | 0 | 31.2/56.7/82.1 |

Per seed: 1:W/12l/0x 2:W/17l/0x 3:W/20l/6x 4:W/15l/2x 5:W/15l/1x 6:W/15l/0x 7:W/15l/3x 8:W/17l/4x 9:W/15l/0x 10:W/15l/3x 11:W/17l/2x 12:W/10l/0x 13:W/19l/4x 14:W/18l/3x 15:W/13l/1x 16:W/19l/4x 17:W/17l/2x 18:W/18l/2x 19:W/16l/3x 20:W/14l/2x

Crew strength at each raid (bot) against the OK reference crew (one fighting operative alone: weapons / stars / raid credits)

| raids at | n | mean fighting operatives | mean weapons held | mean stars held | weapons per operative | mean raid credits brought | OK reference |
|---|---|---|---|---|---|---|---|
| Heat 25 | 20 | 2 | 2.3 | 2.5 | 1.2 | 9.9 | 1 / 1 / 3 (1 operative) |
| Heat 50 | 17 | 1.5 | 2.2 | 2.7 | 1.6 | 9.4 | 1 / 1.4 / 3 (1 operative) |
| Heat 75 | 20 | 1.7 | 2.3 | 3.3 | 1.4 | 9.6 | 1 / 2.4 / 3 (1 operative) |
| Heat 100 | 18 | 1.6 | 2 | 3 | 1.3 | 7.5 | - / - / - (1 operative) |

Credits available before each raid: min 0, median 8, mean 9.1 (n 79)

wall time 791 s

### v48 against v49 (campaign, 20 seeds)

| | v48 | v49 |
|---|---|---|
| won | 20 / 20 | 20 / 20 |
| HQ damage total | 26 (tier 75: 13, tier 100: 13) | 12 (tier 75: 7, tier 100: 5) |
| raids that reached HQ | 4 of 79 | 4 of 79 |
| sites taken back | 56 | 56 |
| operatives lost | 42 | 42 |
| held 25 / 50 / 75 / 100 | 10/20, 10/20, 8/20, 7/19 | 10/20, 10/20, 8/20, 7/19 |
| no-legal-move states | 0 | 0 |

Only the HQ damage moved (the cap); everything else is identical to v48 (same seeds, same bot).

## Levers that would move HQ reach and damage-when-reached (not turned; n = 30 raids per point, route [B2, HQ], target alone, one OK operative at HQ)

(v48-1 run, unchanged inputs. The row marked default 60 is the v48 default; 20 is the v49 default and matches the route table above.)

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
