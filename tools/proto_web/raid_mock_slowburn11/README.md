# Mock S: Slow Burn (version 10, thirty combos)

Build a meandering maze, lay a network of traps in it, trigger each one at the right moment, and find out which pieces set each other off.
Open `index.html`. Version 9 is in `../raid_mock_slowburn9/`.

1. **Heat.** Four raids, at Heat 25, 50, 75 and 100. A failed one costs 10, 30, 60 and 100% of the HQ's health. The strip at the top right shows all four from the start. HQ at 0% ends the campaign. The raid at Heat 100 is always HARD. Live through it and one netrun is left: win it, or Heat 100 comes again.
2. **Where they come from.** The first group starts at a real corp site, one of the three nearest in reach, in red on both maps, 12-18 blocks from the site they want. Take that site with your netrun and they start from the next one: the map shows it before you choose. Later groups join at another gate, shown one round ahead.
3. **Rounds.** A round begins when the first unit reaches its line, or when the countdown at the gate runs out, whichever comes first.
4. **Lasting works.** After each raid you leave one work on ground you keep, one of three kinds offered. It is there in every raid after that. A work goes with its ground. No work can shut them out for good.
5. **Every trap springs once** by hand, a raid. What bends that: the FIXER holding the site (one sprung trap ready again), TRIPWIRES (one trap, by itself), BOOMERANG (each trap once), and a family upgrade at rank III (its first combo of a raid gives the piece back). One container a raid. The card REWIRE moves up to two ready traps while they walk.
6. **RUN** goes on until something is worth a click, and says why in one line: a ready piece would do something to somebody; the same piece again only for 2 units more, the first special one, or the last chance; a combo or a wired trap went off; a truck starts on a roadblock. One stop a step at most.
7. **The column** is one mark a corner with its number, and a list on the right: how many of each kind, how many held or walking back. Point at a line to light them.
8. **On the move.** Bikes, and everybody sent back, stop at a corner they ride into when a trap is ready there, when it is shut, or at a REVOLVING DOOR.
9. The same seed always gives the same streets.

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
| STEEL GATE | A street over your border and the one nearest to it start every raid shut. You may open it once and shut it once a round. You may shut it right at them. A truck breaks it open in 6 steps. |
| ONE WAY | up to 4 streets in a row cannot be walked in one direction |
| RUBBLE | every street at a corner takes 3 steps longer |
| GRIDLOCK | up to 4 corners in a row, shown before you choose, hold everyone 2 steps each; their way does not take it into account |
| BURN ROOM | a site you hold burns 1 more in each of the last 3 steps before they are in; while the first one is held it waits |

## Combos
Everybody has all thirty from the first raid on. The COMBOS book at the bottom of the panel lists them as pieces; name and effect appear once one has happened. **Stuck** is held by anything, **stopped** is waiting at something shut.

When several fit the same unit at the same moment, the first in this order counts, once a spring. PINNED, MARKET DAY, MUTINY and CROSSED LINES only bring more units in, so they come on top. One combo may set off the next, never itself.

| | Combo | Pieces | Family | At once, without an upgrade | At rank III |
|---|---|---|---|---|---|
| 1 | CRUSH | container + stuck units | HEAVY LIFT | Everybody stuck on the street it hits is out. | Everybody stuck on the street it hits, and within 2 blocks of it, is out. |
| 2 | ROADBLOCK FOR GOOD | container + truck | HEAVY LIFT | The wreck shuts the street for good. | The wreck shuts the street for good, and the 2 streets nearest to it. |
| 3 | BOXED IN | container behind + roadblock ahead | HEAVY LIFT | Everyone between them, 3 blocks apart at most, is stuck 2 steps. | Everyone between them, 4 blocks apart at most, is stuck 5 steps. |
| 4 | HIJACK | FALSE ORDERS + truck stuck in FOAM | SMOOTH TALKER | The truck drives back, whoever it rams is stuck 2 steps, and it parks as a roadblock. | The truck drives back, whoever it rams is stuck 7 steps, and it parks as a roadblock. |
| 5 | STAMPEDE | FALSE ORDERS + stopped units | SMOOTH TALKER | They run twice as far, and take along whoever they meet. | They run 5 times as far, and take along whoever they meet. |
| 6 | BLIND PANIC | FALSE ORDERS + BLACKOUT | SMOOTH TALKER | Whoever stands in the dark runs 2 blocks further. | Whoever stands in the dark runs 8 blocks further. |
| 7 | MUTINY | FALSE ORDERS + commander in the dark | SMOOTH TALKER | Everyone within 3 blocks of the commander goes back too. | Everyone within 5 blocks of the commander goes back too, 5 blocks further. |
| 8 | CROSSED LINES | RADIO MAST + FALSE ORDERS in the DMZ | SMOOTH TALKER | It reaches every unit in the DMZ. | It reaches every unit in the DMZ, 7 blocks further. |
| 9 | BOOMERANG | FALSE ORDERS + ready trap behind them | SMOOTH TALKER | The trap catches them on the run and stays ready, once a raid. | The trap catches them on the run, 4 times as long, and stays ready, once a raid. |
| 10 | HEAD-ON | FALSE ORDERS + units coming the other way | SMOOTH TALKER | Both groups are stuck 1 step where they meet. | Both groups are stuck 5 steps where they meet. |
| 11 | WRONG WAY | FALSE ORDERS + ONE WAY street | SMOOTH TALKER | The street they run down beside it shuts behind them for 6 steps. | The street they run down beside it shuts behind them for 16 steps. |
| 12 | CUT OFF | FALSE ORDERS + raised bridge | SMOOTH TALKER | Raised behind them, it stays up 4 steps longer. | Raised behind them, it stays up 9 steps longer. |
| 13 | BUSY HANDS | scout cutting a trap + any other trap | SUPERGLUE | Within 1 block of the other trap the scout is out. | Within 3 blocks of the other trap the scout is out, and those beside it are stuck 3 steps. |
| 14 | PINNED | JAM + BLACKOUT | SUPERGLUE | It holds everyone in the dark within 2 blocks. | It holds everyone in the dark within 4 blocks, 4 steps longer. |
| 15 | MARKET DAY | MARKET roadblock + JAM or FOAM | SUPERGLUE | It holds everyone 1 block further round. | It holds everyone 3 blocks further round, 2 steps longer. |
| 16 | WIPEOUT | FOAM + bike | SUPERGLUE | The bike is out. | The bike is out, and those within 1 block are stuck 5 steps longer. |
| 17 | TAILBACK | FOAM + truck | SUPERGLUE | As long as the truck is stuck nobody gets past it. | As long as the truck is stuck nobody gets past it, 5 steps longer. |
| 18 | DEEP MUD | FOAM + RUBBLE | SUPERGLUE | It holds them twice as long. | It holds them 4 times as long. |
| 19 | FLYTRAP | FOAM + JAM on neighboring corners | SUPERGLUE | Whoever bumps into the stuck is stuck as long as they are, and 1 step more. | Whoever bumps into the stuck is stuck as long as they are, and 4 steps more. |
| 20 | BACKFIRE | CAR FIRE + truck smashing | GASOLINE | The truck is out. | The truck is out, and those within 1 block are stuck 8 steps. |
| 21 | WILDFIRE | CAR FIRE + sprung FOAM | GASOLINE | The fire takes every corner the FOAM covers and holds those in it. | The fire takes every corner the FOAM covers, burns 7 steps longer and holds those in it. |
| 22 | BURNING BARRICADE | CAR FIRE + roadblock | GASOLINE | No truck can smash it while it burns. | No truck can smash it while it burns, 10 steps longer than the fire. |
| 23 | PINBALL | FALSE ORDERS or REVOLVING DOOR + CAR FIRE | GASOLINE | Whoever was turned back before and comes up to the fire is turned back again, 3 blocks. | Whoever was turned back before and comes up to the fire is turned back again, 14 blocks. |
| 24 | DEAD SIGNALS | BLACKOUT + GRIDLOCK | LIGHTS OUT | While it is dark every gridlocked corner holds twice as long. | While it is dark every gridlocked corner holds 4 times as long. |
| 25 | RADIO SILENCE | BLACKOUT + commander | LIGHTS OUT | Nobody hears the commander while it stands in the dark. | Nobody hears the commander while it stands in the dark, which lasts 5 steps longer. |
| 26 | CITY BLACKOUT | BLACKOUT + BLACKOUT, touching | LIGHTS OUT | They join and last as long as the longer one. | They join and last as long as the longer one, and 5 steps more. |
| 27 | SPILL | roadblock + bike about to ride into it | ROAD CREW | The bike is stuck 3 steps, and those behind it stop. | The bike is stuck 7 steps, and those behind it stop. |
| 28 | SLAMMED SHUT | late roadblock + three or more about to pass | ROAD CREW | They lose 2 steps turning round. | They lose 5 steps turning round. |
| 29 | GATE JAM | STEEL GATE shut on a crowd | ROAD CREW | Everyone within 1 block of the gate is stuck 4 steps. | Everyone within 2 blocks of the gate is stuck 11 steps. |
| 30 | LOADING TIME | HARBOR + raised bridge | ROAD CREW | The boat takes 1 more evidence a step while the bridge is up. | The boat takes 3 more evidence a step while the bridge is up. |

| Family upgrade | Strengthens what you set off with | I | II | III |
|---|---|---|---|---|
| HEAVY LIFT | container | Combos you set off with a container are about twice as strong. | they last longer or reach further still | the first in a raid gives its piece back |
| SMOOTH TALKER | FALSE ORDERS | Combos you set off with FALSE ORDERS are about twice as strong. You bring one more. | they last longer or reach further still | the first in a raid gives its piece back |
| SUPERGLUE | FOAM and JAM | Combos you set off with FOAM or JAM are about twice as strong. | they last longer or reach further still | the first in a raid gives its piece back |
| GASOLINE | CAR FIRE | Combos you set off with CAR FIRE are about twice as strong. You bring one more. | they last longer or reach further still | the first in a raid gives its piece back |
| LIGHTS OUT | BLACKOUT | Combos you set off with BLACKOUT are about twice as strong. | they last longer or reach further still | the first in a raid gives its piece back |
| ROAD CREW | roadblocks and gates | Combos you set off with a late roadblock, a gate or a bridge are about twice as strong. | they last longer or reach further still | the first in a raid gives its piece back |

A family is offered only when somebody in the crew brings its piece.

A wreck left by ROADBLOCK FOR GOOD goes with its ground. If it would leave them no way at all, it is gone after the raid and the report says so. Shutting the last street on 3 or more units deep in your ground, for 8 steps or more, is called THE LONG WAY ROUND; it is not one of the thirty.

The table is `COMBO` in `sim.js`: the pieces (`on`, `with`), the family, the state it meets, its effect, its numbers without the family and at ranks I to III, and its line. Rules, map, report, book, bots and tests read it.

## Other upgrades
You carry four; a rank takes no slot. An offer has three choices.

| Upgrade | Class | Rank I | II | III |
|---|---|---|---|---|
| STICKY | SAPPER | Whoever walks into somebody held is held as long, whatever holds them; a FLYTRAP 2 steps longer. | FOAM holds 1 step longer | FOAM holds 1 step longer |
| BONFIRE | SAPPER | CAR FIRE shuts the corners beside it too, 1 step longer. | burns 2 steps longer | burns 2 steps longer |
| LOOSE BARRICADES | GUNNER | Move a roadblock 3 times a round while they walk, 6 blocks at most. It goes up right at them and holds whoever stands beside it 1 step. | it holds them 2 steps longer | it holds them 2 steps longer |
| REVOLVING DOOR | GUNNER | JAM holds nobody. It turns back whoever stands there, and for 6 steps whoever walks in, 7 blocks. | turns them back 3 blocks further | turns them back 3 blocks further |
| PASS IT ON | HACKER | Every FALSE ORDERS takes others along like a STAMPEDE, trucks and commanders too. FALSE ORDERS: 1 block further. | FALSE ORDERS send 2 blocks further | FALSE ORDERS send 2 blocks further |
| LONG NIGHT | HACKER | BLACKOUT reaches 6 blocks for 10 steps and nobody in it hears a commander. They lose only every fourth step. | they lose every third step | they lose every second step |
| DOUBLE UP | FIXER | Each round, one trap you place is doubled: twice as long, as far or as slow. A JAM also covers the corners beside it. | doubles 2 traps a round | doubles 3 traps a round |
| LAST MINUTE | FIXER | Any number of held pieces while they walk, even right at them. 1 more roadblock a round, 2 more traps a raid. Planning allows only 3 roadblocks. | 2 more traps a raid | 2 more traps a raid |
| TRIPWIRES | any | Once a raid, wire one trap: it springs by itself on the first unit it would touch and is set again after 10 steps. You cannot spring that one. | set again after 8 steps | set again after 6 steps |

All numbers are in `LEVERS` in `sim.js` (the raid) and `ground.js` (the streets, the walk).

## Bots
All bots see only what the page shows. Tuned on seeds 1-60; seeds 121-180 were never tuned on and are given after the last change. Bold is missed.

| Target | Seeds 1-60 | Seeds 121-180 |
|---|---|---|
| placing nothing is dead by raid 3 (95% or more) | 100.0% | 100.0% |
| plain bot lives through Heat 100 (5-25%) | **1.7%** | **0.0%** |
| careful bot lives through Heat 100 (45-65%) | 61.7% | 58.3% |
| careful bot's health before raid 4, on average (70-85%) | 78.0% | 77.6% |
| HARD clean, as often as NORMAL, Heat 50 and 75 together (0.4-0.7) | 0.66 | 0.60 |
| ... at Heat 50 | 0.47 | 0.61 |
| ... at Heat 75 | **0.92** | 0.57 |
| different combos a campaign (8 or more) | 13.9 | 13.2 |
| most common combo, of all that happen (40% or less) | 17.0% | 15.6% |
| RUN walked on past a piece that would newly do something (0) | 0.0 | 0.0 |
| stops with nothing to click (0) | 0.0 | 0.0 |
| reports that were not what happened (0) | 0.0 | 0.0 |
| units at once, at most (16) | 16 | 16 |
| corners used twice in the worst raid without TRIPWIRES (1, from version 8) | **2.0** | **2.0** |
| HARD raids that take an operative (5-20%, from version 8) | **26.9%** | **29.9%** |
| stops a raid, at Heat 25 / 50 / 75 / 100 | 10.9 / 18.9 / 22.8 / 25.5 | 11.4 / 18.4 / 21.8 / 24.2 |
| in version 9 | 13.8 / 18.9 / 24.2 / 27.2 | not run |
| all raids, version 10; version 9 | 19.5; 21.0 | 19.0 |
| wrecks of ROADBLOCK FOR GOOD still there next raid (report) | 57.6% | 56.8% |

**Each combo.** Times a campaign: the careful bot, not aiming for any. Then raids at Heat 75 and 100 with its pieces there: how often a bot that aims for it brings it about (50% or more); evidence it gains over the same bot blind to that combo by knowing of it; by aiming for it. 12 raids at most a half, so one number swings by several evidence. The evidence there never runs out, so how much evidence a raid has does not touch these numbers.

| Combo | A campaign, 1-60 | 121-180 | Aiming, from seed 1 | Aiming, from seed 121 |
|---|---|---|---|---|
| CRUSH | 1.10 | 0.97 | 100% of 12; +0.3; +4.8 | 100% of 12; +1.0; +2.5 |
| ROADBLOCK FOR GOOD | 1.10 | 1.08 | 100% of 12; 0.0; +2.8 | 83% of 12; 0.0; +0.1 |
| BOXED IN | 1.78 | 1.37 | 83% of 12; -2.8; +0.2 | 75% of 12; +0.3; +4.3 |
| HIJACK | 0.33 | 0.17 | 83% of 12; 0.0; -0.1 | 83% of 12; 0.0; +1.2 |
| STAMPEDE | 0.50 | 0.43 | 100% of 12; +0.1; +6.9 | 92% of 12; -0.4; -1.0 |
| BLIND PANIC | 1.60 | 1.55 | 100% of 12; +0.8; +3.6 | 92% of 12; +0.2; +1.7 |
| MUTINY | 0.32 | 0.22 | 75% of 12; 0.0; +2.8 | 75% of 12; +0.2; +2.2 |
| CROSSED LINES | 1.23 | 1.52 | 83% of 12; +3.8; +0.3 | 100% of 12; +2.1; +1.7 |
| BOOMERANG | 1.02 | 1.10 | 100% of 12; +0.8; +3.7 | 75% of 12; +0.1; -0.9 |
| HEAD-ON | 2.23 | 2.80 | 100% of 12; -0.1; +2.2 | 100% of 12; +0.3; +1.2 |
| WRONG WAY | 0.08 | 0.02 | 75% of 12; +0.2; +2.1 | **42%** of 12; +0.8; +3.8 |
| CUT OFF | 0.07 | 0.05 | 50% of 4; +1.5; +7.8 | 50% of 2; 0.0; +3.5 |
| BUSY HANDS | 1.10 | 0.85 | 100% of 12; -0.6; +6.2 | 100% of 12; +0.7; -0.3 |
| PINNED | 1.77 | 1.98 | 100% of 12; +2.0; +5.9 | 92% of 12; -0.2; -3.3 |
| MARKET DAY | 1.52 | 1.55 | 100% of 12; -9.7; -1.3 | 92% of 12; +0.4; -0.7 |
| WIPEOUT | 1.72 | 1.25 | 92% of 12; -1.3; +7.5 | 92% of 12; -1.3; -0.8 |
| TAILBACK | 2.17 | 1.90 | 100% of 12; +1.8; +6.1 | 92% of 12; +3.3; +3.5 |
| DEEP MUD | 0.07 | 0.03 | 64% of 11; -0.2; +6.7 | 55% of 11; 0.0; -1.6 |
| FLYTRAP | 0.02 | 0.07 | 92% of 12; -0.1; +1.8 | 75% of 12; 0.0; -1.3 |
| BACKFIRE | 0.12 | 0.13 | 67% of 12; 0.0; -1.4 | **42%** of 12; 0.0; -1.8 |
| WILDFIRE | 0.95 | 0.73 | 83% of 12; +0.5; -1.4 | 83% of 12; +1.3; +1.8 |
| BURNING BARRICADE | 0.22 | 0.28 | 67% of 12; +0.3; +1.8 | 58% of 12; 0.0; -3.1 |
| PINBALL | 0.32 | 0.23 | **33%** of 12; 0.0; -0.1 | 50% of 12; 0.0; -3.3 |
| DEAD SIGNALS | 0.60 | 0.80 | 88% of 8; -1.4; -0.8 | 100% of 4; -3.5; -10.3 |
| RADIO SILENCE | 3.42 | 3.80 | 100% of 12; 0.0; +6.8 | 100% of 12; +0.1; -0.9 |
| CITY BLACKOUT | 2.62 | 3.22 | 100% of 12; -0.8; -3.0 | 92% of 12; -0.5; -0.5 |
| SPILL | 4.68 | 4.48 | 100% of 12; +1.9; +4.4 | 100% of 12; +0.8; +5.8 |
| SLAMMED SHUT | 6.93 | 6.27 | 100% of 12; -0.8; -0.9 | 100% of 12; +1.0; +4.4 |
| GATE JAM | 0.02 | 0.05 | 60% of 10; 0.0; +1.3 | 55% of 11; 0.0; -0.4 |
| LOADING TIME | 1.22 | 1.18 | 100% of 4; -2.0; -4.8 | 50% of 2; +2.0; -1.5 |

**Upgrades alone at Heat 100**, evidence saved at rank I (1 or more), at rank III, and III against I (1.5 or more, asked of the families):

| | I, from 1 | III | III/I | I, from 121 | III | III/I |
|---|---|---|---|---|---|---|
| HEAVY LIFT | **0.9** | 5.3 | 5.9 | 3.0 | 4.9 | 1.6 |
| SMOOTH TALKER | 2.6 | 4.6 | 1.8 | 1.7 | **0.9** | **0.5** |
| SUPERGLUE | 2.4 | 7.0 | 2.9 | **0.6** | 10.6 | 17.7 |
| GASOLINE | 4.8 | 8.0 | 1.7 | **-1.9** | 1.5 | - |
| LIGHTS OUT | 1.7 | 5.6 | 3.3 | **-0.3** | 5.2 | - |
| ROAD CREW | 3.1 | 2.5 | **0.8** | 3.8 | 8.0 | 2.1 |
| STICKY | **0.6** | 3.5 | 5.8 | 3.8 | 3.8 | **1.0** |
| BONFIRE | 3.6 | 4.1 | **1.1** | **0.8** | 3.8 | 4.7 |
| LOOSE BARRICADES | 3.6 | 1.9 | **0.5** | 1.8 | 6.9 | 3.8 |
| REVOLVING DOOR | 2.6 | 3.6 | **1.4** | 1.3 | 1.7 | **1.3** |
| PASS IT ON | 1.6 | 2.9 | 1.8 | 2.5 | 5.1 | 2.0 |
| LONG NIGHT | **-0.4** | 4.9 | - | 1.9 | 2.7 | **1.4** |
| DOUBLE UP | 4.9 | 3.6 | **0.7** | 2.4 | 2.1 | **0.9** |
| LAST MINUTE | 6.1 | 8.4 | **1.4** | 7.9 | 12.4 | 1.6 |
| TRIPWIRES | 4.5 | 8.9 | 2.0 | 4.5 | 4.4 | **1.0** |

**Worth little so far**, both halves together: DEAD SIGNALS, LOADING TIME, CITY BLACKOUT, PINBALL, BACKFIRE, MARKET DAY and BURNING BARRICADE gain the bot nothing by aiming for them; WILDFIRE, FLYTRAP, GATE JAM and HIJACK less than 1 evidence. Best: CUT OFF, SPILL, TAILBACK, CRUSH. The bot aims stubbornly, even when it costs steps.

**Best builds**, 12 random builds of four a raid, seeds 1-12: most common TRIPWIRES 50% (60% at most); rarest ROAD CREW **8.3%** (10% or more).

**Worth of a site or a work** at Heat 75 and 100, evidence (2 or more), seeds 1-14, 28 raids each (STEEL GATE 19), measured before the last change of the waves:

| FREIGHT | HARBOR | MARKET | POWER | GARAGE | RADIO | DEAD END | STEEL GATE | ONE WAY | RUBBLE | GRIDLOCK | BURN ROOM |
|---|---|---|---|---|---|---|---|---|---|---|---|
| **1.4** | 3.1 | 2.2 | **-0.6** | **1.9** | 3.2 | 3.8 | 5.1 | 2.5 | 5.3 | 5.2 | 2.3 |

In version 9 MARKET was worth 1.0, RADIO MAST 0.2 and STEEL GATE -1.1.

**Words** on a screen, mean over four campaigns, panel and bars + map, without the folded book: planning 128 + 22 (version 9: 130 + 21), walking 115 + 18 (version 9: 117 + 18). Texts drawn on the map: 18.8 and 15.7 (version 9: 16.9 and 15.4).

## Files
`ground.js` the city and the streets of a raid; `sim.js` the rules; `maps.js` the thinned city (written by `make_maps.js`); `index.html` the page.

- `node check.js`: the tests, four parts at once, the page on a stub DOM at 1000x768 (`check_page.js`); about a minute. `node check.js works` runs one part.
- `node node_api.js moves.json`: play without a browser; `new Game({seed, jump})`, `.help()` lists the moves, `.state()` is what the screen shows.
- `node bal.js campaigns|without|worth|starts|builds|upgrades|combos|pair|crew|choice --deals 60 [--from 121]`: bots (4 processes). `--set '{"HOLD": 4, "COMBO.CRUSH.r": [0, 1, 1, 2]}'` tries other numbers.
- `log.js` notes every move and saves each game to the page's own storage as `games/<id>` (only on the shared page). Read one in words: `node log.js <game.json>`. A log only replays on the rules it was played on: raise `BUILD` with every rule change.
