# Mock S: Slow Burn (version 8, every trap once)

Corp squads leave their nearest site and push into your territory to reach one of yours. You hold them in streets you have been rebuilding all campaign while the evidence burns.
Open `index.html`. Version 7 is in `../raid_mock_slowburn7/`.

1. **Heat.** Four raids, at Heat 25, 50, 75 and 100. A failed one costs 10, 30, 60 and 100% of the HQ's health. The strip at the top right shows all four from the start. HQ at 0% ends the campaign. The raid at Heat 100 is always HARD. Live through it and one netrun is left: win it, or Heat 100 comes again.
2. **Where they come from.** The first group starts at a real corp site, one of the three nearest in reach, in red on both maps, 12-18 blocks from the site they want. Take that site with your netrun and they start from the next one: the map shows it before you choose. Later groups join at another gate, shown one round ahead.
3. **Rounds.** A round begins when the first unit reaches its line, or when the countdown at the gate runs out, whichever comes first.
4. **Lasting works.** After each raid you leave one work on ground you keep, one of three kinds offered. It is there in every raid after that. A work goes with its ground. No work can shut them out for good.
   A HARD raid with nothing left pays a second one. The page warns when a work would lead them off another one.
5. **Every trap springs once.** The FIXER, while holding the site, makes one sprung trap ready again, once a raid. The card REWIRE moves up to two ready traps while they walk. Containers over the streets: one a raid.
6. **RUN** goes on until a ready piece would do something to a unit, and stops again when it would touch one more, a special one, or for the last time. With the first unit 4 blocks from the site it says which roadblock tool is left. **Too late:** when nobody can be there in time they run in, nothing to click.
7. **The column** is one mark a corner with its number, and a list on the right: how many of each kind, how many held or walking back. Point at a line to light them.
8. The same seed always gives the same streets.

| Burned | Loses | At Heat 25 / 50 / 75 / 100 | HARD raid, besides |
|---|---|---|---|
| under 66% | all of it | 10 / 30 / 60 / 100% | whoever held the site is lost |
| 66% | three quarters | 8 / 23 / 45 / 75% | your newest upgrade is lost |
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
| BURN ROOM | a site you hold burns 1 more in each of the last 3 steps before they are in |

| Upgrade (4 at most, the first before raid 1) | Class | Rule it changes |
|---|---|---|
| STICKY | SAPPER | held units also hold whoever walks into them; FOAM holds 1 less |
| BONFIRE | SAPPER | CAR FIRE shuts the corners beside it too and lasts 1 step longer |
| LOOSE BARRICADES | GUNNER | move a roadblock three times a round, 4 blocks at most |
| REVOLVING DOOR | GUNNER | JAM holds nobody; turns back whoever stands there, and for 6 steps whoever walks in, 5 blocks |
| PASS IT ON | HACKER | units sent back take along everyone they meet, trucks and commanders too |
| LONG NIGHT | HACKER | BLACKOUT reaches 6 blocks for 9 steps and drowns out the commander; they lose every fourth step |
| DOUBLE UP | FIXER | once a round, one trap you place is doubled: twice as long, far or slow; JAM also covers the corners beside it |
| LAST MINUTE | FIXER | any number of held pieces while they walk, 1 more roadblock a round; only 3 while you plan; they may go up right in front of a unit |
| TRIPWIRES | any | traps spring by themselves on the first unit they would touch and are set again after 30 steps; you cannot spring them; not offered before raid 1 |

The four classes, who holds the site, the DMZ and the cards are as in version 7.
All numbers are in `LEVERS` in `sim.js` (the raid) and `ground.js` (the streets, the walk, RUBBLE and STEEL GATE).

## Bots
All bots see only what the page shows. Every number is from the levers as they are in the files. Campaigns: seeds 1-60, then fresh ones 61-120. The slower jobs ran on fewer seeds, as noted. In bold: missed.

All bots see only what the page shows; numbers are from the levers as they are in the files. New against version 7: the plain bot does what RUN tells it (a piece at its last chance, a held roadblock near the site). In bold: missed.

| Target | Seeds 1-60 | Seeds 61-120 |
|---|---|---|
| placing nothing is dead by raid 3 (95% or more) | 100% | 98.3% |
| plain bot lives through Heat 100 (5-25%) | **3.3%** | **3.3%** |
| careful bot lives through Heat 100 (45-65%) | 61.7% | 60.0% |
| careful without sites / works / upgrades, points less (12 or more) | 47 / 20 / 32 | not run |
| NORMAL clean, careful (50-75%) | 68.3% | 69.1% |
| HARD clean, as often as NORMAL (0.4-0.7) | 0.55 | 0.57 |
| RUN walked on past a piece that would newly do something (0) | 0 | 0 |
| stops with nothing to click (0); false reports (0) | 0; 0 | 0; 0 |
| stops a raid, at Heat 25 / 50 / 75 / 100 (report) | 13.8 / 17.2 / 20.1 / 28.7 | 15.0 / 15.7 / 21.1 / 28.5 |
| pieces set off a raid at Heat 75 and 100; on different corners or streets (report) | 6.3; 6.1 | 6.9; 6.5 |
| corners used twice in the worst raid (1 at most) | **2** | **2** |
| TRIPWIRES against the same build by hand, evidence (within 2) | **7.0 better** | **3.6 better** |

**Upgrades alone at Heat 100**: evidence saved (1 or more) and raids that go worse than with none (25% or less).

| | WIRES | DOUBLE | BONFIRE | NIGHT | STICKY | PASS | DOOR | MINUTE | LOOSE |
|---|---|---|---|---|---|---|---|---|---|
| seeds 1-60 | 4.7; 22% | 2.2; 15% | 1.9; **27%** | **0.6; 38%** | 1.4; **28%** | **0.7**; 7% | **0.6; 47%** | 1.3; **45%** | **-0.2**; 18% |
| seeds 61-120 | 4.9; 17% | 2.3; 10% | 3.6; 13% | 2.5; **35%** | **0.7; 27%** | 1.2; 7% | 1.7; **37%** | **-0.8; 48%** | **0.0**; 17% |

**Worth of a site or a work** in the raids of Heat 75 and 100, evidence (2 or more, none over twice the average), seeds 1-30, 60 raids each. All met. Measured before the last changes to five upgrades and to the evidence, not run again.

| FREIGHT | HARBOR | MARKET | POWER | GARAGE | RADIO | DEAD END | STEEL GATE | ONE WAY | RUBBLE | GRIDLOCK | BURN ROOM |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 9.2 | 4.2 | 3.4 | 10.7 | 5.7 | 7.7 | 5.1 | 4.3 | 3.5 | 4.1 | 3.0 | 3.1 |

Why some are missed. TRIPWIRES: a set that never springs twice is already 5.3 better than the careful bot by hand (seeds 1-24), so a longer wait cannot close the gap; the bot springs worse than "the first unit it touches". LOOSE BARRICADES and LAST MINUTE: the bot finds little to do with more moves and more held pieces; a player may find more. The plain bot reaches Heat 100 with about 43% health and needs a nearly clean raid there.

A corner twice: in 6 of 56 raids checked, three times the FIXER, three times a new trap set on a corner whose trap had sprung. The rule allows that.

**Words**, mean over the screens of four campaigns (`panel and bars` + `map`): planning 130 + 20, version 7 had 184 + 29; walking 122 + 17, version 7 had 148 + 28. Texts drawn on the map: 15.6 and 14.2, version 7 had 22.3 and 22.3.

## Files
`ground.js` the city and the streets of a raid; `sim.js` the rules; `maps.js` the thinned city (written by `make_maps.js`); `index.html` the page.

- `node check.js`: the tests, four parts at once, the page on a stub DOM at 1000x768 (`check_page.js`); about a minute. `node check.js works` runs one part.
- `node node_api.js moves.json`: play without a browser; `new Game({seed, jump})`, `.help()` lists the moves, `.state()` is what the screen shows.
- `node bal.js campaigns|without|worth|starts|builds|upgrades|crew|wires|choice --deals 60 [--from 61]`: bots (4 processes). `--set '{"HOLD": 4}'` tries other numbers.
- `log.js` notes every move and saves each game to the page's own storage as `games/<id>` (only on the shared page). Read one in words: `node log.js <game.json>`. A log only replays on the rules it was played on: raise `BUILD` with every rule change.
