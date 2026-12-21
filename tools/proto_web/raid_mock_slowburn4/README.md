# Mock S: Slow Burn (version 3)

They drive one long run through the real city to your site, and everything you do to the column stays done while the evidence burns. Open `index.html`.
Version 2 is in `../raid_mock_slowburn/`.

1. **One run.** One step = every unit walks one block = 1 evidence burned. Streets, site, entry, joins and street works come from the campaign number.
   The quickest way is 32-38 blocks and is drawn.
2. **Three rounds** of about 12 blocks, split by the distance to the site (green bars across the streets). They only frame the camera and bring supplies.
   When the first unit crosses a round line, time stops and you plan. Nothing resets: units, gaps, holds, roadblocks, traps and spent tricks stay.
3. **Plan.** Every planning brings 3 roadblocks and 3 traps; what you keep you still have later. Place them anywhere at least 2 blocks ahead of every unit
   (by blocks to the site), also in a later round. Drag the map or click the inset to look ahead.
4. **Raid.** RUN goes on until there is something to decide and says what. Click a trap, a bridge (RAISE) or a street under an overpass (DROP). STEP is one step.
5. **The end.** One unit at the site ends the raid. Every 2 evidence left cost the HQ 1, 10 at most. The HQ has 30 for the whole campaign; netruns between raids cost it 0-3.
   Burn everything first and the raid costs nothing, and the crew packs the pick prizes still to come for free.

| Trap | What it does | II |
|---|---|---|
| JAM | holds everyone on its corner for 2 steps and lets nobody in | covers the corners beside it too |
| FOAM | holds everyone on its corner and the corners beside it for 3 | the next to walk in are held too |
| FALSE ORDERS | everyone on its corner walks back 3 blocks | 5 blocks, even if they hear the commander |
| CAR FIRE | shuts its corner for 3 | sends those beside it 3 back |
| BLACKOUT | two blocks round: half speed for 3, and the scout finds nothing | 5 steps, and the scout finds nothing there for the rest of the raid |

| Unit | Trick |
|---|---|
| SCOUT | stops at a trap to cut it: spring it within 3 steps or it is gone |
| TROOPER | none |
| RAM TRUCK | smashes a roadblock open for all in 2 steps; no alleys; never walks back; FOAM holds it twice as long |
| BIKE | comes last, 2 blocks a step; JAM and FOAM hold it twice as long |
| COMMANDER | while it walks free, units within 3 blocks of it shake off any hold after 1 step and never walk back |

- **Later units** wait in a side street by a round line and join there, never ahead of the leading unit. The map shows where and who from the start.
- **Streets.** Each bridge can be raised once a raid (2 steps). One container a raid: it shuts a street under an overpass and takes out the first unit about to walk it.
- **Prizes.** Within 5 blocks of a round line or the site, click a prize to pack it. Nothing burns meanwhile; the price stands on it.
- **Loans and cards** start with raid 2: one loan at each planning, one card a raid.

## Four raids
Evidence = the length of the way + 8, 9, 14, 24 (LOUD adds 4 and one more pick). Nothing about a raid depends on what you bring.
After a raid you pick 1 of 3, and 1 of 3 more for LOUD and each pick prize: one better trap (II), one crew, one gear, at random from the seed. You carry 5; a sixth replaces one you choose.
**Crew:** WELDER (4 roadblocks), DRIVER (move a roadblock while they walk, 2 blocks ahead of them), TINKER (a sprung trap is ready again), PACKER (packs twice as fast).
**Gear:** CROWD CONTROL, LONE TARGET, CHAIN REACTION, DEAD END, FURNACE. All numbers are in `LEVERS` in `sim.js`.

## Files
`sim.js` rules, `maps.js` the whole city (written by `node make_maps.js [city.json] [city_A2.json]`), `index.html` the page.

- `node check.js`: the tests, with the page on a stub DOM (`check_page.js`); about 20 seconds.
- `node node_api.js moves.json`: play without a browser; `new Game({seed, jump})` or `new Game({seed, raid: 4, power: ['TINKER']})`.
- `node bal.js campaigns|builds|recipe|driver --deals 60`: bots, each target met or missed (under a minute, 4 processes). `--set '{"LOUD": 6}'` tries other numbers.

## Game log
`log.js` notes every move, also refused ones, with the seconds since the start, and saves each game to the page's own storage as `games/<id>` (only on the shared page;
opened from disk it says "off here"). Read a stored game in words: `node log.js <game.json>`. A log only replays on the rules it was played on (`BUILD` in log.js: raise it with every rule change).
