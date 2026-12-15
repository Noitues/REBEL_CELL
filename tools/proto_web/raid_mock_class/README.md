# Raid Mock P: Class Installations

Open `index.html` in a browser (no server). Check: `node check.js` (exit 0 = pass). Balance: `node bal.js [deals=12] [--only random|greedy|counter|smart] [--lapse P] [--lev KEY=VALUE ...]` (24 deals: random and greedy take seconds, smart about 40 s). All tuning numbers are `LEVERS` at the top of `class_sim.js`.

1. **Setup:** the corp routes are already drawn (a numbered grease-pencil line per squad route, squads 1 and 2; dashed = the squad that enters next). Pick a class and click rooftops: 2 GUNNER, 2 SAPPER, 2 HACKER, 2 FIXER (a class has as many installations as its operative's level). A SAPPER's barricade stands at once on a street of its zone; select it and click another street around it to aim it. The routes redraw as you build. Then Start.
2. **Fixed jobs, always on:** GUNNER pins the most advanced unit on its streets (short stop, cooldown). SAPPER keeps one barricade up (units stop until they break it). HACKER jams one unit for a long stop, or spoofs a unit at a junction onto the other branch. FIXER scrubs evidence while no unit is in its zone and repairs barricades nobody is breaking. Upgrades add to these.
3. **Each of the 5 pauses:** pick 1 of 3 upgrade offers (a family from an operative's deck, rarity C / U / R, it goes to that class and every installation of the class; keys 1 2 3), then optionally move up to 2 installations (click one, click a free rooftop; a skipped pick gives +1 move; Undo takes it back), then Run (Space). One reroll per raid (R). Picks stack up to 3 deep per family and class. A combo goes live on the streets two classes' installations share. The corp gains one visible buff per pause, announced a pause ahead.
4. **Win three ways:** HOLD (finish the scrub first), ROUT (break units until the corp will meter falls to its ROUT line, 55% of its start), BURN THE UPLINK (installations touching the van's street destroy it). Each ends the raid with a big banner. Otherwise the first arrival costs the unscrubbed evidence. Afterwards draft and "Raid again" on the same deal.
5. **No preview:** the routes are the information; there is no ETA and no outcome. Spoofs are not drawn (a surprise from your HACKERs).

## Round 2: readable units and hits
- **Unit will.** Every corp unit has a will ring (PATROL 8, SCOUT 9, BREACHER 12). Each stall tick drains it: a pinned or jammed unit, a unit held at a barricade, a slowed unit. A counter hit drains x2, a resisted one x0.5. At 0 the unit BREAKS: it turns, walks back to its entry and leaves (no kills), tagged BROKE. The ROUT meter is the sum of all unit will (squads still to come included); the raid is won by ROUT when it falls to 55% of its start (lever ROUT_LEFT).
- **Tokens.** Shape and color = corp type, will ring (green, gold, red) and number, a pip with the letter of the class that beats it, a status badge with a countdown (WALLED 4, PINNED 2, JAMMED 6, SLOWED, SPOOFED 3, BROKE).
- **Hits.** Each tick a dashed line runs from the acting installation to the unit with a floating "-N will"; a counter hit adds a gold "x2", a resisted hit a grey "x0.5". A barricade shows its hit points as a bar and cracks as it breaks.
- **Counters you can see.** Hover a unit (type, beaten x2 by, resists x0.5) or an installation (units in its zone glow gold if it beats them, grey if they resist it). The briefing lists each squad's types with a chip of the class that beats them.
- **After the run.** "Last run" lists per class: will drained, of which from x2 counters, units broken, ticks stalled (that run and the raid so far). Default speed Normal is 320 ms a tick.
- Corp nav counts a barricade at 10% of its break time (NAV_WALL) so units walk into walls instead of always detouring.

## How to win (the greedy bot's rules, as tips)
1. Barricade the choke: put each SAPPER beside the street the most drawn routes share and wall it.
2. Gunners go on the streets those routes share (and on the barricades): a unit held at a wall is pinned there.
3. Hackers go at junctions where routes split or meet, so a spoof has a branch to use.
4. Fixers go near the site: they scrub while the street is quiet and mend the last walls.
5. At each pause move any installation no route passes onto the streets the next squad's drawn route uses.
6. Take the offer that completes a combo (its mate family is already owned by a class that has an installation); otherwise the strongest. Skip upgrades for a class the announced corp HACK is about to switch off.

## Balance (24 deals)
random 4% (HOLD 0, ROUT 1, UPLINK 0). greedy (human proxy, screen information only, no lookahead) 46% (HOLD 9, ROUT 0, UPLINK 2). counter-built greedy (same bot, levels 4 / 1 / 2 / 1 toward the class that beats the briefed dominant unit type) 79% (HOLD 4, ROUT 8, UPLINK 7). smart (an oracle that searches with the sim; a ceiling, 40% lapse knob `--lapse`) 92% (HOLD 12, ROUT 4, UPLINK 6); it moves installations in 64% of pauses and its pick is not the highest-rarity offer in 59% of pauses. Units broken per raid: random 1.8, greedy 4.2, counter 5.4, smart 5.8 (of about 13 units). Levers: SCRUB_N 3.8, WILL_UNIT 8 / 9 / 12, ROUT_LEFT 0.55, UPLINK_HP 70, NAV_WALL 0.1, WALL_HP 7, GUN_PIN 2, squads of 3 / 4 / 4 / 5 / 5 units.
