# Netrun 3D: composer bridge (N3D spike 3: wired)

The N3D spike restarts only the renderer. The layout engine stays: `NetrunKitInput` (the run's rooms, links, frontage
buildings and PG8a volumes) and `NetrunKitCompose` (its rules, tests and seeded draws). This note shows how its
placements map onto `NetrunModuleKit` instances. The stub is `scripts/city3d/netrun_diorama_bridge.gd`
(`NetrunDioramaBridge.slice_from`). Spike 3 wires it into the street view through `NetrunN3dStage`, behind
`CityConfig.zr_n3d_on`.

## Frames
- Composer: kit px, x from the street's left edge, y down, grade at 0.
- Diorama: stage metres, x along the street (centred on 0), y up, z toward the camera, facades at z 0, the ground cut
  at `dims.cut_z`.
- Map: `x_m = x_px / px_per_m - width_m / 2`, `y_m = -y_px / px_per_m` (`NetrunKitDef.px_per_m`, 80).
  One column (360 px) is 4.5 m; a storey (240 px) is 3.0 m; a band (260 px) is 3.25 m.

## What maps to what (spike 3)
| Composer | 3D module | State |
|---|---|---|
| room (col, row, up, kind, state, name) and its composed rect `res.rooms[id]` | `room()` shell cut open at z 0 (up) or `cut_z` (down), props and light preset by kind, light by state | done |
| `res.picks[id]` kind and variant (neighbour-aware) | the room kind (light preset); the pick string seeds the room's variant: prop set (`room_look.kind_props`), mirror, wear, light temperature; corp / work host by the building over it | done (spike 4) |
| building span (bid, x0, x1, storeys, type, age) | `facade()`: family and A-208 wealth by type (`bridge.type_family` / `type_wealth`), corp fronts dressed | done |
| PG8a ground bands (`inp.bands`) | `strata()` slabs, thickness by kind (`bridge.strata_m`), the last to the section floor | done |
| PG8a volumes (sewer sections, cable vaults, sumps, pump rooms, duct banks, the deep corridor) | `sewer()` per sewer section, `gallery()` per other volume (inset into its column, shifted down into free ground when it meets a room; big first), duct banks as cable bundles (at most `max_vols`); the metro / tunnel kinds as `rail_tunnel()` (spike 5; galleries carry their `kind`, `form` and `id`) | done (spike 5) |
| a link that runs under grade (R2c: grade is crossed only inside a shaft) | `stair_shaft()` in its gap, one per gap | done |
| route legs (walked / next / the ahead path to the vault) | L4 pencil (`NetrunN3dMarks`), never 3D geometry (A-214) | done |
| YOU, the picks' numbers and names, the vault (R2c restraint) | L4 stickers, one per room, by state | done |
| signs, shop fronts, street life | seeded on the kit stream from the free frontage: shops or shutters, blades, posters, graffiti marks, a lamp, cars, a drone, steam (no people, A-213) | done (bridge-drawn, not the composer's `_signs`) |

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
