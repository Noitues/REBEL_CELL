# Mock S: Slow Burn (version 6, sites with an ability, upgrades that change a rule)

The corp's column pushes into your territory to reach one of your sites. You slow it with what your crew and your other sites give you while the evidence burns. The site is lost either way: what counts is how much they find.
Open `index.html`. Version 5 is in `../raid_mock_slowburn5/`.

1. **Territory.** Green with a bright border is yours, hatched is the DMZ, dark is the corp's. You start with your HQ (never raided) and three sites. Red is for corp units only.
2. **The raid, on one screen.** They walk the quickest way to your site, 16-24 blocks, drawn in white. 3-5 gates in reach, about 9 units at most. Pieces go on your own ground, and 2 a raid in the DMZ.
   Point at a street while you plan: their changed way shows in blue. Point at FALSE ORDERS: the streets they would walk back show in purple.
3. **The crew.** Three operatives (room for four) bring the traps for the whole raid. From raid 2 on you choose who holds the site.
4. **Three rounds.** At each line time stops, you get 2 roadblocks (3 in hand at most) and plan. What you do not place is your reserve: one roadblock and one trap a round can go up while they walk, at least 2 blocks from every unit.
5. **RUN** goes on until there is something to decide. It always names a truck, bike or commander about to walk under a ready container, and a shut corner about to open with two or more waiting. One card a raid from raid 2.
6. **Too late.** The moment nobody can be there in time the raid is over: they run to the site in about 2 seconds, nothing to click.
7. **Raid 1 teaches the trick** one line at a time: shut the corner ahead, they pile up behind it, send them all back; a roadblock held back shuts the last way in.

| Burned | NORMAL raid | HARD raid |
|---|---|---|
| under 66% | 8 HQ | 12 HQ, and whoever held the site is lost |
| 66% | 6 | 9, and your newest upgrade |
| 75% | 4 | 6 |
| 83% | 2 | 4 |
| 92% | 1 | 2, still pays 1 upgrade |
| all | 0, pays 1 upgrade | 0, pays 2 upgrades and 2 HQ |

The HQ has 34 for the campaign; 0 ends it. After raid 4 an upgrade is worth 1 HQ.

**Stay behind.** When they stand at the site, something is left and the holder is not lost anyway, there is one question: leave now, or stay and burn 6 more and be lost for good. Both results are shown. Staying only lowers the loss: it never pays an upgrade or HQ.
It is asked only when it would change the band, and after the last raid only when it saves the HQ.

| Site you hold | What it brings to every raid (two of a kind: twice) |
|---|---|
| FREIGHT YARD | one more container |
| HARBOR | a raised bridge stays up twice as long |
| MARKET | one roadblock in it costs nothing |
| POWER STATION | once a raid, a sprung trap is ready again |
| GARAGE | one more roadblock in round 1 |
| RADIO MAST | one more trap, only for the DMZ |

The map says what you lose with the site they come for. A netrun card says blocks and kind, upgrade or recruit, NORMAL or HARD, your blocks on their way, and when the kind can do nothing next time.

| Upgrade (4 at most) | Rule it changes |
|---|---|
| DOUBLE UP | two different traps on one corner, sprung together |
| LONG NIGHT | BLACKOUT reaches 6 blocks for 6 steps; they lose only every fourth step |
| BOOBY TRAP | a trap the scout starts to cut springs by itself |
| BURNING BLOCKS | a truck that smashes a roadblock is held 4; no roadblock outlasts the raid |
| REVOLVING DOOR | JAM holds nobody; for 5 steps it turns back whoever walks in, 4 blocks |
| PASS IT ON | units sent back take along everyone they meet; FALSE ORDERS send them 1 less |
| STICKY | held units also hold whoever walks into them; FOAM holds 1 less |
| LOOSE BARRICADES | move a roadblock three times a round while they walk; 1 fewer each round |
| FALSE CHAIN OF COMMAND | a held commander holds everyone in his voice; a free one is heard 1 further |
| NO MAN'S LAND | any number of pieces in the DMZ, traps there last 1 longer; none next to the site |
| LAST MINUTE | any number of held pieces while they walk, 1 more roadblock a round; only 2 while you plan |
| CRANE | every round the container is lifted and can drop again; only the first drop takes somebody out |

| Class | Brings | Holding the site |
|---|---|---|
| SAPPER | FOAM, CAR FIRE, 1 roadblock | 1 more roadblock each round |
| GUNNER | 2 JAM | moves a roadblock once a round while they walk |
| HACKER | FALSE ORDERS, BLACKOUT | 1 more FALSE ORDERS, 1 more piece in the DMZ |
| FIXER | 1 more of a trap the others bring | once a round, a sprung trap is ready again |

**TRAPS: BY HAND or BY THEMSELVES** is chosen before the first move of a campaign and kept in the game log. By themselves, a trap springs when somebody walks in and is ready again after 5 steps; container, bridges, held pieces and cards stay yours.

All numbers are in `LEVERS` in `sim.js` (the raid) and `ground.js` (the streets).

## Bots
Seeds 1-60, then fresh ones 61-120 with the same numbers. All bots see only what the page shows. In bold: missed.

| Target | 1-60 | 61-120 |
|---|---|---|
| placing nothing loses the campaign (95% or more) | 98.3% | 100% |
| plain bot loses it (25-60%) | 56.7% | 38.3% |
| careful bot: HQ lost (6-12); campaign lost (5% or less) | 7.0; 1.7% | 7.0; 0% |
| NORMAL clean, careful (50-75%) | 68.8% | 69.8% |
| HARD clean, as often as NORMAL (0.4-0.6), or times the HQ (1.7-2.4) | **0.67, 3.4** | 0.50, 3.3 |
| always HARD against always NORMAL (4 HQ apart or less) | **4.3** | 2.0 |
| ... HARD ahead in upgrades and blocks | 1.3, 13 | 1.1, 11 |
| HARD raids that take an operative, careful (3-15%) | 14.7% | 8.8% |
| staying behind with 5 HQ: campaign held more often | **-2.0%** | 2.1% |
| staying behind with 24 HQ: does not pay | -0.6 HQ | **+1.2 HQ** |
| every kind of site saves something | yes | yes |
| the best one (FREIGHT YARD or POWER STATION), HQ a campaign (3 or less) | 2.4 | **4.2** |
| netruns by kind against by blocks alone: better / worse | 49% / 27% | 35% / 32% |
| most common upgrade in the best builds (60% or less); rarest (10% or more) | 50%; 24% | 52%; 22% |
| third best build behind the best (3 HQ or less) | 0.4 | 0.8 |
| stops a raid (8-16); nothing worth doing (20% or less) | 12.7; 4.2% | 12.0; 3.5% |
| truck, bike or commander under a ready container unnamed (under 5%); false reports | 0; 0 | 0; 0 |
| rarest class in the best crew of three (15% or more); FIXER best holder (50% or less) | 42%; 36% | 43%; 37% |
| by themselves against by hand, careful (3 HQ or less) | -0.2 | -1.8 |

**Builds** in a HARD raid 4 (seeds 1-60): glue 8.5 HQ, sendback 8.1, maze 8.2, night 9.1, ambush 9.7, none 9.6. Ambush places twice as many traps while they walk and springs nearly all in round 1; maze and ambush use the DMZ; sendback springs least; glue leans on FOAM, night on BLACKOUT.

**Good moments let go by hand** (a trap that would have bought 3 steps or more), a raid of the plain bot: 0.64 and 0.67, most of them FOAM, JAM and FALSE ORDERS; RUN had not named 0.14 of them (CAR FIRE 0.05, container 0.04, JAM 0.03). The careful bot: 0.04, not named 0.02.

## Files
`ground.js` the city and the streets of a raid; `sim.js` the rules; `maps.js` the thinned city (written by `make_maps.js`); `index.html` the page.

- `node check.js`: the tests, four parts at once, the page on a stub DOM at 1000x768 (`check_page.js`); about 40 seconds. `node check.js traps` runs one part.
- `node node_api.js moves.json`: play without a browser; `new Game({seed, jump, auto})`, `.help()` lists the moves, `.state()` is what the screen shows.
- `node bal.js campaigns|choice|stay|sites|kinds|builds|upgrades|crew|auto --deals 60 [--from 61]`: bots (4 processes). `--set '{"HOLD": 4}'` tries other numbers.
- `log.js` notes every move and saves each game to the page's own storage as `games/<id>` (only on the shared page). Read one in words: `node log.js <game.json>`. A log only replays on the rules it was played on: raise `BUILD` with every rule change.
