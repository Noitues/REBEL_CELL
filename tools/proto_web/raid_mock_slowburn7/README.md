# Mock S: Slow Burn (version 7, Heat, corp starting sites, streets that remember)

Corp squads leave their nearest site and push into your territory to reach one of yours. You hold them in streets you have been rebuilding all campaign while the evidence burns.
Open `index.html`. Version 6 is in `../raid_mock_slowburn6/`.

1. **Heat.** Four raids, at Heat 25, 50, 75 and 100. A failed one costs 10, 30, 60 and 100% of the HQ's health. The strip at the top right shows all four from the start. HQ at 0% ends the campaign. The raid at Heat 100 is always HARD. Live through it and one netrun is left: win it, or Heat 100 comes again.
2. **Where they come from.** The first group starts at a real corp site, one of the three nearest in reach, in red on both maps, 12-18 blocks from the site they want. Take that site with your netrun and they start from the next one: the map shows it before you choose. Later groups join at another gate, shown one round ahead.
3. **Rounds.** A round begins when the first unit reaches its line, or when the countdown at the gate runs out, whichever comes first.
4. **Lasting works.** After each raid you leave one work on ground you keep, one of three kinds offered. It is there in every raid after that. A work goes with its ground. No work can shut them out for good.
5. **RUN** goes on until there is something to decide. **Too late:** when nobody can be there in time they run in, nothing to click.
6. **By hand** pays: catch 4 or more at once and the trap stays set for one more use.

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
| FREIGHT YARD | 2 more containers each round, and a crane over 3 streets on their way |
| HARBOR | a boat takes 2 evidence away each time a new group comes; bridges can be raised every round |
| MARKET | a free roadblock each round, thrown up right at them; whoever stands beside it is held 3 steps |
| POWER STATION | twice a round, a sprung trap is ready again |
| GARAGE | 1 more roadblock each round, 1 may move while they walk, a truck needs 2 steps longer for any |
| RADIO MAST | 2 more traps each round for the DMZ; traps there never count |

| Lasting work | What it does |
|---|---|
| DEAD END | a street inside your ground and the nearest beside it are gone |
| STEEL GATE | a street over your border and the one nearest to it stay shut; a truck opens it in 6 steps |
| ONE WAY | up to 4 streets in a row cannot be walked in one direction |
| RUBBLE | every street at a corner takes 3 steps longer |
| RIGGED CORNER | a trap of your choice stands there anew every round, good for two uses |
| BURN ROOM | a site you hold burns 1 more in each of the last 3 steps before they are in |

| Upgrade (4 at most, the first before raid 1) | Class | Rule it changes |
|---|---|---|
| STICKY | SAPPER | held units also hold whoever walks into them; FOAM holds 1 less |
| BONFIRE | SAPPER | CAR FIRE shuts the corners beside it too |
| LOOSE BARRICADES | GUNNER | move a roadblock three times a round, 4 blocks at most; 1 fewer each round |
| REVOLVING DOOR | GUNNER | JAM holds nobody; for 5 steps it turns back whoever walks in, 4 blocks |
| PASS IT ON | HACKER | units sent back take along everyone they meet; FALSE ORDERS send them 1 less |
| LONG NIGHT | HACKER | BLACKOUT reaches 6 blocks for 6 steps and drowns out the commander; they lose every fourth step |
| DOUBLE UP | FIXER | two different traps on one corner, sprung together |
| LAST MINUTE | FIXER | any number of held pieces while they walk, 1 more roadblock a round; only 2 while you plan |

The four classes, who holds the site, the DMZ, the cards and the switch BY HAND or BY THEMSELVES are as in version 6.
All numbers are in `LEVERS` in `sim.js` (the raid) and `ground.js` (the streets, the walk, RUBBLE and STEEL GATE).

## Bots
All bots see only what the page shows. Every number is from the levers as they are in the files. Campaigns: seeds 1-60, then fresh ones 61-120. The slower jobs ran on fewer seeds, as noted. In bold: missed.

| Target | First seeds | Fresh seeds |
|---|---|---|
| placing nothing is dead by raid 3 (100%) | 100% | **98.3%** |
| plain bot lives through Heat 100 (5-25%) | **0%** | **0%** |
| careful bot lives through Heat 100 (45-65%) | 46.7% | 50.0% |
| careful bot comes to raid 4 with 60% health or more (70% or more) | 90.0% | 88.3% |
| careful bot at full health still dies at Heat 100 (25% or more) | 30.0% | 30.0% |
| careful without sites / works / upgrades, points less (12 or more) | 43 / 22 / 15 | 58 / 29 / 21 (24 seeds) |
| ... without all three (35 or more) | 47 | 58 (24 seeds) |
| taking the site they start from is the best netrun (20-60%) | 28.7% | 25.5% (20 seeds) |
| NORMAL clean, careful (50-75%) | 65.8% | 71.9% |
| HARD clean, as often as NORMAL (0.4-0.7) | **0.35** | 0.41 |
| HARD raids that take an operative, careful (5-20%) | **30.8%** | **25.4%** |
| round 3 begins (90% or more); too late in round 1 (under 5%) | 100%; 0 | 100%; 0 |
| things sprung in round 3 against round 1 (half or more) | 2.1 times | 2.2 times |
| most common upgrade in the best builds (60% or less); rarest (10% or more), 24 seeds each | **61.1%**; 37.8% | **64.3%**; 29.2% |
| stops a raid (8-16); nothing worth doing (20% or less) | **16.2**; 6.0% | **16.1**; 7.1% |
| truck, bike or commander under a ready container unnamed (under 5%); false reports | 0.9%; 0 | 0.3%; 0 |
| by themselves loses more steps on the bar a campaign than by hand (about one), 24 seeds | **0.3 fewer** (with a trap ready again after 10 steps instead of 5: 1.3 fewer) | not run |
| units on the screen at once (about 10) | **13 at most** | **13 at most** |

**Worth of a site or a work** in the raids of Heat 75 and 100, evidence (2 or more, none over twice the average), seeds 1-16, 32 raids each, so give or take about 1.5. Not run on fresh seeds.

| FREIGHT | HARBOR | MARKET | POWER | GARAGE | RADIO | DEAD END | STEEL GATE | ONE WAY | RUBBLE | RIGGED | BURN ROOM |
|---|---|---|---|---|---|---|---|---|---|---|---|
| **1.2** | 4.0 | 5.8 | 5.7 | 9.3 | 2.8 | 3.3 | **0.9** | 4.1 | 3.5 | **1.3** | 3.2 |

Why some are missed: half the careful campaigns must end at Heat 100, which is always HARD, so about half of those raids fall under 66% and take an operative; that alone puts the operative figure above 20% and pulls HARD clean down. The plain bot keeps about 30% health to Heat 100 and burns 40% there. By themselves does as well as by hand or better for the careful bot; a longer wait before a trap is ready again did not change that, and the cause is not found.

## Files
`ground.js` the city and the streets of a raid; `sim.js` the rules; `maps.js` the thinned city (written by `make_maps.js`); `index.html` the page.

- `node check.js`: the tests, four parts at once, the page on a stub DOM at 1000x768 (`check_page.js`); about 35 seconds. `node check.js works` runs one part.
- `node node_api.js moves.json`: play without a browser; `new Game({seed, jump, auto})`, `.help()` lists the moves, `.state()` is what the screen shows.
- `node bal.js campaigns|without|worth|starts|builds|upgrades|crew|auto|choice --deals 60 [--from 61]`: bots (4 processes). `--set '{"HOLD": 4}'` tries other numbers.
- `log.js` notes every move and saves each game to the page's own storage as `games/<id>` (only on the shared page). Read one in words: `node log.js <game.json>`. A log only replays on the rules it was played on: raise `BUILD` with every rule change.
