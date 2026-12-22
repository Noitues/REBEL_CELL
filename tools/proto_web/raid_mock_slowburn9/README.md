# Mock S: Slow Burn (version 9, ranks and combos)

Corp squads leave their nearest site and push into your territory to reach one of yours. You hold them in streets you have been rebuilding all campaign while the evidence burns.
Open `index.html`. Version 8 is in `../raid_mock_slowburn8/`.

1. **Heat.** Four raids, at Heat 25, 50, 75 and 100. A failed one costs 10, 30, 60 and 100% of the HQ's health. The strip at the top right shows all four from the start. HQ at 0% ends the campaign. The raid at Heat 100 is always HARD. Live through it and one netrun is left: win it, or Heat 100 comes again.
2. **Where they come from.** The first group starts at a real corp site, one of the three nearest in reach, in red on both maps, 12-18 blocks from the site they want. Take that site with your netrun and they start from the next one: the map shows it before you choose. Later groups join at another gate, shown one round ahead.
3. **Rounds.** A round begins when the first unit reaches its line, or when the countdown at the gate runs out, whichever comes first.
4. **Lasting works.** After each raid you leave one work on ground you keep, one of three kinds offered. It is there in every raid after that. A work goes with its ground. No work can shut them out for good.
   A HARD raid with nothing left pays a second one. The page warns when a work would lead them off another one.
5. **Every trap springs once**, but the one wired by TRIPWIRES. The FIXER, while holding the site, makes one sprung trap ready again, once a raid. The card REWIRE moves up to two ready traps while they walk. Containers over the streets: one a raid.
6. **RUN** goes on until a ready piece would do something to a unit, and stops again when it would touch one more, a special one, or for the last time. With the first unit 4 blocks from the site it says which roadblock tool is left. **Too late:** when nobody can be there in time they run in, nothing to click.
7. **The column** is one mark a corner with its number, and a list on the right: how many of each kind, how many held or walking back. Point at a line to light them.
8. The same seed always gives the same streets.

| Burned | Loses | At Heat 25 / 50 / 75 / 100 | HARD raid, besides |
|---|---|---|---|
| under 66% | all of it | 10 / 30 / 60 / 100% | whoever held the site is lost |
| 66% | three quarters | 8 / 23 / 45 / 75% | your newest rank is lost, at rank I the upgrade |
| 75% | half | 5 / 15 / 30 / 50% | |
| 83% | a quarter | 3 / 8 / 15 / 25% | |
| 92% | a tenth | 1 / 3 / 6 / 10% | still pays 1 upgrade |
| all | nothing | 0 | pays 2 upgrades (NORMAL 1) and 5% health |

A netrun costs no health. **Stay behind:** when they stand at the site and it would change the step, whoever holds it can burn 8% more and be lost for good.

| Site you hold (two of a kind at most count) | What it brings to every raid |
|---|---|
| FREIGHT YARD | once a raid, a container on any street within 600 m of the site; if that leaves them no way, you remove a roadblock first |
| HARBOR | a boat takes 2 evidence away each time a new group comes; bridges can be raised every round |
| MARKET | a free roadblock each round, thrown up right at them; whoever stands beside it is held 3 steps |
| POWER STATION | every trap lasts 1 step longer, FALSE ORDERS reach 1 block further |
| GARAGE | 1 more roadblock each round, 1 may move while they walk, a truck needs 2 steps longer for any |
| RADIO MAST | 2 more traps each round for the DMZ; traps there never count |

| Lasting work | What it does |
|---|---|
| DEAD END | a street inside your ground and the nearest beside it are gone |
| STEEL GATE | a street over your border and the one nearest to it start every raid shut; you open them once and shut them once; a truck breaks them open in 6 steps |
| ONE WAY | up to 4 streets in a row cannot be walked in one direction |
| RUBBLE | every street at a corner takes 3 steps longer |
| GRIDLOCK | up to 4 corners in a row, shown before you choose, hold everyone 2 steps each; their way does not take it into account |
| BURN ROOM | a site you hold burns 1 more in each of the last 3 steps before they are in; while the first one is held it waits |

Every upgrade has three ranks. You carry four; a rank takes no slot. An offer always has three choices, new ones and ranks mixed.

| Upgrade | Class | What it does | Rank I / II / III |
|---|---|---|---|
| STICKY | SAPPER | held units also hold whoever walks into them | FOAM holds 0 / 1 / 2 steps longer |
| BONFIRE | SAPPER | CAR FIRE shuts the corners beside it too | lasts 1 / 3 / 5 steps longer |
| LOOSE BARRICADES | GUNNER | move a roadblock three times a round while they walk, 6 blocks at most, also right at them | holds whoever stands beside it 1 / 3 / 5 steps |
| REVOLVING DOOR | GUNNER | JAM holds nobody; turns back whoever stands there, and for 6 steps whoever walks in | 7 / 10 / 13 blocks back |
| PASS IT ON | HACKER | units sent back take along everyone they meet, trucks and commanders too; not those who walk into a REVOLVING DOOR | FALSE ORDERS reach 1 / 3 / 5 blocks further |
| LONG NIGHT | HACKER | BLACKOUT reaches 6 blocks for 10 steps and drowns out the commander | they lose every fourth / third / second step |
| DOUBLE UP | FIXER | a trap you place is doubled: twice as long, far or slow; JAM also covers the corners beside it | 1 / 2 / 3 traps a round |
| LAST MINUTE | FIXER | any number of held pieces while they walk, even right at them; 1 more roadblock a round; only 3 roadblocks while you plan | 2 / 4 / 6 more traps a raid |
| TRIPWIRES | any | once a raid you wire one trap: it springs by itself on the first unit it would touch, you cannot spring it; it may be doubled too | ready again after 10 / 8 / 6 steps |

| Combo | Pieces | Rank I | II and III |
|---|---|---|---|
| PINNED | JAM + BLACKOUT | JAM holds twice as long, and stays shut as long, when it catches somebody slowed: in BLACKOUT, on a GRIDLOCK corner or in RUBBLE. | holds them 3 steps longer. holds them 3 steps longer. |
| STAMPEDE | FALSE ORDERS + CAR FIRE | FALSE ORDERS send whoever is stopped by CAR FIRE back twice as far, and they take along whoever they meet. | back 3 blocks further. back 3 blocks further. |
| CRUSH | container + FOAM or JAM | A container takes out everybody held by FOAM or JAM on the street it hits and within 1 block of it, not only one. | reaches 1 block further. reaches 1 block further. |
| WILDFIRE | CAR FIRE + sprung FOAM | CAR FIRE beside sprung FOAM shuts every corner the FOAM covers and holds those in it as long as it burns, 2 steps longer. | burns 2 steps longer. burns 2 steps longer. |

The combos are one table, `COMBO` in `sim.js`: a row names the piece that sets it off (`on`), the state it meets (`state`: SLOWED, BLOCKED, STUCK, FOAMED), the effect (`effect`), its numbers by rank and its line. Effects: `LONGER` holds longer and keeps the corner shut as long, `FURTHER` sends back further and takes others along, `ALL` hits everybody in that state there, `SPREAD` spreads over the places it touches. Rules, map, report, partner marks, bots and tests read the table; a combo of a known state and effect is one more row.

The four classes, who holds the site, the DMZ and the cards are as in version 8.
All numbers are in `LEVERS` in `sim.js` (the raid) and `ground.js` (the streets, the walk, RUBBLE and STEEL GATE).

## Bots
All bots see only what the page shows; numbers are from the levers as they are in the files. In bold: missed.

| Target | Seeds 1-60 | Seeds 61-120 |
|---|---|---|
| placing nothing is dead by raid 3 (95% or more) | 100% | 98.3% |
| plain bot lives through Heat 100 (5-25%) | **0%** | **0%** |
| careful bot lives through Heat 100 (45-65%) | **66.7%** | 58.3% |
| careful bot's health before raid 4, on average (70-85%) | 81.5% | 78.8% |
| HARD clean, as often as NORMAL, Heat 50 (0.4-0.7) | 0.68 | **0.80** |
| HARD clean, as often as NORMAL, Heat 75 (0.4-0.7) | 0.40 | **1.17** |
| offers of three choices after raids (95% or more) | 100% | 100% |
| RUN walked on past a piece that would newly do something (0) | 0 | 0 |
| stops with nothing to click (0); false reports (0) | 0; 0 | 0; 0 |
| stops a raid, at Heat 25 / 50 / 75 / 100 (report) | 13.8 / 18.9 / 24.2 / 27.2 | 15.1 / 19.5 / 23.7 / 27.4 |
| corners used twice in the worst raid (1 at most, from version 8) | **3** | 1 |
| HARD raids that take an operative (5-20%, from version 8) | **21.2%** | **27.0%** |
| TRIPWIRES against the average of the other upgrades, rank I and III (within 2) | +0.3; +0.8 | +0.6; -0.3 |
| most common upgrade in the best builds (60% at most) | 46.3%, TRIPWIRES (seeds 1-40) | not run |
| rarest (10% or more) | 12.5%, PINNED (seeds 1-40) | not run |

The two halves of the seeds disagree on HARD against NORMAL at Heat 75 (about 30 raids of each kind in a half), so that ratio is not settled.

**Upgrades alone at Heat 100, HARD**: evidence saved (1 or more); raids that go worse than with none (25% or less); rank III against rank I (1.5 times or more). Bold is missed. The numbers swing by about 1 between seeds.

| | I, 1-60 | III, 1-60 | III/I | I, 61-100 | III, 61-100 | III/I |
|---|---|---|---|---|---|---|
| BONFIRE | 2.7; 20% | 4.4; 17% | 1.6 | 2.1; **28%** | 6.0; 18% | 2.9 |
| MINUTE | 2.3; **28%** | 4.3; 22% | 1.9 | **0.5**; **40%** | 3.5; **28%** | 7.0 |
| NIGHT | 3.0; 22% | 4.3; 25% | **1.4** | 1.6; **33%** | 3.8; **35%** | 2.4 |
| CRUSH | 3.5; 17% | 4.3; 23% | **1.2** | 2.9; 23% | 4.7; 20% | 1.6 |
| WIRES | 2.3; 17% | 3.6; 13% | 1.6 | 1.8; 18% | 2.5; 25% | **1.4** |
| STICKY | 1.9; 18% | 2.9; 25% | 1.5 | 1.3; 18% | 2.4; 23% | 1.8 |
| DOOR | 2.0; **37%** | 2.6; **30%** | **1.3** | 1.1; **35%** | 2.0; **33%** | 1.8 |
| PASS | 1.1; 10% | 2.5; 7% | 2.3 | 1.3; 15% | 2.2; 10% | 1.7 |
| LOOSE | 1.9; 17% | 2.4; 25% | **1.3** | **0.1**; **28%** | **0.6**; **33%** | 6.0 |
| WILDFIRE | 1.1; **33%** | 1.9; **32%** | 1.7 | 1.2; **33%** | 2.1; **28%** | 1.8 |
| DOUBLE | 1.6; 15% | 1.8; **27%** | **1.1** | 1.1; **33%** | 2.8; 18% | 2.5 |
| STAMPEDE | 1.4; 17% | 1.8; 10% | **1.3** | 1.6; 15% | 2.6; 13% | 1.6 |
| PINNED | 1.0; **27%** | **0.9**; **28%** | **0.9** | **-0.7**; **43%** | **0.7**; **40%** | **none** |

**Combos**, a bot that has the upgrade and aims for it, HARD at Heat 100: raids in which it happens (70% or more), evidence more than the same bot without it (above 0), raids better and worse.

| | seeds 1-60 | seeds 61-120 |
|---|---|---|
| PINNED | 100.0%; +0.5; 46.7% better, 45.0% worse | 100.0%; +0.3; 45.0% better, 48.3% worse |
| STAMPEDE | 81.7%; +1.6; 51.7% better, 35.0% worse | 88.3%; +2.5; 58.3% better, 25.0% worse |
| CRUSH | 90.0%; +3.4; 55.0% better, 31.7% worse | 98.3%; +3.3; 48.3% better, 43.3% worse |
| WILDFIRE | 100.0%; +2.1; 58.3% better, 33.3% worse | 100.0%; +0.4; 48.3% better, 45.0% worse |

PINNED's and, on seeds 61-120, WILDFIRE's gain is smaller than the swing between seeds: "better with it" is not shown for them. In campaigns the careful bot never took PINNED and seldom WILDFIRE or LAST MINUTE, so campaign numbers say nothing about those.

**Two upgrades together**, evidence saved, seeds 1-48: REVOLVING DOOR + PASS IT ON 6.5 (1.3 each alone); BONFIRE + DOUBLE UP 5.5; REVOLVING DOOR + LONG NIGHT 3.7; BONFIRE + PASS IT ON 3.3.

**Worth of a site or a work** at Heat 75 and 100, evidence (2 or more, none over twice the average), seeds 1-24, 48 raids each (STEEL GATE 35).

| FREIGHT | HARBOR | MARKET | POWER | GARAGE | RADIO | DEAD END | STEEL GATE | ONE WAY | RUBBLE | GRIDLOCK | BURN ROOM |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 4.1 | 3.8 | **1.0** | **0.2** | **5.3** (4.8 at most) | **0.2** | 3.2 | **-1.1** | 3.0 | 3.8 | 3.3 | 2.8 |

**Words**, mean over the screens of four campaigns (`panel and bars` + `map`): planning 130 + 21, version 8 had 130 + 20; walking 117 + 18, version 8 had 122 + 17. Texts drawn on the map: 16.9 and 15.4, version 8 had 15.6 and 14.2.

## Files
`ground.js` the city and the streets of a raid; `sim.js` the rules; `maps.js` the thinned city (written by `make_maps.js`); `index.html` the page.

- `node check.js`: the tests, four parts at once, the page on a stub DOM at 1000x768 (`check_page.js`); about a minute. `node check.js works` runs one part.
- `node node_api.js moves.json`: play without a browser; `new Game({seed, jump})`, `.help()` lists the moves, `.state()` is what the screen shows.
- `node bal.js campaigns|without|worth|starts|builds|upgrades|combos|pair|crew|choice --deals 60 [--from 61]`: bots (4 processes). `--set '{"HOLD": 4, "COMBO.CRUSH.more": [1, 1, 2]}'` tries other numbers.
- `log.js` notes every move and saves each game to the page's own storage as `games/<id>` (only on the shared page). Read one in words: `node log.js <game.json>`. A log only replays on the rules it was played on: raise `BUILD` with every rule change.
