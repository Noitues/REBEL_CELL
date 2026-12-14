# Raid Mock K: Operative Wheels

Open `index.html` in a browser (no server needed). Check without a browser: `node check.js [--log]`. Balance table: `node bal.js [deals] [bestTries]` (about 1 minute at 12 / 4). All tuning numbers are the LEVERS at the top of `wheels_sim.js`.

1. Each operative's wheel is its deck, one wedge per card, drawn as a pie of card names (family sets the effect, class the color and type, rarity the strength 1 / 2 / 3). At each of the 3 pauses all four wheels spin by themselves (seeded) and the landed wedge is outlined in gold before you act.
2. Click an operative (or its wheel), then a block rooftop on the board: it acts on the 4 streets around that block with its landed wedge. Space = Run, U = undo a placement. The red CORP ETA marker shows what the current placement loses.
3. Everything stalls: pins, slows, traps, rubble, jams; nobody dies except to a rare HAYWIRE. Operatives that cover one street combine wedges into named combos (MARK x2, JAM + FOLLOW-UP, VIRUS + HOT, AIM + JAM, DELAY + BLAST), shown on the street and in the log.
4. After the raid, the draft: 2 actions, each one "take 1 of 3 offered cards into that wheel" or "remove one card" (thinning makes good wedges land more often). Then "Raid again" plays the same deal on the changed wheels.
5. The site always falls; the cell scrubs evidence on its own (1 per 8 ticks). Score = unscrubbed evidence when the first corp unit arrives (10 = worst, 0 = held).

Balance (`node bal.js 12 4`, evidence lost of 10): random 6.33, greedy 6.33, smart 2.58, best found 2.08 (reaches 0 in 2 of 12 deals); smart on starter decks 2.58 vs drafted decks 2.08.
