# Mock S: Slow Burn (version 2)

They are coming and you can't stop them. Make every block cost them time while the evidence burns. Open `index.html`.

1. **Steps.** One step = every unit walks one block = 1 evidence burned. All of it burned: you win. Else they reach the third exit, and what is left hits your HQ.
2. **Three stages**, each a piece of the real city with new streets every raid: which piece, which way round, where they come in, the exit and the street
   works come from the campaign number. A stage ends when the first unit reaches its exit. A unit that is out stays out.
3. **Plan.** Click a street to block it (3). Click a corner to set a trap (3 of the 6 you are dealt). They always take the quickest way; it is drawn.
4. **Raid.** RUN walks on until something is worth a look and says what. Click a trap to spring it. STEP is one step.
5. **The heart.** A trap buys only as much time as the first unit it misses.

| Trap | What it does | II |
|---|---|---|
| JAM | holds everyone on its corner for 3 steps and lets nobody in | covers the corners beside it too |
| FOAM | holds everyone on its corner and the corners beside it for 4 | the next to walk in are held too |
| FALSE ORDERS | everyone on its corner walks back 3 blocks | 5 blocks, even if they hear the commander |
| CAR FIRE | shuts its corner for 3 | sends those beside it 3 back |
| BLACKOUT | two blocks round: half speed for 4, and the scout finds nothing | 6 steps, and the scout finds nothing there all stage |

| Unit | Trick |
|---|---|
| SCOUT | stops at a trap to cut it: spring it within 3 steps or it is gone |
| TROOPER | none |
| RAM TRUCK | smashes a roadblock open for all in 2 steps; no alleys; never walks back; FOAM holds it twice as long |
| BIKE | comes last, 2 blocks a step; JAM and FOAM hold it twice as long |
| COMMANDER | while it walks free, units within 3 blocks of it shake off any hold after 1 step and never walk back; free again when your hold ends |

- **Streets.** Each bridge can be raised once (shut 2 steps). One container can be dropped from the motorway: it shuts the street and takes out the first
  unit about to walk it. A trap in the tunnel covers all of it.
- **Loot.** Within 5 blocks of the exit, click a prize to pack it (3 or 5 steps). Nothing burns meanwhile. A trap prize is for the next stage; the other is one more pick.
- **Between stages.** Take one unsprung trap along. Borrow one of three bonuses for more evidence.
- **Cards.** Once a raid you can burn a card for one big effect. It is gone for the campaign.

## Four raids
Raid 1 brings the truck or the bike from stage 2; raid 2 both, the second from stage 2; raid 3 the commander too; raid 4 all three and a second of one of them.
Evidence rises a little each raid (61, 62, 64, 65; LOUD adds 8 and one more pick). Neither depends on what you bring.
After a raid you pick 1 of 3, and 1 of 3 more for LOUD and for each prize: one better trap (II), one crew, one gear.
**Crew:** WELDER (4 roadblocks), DRIVER (move a roadblock in the raid), TINKER (a sprung trap is ready again), PACKER (packs twice as fast).
**Gear:** CROWD CONTROL, LONE TARGET, CHAIN REACTION, DEAD END, FURNACE. All numbers are in `LEVERS` in `sim.js`.

## Files
`sim.js` rules, `maps.js` written by `make_maps.js` from the exported city, `index.html` the page.

- `node check.js`: the tests (about a minute).
- `node node_api.js moves.json`: play without a browser; `new Game({seed, jump})` or `new Game({seed, raid: 4, power: ['TINKER']})`.
- `node bal.js --raid 4 --build chain --bots look --from 1 --deals 60`: bots, with each check of the spec met or missed. Builds: none, picks, crowd, loner,
  chain, deadend, furnace, or picks joined by `+`. `--set '{"LOUD": 6}'` tries other numbers.
