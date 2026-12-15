# Raid Mock P: Class Installations

Open `index.html` in a browser (no server). Check: `node check.js` (exit 0 = pass). Balance: `node bal.js [deals=12] [--only random|greedy|smart] [--lapse P] [--lev KEY=VALUE ...]` (24 deals: random and greedy take seconds, smart about 40 s). All tuning numbers are `LEVERS` at the top of `class_sim.js`.

1. **Setup:** the corp routes are already drawn (a numbered grease-pencil line per squad route, squads 1 and 2; dashed = the squad that enters next). Pick a class and click rooftops: 2 GUNNER, 2 SAPPER, 2 HACKER, 2 FIXER (a class has as many installations as its operative's level). A SAPPER's barricade stands at once on a street of its zone; select it and click another street around it to aim it. The routes redraw as you build. Then Start.
2. **Fixed jobs, always on:** GUNNER pins the most advanced unit on its streets (short stop, cooldown). SAPPER keeps one barricade up (units stop until they break it). HACKER jams one unit for a long stop, or spoofs a unit at a junction onto the other branch. FIXER scrubs evidence while no unit is in its zone and repairs barricades nobody is breaking. Upgrades add to these.
3. **Each of the 5 pauses:** pick 1 of 3 upgrade offers (a family from an operative's deck, rarity C / U / R, it goes to that class and every installation of the class; keys 1 2 3), then optionally move up to 2 installations (click one, click a free rooftop; a skipped pick gives +1 move; Undo takes it back), then Run (Space). One reroll per raid (R). Picks stack up to 3 deep per family and class. A combo goes live on the streets two classes' installations share. The corp gains one visible buff per pause, announced a pause ahead.
4. **Win three ways:** HOLD (finish the scrub first), ROUT (stall drains the corp will), BURN THE UPLINK (installations touching the van's street destroy it). Each ends the raid with a big banner. Otherwise the first arrival costs the unscrubbed evidence. Afterwards draft and "Raid again" on the same deal.
5. **No preview:** the routes are the information; there is no ETA and no outcome. Spoofs are not drawn (a surprise from your HACKERs).

## How to win (the greedy bot's rules, as tips)
1. Barricade the choke: put each SAPPER beside the street the most drawn routes share and wall it.
2. Gunners go on the streets those routes share (and on the barricades): a unit held at a wall is pinned there.
3. Hackers go at junctions where routes split or meet, so a spoof has a branch to use.
4. Fixers go near the site: they scrub while the street is quiet and mend the last walls.
5. At each pause move any installation no route passes onto the streets the next squad's drawn route uses.
6. Take the offer that completes a combo (its mate family is already owned by a class that has an installation); otherwise the strongest. Skip upgrades for a class the announced corp HACK is about to switch off.

## Balance (24 deals)
random 8% (HOLD 1, ROUT 1, UPLINK 0). greedy (human proxy, screen information only, no lookahead) 54% (HOLD 2, ROUT 5, UPLINK 6). smart (an oracle that searches with the sim; a ceiling, with a 40% lapse knob `--lapse`) 88% (HOLD 7, ROUT 6, UPLINK 8); it moves installations in 68% of pauses and its pick is not the highest-rarity offer in 59% of pauses. The first unit passes the backline no earlier than tick 16 for any bot (a bare route takes longer than the first pause, 10 ticks). Levers: SCRUB_N 3.8, WILL 130, UPLINK_HP 90, WALL_HP 7, GUN_PIN 2, squads of 3 / 4 / 4 / 5 / 5 units.
