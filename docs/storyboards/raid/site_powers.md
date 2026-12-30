# SITE POWERS: storyboard
Drawn: `site_powers.jpg`. Six short pieces, all on the map.

## 1. Idea
The place we hold does something for us. Each has one sign, and it is always the same: **the site's own marker answers first (0.15 s, one beat of its lamp), then the thing happens.**

## 2. From and to
Map to map; the camera never moves. The site's marker carries every piece. A press ends any of them.

## 3. Today
FREIGHT YARD pushes in like a combo for one trooper. HARBOR: 2 evidence vanish inside the step's own burn; nobody can know. MARKET: a roadblock like any other. POWER, GARAGE, RADIO: numbers only.

## 4. Shots
| # | Piece | Time | What happens | Eye, and what leads it | Effects and light | Marks and UI |
|---|---|---|---|---|---|---|
| 1 | **FREIGHT YARD**, drop without a combo | 0-0.15 | Marker beats; the crane light at the yard turns to the street | Marker to street | One lamp | Card leaves the hand |
| 2 | | 0.15-0.7 | Shadow opens on the street and the unit's symbol | Shadow | Same shadow as CRUSH, map size | none |
| 3 | | 0.7-1.3 | Container lands (0.7); the symbol breaks into 0s and 1s; bar on the street | Bar | Knock 8 px, dust puff, 16 digits | Bar; no name, no loop |
| 4 | **HARBOR**, a new group comes | 0-0.3 | AFTER the new group stands on its corner: the marker beats, a boat leaves the quay, lamp on | Lamp, along the river | Small hull, wake of two lines | none |
| 5 | | 0.3-1.1 | Two notches tear off the evidence fuse, fly down as paper and land on its deck; it goes on and is gone behind the next bridge | Fuse, paper, boat | Paper, no fire: this evidence is not burned, it is taken away | Fuse counts down 2 at 0.4 |
| 6 | **MARKET**, stall | 0-0.45 | At the click: marker beats, the stall slaps up right at them, awning drops open, bulbs on | Stall | Warm bulbs, dust puff | Slap |
| 7 | | 0.45-0.9 | Those beside it stop: 3 beads each | Beads | none | Beads at 0.45, 0.06 apart |
| 8 | **POWER STATION**, every trap | +0.2 after the last bead of a trap | One more bead snaps on from the outside with a small bolt; FALSE ORDERS: one more arrow | Last bead | One blue-white flick; the station's windows blink | Bead 1 px larger for 0.2 s |
| 9 | **GARAGE**, a truck starts on a roadblock | 0-0.4 | A chained wreck stands behind every roadblock of ours in this raid; at the first ram the truck's ram beads appear: 4, not 2 | Truck, wreck | none | Ram beads, amber |
| 10 | **RADIO MAST**, start of planning | 0-0.8 | Mast sends one ring over the DMZ; two trap cards slide into the hand with a mast on their corner | Ring, then hand | One thin cyan ring, once | Cards 0.3 s; a trap laid with them keeps the little mast |

POWER looks the same in a close look. FREIGHT with a combo: `crush.md`, `road_for_good.md`. The OVERPASS container looks and lasts exactly as shots 1 to 3, with the overpass as its marker.

## 5. Repeats and skips
FREIGHT once a raid, 1.3 s. HARBOR twice a raid, 1.1 s, after `turn_end`. MARKET once a round, 0.9 s. POWER with every trap, +0.2 s and never longer. GARAGE with every ram. RADIO once a round, 0.8 s, planning is not blocked. Reduce motion: end states; the marker is lit for 0.4 s.

## 6. Build list
- **MUST 1 (camera).** A container without a named combo stays on the map.
- **MUST 2 (data).** `thrown` stalls; evidence taken by the boat as its own number (`boat`), apart from the step's burn; ram steps left on a truck.
- **MUST 3 (marks).** `site_beat(site)`: one beat of a marker, used by all six and by `crew_powers`.
- **MUST 4 (world, marks).** Boat with lamp and wake on the river near the site; paper from the fuse to a map point.
- **MUST 5 (world).** Stall (shared with MARKET DAY); wreck behind a roadblock.
- NICE: station windows, crane light, mast ring.

## 7. Open rule questions
1. The push for a container without a name: ruled out (only named combos get the camera).
2. HARBOR also lets a raised bridge burn 1 evidence a step (LOADING TIME, unnamed). Default: the boat waits at the bridge, one notch a step.
3. HARBOR site not beside the visible river? Default: nearest river point.

## 8. Checks
1. After a new group comes: "who took the evidence?" The boat.
2. Stall and ordinary roadblock side by side on the map: told apart at 100 %.
3. With POWER, they notice one bead comes late.
4. No piece moves the camera or covers STEP.

## 9. Test entry
`fixtures/raid_site_freight.json`, frames 3-4. `raid_site_harbor.json`, 4-5 (32 to 29: 1 burned, 2 by boat). `raid_site_market.json`, 3-4. RADIO: repo `raid_works.json` frame 0, or any raid with one.
