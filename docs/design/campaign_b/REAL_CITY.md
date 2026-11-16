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

View API (`BCityMap`): `room_lot(site, street, node) -> {lot, cell, pos, street, along, bid, building}`,
`street_polyline(site, layers)` (lot centers, for the camera), `site_place(id)`, `place_at(col, row)`.
The camera zooms to those exact buildings (art: LOD as it zooms, the final street lighting).

## What stays the prototype's

Every rule given a layout and a web: the raid rounds, units, slots, docks, placement, the street generator, fights. The
prototype has no 3D city; its goldens keep proving the rules on its own layouts (golden mode).
