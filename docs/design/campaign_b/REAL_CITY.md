# Campaign B on the real city (slice RC1)

Designer rulings 2026-11-16 (DECISIONS "designer morning rulings"), binding:
- "Always solace." / "one corporation only and Solace is it. Do not include any of the others."
- "Yes every city should be slightly different based on seed."
- "Real city lots. Raid graph should be built from the real city lots between our HQ and corp HQ."
- "No staged streets. We build the raid node graph, and each netrun is along those exact city streets and we zoom to
  those exact building. Nothing faked."

## Two modes

| | golden mode | city mode (the game) |
|---|---|---|
| who | every parity test, golden, fixture, the page bots | `BGame`, captures, playtests |
| corp | the page's pick (`corps[(seed - 1) % 5]`; the bot goldens keep theirs) | `b_city_config.tres` `corp` = Solace |
| raid layout | the page's (`RaidLayoutGen`, library layouts) | cut from the seeded city (`BCityMap.raid_layout`) |
| netrun rooms | the web only (no places) | one real building per room (`BCityMap.rooms`) |

The rules never change between the two: given a layout dictionary (`gspec.layout`) and a street web, every rule is the
prototype's, bit-exact. City mode only decides WHICH layout a raid is given and WHERE the rooms stand. A city layout is
a plain page-form layout, so the resolver, the validator and the save read it like any other.

## The city

The campaign's city is its own city seed (`CampaignRules.city_seed_for(campaign seed)`, as the plates do), saved in the
campaign state, so a save restores the same city. `BCitySource.city(seed)` reads the lots the 3D city is built from
(`CityA2Builder.lots_for`, the recorder's call): street lots, building cells, the HQ rects. Only the main (largest
connected) street network is walkable.

## Stations: the campaign street grid on real lots

The rules' street grid is unchanged: our HQ at col 0 (row `our_row`), a site per chain (row) and tier (col 1..3), the
Corp HQ at col 4, border-road junctions at col 0. City mode lays it on the city:
- our HQ = the `rebel_cell` HQ rect; the Corp HQ = the `solace` HQ rect; each with a door, the main-network street lot
  round its rect nearest the other HQ;
- a site's aim point is on the line from our HQ to the Solace HQ (col / 4 along it), avenues `station_row_lots` (12)
  apart across it; the site takes the nearest free building cell to that point (no building shared, never touching an
  HQ, its door on the main network; ties by top-left lot);
- a junction is the main-network street lot nearest its aim point.
The street between two stations is the real shortest street walk between their doors (ties by lot).

## Raids: the raid graph from real lots

- **Road raid** (a route of stations from the source site home): the window is the bounding box of the route's real
  street walk; `grid_w` x `grid_h` cells (the raid levers), each cell `cl` x `cl` lots with `cl` the smallest at least
  `raid_cell_lots_min` that holds the walk. Two cells are linked only where a real street crosses between them. The
  HQ is our HQ's door cell. Path A walks through the route's stations in order (loop-erased); lanes B, C start at the
  cells farthest from the HQ by street steps, `raid_entry_gap` apart. The route's sites are fixed on their station
  cells when those lie on path A.
- **Site raid**: the window of `site_raid_cell_lots` cells round the site's own building, the HQ at its door, every
  lane a farthest-entry walk.
- Every cut goes through `RaidLayoutValidator`; a refused cut is retried coarser (`raid_cut_retries`), then with fewer
  lanes, then as a plain farthest-entry cut. Every fallback is still the real city; no generated grid in city mode.
- The cut's `origin` and `cell_lots` travel with the layout (`gspec.city`), so the view lays the board on exactly those
  lots.

## Netruns: rooms on real buildings

A site's netrun street is the real street walk into its building from the station before it on its avenue, walked
further back along the avenue (to the junction and our HQ) while it is shorter than `layers` x `room_pitch_lots` (2) + 1
lots, then cut to that length. The Solace HQ's street comes from the middle tier-3 station. Layer l of D stands at
(l - 0.5) / D along it; rows 0-1 on its left, 2-3 on its right, odd rows a lot further on; each room takes the nearest
free building on its side within `room_search_lots` that the 3D city draws as a building (RC1b, A-142:
`BCityMap.drawn_building`, a roof at least `room_min_bu` high on at least `room_min_lots` lots). The last layer's first room is the site's own building. The web
(layers, forks, kinds) is the prototype's (`StreetGenerator`), untouched.

View API (`BCityMap`): `room_lot(site, street, node) -> {lot, cell, pos, street, along, bid, building, underground,
depth_bu, height_bu}` (RC2, below),
`street_polyline(site, layers)` (lot centers, for the camera), `site_place(id)`, `place_at(col, row)`.
The camera zooms to those exact buildings (art: LOD as it zooms, the final street lighting).

## Underground rooms and the frame rule (slice RC2)

The designer, 2026-11-16 (DECISIONS "the real-city look is integrated, underground netrun rooms"): "When zooming into a
netrun view that has no street level buildings, like a park, we should introduce an underground building for the netrun
to pass through. Don't think just above ground, but below as well. This should help ease the netrun generation. ... If we
find we get too much blank area because we have tall above ground building and tall below ground building, we should
evaluate how to look at that, or build a rule to keep that sort of thing from happening."

- **Which lots:** open land the city data marks (`BCitySource.OPEN_KINDS`: park and lawn, plaza, bare and plain ground;
  the Solace lawn is park), plus the lots of a cell the view does not draw as a building (`drawn_building` false: a
  garden pod, a cell under `room_min_bu` or `room_min_lots`). Never a street, water, an HQ rect or a station's building
  (`BCityMap.open_lot`).
- **The search:** a room first takes the nearest free drawn building in reach (`room_search_lots`, as RC1b); when there
  is none, an underground room under the nearest free open lot in the same reach (lot centers by squared distance, the
  room's side of the street first, ties by lot: row, then column, rule 7); only then does the reach widen. Measured on
  campaign seeds 1-8 (every node of every layer, 520 rooms a seed): with buildings only, 1 652 of 4 160 rooms find
  nothing in the first reach (RC1b needed 5 steps); with underground rooms, every room lands in the first reach and 1, 2
  and 5 steps lay the same rooms, so `room_search_steps` dropped back from 5 to 1. 1 652 rooms (40 %) go underground
  (145-263 a seed).
- **Footprint and depth:** an `underground_lots` (2) square east and south of its lot when all of it is open and free,
  else smaller (at least the lot); `underground_depth_bu` (9 BU, five floors of 1.8) below grade. No lot holds two rooms.
- **The frame rule:** a street frame is the layers the street view frames (`frame_layers` 3.5 = `BStreetStage`'s window,
  one frame per current layer, `BCityMap.frames`). A frame's span is its tallest above-grade room's roof plus its deepest
  underground room's depth. In a frame holding an underground room whose span passes `frame_span_max_bu` (40 BU), the
  frame's tallest room (not the site's own building; ties by node id) moves to the nearest free drawn building in reach
  that fits beside the underground rooms as they are (the lower candidate), else one that fits once they are clamped to
  `underground_min_bu` (3.6 BU); when no lower building is in reach, the frame's underground rooms are clamped
  (depth = max(floor, cap - tallest)). Rooms only get lower or shallower, so a frame fixed stays fixed. Limit: a frame
  whose tallest room cannot move (the site's own building, or nothing lower in reach) and stands above cap - floor
  keeps a span over the cap; not hit on seeds 1-8 at 40 or 30.
- **The rules never change:** the web (layers, forks, kinds) is still `StreetGenerator`'s; golden mode has no rooms.

Before / after span on seeds 1-8 (BU; every node of every layer; "before" = underground rooms, no frame rule; a frame
counts when it holds an underground room; "moved, clamped" = rooms the rule re-picked / made shallower):

| seed | rooms | underground | RC1b tallest room | before: max span | frames over 40 / 30 / 24 | after 40 (shipped): max, moved, clamped | after 30 | after 24 |
|---|---|---|---|---|---|---|---|---|
| 1 | 520 | 263 | 44.8 | 41.5 | 4 / 5 / 9 | 35.1, 1, 0 | 27.8, 2, 0 | 24.0, 3, 32 |
| 2 | 520 | 254 | 44.7 | 27.7 | 0 / 0 / 8 | 27.7, 0, 0 | 27.7, 0, 0 | 24.0, 0, 47 |
| 3 | 520 | 172 | 46.0 | 32.8 | 0 / 3 / 5 | 32.8, 0, 0 | 30.0, 0, 2 | 27.4, 1, 10 |
| 4 | 520 | 217 | 60.6 | 25.6 | 0 / 0 / 8 | 25.6, 0, 0 | 25.6, 0, 0 | 24.0, 0, 23 |
| 5 | 520 | 200 | 39.6 | 32.0 | 0 / 1 / 6 | 32.0, 0, 0 | 30.0, 1, 10 | 25.3, 3, 10 |
| 6 | 520 | 204 | 51.3 | 26.7 | 0 / 0 / 8 | 26.7, 0, 0 | 26.7, 0, 0 | 24.0, 1, 43 |
| 7 | 520 | 145 | 36.5 | 27.2 | 0 / 0 / 15 | 27.2, 0, 0 | 27.2, 0, 0 | 24.0, 3, 21 |
| 8 | 520 | 197 | 38.4 | 26.7 | 0 / 0 / 5 | 26.7, 0, 0 | 26.7, 0, 0 | 24.0, 1, 16 |

At 40 the rule acts once (seed 1); 30 holds on every seed with a few moves and clamps; 24 breaks the limit above on
seeds 3 and 5 (an unmovable tall room). Art judges the empty area and picks the cap (`frame_span_max_bu`, data only).

## RC2b: drawn (ruled) heights, the step span (port-b/rc2b)

- **Heights are what is drawn.** The predicate, `tops` and the frame rule read the prisms of the shared `CityModel` after
  `CityLayoutRuler` (`BCitySource.ruled_tops`), not the raw `lots_for` records: the rules change the roof of 1 176 - 1 682
  of about 4 000 cells a seed (lot -47,-26: raw 5.25 / 5.09 / 6.98 / 11.74 BU, drawn 34.3 / 13.4 / 38.1 / 21.0 on seeds
  1 / 2 / 3 / 7). Tallest room (BU) is now 44.8 / 40 / 46 / 40 / 40 / 51.3 / 40 / 40 on seeds 1-8 (the ruler caps most
  frontage at 40). With these heights the frame rule's limit shows on more seeds: max frame span 43.6 (a 40 BU room that
  cannot move + the 3.6 BU underground floor) on seeds 3, 4 (41.7 with the step span), 7, 8, 11; art picks the cap.
- **The step span.** A node and all its options (a step) fit `step_span_max_bu` (40 BU = 6 lots at lot_bu 6) measured along
  the netrun street between the rooms' anchors (the street lot nearest the room's center among those within
  `room_search_lots` of the street point the room was looked for at; an underground room by its cell); see DECISIONS.
  Table (every site and the HQ street as the game generates it, 9 cities; rule off = RC2 placement):

| seed | rooms | underground off / on | widest step off / on (lots) | rooms moved by the span | bare street lots | tallest room | max frame span (rule on) |
|---|---|---|---|---|---|---|---|
| 1 | 350 | 63 / 77 | 14 / 6 | 49 | 2 | 44.8 | 40.0 |
| 2 | 350 | 76 / 96 | 15 / 6 | 66 | 3 | 40.0 | 40.0 |
| 3 | 347 | 45 / 61 | 13 / 6 | 41 | 0 | 46.0 | 43.6 |
| 4 | 352 | 48 / 71 | 14 / 6 | 64 | 4 | 40.0 | 41.7 |
| 5 | 344 | 49 / 67 | 13 / 6 | 36 | 0 | 40.0 | 40.0 |
| 6 | 337 | 67 / 79 | 13 / 6 | 42 | 2 | 51.3 | 40.0 |
| 7 | 350 | 7 / 28 | 14 / 6 | 57 | 4 | 40.0 | 43.6 |
| 8 | 352 | 41 / 59 | 14 / 6 | 49 | 0 | 40.0 | 43.6 |
| 11 | 345 | 51 / 70 | 12 / 6 | 51 | 0 | 40.0 | 43.6 |

  A "bare street lot" is the last resort (no building or open lot inside the span): 15 of 3 364 rooms on seeds 1-8 and 11.
  Without the rule a step spreads over up to 15 lots (90 BU); with it, 6.

### Straight street runs (measurement only; designer 2026-11-16 "a netrun is one straight real street")

For every site and the HQ (seeds 1-8, 128 netruns): the longest straight run of main-network street lots (one row or
column) inside a square of radius = the netrun's street length (17 lots, 21 for the HQ) around the site's door; the
frontage on the better side (drawn buildings not used by a station, open lots); underground capacity = a basement under each frontage
building + each frontage open lot + each street cell of the run (the ruling for basements and the street itself). A run
"holds" the layers when it is at least the street length, a step (pitch + 1 lots) fits the 6-lot span, and every 7-lot
window along the frontage can seat the 5 rooms of a step (above-grade building + basement + open lot + street cell per lot).
Caveat: the window is a square, so a run's length is capped at 2 x radius + 1 (35 / 43) and the run may lie a few lots off
the door.

| seed | netruns | shortest run (lots) | netruns whose frontage buildings < layers (8 / 10) | fewest frontage buildings | netruns with a slope over 10 BU along the run | steepest run (BU) |
|---|---|---|---|---|---|---|
| 1 | 16 | 24 | 2 | 0 | 5 | 18.5 |
| 2 | 16 | 24 | 7 | 0 | 6 | 17.3 |
| 3 | 16 | 29 | 2 | 6 | 6 | 12.6 |
| 4 | 16 | 27 | 5 | 4 | 4 | 15.7 |
| 5 | 16 | 27 | 6 | 2 | 7 | 12.6 |
| 6 | 16 | 22 | 5 | 0 | 4 | 13.5 |
| 7 | 16 | 23 | 3 | 0 | 4 | 15.6 |
| 8 | 16 | 27 | 3 | 2 | 6 | 18.0 |

Totals (128 netruns): no netrun lacks a straight run of the full street length (shortest 22 lots against 17; HQ 27 against 21);
frontage buildings alone seat the layers (one room a layer) on 95 of 128, with basements, open lots and the street cells on
all 128; the run holds the layers with every step inside the span on all 128 (the thinnest 7-lot window seats 7 rooms against 5).
Sloped runs: the ground changes 10 BU or more along 4-7 of the 16 runs a seed (up to 18.5 BU over a run, at most 1.3 BU between
neighbouring lots), seed 7 included (4 runs, steepest 15.6 BU; its flattest runs are the park sites B3 and E1 at under 3 BU).
Per-site rows: `D:/rc_tmp/port_b/rc2b/probe2_gut.log`; the script: `D:/rc_tmp/port_b/rc2b/straight_run_probe.gd`.

## RC3: the netrun on one straight street (port-b/rc3)

The designer, 2026-11-16 (DECISIONS "a netrun is one straight real street, seen square-on like the golden plate" and
"the netrun's target plate, underground rooms under buildings and the street"): "Netruns should be a single straight
street. We should be looking at the buildings on that street. ... Our netrun should look like the golden plate of the
netrun street." (target: art-pass `golden_plates/hq_rebel_cell_decision.png`) and "I think we can use underground rooms
for normal buildings as well as for areas without buildings. Things like basements, subway stations, utility rooms,
etc." About 40 % underground is fine. Art (A-145 / A-147): prefer a built frontage, terraced street (ground per lot),
`frame_span_max_bu` 44.

- **The run (`BStreetRun.pick`, `BCityMap.run_of`):** candidates are every `layers` x `room_pitch_lots` + 1 lots (17;
  HQ 21) of main-network street in one row or column with a lot within `run_door_reach_lots` (6) of the site's door
  (x2, x3 up to `run_reach_steps` while none seats). The run ends at the door's end. Its frontage side is the side with
  more usable drawn buildings (not another station's), ties: more open lots, then +1. The winner is the first candidate
  that seats a full web (four rows a layer, every room within the step reach, below) in the order: most frontage
  buildings, the site's own building on the frontage, nearer the door, a row before a column, the first lot (row, then
  column). A park frontage (no building) wins only when nothing else seats (never happens on the seeds below).
- **Rooms (`BStreetRun.place_rooms`):** layer l of D stands at (l + 0.5) / D along the run; its nodes in row order;
  per layer the running share `run_underground_share` (0.35) sends the last rows below grade. A frontage room takes the
  nearest frontage building within the step reach (2 lots either side: (6-lot span - pitch 2) / 2, so every step fits
  `step_span_max_bu` by construction) at the storey of its layer (`storey_of`: 0 .. min(floors - 1, `storey_max` 7)
  spread over the layers, floors = roof / `storey_bu` 1.8), one room per building and storey, a lot without a room first;
  no room on a building taller than `frame_span_max_bu` - 3.6 (the frame rule on a fixed frontage; the building stays
  drawn). An underground room takes the nearest free slot: a basement under a frontage building or a plaza under an open
  frontage lot (tier 1, the lower drop, `underground_depth_bu` 9, clamped by the frame rule), else the room under the
  run's street lot: subway where a cross street meets the run, else utility (tier 0, under the road,
  `under_street_depth_bu` 3.6). No slot of the wanted kind: the other; none: the reach widens; last the street lot. The
  last layer's first node is the site's own building when the frontage holds it (at its top storey).
- **Contract:** `BCityMap.street_run(site, street)` / `gs.street_run()` (STATE_screens.md RC3). `room_lot` keeps working
  (derived from the run; `straight_run` false = the RC2b placement, kept for the RC2 / RC2b tests).

Measured on seeds 1-8 and campaign 11 (153 netruns, each site's real web; `test_b_street_run`):

| share | frontage buildings (min / mean) | park fallbacks | own building on the frontage | rooms | underground | under the road | widened / street | widest frame |
|---|---|---|---|---|---|---|---|---|
| 0.40 | 2 / 10.8 | 0 | 11 | 3 364 | 1 497 (44.5 %) | 637 | 0 / 0 | 44.0 |
| **0.35 (shipped)** | 2 / 10.8 | 0 | 11 | 3 364 | 1 373 (40.8 %) | 594 | 0 / 0 | 44.0 |
| 0.30 | 2 / 10.8 | 0 | 11 | 3 364 | 1 262 (37.5 %) | 531 | 0 / 0 | 44.0 |
| 0.35, `run_own_first` | 2 / 9.9 | 0 | 54 | 3 364 | 1 417 (42.1 %) | 667 | 0 / 0 | 44.0 |

Per seed at 0.35: 38-46 % underground. Every netrun seats on its first run in reach (door at most 12 lots off). Before the
"no room above cap - 3.6" rule the widest frame was 60.8 BU (a 57 BU frontage tower + a 3.6 BU tunnel). Open question:
the site's own building is on the picked frontage in 11 of 153 netruns (54 with `run_own_first`, which costs 0.9
frontage buildings a run); the brief's order (frontage count first) ships.

## RC4: the netrun ends at its site; tall buildings take rooms (port-b/rc4)

The designer, 2026-11-16: "End at or adjacent to the site. Can we achieve 100%?" Then, on tall buildings: "I dont know
why we have a rule to avoid putting rooms in tall buildings. Its ok to do it, just keep the room nodes to that tall
buildings bottom floors." and "just let it go off screen and we only keep its netrun room nodes in frame".

- **The end constraint (`run_end_at_site`, `BStreetRun.end_slot`):** the last room (the last layer's one node, the
  site node) must stand within the step reach (2 lots) of the last layer's point, so the walk ends there, on one of:
  **at** = the frontage lot is the site's own building (above grade at its top storey; a park site, whose cell the
  view does not draw as a building: the plaza under its own lot); **adjacent** = a frontage building whose cell lies
  `run_end_adjacent_lots` (1, Manhattan between the nearest lots: sharing a lot edge) from the site's cell (a park
  site: also the basement / plaza under such a lot); **across** (`run_end_across`, default on) = the frontage building
  whose run lot faces the site's building directly across the street (the first non-street lot opposite, within
  `run_end_across_lots` 3). Underground only for a park site. **The Solace HQ** stands in its own grounds (no street
  lot touches its rect on any seed; its door is 4-13 lots out): the HQ netrun ends at it when its last frontage lot is
  within `run_end_hq_lots` (10, Chebyshev) of the HQ rect, and that room is the HQ itself (the landmark).
- **The pick:** candidates run both ways along the street (RC3 only took the way that ends nearer the door); each
  frontage side carries its end slot and the side with the better end wins before the building count (the frontage
  follows the site: the site on the camera side when it can be, across only when no run has it or an edge neighbor on
  the frontage); the first run that seats AND ends at the site wins, in the order end class (at, adjacent, across),
  then RC3's order, then RC3's way. "Seats" is now checked on the fullest web the generator can lay (`synth_web`: 3
  nodes in the first and next-to-last layer, 1 in the last, 4 elsewhere) instead of 4 everywhere. No run in reach seats
  and ends at the site: RC3's pick (an exception, below).
- **Tall buildings (`tall_rooms`):** a frontage building taller than `frame_span_max_bu` - 3.6 (40.4 BU at 44) takes
  rooms on storeys 0 .. min(floors - 1, `tall_room_max_storey` 2) only (RC3 left it roomless); the frame rule counts
  such a room up to its storey's top ((storey + 1) x 1.8 BU, `frame_bu`), not its roof: the tower runs off the frame.
  The depth clamp of tier 1 underground rooms is unchanged.
- **Levers measured, not shipped:** `run_end_extend_lots` (the run continues past the walk's end; the end window
  only gains its one last lot) and `site_on_straight_run` (a site only takes a building beside a straight street long
  enough for the walk to end at it; it moves the stations, so the raid cuts change: designer decision).

Measured on seeds 1-8 and campaign 11 (153 netruns as RC3 counts them: every site and the HQ street; the HQ is listed
twice in the sites list, so 9 of the 153 are repeats; `test_b_run_end_at_site`, ~140 s):

| config | at | adjacent | across | fail | frontage buildings a run (taking rooms) | underground | rooms on tall buildings |
|---|---|---|---|---|---|---|---|
| RC3 (end off, tall off) | 11 | 0 | 4 | 138 | 10.77 (10.71) | 1 373 (40.8 %) | 0 |
| end off, tall on | 11 | 0 | 4 | 138 | 10.77 (10.77) | 1 373 (40.8 %) | 8 |
| end on, tall off | 111 | 12 | 0 | 30 | 8.49 (8.44) | 1 629 (48.4 %) | 0 |
| **shipped (end on, tall on, HQ 10)** | **111** | **12** | **0** | **30** | **8.49 (8.49)** | **1 628 (48.4 %)** | **6** |
| shipped, across off | 111 | 12 | - | 30 | 8.49 | 1 628 | 6 |
| shipped, HQ 6 | 105 | 12 | 0 | 36 | 8.33 | 1 645 | 6 |
| shipped, extend 2 | 112 | 11 | 0 | 30 | 9.25 | 1 641 (48.8 %) | 5 |
| shipped + sites on a straight run | 138 | 7 | 0 | 8 | 7.91 | 1 730 (51.4 %) | 6 |
| shipped + sites on a straight run, HQ 6 | 132 | 7 | 0 | 14 | 7.75 | 1 748 | 6 |

Every row: 0 rooms widened past the step reach, 0 street fallbacks, every step inside the 6-lot span, every frame within
the cap (`test_b_street_run`, `test_b_run_end_at_site`). **Cost** of the shipped end: 2.3 fewer frontage buildings a run
(10.77 -> 8.49), underground 40.8 % -> 48.4 %. **Tall rooms** add 0.05 room-taking buildings a run and 6 rooms (8 with
the end off) and do not change the end count (the end slot already allowed the site's own tall building; tall
neighbors were not the blocker).

**Can we reach 100 %?** Not with the brief's levers: 123 of 153 (80 %). The 30 exceptions (each keeps RC3's pick, with
RC3's "own building at the end" only inside the last layer's step reach, so the step span holds):
- **No straight run passes the site (23):** the street beside the site's own building is shorter than the walk (17
  lots; 0-14 on these sites), so no straight run can end by it, and no edge neighbor stands on a longer one. Seed 1 B3
  (park, 12 lots), C3 (6); seed 2 C1 (park, 13); seed 3 B3 (5), C3 (3); seed 4 C2 (park, 10), C3 (13); seed 5 B3 (13),
  C3 (14), D2 (park, 11); seed 6 B3 (5), C3 (13), D2 (park, 8); seed 7 A3 (13), B3 (0), C1 (13), C3 (1); seed 8 C2
  (park, 4), C3 (5), D2 (park, 14); seed 11 B3 (13), C1 (9), C3 (13).
- **No run that ends by the site seats the web (7):** runs end there (3-18 each), but their frontage cannot seat the
  fullest web inside the step reach: seed 1 C2 (park), seed 2 C3, seed 3 C1 (park), seed 4 B3, seed 5 C1, seed 5 E2
  (park), seed 6 E2 (park).
With `site_on_straight_run` (the station takes the nearest building that fronts a long enough straight street): 145 of
153; the 8 left are "no seat" (seed 1 C2, 2 C3, 4 B3, 5 C1, 6 E2, 7 C3, 8 B3, 8 C3). Reaching 100 % from
there needs one more relaxation (designer): a second room on a building at the next storey of the same layer, or a
thinner seat check (the real web instead of the fullest).

## RC4b: sites on straight runs + stacked floors (port-b/rc4b)

The designer, 2026-11-16, on RC4's 123 / 153: "make that change, and do the extra floors to reach the last few." and "We
need to make a dedicated pass at the HQ netrun design, as I want it to be a unique thing. ignore it till after this
porting session." So `site_on_straight_run` is on, a seat relaxation seats the rest, and the HQ netrun is out of the
target (RC4's behavior, kept exactly: no stacked floors on it; its run and rooms are identical to RC4's on every seed,
`test_hq_netrun_unchanged`).

- **Sites on straight runs (`site_on_straight_run` true):** a site takes the nearest free building cell that fronts a
  straight main-network street long enough for an 8-layer walk to end at it (`BCityMap.fronts_run`). The stations move,
  so every city raid cut changes (below).
- **Stacked floors (`run_stack_storeys` 1, `run_stack_under` true; `BStreetRun.place_rooms`, `_take_above` / `_take_under`
  `stack`):** a room that finds no slot inside its layer's step reach (it would widen) first takes a second room on a
  frontage building of the layer a storey up (then down), inside the building's floors and its storey cap; then the
  lower level under a run street lot whose road-level room (subway / utility, tier 0) is taken: the same kind, tier 1,
  `underground_depth_bu` (clamped by the frame rule). Rooms RC4 seated never move; only runs that could not seat now can,
  so the pick may choose a run that ends at the site. The record carries `stacked` (+-n storeys, -1 below grade).
- **Why below grade:** the 8 last failures (seed 1 C2, 2 C3, 4 B3, 5 C1, 6 E2, 7 C3, 8 B3, 8 C3) are runs whose frontage
  near the site is mostly lots with neither a drawn building nor open land (each such lot holds only its under-road
  room), so a layer of 4 rooms finds 2-3 slots in its 5-lot window. A second storey needs a building: on the sample no
  room ever takes a stacked storey (0); the lower level under the road seats all 8 (15 rooms).

Measured on seeds 1-8 and campaign 11 (`test_b_run_end_at_site`, ~180 s): 135 non-HQ netruns (each seed's sites; the 18
HQ netruns, the HQ listed twice per seed, "HQ: deferred"). Frontage buildings a run over all 153 netruns.

| config | at | adjacent | across | fail | frontage buildings a run | underground | stacked rooms (storey / below) |
|---|---|---|---|---|---|---|---|
| RC4 (sites at the nearest building, no stack) | 93 | 12 | 0 | 30 | 8.49 | 1 628 (48.4 %) | 0 |
| sites on, no stack (RC4's measured lever) | 120 | 7 | 0 | 8 | 7.91 | 1 730 (51.4 %) | 0 |
| candidate: sites on + the real web seat check, no stack | 130 | 3 | 0 | 2 | 7.77 | 1 776 (52.8 %) | 0 |
| candidate: sites on + stacked storeys only | 120 | 7 | 0 | 8 | 7.91 | 1 730 (51.4 %) | 0 |
| **shipped: sites on + stacked floors (storeys + below grade)** | **135** | **0** | **0** | **0** | **7.65** | **1 808 (53.7 %)** | **0 / 15** |
| shipped + the real web | 135 | 0 | 0 | 0 | 7.65 | 1 808 (53.7 %) | 0 / 15 |
| shipped, stacked storeys 2 | 135 | 0 | 0 | 0 | 7.65 | 1 808 (53.7 %) | 0 / 15 |
| stacked floors, sites off | 99 | 13 | 0 | 23 | 8.20 | 1 696 (50.4 %) | 5 |
| shipped, extend 2 | 135 | 0 | 0 | 0 | 8.29 | 1 823 (54.2 %) | 16 |
| shipped, HQ 6 (HQ: 12 at, 6 fail) | 135 | 0 | 0 | 0 | 7.49 | 1 826 (54.3 %) | 15 |
| shipped, run_underground_share 0.30 | 135 | 0 | 0 | 0 | 7.65 | 1 744 (51.8 %) | 15 |
| shipped, run_underground_share 0.25 | 135 | 0 | 0 | 0 | 7.65 | 1 695 (50.4 %) | 15 |

HQ (deferred, every row but HQ 6): 18 at, 0 fail. Every row: 0 rooms widened past the step reach, 0 street fallbacks;
every step inside the 6-lot span, every frame within the cap (`test_b_street_run`, `test_b_run_end_at_site`), rooms on
tall buildings 6. **Both candidates:** the real web alone leaves 2 (it needs the web wherever a run is picked: the camera
polyline `street_polyline(id, layers)` would have to take the street; an API change), and with stacked floors it adds
nothing; stacked floors reach 0 alone. **Shipped: stacked floors** (smaller cost: no API change, same numbers).
**Cost** against RC4: 0.84 fewer frontage buildings a run (8.49 -> 7.65; 0.26 of it from the stacked floors, the rest
from the moved sites), underground 48.4 % -> 53.7 %, 15 rooms on the lower level under the road. Every non-HQ netrun ends
**at** its site (the site's own building, or under its own lot for a park site).

**Underground share** (designer: "About 40 % underground is fine"): 53.7 %, above RC3's 40.8 % and RC4's 48.4 %; most of it
is forced (runs that end by the site pass frontage with no building), so `run_underground_share` barely moves it (0.25:
50.4 %). Shipped at 0.35; `test_b_street_run`'s band is now 30-55 %. Open question for the designer (DECISIONS RC4b).

**City raid cuts with the moved sites** (`test_b_city_map` `test_rc4b_moved_sites_cut_legal_raids_on_the_sample`, seeds
1-8 + 11, every road raid from every station x 1-3 lanes and every site raid x 1-2 lanes, the shipped last-stretch cut):

| stations | cuts | validator-legal, every path cell a real street, every path ending at the HQ | needed a retry | fewer lanes than asked | plain (no stops) cut |
|---|---|---|---|---|---|
| RC4 (nearest building) | 675 | 675 | 10 | 16 | 0 |
| **RC4b (sites on straight runs)** | **675** | **675** | **4** | **13** | **0** |

No new fallback rung: every cut lands on RC1's ladder (the first try or a coarser retry / fewer lanes), none on the plain
cut. Saves: a city save restores the same stations and city (`test_b_city_map` `test_city_mode_campaign`,
`test_b_campaign_save`).

## What stays the prototype's

Every rule given a layout and a web: the raid rounds, units, slots, docks, placement, the street generator, fights. The
prototype has no 3D city; its goldens keep proving the rules on its own layouts (golden mode).
