# Mock S: Slow Burn (version 5, normal and hard raids)

Your cell holds sites in the real city. The corp comes for one of them along real streets; you burn the evidence while they walk. The site is lost either way:
what counts is how much they find. Open `index.html`. Version 4 is in `../raid_mock_slowburn4/`.

1. **Territory.** A district is the city blocks nearest to one site. Green with a bright border is yours, hatched is the DMZ (every block that touches yours, and sites you left clean), dark is the corp's.
   You start with your HQ (never raided) and three sites beside it. Red is for corp units only.
2. **The raid, on one screen.** They start on corp ground and walk the quickest way to your site, 16-24 blocks, drawn in white. 3-7 gates (green posts, white where they come through) cross your border in reach.
   Pieces go on your own ground, and 2 a raid in the DMZ. Streets and corners where a piece may go now are lit, brightest near their way.
3. **The crew.** You start with three operatives (room for four). They bring the traps, and that is the stock for the whole raid. From raid 2 on you choose one thing before a raid: who holds the site.
4. **Three rounds** by distance to the site. At each line time stops, you get 2 roadblocks (3 in hand at most) and plan; nothing resets. Later units come through another gate and are shown one round ahead.
   What you do not place is your reserve: one roadblock and one trap a round can go up while they walk. Pieces go at least 2 blocks of walking from every unit.
5. **RUN** goes on until there is something to decide: a group or a special in a trap or about to leave it, three or more about to walk into a corner or street you could shut, a held roadblock that would now cost them 3 blocks.
   Click a trap, a bridge (RAISE) or a street under an overpass (DROP). One card a raid from raid 2. When nobody can be there in time any more, the rest plays by itself.
6. **The evidence bar** shows what they would find now and what each part of it costs. Every 2 left cost the HQ 1, 5 at most (NORMAL) or 6 (HARD). The HQ has 30 for the campaign.

| Left when they are in | NORMAL raid | HARD raid |
|---|---|---|
| nothing | 1 upgrade | 2 upgrades and 2 HQ |
| up to a quarter | HQ only | HQ, but still 1 upgrade |
| more than a quarter | also: the next netrun costs 1 HQ more | also: your newest upgrade is lost (none: 1 HQ more) |
| more than half | also: one more unit next raid | also: whoever held the site is lost |

After raid 4 an upgrade is worth 1 HQ, and the marks cost 1 HQ each.

7. **The site** is lost with all that stands there. Burned clean, its blocks stay contested: the next netrun beside them brings them back on top of its own. What stands on ground you keep is there next raid.
8. **Between raids** the map shows which site they come for and an arrow where they start, then you choose 1 of 3 netruns. Point at one: their way with that ground added, green where it is yours.
   Each says its blocks, its upgrade or recruit, how many of your blocks are on their way, and whether it draws a NORMAL or a HARD raid. The biggest is always HARD. The netrun is not played; it costs 0-3 HQ, the same whichever you take.

| Class | Brings | Holding the site |
|---|---|---|
| SAPPER | FOAM, CAR FIRE, 1 roadblock | 1 more roadblock each round |
| GUNNER | 2 JAM | moves a roadblock once a round while they walk |
| HACKER | FALSE ORDERS, BLACKOUT | 1 more FALSE ORDERS, 1 more piece in the DMZ |
| FIXER | 1 more of a trap the others bring | once a round, a sprung trap is ready again |

| Trap | What it does | II |
|---|---|---|
| JAM | holds everyone on its corner for 2 steps and lets nobody in | covers the corners beside it too |
| FOAM | holds everyone on its corner and the corners beside it for 3 | the next to walk in are held too |
| FALSE ORDERS | everyone on its corner walks back 3 blocks | 6 blocks, even if they hear the commander |
| CAR FIRE | shuts its corner for 3 | sends those beside it 4 back |
| BLACKOUT | two blocks round: half speed for 3, and the scout finds nothing | 5 steps, and the scout finds nothing there for the rest of the raid |

| Unit | Trick |
|---|---|
| SCOUT | stops at a trap to cut it: spring it within 3 steps or it is gone |
| TROOPER | none |
| RAM TRUCK | smashes a roadblock open for all in 2 steps; no alleys; never walks back; FOAM holds it twice as long |
| BIKE | 2 blocks a step; JAM and FOAM hold it twice as long |
| COMMANDER | while it walks free, units within 3 blocks of it shake off any hold after 1 step and never walk back |

**Gear:** CROWD CONTROL, LONE TARGET, CHAIN REACTION, DEAD END, FURNACE. You carry 5 upgrades; a sixth replaces one. None is offered that nobody in the crew can use.

**Evidence** by raid is `EVIDENCE` (a HARD raid adds `HARD_EVIDENCE`) plus 2 (`PER_CORP`) for every block they walk before your border, so each block of your own on their way is 2 less to burn. The numbers are in `LEVERS` in `sim.js` (the raid) and `ground.js` (the map).

## Files
`ground.js` the city, its blocks, whose ground it is and the streets of a raid; `sim.js` the rules; `maps.js` the thinned city (written by `node make_maps.js [city.json] [city_A2.json]`); `index.html` the page.

- `node check.js`: the tests, with the page on a stub DOM at 1000x768 (`check_page.js`); about 45 seconds.
- `node node_api.js moves.json`: play without a browser; `new Game({seed, jump})`, `.help()` lists the moves, `.state()` is what the screen shows.
- `node bal.js campaigns|choice|loss|blocks|ground|builds|crew|stack|styles|pairs|upgrades --deals 60 [--from 61]`: bots, each target met or missed (4 processes). `--set '{"HOLD": 4}'` tries other numbers.
- `log.js` notes every move and saves each game to the page's own storage as `games/<id>` (only on the shared page). Read one in words: `node log.js <game.json>`.
  A log only replays on the rules it was played on: raise `BUILD` with every rule change.
