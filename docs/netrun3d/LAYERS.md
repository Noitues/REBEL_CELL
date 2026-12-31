# Netrun 3D: the layer stack (N3D spikes 2 and 3, A-214)

The user's direction: "for the netrun it's not 1 layer does all. We can cheat and make multiple layers." The view is
composited, not rendered as one scene. Each layer is lit and tuned for its own job, and the UI lives only in the 2D
overlay.

`NetrunLayerStack` (`scripts/city3d/netrun_layer_stack.gd`) builds the stack. It draws each layer from the bottom up:

| # | Layer | Built by | Own look (`netrun_3d_kit.tres` `layers.<name>`) | What it holds |
|---|---|---|---|---|
| L0 | `sky` | `NetrunDiorama._build_sky` | exposure, sat, `sky_k`, depth fog in the far-city purple, `far_neon_n` / `far_neon_k`, `lanes_n`; `res_k` 0.5 | the sky card, two skyline bands, far holo boards and halos, sky lanes (A-208 magenta / cyan / violet) |
| L2 | `under` | `_build_under` | exposure, sat 1.3, contrast, its own violet key and ambient, a purple fill, `ramp` (darker with depth), `rim_col` / `rim_k` (pink rims on the cut openings) | strata holed by the voids, the shafts, sewers, galleries, rubble (few, big), foundations, cable runs with a live glowing line, utility boxes |
| L1 | `street` | `_build_street` | exposure, sat 1.3, contrast, the night key, glow, a little volumetric haze | the facades holed by the rooms and shops (corp fronts with fins, a crown, a mast and a holo mark), shop fronts, signs, neon spill, the wet street, the lamp, cars, a drone, steam, turmoil (graffiti marks, posters, patches, shutters, a barricade), rain |
| L3 | `rooms` | `_build_rooms` | exposure, sat, glow threshold (the rooms pop without blowing out), a weak key; room light by route state (`dims.state_light_k`); `res_k` 0.67 | the cut-open room interiors by kind, traces of use (A-213), puddles |
| L4 | overlay | `NetrunN3dMarks` (`scripts/ui/b/netrun_n3d_marks.gd`) | none: the house UI kit | the pencil routes, the hovered room's pencil box, and the stickers |

- **Why this order works (spike 3).** The rooms draw last of the 3D layers, over the under layer (their boxes fill its
  voids, so the void floors never read as black wedges at the tilt) and over the street (the facades are holed where
  the rooms are, and whatever the street layer shows through a hole, such as the ground far behind it, is covered).
  The cost is that rain and street objects never draw over a cut room. The lamp is placed clear of the rooms.
- **Ink (spike 3).** Each 3D layer inks its own geometry with `shaders/netrun3d/n3d_edge3d.gdshader`, a full-screen quad
  that reads the layer's depth and normals. A line goes where the linear depth steps or the normal turns, never across
  a flat face, a texture or a glow. The numbers are `dims.ink3d`. The spike 2 picture-space pass (`n3d_ink2d`) stays
  available but is off (`dims.ink.alpha` 0).
- **Cost (spike 3).** `layers.rooms.res_k` 0.67 and `layers.sky.res_k` 0.5: those layers render smaller and stretch.
- **Overlay placement (spike 3 restraint).**
  - Each tagged room gets one sticker, by state (`dims.tags`): YOU on the current room, a pick sticker "n NAME" on each
    next room, THE VAULT on the vault room.
  - A sticker sits inside its room's top-left. One wider than its room sits just above it.
  - A room's sticker shows only while at least half the room is in frame, except the vault's, which clamps to the frame
    edge.
  - The pencil box shows only on the hovered room. The pencil draws above every sticker.
- **Transparency.** Every 3D layer but the sky renders with a transparent background over the one below.
- **Ink.** The 3D layers above the sky go through the ink outline pass `shaders/netrun3d/n3d_ink2d.gdshader`. It runs a
  Sobel on the layer's luminance and alpha, so a layer's silhouette inks where it meets the layer under it. Its numbers
  are `dims.ink`, or `layers.<name>.ink` for one layer.
- **Camera.** All four 3D layers share one orthographic camera (`NetrunDiorama.pose_transform`). The overlay projects
  stage points through the same maths (`NetrunLayerStack.project`).

## L4: the house UI (docs/STYLE_GUIDE.md)
- **No route or tag geometry in the 3D scene.** `NetrunModuleKit` has no `route` or `tag` module, and a test checks it.
- **Paths are grease pencil on the kit's one wax.** They use `PencilSet` strokes, shaped by `PencilShapes.hand_route`,
  in `NetrunB4Marks.pen_ink` by state: walked lime, next orange, ahead white and dashed. Strokes go along floors and
  through the shaft (`NetrunModuleKit.shaft_path`).
- **State outlines are pencil.** A next room gets a hand box with an overrun past its first corner. A-210 rules out
  look-here circles.
- **Tags are stickers.**
  - YOU and THE VAULT are `VinylSticker`s, with the peel's lifted corner and rest curl.
  - The picks 1 and 2 are `ChoiceSticker` plates on a Button themed `ChoiceSticker.theme_for`.
  - Each sticker shows once, inside `Fx.sticker_safe_rect`.
- **Overlap check.** `PencilLint.violations` runs on the overlay at capture time, and its count is printed into
  `n3d2_timing.json`.

## In the game (spike 3)
- **Switch.** `CityConfig.zr_n3d_on` (on the kit path, `zr_e_kit_on`). When it is on, `BStreetView` makes a `NetrunN3dStage`
  (`scripts/ui/b/netrun_n3d_stage.gd`) instead of the 2D `NetrunKitStage`.
- **Same composer.** The view composes as before and hands the result to `show_run`. The stage subclasses the kit stage,
  so the rooms' boxes, rects, hover, card docking, GO / CITY and the HUD are unchanged.
- **Same framing.** The kit stage's framing rules run first, then every 3D camera takes the same centre and scale.
  `project` is the 3D camera's projection.
- **Resolution.** The stage renders at the window's resolution (the view's `ui_k`). The overlay keeps the game canvas'
  size.
- **Marks.** The view's B4 marks are off on this stage.
- **Capture.** `tools/b_capture/netrun_b4_capture.tscn` with `--seed=6 --mid=3 --tag=n3d3 --timing=60 --dump`, run windowed
  through run_windowed. It writes the three r2c shots, `timing_n3d3.json` (the stage's layers and the root, CPU and GPU
  summed), `slice_n3d3.txt` and each layer alone.

## Spike 5
- **Under (L2).**
  - Each opening (room, shaft, sewer, gallery, tunnel) spills its own light onto the cut face round it (`layers.under`
    `spill_*`), so the strata get pools and falloff.
  - Strata swatches carry `contrast` and `stain`.
  - The metro / tunnel volume is `rail_tunnel()`: ribs, track and lamps, always empty.
- **Street (L1).**
  - A shaft's stair cut runs across the street to the kerb (`stair_cut()`); cars keep clear of it.
  - Turmoil comes from `bridge.wear_street`: boards, shutter, puddles, cable mess. It goes on working buildings only.
- **Rooms (L3).**
  - Each room has a frame (back wall, key side, darkness, soffit, ladder) so neighbours differ in value. The 25 %
    thumbnail check is `tools/netrun3d/n3d5_thumb.py`, run on the capture's `rooms_<tag>_<state>.json`.
  - The layer renders at `res_k_close` once the view is under `close_m`.

## Spike 4
- **Rooms.** Each room's look comes from the bridge (`host`, `variant`, `mirror`, `temp`, `wear`); the lab's rooms fall
  back to a hash of their id. See `NetrunModuleKit.room_look` and `dims.room_look`.
- **Stairwells.** Legs climb above grade only in stairwells cut into the facade (`slice.up_shafts`). The street layer is
  holed over them and the rooms layer draws the stairs.
- **Check.** `NetrunDioramaBridge.leg_violations` lists any route sample outside a room, shaft, stairwell or the street
  band.

## Lab
- **Scene.** `tools/netrun3d/n3d_lab.tscn`. Run it windowed via `python tools/run_windowed.py` only.
- **Sliders.** Per layer: exposure, saturation, ambient, key and glow. Globally: grime, room light and tilt.
- **Save.** It writes the .tres.
- **Capture.** `--capture=<dir> --prefix=n3d2` writes `n3d2_wide.png`, `n3d2_close.png`, `n3d2_layers.png` (each layer
  alone, then the overlay alone) and `n3d2_timing.json` (summed CPU and GPU render time of every layer).
