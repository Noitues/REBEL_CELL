# Raid boards as one film
The skeleton is one: land, breath, blow, name, loop, out. Times, repeats, some meanings differ.

## Contradictions, one fix each
| # | What clashes | Fix |
|---|---|---|
| 1 | Traps are long "first in a raid", but each comes about once a raid: the short version never plays | **trap_foam, fire, jam, orders, dark, roadblock B:** long once a CAMPAIGN per kind, then short (2.0-2.3) |
| 2 | One turn may dive for its first trap, a broken wall AND a combo: 3.4 + 3.2 + 4.9 s | **roadblock B, works:** one unnamed dive a turn, trap or wall; none after a named one (designer's question) |
| 3 | FLASHOVER has no "later" and no "again" length | **flashover:** later 4.6 s, starting at shot 6; again on the map, 1.2 s |
| 4 | burn_card burns into orange 0s and 1s; ruling: digits are units, people, HQ | **burn_card:** sparks and paper ash; digits only when KILL SWITCH kills |
| 5 | A moved roadblock slaps down (roadblock C) or drives there (crew_powers 7) | **roadblock C:** it drives (0.38), slaps (0.22), then ticks swing |
| 6 | Holds by walls are lime; SPILL and the MARKET stall draw them cyan | **spill, site_powers 7:** lime |
| 7 | A ram is counted by lost stripes (roadblock), by amber beads (GARAGE) | **site_powers 9:** no beads; the mark starts with four stripes |
| 8 | Name up for 1.3 to 2.4 s, in eight lengths; exit 1.15 s in combos, 0.6 in traps | **all combos:** the grammar below; each gets about 0.4 s shorter |
| 9 | City brightens under the name (-50 % fire, then -32 %) | **backfire, boomerang, market_day:** the blow's hush stays until the exit; 32 % only where it had none |
| 10 | HARBOR's boat sails inside turn_end (0.3 s) or after it (1.1 s) | **turn_end question 3:** after beat 5; it never blocks a card |
| 11 | raid_open starts at 1.5 x the raid's width; ruling: at the city's REST pose | **raid_open 1:** start pose from outside, still 1.3 s |
| 12 | trap_jam, trap_fire widen to 340 m for a unit nobody holds. Tried on JAM, dropped (`DECISIONS.md`: "neither well") | **both:** unit within 260 m, else the crossing alone |
| 13 | Left edge kept free: void, panels hang at x 926-1078, y 0-52 | **raid_open, crew_post, start_walk sheets:** ignore the dashed box |
| 14 | STEP covers what counts: SPILL's lamp, BACKFIRE's car and landing, trap B of BUSY HANDS | **these three:** keep the lower right 220 x 110 px (of 1280) empty |

## Could be mixed up
- **CAR FIRE and FLASHOVER on the map:** the trap_fire sheet shows FLASHOVER's end picture. Build its text: a ring round one corner.
- **Rings:** keep yellow = here; white, beating = would catch somebody; red with number = they come in; the commander's. The violet one (trap_orders B, mutiny 7) and RADIO's cyan one go.

## Light and colour
- Close looks pass (on the sheets: set foam 68, BACKFIRE's blast 105).
- **The map is violet:** 24 to 39 % of the picture on five map panels, 0 to 15 % up close. Mostly roofs: turn them blue-black, target under 10 %.
- Violet as a signal: symbols and at most six road arrows. Cut the pools (trap_orders 3).

## Rhythm: seconds of staged camera
Estimate: 3 turns, 2.5 trap dives, 1 wall, names as in group 3; FLASHOVER's first film left out.

| | Raid 1 | 2 | 3 | Last |
|---|---|---|---|---|
| Opening | 5.0 | 3.0 | 3.0 | 6.0 |
| Close looks, as boarded | 11.9 | **17.8** | 15.7 | 13.6 |
| Close looks, with fixes 1, 2, 8 | 8.9 | 13.0 | 10.8 | 8.4 |
| Ending, last step to city | 6.3 | 6.3 | 6.3 | 8.6 |
| **Sum, boarded / fixed** | 23 / 20 | 27 / 22 | 25 / 20 | 28 / 23 |

(Burned: +1.6. Each further question: +2.3.)

Too much: raid 2 and any turn with three dives; fixes 1 and 2 cut both. Besides: 35 steps, 16 s; turn ends, 4 s. HARBOR (1.1) and RADIO (0.8) play while cards can be pressed.

## Missing in the recordings
- There: `smash_left`, `cut`, `stuck`, `freed` (boards say `cut_left`, `u.jam`).
- Uncommitted in another worktree: endings, `piece`, held in a JAM, gates, gridlock.
- **Missing:** groups known so far (not `known`: taken by combos), `thrown`, `boat`, `along`, who set again or moved (not `by`: taken by holds), MARKET DAY's extra corners, a ram's total steps, the last raid's crew phase.
- 14 combo and site and 5 card recordings lie only in scratch folders.

## The common grammar
| Cue | Rule | Value |
|---|---|---|
| Camera in | starts on the press, smoothstep | 0.55 (door 0.75) |
| Blueprint | gone before landing, back during the exit; none at any width in an event | |
| STEP | dims at once; slaps on after landing | 35 %, 0.15; +0.2 |
| Breath | nothing moves | 0.1-0.25 |
| Trap sticker | flat under them, glints, peels at the blow | 0.22, 0.32 |
| Stop, knock | at contact only | 0.09; 5-16 px |
| Beads | on touch, per unit; colour of what holds; over 6: one bead with the number | foam cyan, jam yellow, fire orange, walls lime |
| Sign colour | per unit as the order reaches it, never the group | 0.06-0.1 apart |
| Digits | when the body lands or ends | 0.35 before the name |
| Hush | from blow to exit | 45 %, fire 50, dark none; back 0.6 |
| Name | after the victim's last movement | +0.3; up 1.7, later 1.2 |
| Loop | round what counts; BOOMERANG alone: before the name | +0.25, written 0.4 |
| Peel, wipe | before the camera leaves | 0.4 |
| Exit | smoothstep | 0.55; from over 400 m 0.7 |
| Red line | wipe the wrong part, then write | 0.12, 0.28 |
| Same name again in a raid | on the map, no dive | 1.2 |
| Press | end state; never also answers or picks | |
| Panel key | is no press: all clocks stop, go on | |
