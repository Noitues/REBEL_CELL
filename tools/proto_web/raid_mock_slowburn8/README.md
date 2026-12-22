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
| BONFIRE | SAPPER | CAR FIRE shuts the corners beside it too |
| LOOSE BARRICADES | GUNNER | move a roadblock three times a round, 4 blocks at most |
| REVOLVING DOOR | GUNNER | JAM holds nobody; for 5 steps it turns back whoever stands there or walks in, 4 blocks |
| PASS IT ON | HACKER | units sent back take along everyone they meet, trucks and commanders too; FALSE ORDERS send them 1 less |
| LONG NIGHT | HACKER | BLACKOUT reaches 6 blocks for 6 steps and drowns out the commander; they lose every fourth step |
| DOUBLE UP | FIXER | once a round, one trap you place is doubled: twice as long, far or slow; JAM also covers the corners beside it |
| LAST MINUTE | FIXER | any number of held pieces while they walk, 1 more roadblock a round; only 2 while you plan; they may go up right in front of a unit |
| TRIPWIRES | any | traps spring by themselves on the first unit they would touch and are set again after 30 steps; you cannot spring them; not offered before raid 1 |

The four classes, who holds the site, the DMZ and the cards are as in version 7.
All numbers are in `LEVERS` in `sim.js` (the raid) and `ground.js` (the streets, the walk, RUBBLE and STEEL GATE).

## Bots
All bots see only what the page shows. Every number is from the levers as they are in the files. Campaigns: seeds 1-60, then fresh ones 61-120. The slower jobs ran on fewer seeds, as noted. In bold: missed.

@@BOTS@@

## Files
`ground.js` the city and the streets of a raid; `sim.js` the rules; `maps.js` the thinned city (written by `make_maps.js`); `index.html` the page.

- `node check.js`: the tests, four parts at once, the page on a stub DOM at 1000x768 (`check_page.js`); about a minute. `node check.js works` runs one part.
- `node node_api.js moves.json`: play without a browser; `new Game({seed, jump})`, `.help()` lists the moves, `.state()` is what the screen shows.
- `node bal.js campaigns|without|worth|starts|builds|upgrades|crew|wires|choice --deals 60 [--from 61]`: bots (4 processes). `--set '{"HOLD": 4}'` tries other numbers.
- `log.js` notes every move and saves each game to the page's own storage as `games/<id>` (only on the shared page). Read one in words: `node log.js <game.json>`. A log only replays on the rules it was played on: raise `BUILD` with every rule change.
