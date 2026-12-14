# Raid Mock M: Concentric Wheels

Open `index.html` in a browser (no server). Check: `node check.js` (exit 0 = pass). Balance: `node bal.js [deals=12] [--lev KEY=VALUE ...]` (about 1 to 3 minutes for 12 deals; run it in the background). All tuning numbers are `LEVERS` at the top of `rings_sim.js`.

1. **Setup:** pick a type (ATTACK / DEFEND / STATUS / HEAL), click rooftops to place the installations (8 = the sum of the four operative levels), then Start. They never move afterwards.
2. **Each of the 4 pauses:** the four operative rings and the corp core ring spin (seeded, shown before you act) and swap which type each ring sits on. The gold needle line reads one wedge per ring (the five big cards on the right: four type effects plus the corp gain). An installation carries the wedge of the ring sitting on its type.
3. **Nudges** (Left / Right keys or the buttons) turn all rings and the core one slot together, so you choose which radial line to read: 2 per pause, +1 for each AIM wedge on a line you land on. Once per pause you may change one installation's type. Space = Run, U = undo.
4. **Win three ways:** HOLD (the scrub finishes before anyone arrives), ROUT (stall drains the corp will to 0), BURN THE UPLINK (installations whose zone touches the command van destroy it). Otherwise the first arrival costs the unscrubbed evidence. Core gains (REINFORCE, ARMOR, HACK, RUSH, SIGHT) are the corp's answer to the line you pick.
5. After the raid, draft (take 1 of 3 cards or remove one; a ring repeats its deck over 12 slots, so thin decks repeat their best cards) and "Raid again" on the same deal.

Balance (12 deals, `node bal.js 12`, levers SQUAD_SIZE 4, SCRUB_N 6.4, WILL 330, UPLINK_HP 132): random 0% wins; greedy 17% (ROUT 1, UPLINK 1); smart 100% (HOLD 3, ROUT 6, UPLINK 3); best vs worst nudge changes the outcome in 88% of pauses. Open: the smart bot (a sim oracle) still wins every deal (target 50-80%); the random, path-share and nudge targets are met.
