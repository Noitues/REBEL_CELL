# Mock S: Slow Burn

They are coming and you can't stop them. Make every block cost them time while the evidence burns. Open `index.html`.

1. **Steps.** One step = every unit walks one block = 1 evidence burned. All of it burned: you win. Else they reach the third exit, and what is left hits your HQ.
2. **Three stages**, three windows of the real city. A stage ends when the first unit reaches its exit. A unit that is out stays out.
3. **Plan.** Click a street to block it (3). Click a corner to set a trap (4 of the 6 you are dealt). They always take the quickest way; it is drawn.
4. **Raid.** STEP, or RUN until something is in reach. Between steps, click a trap to spring it.
5. **The heart.** A trap buys only as much time as the first unit it misses.
6. **Shut** means nobody walks in. They wait or go round, whichever is quicker.

| Trap | What it does |
|---|---|
| JAM | holds everyone on its corner for 2 steps and shuts it |
| FOAM | holds everyone on its corner and the corners beside it for 3 |
| FALSE ORDERS | everyone on its corner walks back 3 blocks |
| CAR FIRE | shuts its corner for 4 |
| BLACKOUT | two blocks round: half speed for 4, and the scout finds nothing |

- **Streets.** A bridge can be raised once (shut 3 steps). One container can be dropped from the motorway: it shuts the street and takes out the first unit
  about to walk it. A trap in the tunnel covers all of it; a trap on the plaza only its own corner.
- **Scout** stops at a trap to cut it: spring it within 3 steps or it is gone. **Ram truck** smashes a roadblock in 2 steps, then the way is open to all;
  no alleys. **Commander**: units within 2 blocks are held 1 step less. **Trooper**: no tricks.
- **Loot.** Within 5 blocks of the exit, click a prize to pack it (3 or 5 steps). Nothing burns meanwhile.
- **Between stages.** Take one unsprung trap along. The trap you sprang most works half as long next time. Borrow one of three bonuses for more evidence.
- **Sacrifice.** Once a stage, destroy a card from your deck for one big effect. It is gone for the campaign.

Files: `sim.js` rules, `maps.js` written by `make_maps.js` from the exported city, `bal.js` bots, `check.js` tests, `node_api.js` play without a browser.
