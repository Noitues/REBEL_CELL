# Netrun 3D: composer bridge (N3D spike sketch)

The N3D spike restarts only the renderer. The layout engine stays: `NetrunKitInput` (the run's rooms, links, frontage
buildings and PG8a volumes) and `NetrunKitCompose` (its rules, tests and seeded draws). This note shows how its
placements map onto `NetrunModuleKit` instances. The stub is `scripts/city3d/netrun_diorama_bridge.gd`
(`NetrunDioramaBridge.slice_from`); it is not wired to the street view.

## Frames
- Composer: kit px, x from the street's left edge, y down, grade at 0.
- Diorama: stage metres, x along the street (centred on 0), y up, z toward the camera, facades at z 0, the ground cut
  at `dims.cut_z`.
- Map: `x_m = x_px / px_per_m - width_m / 2`, `y_m = -y_px / px_per_m` (`NetrunKitDef.px_per_m`, 80).
  One column (360 px) is 4.5 m; a storey (240 px) is 3.0 m; a band (260 px) is 3.25 m.

## What maps to what
| Composer | 3D module | State |
|---|---|---|
| room (col, row, up, kind, state) and its composed rect `res.rooms[id]` | `room()` shell cut open at z 0 (up) or `cut_z` (down), props by kind, light preset by kind | done in the stub |
| `res.picks[id]` kind/variant (neighbour-aware) | the room kind and later its variant's prop set | kind done; variant: props per variant |
| building span (bid, x0, x1, storeys, type, material, age, wealth) | `facade()` with A-208 grime and clutter_k | done in the stub |
| PG8a ground bands (BAND_STACK: fill, water_table, rock) | `strata()` slabs, value steps from swatches | done in the stub |
| PG8a dressing volumes (cable vault, risers, pump room, sump, valve chamber, metro, deep level) | `gallery()`, `sewer()`, a bore or room shell by kind | stub |
| a gap's shaft (R2c `up_shaft`: grade is crossed only inside a shaft) | `stair_shaft()` and `shaft_path()` for the route | module done; mapping stub |
| route legs (walked / next / ahead) | `route()` bars, the next leg with an arrow | stub |
| YOU, next numbers, vault plates (R2c restraint) | `tag()` | spike only |
| signs, shop fronts | `blade_sign()`, `shop_front()` (named words) | stub |
| street life | `vehicle()`, `drone()`, `steam()`, wet streaks | stub |

## A-213 (no people anywhere): composer rules to delete
The 2D composer on art/netrun-e still emits figures. These rules go:
1. The figured rooms: "a crewed room draws its figured room" (`FIGURED_W1` in `tools/netrun_kit_import.py`, `_room_piece`
   with `crew`). A crewed room maps to `lived` traces in 3D (a screen left on, a cup, a jacket), never a body.
2. The metro platform commuters (`_metro`).
3. The deep-level figures (`_dress_deep`).
4. The `street_life` people (`_street_life`, held off in config today).

A follow-up adds a test that asserts zero figure entries. `NetrunModuleKit` has no figure module, and
`test_netrun_module_kit.gd` checks that no built node is a figure.

## Why this carries over
Every placement in the composer is already a rect plus a kind plus a seeded draw on `NETRUN_KIT_STREAM`. The 3D kit
draws on the same stream, through `ArtSeed` with an "n3d" prefix. So the same street and seed give the same diorama.
The view swaps `NetrunKitStage.show_entries` for a `NetrunDiorama` built from `slice_from(...)`. The hover, pins and
close-view framing keep using the composed room rects, projected through the ortho camera.
