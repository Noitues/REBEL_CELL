# Raid Mock P: Class Installations (round 3)

Open `index.html` in a browser (no server). Check: `node check.js` (exit 0 = pass). Balance: `node bal.js [deals=24] [--only random|greedy|counter|smart] [--smart N] [--cells RIVER/LOCKDOWN,...] [--lapse P] [--lev KEY=VALUE ...]` (every deal count is per cell: 3 layouts x 4 commanders = 12 cells; random and greedy take seconds, smart about 6 minutes at 24). All tuning numbers are `LEVERS` at the top of `class_sim.js`.

## Round 3: free placement, commanders, layouts, bonus rooftops
1. **Free placement.** At setup and at every pause, move any installation to any free rooftop, as often as you like (click an installation to pick it up, click a free rooftop to drop it; Undo takes it back). No move limit and no SKIP: a pick is taken each pause (one reroll per raid stays). At setup, clicking a free rooftop places the chosen class; "Take the picked one back" returns one to the bench.
2. **Two wins, no uplink.** HOLD (finish the scrub first) and ROUT. ROUT opens only after the LAST squad has spawned, and then needs the drained share of the corp's total will to reach `ROUT_DRAIN[waves]`: 70% for 3 waves, 80% for 4, 85% for 5. The meter shows that line and a "last wave not in yet" lock until then. If every unit is out (broken or gone) after the last spawn it is still a ROUT. BURN THE UPLINK is gone.
3. **One corp commander per raid** (seeded, or pick one at setup), with a sticker, a name and one fixed rule, drawn on the map. It never reads the build:
   - **LOCKDOWN** (padlock): each pause one installation class is offline for the wave (greyed, LOCKED badge; a rotation of the four classes, never the same twice in a row; the next pause's class is shown dotted). An offline SAPPER raises no new barricade (one already standing stays). The FIREWALL combo (HAYWIRE + REWIRE) shields from it. The first wave is never locked (`LOCK_FIRST`, set 0 for a lock from the very first wave).
   - **DECOY** (crossed route): each pause one extra squad route is drawn for the next squad, exactly like the real ones. It is false: nobody walks it. Once its wave has spawned it is shown crossed out with FALSE.
   - **OVERWATCH** (rotor): a helicopter watches a 2x2-block square, drawn as a dashed square. Corp units inside take half the will drain. It moves to a new seeded spot each pause; next pause's spot is shown dotted.
   - **SIEGE** (ram): corp units break barricades twice as fast; a wall shows "SIEGE x2" on its hit point bar.
4. **Three maps** (picker at setup, seeded default): **RIVER** (5 waves, the mock O map), **GRID** (4 waves, downtown blocks, no river) and **PLAZA** (3 waves, a ring road round a plaza square that takes no installation). Each layout has its own wave times, squad sizes, scrub rate and will multiplier (`LAYOUTS`).
5. **Bonus rooftops** (2 to 3 per deal, seeded, drawn with a sticker, shown on hover): **AMP** (the installation there drains +20% will, `BONUS_AMP`) and **OVERCLOCK** (its cooldowns are 20% shorter, and a FIXER there scrubs and mends 20% faster, `BONUS_SPEED`). The per-class "Last run" report adds "will from bonus rooftops".

Everything from rounds 1 and 2 stays: the corp routes are drawn from setup (no ETA, no outcome), unit will bars, drawn hits with gold x2 and grey x0.5, status badges, the counter hover, combos on shared streets, the roguelike pick (1 of 3, stacks to 3), the draft after the raid, the per-class report.

## The classes (fixed jobs, always on before any upgrade)
GUNNER pins the most advanced unit on its streets (short stop, cooldown). SAPPER keeps one barricade up on a street it covers (select it, click another street around it to aim it; units stop until they break it). HACKER jams one unit for a long stop, or spoofs a unit at a junction onto the other branch. FIXER scrubs evidence while no unit is in its zone and repairs barricades nobody is breaking. Upgrades add to these. Counter cycle on the corp units: each class beats one unit type x2 and is weak x0.5 against another (hover a unit or an installation).

## How to win (the greedy bot's rules, as tips)
1. Barricade the choke: put each SAPPER beside the street the most drawn routes share and wall it.
2. Gunners go on the streets those routes share (and on the barricades): a unit held at a wall is pinned there.
3. Hackers go at junctions where routes split or meet, so a spoof has a branch to use.
4. Fixers go near the site: they scrub while the street is quiet and mend the last walls.
5. At each pause move every installation no route passes onto the streets the next squad's drawn route uses (moves are free: move as much as you like).
6. Take the offer that completes a combo (its mate family is already owned by a class that has an installation); otherwise the strongest.
7. Put a GUNNER or HACKER on a bonus rooftop near the shared streets (AMP for drain, OVERCLOCK for faster cooldowns).
8. By commander:
   - **LOCKDOWN:** the locked class is shown a pause ahead: do not spend the pick on it, and keep two classes covering the choke so one lock never opens it. A built FIREWALL shields all.
   - **DECOY:** there is always one more drawn route than squad entries. Wall the streets the routes SHARE (the false one will not draw your SAPPER to a street nobody walks); the false one is crossed out once the wave is in, so use it to learn the corp's entries.
   - **OVERWATCH:** the square is shown for this pause and the next: do not drain inside it (a pin or wall inside is worth half); wall just outside it and let units come out.
   - **SIEGE:** walls fall twice as fast: build two walls on the same route, REFLECT / VIRUS upgrades on the SAPPER class, and pin units at the wall with GUNNERs.

## Balance (`node bal.js 24`, 24 deals per cell, 12 cells)
| bot | wins | HOLD / ROUT |
|---|---|---|
| random | 10% (30/288) | 19 / 11 |
| greedy (screen only; cannot tell which DECOY route is false) | 47% (136/288) | 90 / 46 |
| smart (oracle with foresight) | 94% (270/288) | 171 / 99 |

Per cell, greedy: RIVER LOCKDOWN 33, DECOY 46, OVERWATCH 54, SIEGE 46; GRID 38, 63, 58, 63; PLAZA 38, 38, 50, 42. Smart: RIVER 79, 100, 100, 100; GRID 67, 100, 100, 100; PLAZA 83, 100, 96, 100. RIVER is almost all HOLD (5 waves, 85% ROUT line); GRID and PLAZA split between HOLD and ROUT.

Levers: `LAYOUTS` (wave times, squad sizes, `scrub`, `will` per layout: RIVER 1.4 / 0.7, GRID 1.5 / 0.95, PLAZA 1.0 / 0.9), `CMD_WILL` (LOCKDOWN 0.8), `LOCK_FIRST` 1, `ROUT_DRAIN`, `BONUS_AMP`, `BONUS_SPEED`, `BONUS_N`, `SIEGE_X`, `OW_HALF`, `OW_SIZE`.
