# Build brief: Slow Burn (Mock S) version 8: one maze, one network, every trap once

**One sentence:** build a meandering maze, lay a network of traps in it, and trigger each one at the right moment while the evidence burns.

Browser prototype only, no game code. Read first: `tools/proto_web/raid_mock_slowburn7/` (README, then the code), `CRITICS_S7.md`, `CRITICS_KEEP_S4_S7.md`, `BRIEF_S7.md`, and the last two entries of `docs/DECISIONS.md` (version 8 rulings).
Work in a NEW folder `tools/proto_web/raid_mock_slowburn8/` (start from a copy). Leave version 7 untouched.

## Designer rulings (do not break)
Everything in `BRIEF_S7.md` still holds unless changed here. New, 2026-12-22:
- "Heart of the raid is here already. Create a meandering maze, setup a network of traps, then trigger them as they go. We just need our run rules to be better. Run should stop anytime any trap or drop could trigger and affect a unit."
- All traps by hand. "too many retriggers..only the one operative can do it, and only once the whole raid on one trap, not every trap. Containers stay a one time drop thing. Only upgrades can alter these restrictions."
- Containers keep removing whoever they hit; fewer of them.
- "I dont mind the crowded streets, just turns the raid into a parade line, which is satisfying to destroy. Just need to find a better way to show the numbers in the column."
- The changes to sites, works and upgrades below are the designer's, except LAST MINUTE.

## What changes

### 1. Every trap springs once
- A sprung trap is used up for the raid. The FIXER, when holding the site, makes ONE sprung trap ready again, once a RAID. Nothing else does: the stay-set bonus for catching 4 goes, POWER STATION and RIGGED CORNER change (below).
- REWIRE (card): move up to two of your ready traps to other corners while they walk.
- Traps handed out each round stay as they are, or change in number to meet the targets. Unsprung traps stay for later rounds.
- The switch BY HAND / BY THEMSELVES goes, with its code and text. The seed bug goes with it: the same seed always gives the same streets (test it).
- One container over the streets a raid. It removes whoever it hits and shuts the street for good, as now.

### 2. RUN
- RUN stops whenever a ready trap, container or raisable bridge would affect at least one unit if used now. It stops again for the same piece only when the units it would affect change for the better (one more, or a different special unit), or when they are about to leave ("last chance").
- "Affect" means the rule does something to a unit, not that it saves steps. Never a stop for a piece that would do nothing.
- It also stops when the first unit is about 4 blocks from the site and a roadblock can still be placed or moved with effect; it names the tool ("a roadblock you may move"), never the street.
- For the FREIGHT YARD container, which can hit any street in reach: stop when the first unit enters its reach, and when 3 or more units or a special unit share one street or corner in it. Not every step.
- For TRIPWIRES, RUN stops only for what is still by hand.
- The stop names the piece and who it would hit, in one short line. Several pieces at once are one stop.
- Keep steps between stops quick; no stop without something to click.

### 3. The column
- On the map: units on one corner or street are one marker with a total ("7") and small type signs beside it only for special units. No stacked tags. A held or walking-back group shows one mark and its longest number; the rest on pointing.
- A panel IN THE COLUMN at the side: each type with its count, and how many of them are held or walking back. Pointing at a row lights those units on the map.
- The parade should look like one: units spread along the street they are on where there is room.

### 4. Sites
- FREIGHT YARD: once a raid (each yard), drop a container on any street within a radius of the site under attack while they walk. The reach is drawn. It removes whoever it hits and shuts the street. If that would leave them no way at all, the player picks one of their roadblocks to remove first (light the ones that would open a way); no pick, no drop. Same 2-block rule as roadblocks does NOT apply: hitting them is the point.
- POWER STATION: every trap lasts 1 step longer (FALSE ORDERS: 1 block further).
- HARBOR, MARKET, GARAGE, RADIO MAST stay. GARAGE is strongest (9.3 evidence): bring it nearer the others.

### 5. Lasting works
- STEEL GATE: starts every raid shut. The player may open it once and shut it once a raid, while they walk or while planning; it follows the 2-block rule when shutting. A truck still breaks it open. The way redraws at once. If it stays under its target, allow each once a round and say so.
- GRIDLOCK replaces RIGGED CORNER: several corners (start with 4, near each other) on ground you keep where traffic is so bad that every unit takes 2 steps longer through each, in both directions, every raid. **The player does not choose the corners**: the offer shows where they are, before the pick. **The enemy's way ignores them completely**: they walk in as if the streets were free, so the player steers the column through with roadblocks. Draw it as jammed cars. Place it where a way could reasonably be steered through.
- DEAD END, ONE WAY, RUBBLE, BURN ROOM stay. (RUBBLE differs: you place it and they walk round it.)

### 6. Upgrades (nine)
- **TRIPWIRES** (new, any class): your traps spring by themselves on the first unit they would affect and set themselves again after a cooldown, but you can no longer spring them. FALSE ORDERS and the rest all included; containers, bridges and gates stay by hand. Tune the cooldown so that it is roughly level with springing by hand (within 2 evidence at Heat 100).
- REVOLVING DOOR: also turns back those already standing on the corner.
- PASS IT ON: units sent back also take along trucks and commanders. If it is still worth under 1 evidence alone, remove the "1 block less" on FALSE ORDERS.
- DOUBLE UP: once a round, one trap you place is doubled, free: JAM also covers the corners beside it, FOAM and CAR FIRE last twice as long, FALSE ORDERS send back twice as far, BLACKOUT slows twice as much. Mark it on the map.
- LAST MINUTE: held roadblocks may also be thrown right in front of a unit, without the 2-block rule. The rest as now.
- LOOSE BARRICADES: no fewer roadblocks any more.
- STICKY, BONFIRE, LONG NIGHT stay. LONG NIGHT must not black out the way and the units: darken lightly.

### 7. Repairs
- A HARD raid fully burned also pays a second lasting work (so it is worth something with four upgrades and full health).
- The site they start from, once shown, does not change until your netrun changes it. "Pick 1 of 3" always shows three, or says how many.
- Pieces left from earlier raids say so on pointing ("from raid 1").
- Works never move their way off another of your works without a word: warn before you confirm.
- White diamonds (container not possible) look different from gold ones and say why.
- The report names the piece that really bought the most, roadblock moves included.

### 8. Keep, and cut words
Keep: raid 1's lesson, the blue changed way, the bar with prices, too late = they run in, held roadblock and trap, 2-block rule, DMZ, Heat, starting sites, game log (BUILD 8.0, replay test).
The designer finds the game a touch overwhelming and fun fell while rules were added: the raid screen has fewer words and chips than version 7, count them and report both.

## Balance
Fewer second uses make the player weaker. First give enough different traps for a real network (a player should have about 5 to 8 pieces to set off in a late raid, on different corners), then tune the waves. More units before more evidence; up to 16 units at once is fine now.

## Done when
1. `node check.js` passes in about a minute (parts side by side), with a test for every rule above.
2. Bots over 60 seeds, checked again on 60 fresh ones, in a table, met or missed, no tuning to hide a miss:
   - Placing nothing: dead by raid 3 in 95% or more. Plain bot survives Heat 100 in 5 to 25%, careful bot in 45 to 65%.
   - Careful without sites, works or upgrades survives at least 12 points less often each.
   - Every site and work worth 2 evidence or more in raids of Heat 75 and 100, none over twice the average.
   - Every upgrade alone worth 1 evidence or more at Heat 100 and worse than none in at most 25% of raids. If one misses after the ruled changes, report it.
   - TRIPWIRES within 2 evidence of the same build by hand.
   - HARD clean 0.4 to 0.7 as often as NORMAL; NORMAL clean 50 to 75%.
   - RUN: 0 steps in which a ready piece would newly affect a unit and RUN passed; 0 stops with nothing to click. Report stops a raid (no limit, about 10 to 25 expected).
   - Pieces set off on different corners a raid: report; at most 1 corner used twice a raid without an upgrade.
3. `node_api.js` plays a whole campaign; a short README; screenshots (Edge headless, one process at a time, `D:/rc_tmp/s8/`, 1000 x 768 and 1400 x 860) prove: a crowd of 7 or more as one marker with the column panel, a RUN stop with its line, a FREIGHT YARD drop that asks for a roadblock, a GRIDLOCK offer, a steel gate opened mid-raid, TRIPWIRES in a raid, the end sheet.

Scripts that measure finish in about a minute where they can: at most 4 processes at once, never two batches side by side. Stop and hand off what you have after about 3 hours, or 45 minutes without progress. Never open the browser pane.
List design calls the brief leaves open in your report; do not write to `docs/DECISIONS.md`.
