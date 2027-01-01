# Raid holo planning board (RV5, A-211): plate to Godot map

The user picked the v5 raid planning board (A-211). The v5 plates (`D:/rc_tmp/critic/alts/raid_a207/raid_03_view_v5.png`,
`raid_04_place_v5.png`) were made outside Godot (Blender + PIL, `raid_a207/src`). In the game the board is drawn on the
LIVE procgen city. Every number lives in `RaidHoloLook` (`scripts/data/raid_holo_look.gd`, shipped values
`content/raid/raid_holo_look.tres`), read-only at runtime.

## Tools

| tool | what | run |
|---|---|---|
| `tools/raid/import_holo_recipe.gd` | Reads `raid207.json` (v5 section, plus `holo` / `colors`) and writes the .tres. Fields the JSON lacks (ping, edge thresholds, cell inset) are kept. Prints one `IMPORT field: old -> new` line per field. | `godot --headless --path . -s tools/raid/import_holo_recipe.gd -- [--json=..] [--dry]` |
| `tools/raid/holo_parity_capture.tscn` | Drives the real game to the plates' state; writes `plan_rest`, `plan_place`, `ping_mid`, `transition_mid`, `ping/ping_NN`, `sbs_*` (game and plate side by side), `diff_*` (abs diff x3), and `parity.json` / `parity.md` with the per-element checks and the frame-time A/B. | `python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1920x1080 --fixed-fps 30 res://tools/raid/holo_parity_capture.tscn -- --out=<dir>` |
| `tools/raid/holo_lab.tscn` | The same state with sliders bound to a working copy of RaidHoloLook (fade, wire, grid, outline, ping, cells), live ping or a stepped ping sequence, and "Save to .tres". `--auto=1` saves one stepped ping and quits. | `python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/raid/holo_lab.tscn -- --out=<dir> --group=lab` |

## Recipe key to field (`import_holo_recipe.gd`)

Round 36 scale: 1 lot = 6 BU = 12 m; plates render at 2880 x 1620, output 1080p. Round 36 lots map 1:1 onto city map lots.

| raid207.json key | RaidHoloLook field | conversion |
|---|---|---|
| `v5.camera.pitch` / `.yaw` | `pitch_deg` / `yaw_deg` | as is |
| `v5.camera.ortho` | `frame_lots` | / 6 (BU per round 36 lot); the game's ortho = frame_lots x CityConfig.lot_bu x width / 1920 |
| `v5.board` | `plate` | rgb |
| `holo.grid_col` | `grid_col` | rgb |
| `holo.grid_step_bu` | `grid_lots` | / 6 (BU per round 36 lot: the 10 m grid at the plates' share of a lot) |
| `holo.grid_w_px`, `holo.grid_gain` | `grid_px`, `grid_gain` | as is |
| `holo.grid_falloff_lots`, `holo.grid_floor` | `grid_fall_lots`, `grid_floor` | as is |
| `v5.body_fill.col` + `.a` | `fill` | rgb + alpha |
| `holo.edge_col`, `v5.edge_gain` | `wire`, `wire_gain` | as is |
| `holo.edge_glow1[0]`, `holo.edge_glow2[1]` | `glow_px`, `glow_k` | as is |
| `v5.falloff.r_lots` / `.floor` / `.detail_k` / `.detail_pow` | `fall_lots` / `fall_floor` / `facet_k` / `facet_pow` | as is |
| `colors.target` / `.then` / `.end` | `target` / `then` / `end` | rgb |
| `v5.colour_outline.thick_px` | `outline_px` | x 1080 / 1620 |
| `v5.colour_outline.gain`, `.normal_thr` | `outline_gain`, `outline_normal_edge` | as is |
| `v5.colour_outline.glow2` | `outline_glow_px`, `outline_glow_k` | px x 1080 / 1620, gain as is |
| `v5.keep_stop_r_lots` / `_min_n` / `_min_area_lots2` / `_reach_lots` / `_max_n`, `v5.keep_cell_r_lots` | `keep_stop_lots` / `keep_min_n` / `keep_min_area_lots2` / `keep_reach_lots` / `keep_max_n`, `keep_cell_lots` | as is |
| `v5.v5.cell_free` + `cell_fill_a`, `cell_held` + `cell_held_a`, `cell_other_k` | `cell_free`, `cell_held`, `cell_other_k` | rgb + alpha |
| `v5.v5.pin_px`, `pin_lift_px`, `drag_px` | `pin_px`, `pin_lift_px`, `drag_px` | as is |
| (not in the JSON: new in the port) | `ping_*`, `normal_edge`, `depth_edge`, `above_bu`, `cell_inset`, `lane_px`, `leg_px`, `drag_off_px` | game-side defaults |

## Plate element to node, uniform and field

| plate element | Godot node / code | shader uniform | RaidHoloLook field |
|---|---|---|---|
| Planning camera (pitch 60, yaw 135, ortho) | `BRaidView._rv5_camera` (the A-205 tween to it and back stays) | `CityView3D.camera` | `pitch_deg`, `yaw_deg`, `frame_lots` |
| Transition fade (one uniform) | `BRaidView._rv5_process` eases `_rv5_k`; `CityView3D.set_holo` | `city_post.gdshader holo_k` | (RaidNoirStageLook `holo_s`) |
| Dark table plate | `CityView3D` post quad (`Post`) | `holo_plate` | `plate` |
| 10 m street grid, x-rayed through buildings | post, `holo_board()` (view ray carried to the stop's ground) | `holo_grid`, `holo_grid_col`, `holo_grid_fall`, `holo_ground_y`, `holo_above` | `grid_*`, `above_bu` |
| Ghost body | post | `holo_fill` | `fill` |
| Cyan wire + glow | post, `holo_edges()` (depth / material = form, normal = facet) | `holo_wire`, `holo_wire_k`, `holo_glow` | `wire`, `wire_gain`, `normal_edge`, `depth_edge`, `glow_px`, `glow_k` |
| Value fade from the active stop | post | `holo_centre`, `holo_fall` | `fall_lots`, `fall_floor`, `facet_k`, `facet_pow` |
| Sonar ping | post (`holo_ping`: radius, half width, amplitude, wire gain); clock `BRaidView.rv5_ping_t` | `holo_ping` | `ping_period_s`, `ping_lots_s`, `ping_width_lots`, `ping_amp`, `ping_wire`, `ping_reach_lots` |
| Stop / cell building outlines | `CityView3D` `HoloOutlines` node: one outline MultiMeshInstance3D per source chunk-family MultiMesh and stop colour (`set_holo_outlines`, adapter `holo_instance_of`); keep rule `RaidHoloKeep.groups` | `raid_holo_outline.gdshader` `holo_k`, `width_px`, `glow_px`, `glow_k`, `gain`, `normal_edge`, instance uniform `stop_col` | `target`, `then`, `end`, `outline_*`, `keep_*` |
| Route legs in stop colours | `RaidNoirTags._draw_rv5` (`rv5_legs`) | (2D) | `leg_px`, stop colours |
| Stop pins (reticle / flag / heart) on the road | `RaidNoirTags._draw_rv5` (`rv5_pins`, `_marker` without rings) | (2D) | `pin_px`, `pin_lift_px` |
| Cells (free / held legal / others / occupied) | `RaidHoloDraw._cells_v5` on `BRaidBoard` (`rv5`): one grid on the ground (A-218, XCOM-like): each edge and corner once (`RaidHoloDraw.grid_of`), thin edges, brighter corner ticks and corner nodes, a very faint fill; a held item lifts its legal cells' edges, never the fill | (2D, no bloom) | `cell_free`, `cell_held` / `pencil_cell_held` (`held_fill`), `cell_other_k`, `cell_inset` (1 = shared edges), `cell_fill_a` (<= `CELL_FILL_A_MAX`), `cell_edge_px` / `_a`, `cell_tick_k` / `_px` / `_a`, `cell_node_px` / `_a`, `cell_held_edge_k` |
| Lanes (HARM trace + chevrons from the board edge) and count chips at the mouth | `BRaidView._holo_dress` lanes (`intel_lane.gdshader` `core_color` / `glow_color` = Palette.HARM), `RaidHoloDraw.tactics` badges | `intel_lane` uniforms | `lane_px` |
| Pointer item chip (40 px), tray IN HAND | `BRaidView._build_held_chip`, `_follow_held` | (2D) | `drag_px`, `drag_off_px` |
| Removed: map stop tags, core pips bar, pencil snap ring, big drag ghost, hover hatch | `RaidNoirTags` (rv5), `RaidHoloDraw.tactics` (pips skipped), `BRaidBoard` (`rv5` gates `_lay_pencil`, `_draw_hover`, `_draw_held`) | | |

## Marks style: glow or pencil (`marks_style`)
One switch in `raid_holo_look.tres`. A-218: the user ships **pencil** (`marks_style = "pencil"`); set `"glow"` to get the lit marks back (or flip it in the holo lab). Both modes show the same facts in the same places; only the material changes. Plates: glow = `raid_03_view_v6g.png` / `raid_04_place_v6g.png`, pencil = `raid_03_view_v6gP.png` / `raid_04_place_v6gP.png` (RECIPE.md v6g / v6gP, `src/pencil207.json`). The parity tool picks the set by style (`--marks=glow|pencil`, `--plate_set=` overrides).

| element | glow (v6g) | pencil (v6gP) | fields |
|---|---|---|---|
| Route legs | `RaidNoirTags._draw_rv5` lit lines | `RaidHoloPencil` wax (PencilSet, the kit's wax material), in the stop colours brightened for the dark city (`RaidHoloLook.pencil_ink`, A-218) via `GreasePencilMark.ink_override` | `pencil_width_px`, `pencil_value_lift`, `pencil_lighten` |
| Lanes | `intel_lane` HARM trace + chevrons | wax in HARM with a two-tick head (`PencilShapes.arrow`) | `pencil_lane_k` |
| Stop / cell buildings | 3D outline MultiMesh (`raid_holo_outline.gdshader`) | one wax loop per cluster of touching buildings, round the screen hull of footprint and roof (`RaidHoloPencil.building_loops`), grown `loop_grow_px` | `pencil_loop_k`, `loop_grow_px` |
| Core | lit holo hex prism | wax hexagon over the core's base | `pencil_core`, `pencil_core_k` |
| Stop pins | dark disc + glyph | white vinyl disc sticker (`VinylSticker` CIRCLE) with the glyph in the stop colour | `pin_px`, `pin_lift_px` |
| Lane chips, crew post | drawn plates (`RaidHoloDraw`) | word stickers: chips on white vinyl, URSA POST on kraft | `sticker_step` |

PencilLint: the wax is cut where it enters a HUD reserved rect, a sticker, or leaves the board's safe rect (`RaidHoloPencil.clip_strokes`). Stickers sit under the wax.
