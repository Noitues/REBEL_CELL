# BASELINE (build v53-1, defaults; `node tools/proto_web/balance/bench.js all`, `bench.js fights`, `bench.js campaign`, `node tools/proto_web/balance/bots.js`)

v53 (2026-11-29): the cell layer (VS1 V53, port PCW1 / PHB2): /root wedges (HQ integrity cracks whole wedges, a repair can aim at one), the player's cell DOCTRINE (6 slots open from the start, a pick of 3 at each of 6 milestones: GHOST PROTOCOL, SCORCHED EARTH, CELL DISCIPLINE, OPEN SOURCE, HARDLINE, and the LEAK combo) and BENCH talents (BANKER, FAST LEARNER, MENDER). Master lever `cellRule` 1 (0 = v52): with `cellRule=0` the 5-seed campaign fingerprint (move list + result, sha1 934a3a19 at the default roster, f4075135 with `rosterRule=0`) equals v52-1, the 20-seed campaign below ("before") equals the v52-1 "after" table digit for digit, and the fight and raid goldens replay unchanged. Not tuned; the numbers below are the port's values, the bot's doctrine policy is a placeholder (first of OPEN SOURCE, GHOST PROTOCOL, HARDLINE, CELL DISCIPLINE, SCORCHED EARTH that is offered; lowest free wedge).

HOW THIS FILE WAS MADE (2026-11-29): `campaign` (20 seeds) on build v53-1 with `--lever cellRule=0` ("before") and defaults ("after"); `site` (10 seeds x 5 role lines) with `--lever devBarHp=7` (HARDLINE on: +1 barricade hp) and without; `fights` (20 seeds per wheel x 3 builds, all five cells) with and without `CELLFX=ghost,scorched CELLSCORCH=2` (env, bench only: GHOST PROTOCOL and SCORCHED EARTH on /root for every fight, two sites lost); `campaign --seeds 10 --lever botCellFirst=<id>` once per doctrine. The raid bots tables and the other carried tables did not change inputs (their scenarios are built with cellRule 0) and are copied from the v52-1 / v51-1 / v50-1 runs.

## campaign (build v53-1, 20 campaign seeds): before (cellRule 0 = v52) / after (defaults)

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

## Doctrine: how often the bot picked it, and the campaign with it forced first (10 seeds each; `botCellFirst`)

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

## site (build v53-1, 10 seeds x 5 lines per cell): HARDLINE off (devBarHp 6) / on (devBarHp 7)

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

## fights (20 seeds per wheel x 3 builds, all five cells): cell effects off / on (GHOST PROTOCOL: one corp wedge ours at the start of the first fight; SCORCHED EARTH: the HQ boss integrity bonus drops by 2)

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

