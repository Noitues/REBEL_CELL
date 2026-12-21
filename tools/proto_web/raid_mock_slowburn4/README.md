# Mock S: Slow Burn (version 4, territory)

Your cell holds sites in the real city. The corp comes for one of them along real streets; you burn the evidence while they walk. The site is lost either way:
what counts is what they find, who gets out, and what ground you hold next. Open `index.html`. Version 3 is in `../raid_mock_slowburn3/`.

1. **Territory.** A district is the city blocks nearest to one site. Green with a bright border is yours, hatched is the DMZ (every block that touches yours), dark is the corp's.
   You start with your HQ (never raided) and three sites beside it. Red is for corp units only.
2. **The raid, on one screen.** They start on corp ground and walk the quickest way to your site, 16-24 blocks, drawn in white. 3-7 gates (green posts, white where they come through) cross your border in reach.
   Pieces go on your own ground, and 2 a raid in the DMZ, out of the same supplies.
3. **The stake.** Before the raid: who holds the site, and what you promise. Out whatever happens: no gain. Out if 7 or less is left: 1 upgrade. Out only if all is burned: 2.
   A broken promise loses the operative for the campaign. The mark under the evidence bar shows the promised line. In raid 4 an upgrade is worth 1 HQ instead.
4. **Three rounds** by distance to the site. At each line time stops and you plan; nothing resets. Later units come through another gate and are shown one round ahead.
5. **Supplies.** 2 roadblocks and 2 traps a round, 3 of each in hand at most. What you do not place is your reserve: one roadblock and one trap a round can go up while they walk, 2 blocks ahead of every unit.
6. **RUN** goes on until there is something to decide. Click a trap, a bridge (RAISE) or a street under an overpass (DROP). One card a raid from raid 2.
7. **The end.** One unit at the site ends the raid. Every 2 evidence left cost the HQ 1, 7 at most. The HQ has 30 for the campaign.
   The site's blocks change hands and all that stands there or in the DMZ is lost; what stands on ground you keep is there next raid.
8. **Between raids** the map shows where they come next, then you choose 1 of 3 netruns: its blocks and its upgrade are yours. The netrun is not played; it costs 0-3 HQ by the seed.

| Trap | What it does | II |
|---|---|---|
| JAM | holds everyone on its corner for 2 steps and lets nobody in | covers the corners beside it too |
| FOAM | holds everyone on its corner and the corners beside it for 3 | the next to walk in are held too |
| FALSE ORDERS | everyone on its corner walks back 3 blocks | 6 blocks, even if they hear the commander |
| CAR FIRE | shuts its corner for 3 | sends those beside it 4 back |
| BLACKOUT | two blocks round: half speed for 3, and the scout finds nothing | 4 steps, and the scout finds nothing there for the rest of the raid |

| Unit | Trick |
|---|---|
| SCOUT | stops at a trap to cut it: spring it within 3 steps or it is gone |
| TROOPER | none |
| RAM TRUCK | smashes a roadblock open for all in 2 steps; no alleys; never walks back; FOAM holds it twice as long |
| BIKE | 2 blocks a step; JAM and FOAM hold it twice as long |
| COMMANDER | while it walks free, units within 3 blocks of it shake off any hold after 1 step and never walk back |

**Operatives:** WELDER (1 more roadblock each round), DRIVER (1 more roadblock; moves two a round while they walk), TINKER (a sprung trap is ready again, once a round),
SCAVENGER (1 more of each piece, 1 more in the DMZ). **Gear:** CROWD CONTROL, LONE TARGET, CHAIN REACTION, DEAD END, FURNACE. You carry 5 upgrades; a sixth replaces one.

**Evidence** = 21, 29, 33, 34 by raid, plus the blocks they walk before your border. So every block of your own on their way burns for free. That is one of the two ways ground matters;
the other is that a longer border has more gates. The numbers are in `LEVERS` in `sim.js` (the raid) and `ground.js` (the map).

## Files
`ground.js` the city, its blocks, whose ground it is and the streets of a raid; `sim.js` the rules; `maps.js` the thinned city (written by `node make_maps.js [city.json] [city_A2.json]`); `index.html` the page.

- `node check.js`: the tests, with the page on a stub DOM at 1000x768 (`check_page.js`); about 45 seconds.
- `node node_api.js moves.json`: play without a browser; `new Game({seed, jump})`, `.help()` lists the moves, `.state()` is what the screen shows.
- `node bal.js campaigns|styles|stack|blocks|builds|ground|crew|upgrades --deals 60`: bots, each target met or missed (under a minute each, 4 processes). `--set '{"HOLD": 4}'` tries other numbers.
- `log.js` notes every move and saves each game to the page's own storage as `games/<id>` (only on the shared page). Read one in words: `node log.js <game.json>`.
  A log only replays on the rules it was played on: raise `BUILD` with every rule change.
