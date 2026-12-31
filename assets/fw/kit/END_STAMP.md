# END_STAMP: VICTORY / DEFEAT spray-stencil stamp over the wheel (NF5, 2026-12-09)
Designer ruling (DECISIONS "morning review ... five rulings", item 3): stencil stamp in the wedge art style; stencil letters go down, layers of paint go down, the stencil peels away; all quick; covers the whole wheel; slightly askew.
Regenerate: `python tools/art_pipeline/port_export/export_endstamp.py kit` (layers + `end_stamp_motion.json`), `... preview` (storyboard + GIFs in D:/rc_tmp/critic/nf5/). The word is drawn by headless Edge from
wv1 `tools/art_pipeline/wheel/endstamp_mask.html` (Big Shoulders Stencil Display 900, the face of the SEND IT stamp and wedge numbers; same Google Fonts load as the generators), traced to vector (418 / 224 points, simplified 0.15 unit). No godot needed.

## Files (refs/end_stamp/<VICTORY|DEFEAT>/, all on one canvas of 1048 x 352 units, centred on the stamp centre = wheel centre (960,468); 1 unit = 1 wheel capture px; `x.png` = 1 px/unit, `x@2x.png` = 2 px/unit)
| layer | what | SVG | PNG |
|---|---|---|---|
| sheet | the stencil sheet (paper #cfc2a2, edge #8d7f61 as wv3 drawTake3) with the letters cut out (even-odd path: letter counters stay as islands, the face's own gaps are the bridges) | flat path | + paper blot / grain, rough cut edge (spray_rough), 2 px darker edge |
| overspray | paint mist on the sheet around the cut edges: 3 halo strokes + ~1000 specks (SVG), speck tile x halo (PNG). Not inside the letters, not past the sheet | yes | yes |
| paint_1 / 2 / 3 | the three coats, bottom to top: full coat (deep), coat eroded 3 units shifted (+2,-2), coat eroded 9 units shifted (-2.5,+2.5), so the edges show the misregistered coats | flat paths | patchy (spray_patch tile as coverage: 1 = .88+.12 p, 2 = .35+.65 p, 3 = .12+.9 clamp(1.25p-.15)), edge rough 1.8 + blur .45 (PAINT_RECIPE sect. 4), grain #3f3859 x .42 |
| word | the three coats pre-merged: the end state left after the peel | yes | yes |
Colours (bottom coat, mid, top): VICTORY (ours) #ff7a1a #ffb21f #ffd21f; DEFEAT (corp) #3a6bff #2fd6ff #bff3ff (alt for a harsher loss: WV.bad #ff2a4a family). Sources in the motion json `words`.
Size: VICTORY 930 x 233 units = 2.5 R1 (R1 = 372), DEFEAT 779 x 233 (same font size). So the word spans the full wheel width and a little beyond; its height is the face's cap height (the face is condensed, so it covers the middle band, not the whole disc; stretching it would be a new font look).
Angle: -7 deg (counter-clockwise), whole stamp about the wheel centre.
## Layer order and blend (all normal blend, straight alpha)
wheel, then paint_1, paint_2, paint_3 (or `word` once all three are done), then sheet shadow (sheet alpha blurred sigma 5, offset (3,6), ink #0b0a10, alpha .55), sheet, overspray (overspray is drawn with the sheet's transform and clipped by it).
## Motion: end_stamp_motion.json (total 1.0 s)
drop 0-.16 (in_quad: scale 1.18->1, y -70->0, rot +4->0, alpha in over .06), squash .16-.24 (1.035 x .955 -> 1, out_cubic), paint 1 / 2 / 3 at .20-.38 / .28-.46 / .36-.54 (in_out_quad sweeps, directions 8, 188, 8 deg: layer 2 comes back the other way),
overspray .20-.50, hold to .62, peel .62-.96 from the top-right corner (fold normal -38 deg), curl 0 -> 172 deg, sheet drifts 80 along n and fades .88-.96. The formulas (fold line, flap affine) are in the json and implemented in `frame()` of the exporter, which the preview uses: the preview is composed only from these layers + the json.
## In Godot
Node2D at the wheel centre, rotation = stamp.angle_deg; children: three Sprite2D paint layers (shader: alpha *= smoothstep(0, softness, r*(1+softness) - s), s = projection on dir_deg normalised 0..1, r = eased phase), `sheet_shadow` (Godot draws the blur / offset copy itself), `sheet`, `overspray`.
Peel = the sheet drawn twice, polygon-clipped on each side of the fold line dot(p,n) = fold_d; the flap uses `draw_set_transform_matrix` with q = (I - (1-cos th) n n^T) p + (1-cos th) fold_d n, darkened x.78 and without overspray once th > 90. Godot draws itself: the shadow, the sweeps, the flap affine, all easing. Do not rely on SVG filters: none are used in the layer SVGs (flat paths only; the bake of the patchy / grain look is in the PNGs, tiles are the existing refs/textures spray_patch / spray_rough / grain).
Not included: panel, box, extra text, holo. The old plain VICTORY / DEFEAT panel is replaced by this.
## Check
Storyboard D:/rc_tmp/critic/nf5/sheet.png (8 frames per word over refs/wheel/idle.png), GIFs end_stamp_victory.gif / end_stamp_defeat.gif in the same folder. The peel fold is subtle at 60 fps (the flap is a foreshortened sheet piece), read it in the GIF.
