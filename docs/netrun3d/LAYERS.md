# Netrun 3D: the layer stack (N3D spike 2, A-214)

The user's direction: "for the netrun it's not 1 layer does all. We can cheat and make multiple layers." The view is
composited, not rendered as one scene. Each layer is lit and tuned for its own job, and the UI lives only in the 2D
overlay.

`NetrunLayerStack` (`scripts/city3d/netrun_layer_stack.gd`) builds the stack. It draws each layer from the bottom up:

| # | Layer | Built by | Own look (`netrun_3d_kit.tres` `layers.<name>`) | What it holds |
|---|---|---|---|---|
| L0 | `sky` | `NetrunDiorama._build_sky` | exposure, sat, `sky_k`, depth fog in the far-city purple, `far_neon_n` / `far_neon_k`, `lanes_n` | the sky card, two skyline bands, far holo boards and halos, sky lanes (A-208 magenta / cyan / violet) |
| L2 | `under` | `_build_under` | exposure, sat, contrast, its own key and ambient, `ramp` (darker with depth), `rim_col` / `rim_k` (lit rims on the cut openings) | strata holed by the voids, the shaft, sewer, gallery, rubble, foundations, cable runs, utility boxes |
| L3 | `rooms` | `_build_rooms` | exposure, sat, glow threshold (the rooms pop without blowing out), a weak key | the cut-open room interiors by kind, traces of use (A-213), puddles |
| L1 | `street` | `_build_street` | exposure, sat 1.3, contrast, the night key, glow, a little volumetric haze | the facades holed by the rooms and shops, shop fronts, signs, neon spill, the wet street, the lamp, cars, a drone, steam, turmoil (graffiti, posters, patches, shutters, a barricade), rain |
| L4 | overlay | `NetrunN3dMarks` (`scripts/ui/b/netrun_n3d_marks.gd`) | none: the house UI kit | the pencil routes and outlines, and the stickers |

- **Why this order works.** The under layer's strata are holed where the rooms are, and the rooms draw over it, so
  their boxes fill the voids (the void floors would read as black wedges at the tilt). The street's facades are holed
  (front and back wall) where the rooms are, so the rooms show only through their openings. Each layer keeps its own
  exposure.
- **Overlay placement.** The pencil draws above every sticker. A room's sticker shows only while at least half the room
  is in frame; an edge tag (THE VAULT) clamps to the frame edge.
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

## Lab
- **Scene.** `tools/netrun3d/n3d_lab.tscn`. Run it windowed via `python tools/run_windowed.py` only.
- **Sliders.** Per layer: exposure, saturation, ambient, key and glow. Globally: grime, room light and tilt.
- **Save.** It writes the .tres.
- **Capture.** `--capture=<dir> --prefix=n3d2` writes `n3d2_wide.png`, `n3d2_close.png`, `n3d2_layers.png` (each layer
  alone, then the overlay alone) and `n3d2_timing.json` (summed CPU and GPU render time of every layer).
