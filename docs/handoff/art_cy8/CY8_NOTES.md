# CY8 notes (art/cy8-city-look, from 8786c0ce7; not merged)
Sheet: D:/rc_tmp/critic/cy8/cy8_sheet.png (plate | 1253de009 | CY8). Capture: tools/b_capture/cy8/cy8_capture.tscn (cen3_capture + --probe), seed 7, 1280x720.

## What changed (decision-log style, for the port's DECISIONS.md)
1. Map grade (CY6): BMapLook GRADE_EXPOSURE 2.6 -> 3.4, GRADE_GAMMA 0.8 -> 0.75, GRADE_CONTRAST 1.0 -> 0.85, GRADE_SOFTEN_PX 1.1 -> 1.7.
   Map pose crop luma 47.6 -> 66.0 (plate 64.6), sd 42.6 -> 42.6 (plate 28.7: the speckle sd is neon/windows, not lowered further).
2. Hills (CY7): the hills are the city_ground chunk meshes (Buildings/Merged_*), not OuterLand (null on the map). Their lavender was
   the violet ground ramp / ground_mul. New ground-shader path: albedo above world y 12..60 BU (r6_hills_from) times r6_hills_mul
   (0.28,0.32,0.42 cool dark) with ridge relief (r6_hills_relief: normal bend 1.3, albedo swing 0.8, 26 BU blobs). Set in
   CityMaterials.ground (the view's r6 block does not run on the map). terrain_colors rock/snow darkened (0.16,0.16,0.21 / 0.30,0.31,0.38).
   Hills region (cam B) luma 98.5 -> 50.5, sd 43 -> 29. Not the 25-30 target: the map grade floor (contrast 0.85) lifts blacks to ~19.
3. Zoom road (NR18): config-driven zr_asphalt (0.17,0.16,0.23), zr_paint_white/yellow, zr_sheen (shader uniforms `sheen`) added and
   passed in CityZoomRoad. NO PIXEL CHANGE in the zoom frames (road band luma 3.4 before and after; even asphalt set to pure red changed
   nothing, lane lines unchanged). ZoomRoad node has fade_in 1.0, mesh visible, asphalt set, yet the frame's lower third is not its output.
   Not solved: the road band in this pose is drawn by something else (suspect the netrun street stage / ground pass compositing, or the road
   layer being composited under an opaque pass). Item 3 DIFFERS.
4. Look tests: no existing test pins these numbers (grepped); no re-pin needed. test_city_plate_parity: see RESULT.

## Files
scripts/city3d/city_config.gd, city_materials.gd, city_zoom_road.gd, scripts/ui/b/b_map_look.gd, shaders/city/city_ground.gdshader,
shaders/city/city_zr_road.gdshader, tools/b_capture/cy8/*.

## NEEDS (build / next art)
- Zoom road: find which pass paints the lower third of the street-pose frame (change to zr_asphalt has no effect); then the lift applies.
- Traffic on the road at this zoom is build's.
- Hills: if darker is wanted, lower the map grade contrast floor for the hills only (a mask in city_map_grade) or lower r6_hills_mul.

## CY8B (zoom road under the netrun section; sheet D:/rc_tmp/critic/cy8/cy8b_sheet.png; capture `--street_only --probe_earth`)
Result: item 1 verified, the lead was wrong; item 2 NOT done (needs a ruling). Zoom frames 025/070/200 unchanged (lower-third luma 3.3).
- The section earth is not the painter: in this pose `rooms3d._earth` is null (no SectionEarth node). ZoomRoad (visible, fade 1.0) is a ground plane
  seen edge-on by the level zoom camera, so it can only show as a line at grade.
- Painter of the lower third: the netrun kit's under-layer cut face, `NetrunLot/Kit/*/Layer_under/Strata/Stratum_*` (NetrunModuleKit.strata,
  netrun_module_kit.gd:1213; two kit instances). Hiding only those meshes: lower-third luma 3.3 -> 42.0, showing the purple outer ground
  (not the road) with floating debris cubes. So the band is the designed cut-section rock, vertical, camera-facing.
- Making it read as road is a netrun kit/section decision (strata materials, or a road-coloured top stratum / the strata starting lower), which the
  brief excludes ("no change to netrun rooms behaviour"). Options for the designer: (a) darker-but-lit strata luma 25-35 via solid_k / stratum material
  albedo (kit side), (b) a tilted zoom pose so the ZoomRoad plane is seen from above, (c) accept the cut face as the street's foreground.
- Item 5 (TR1 traffic): not tried; lane traffic would run on the ZoomRoad plane, which this camera sees edge-on, so it will not show here until (b).
- Capture tool: cy8_capture.gd gained `--probe_earth` (earth toggle + per-node hide probe, writes zoom_nostrata.png).

## CY9 (sheet D:/rc_tmp/critic/cy9/cy9_sheet.png; capture flags `--tilt=N`, `--map_only`)
1. Map sharper, same brightness (crop y110..595, 1280x720): luma 65.4 -> 64.9, black floor p5 30.5 -> 9.8, edge sharpness (mean of top 5 % luma gradients)
   86.4 -> 145.2, sd 42.1 -> 59.9 (the extra sd is crisper windows / blocks). BMapLook: GRADE_EXPOSURE 3.4 -> 5.3, GRADE_CONTRAST 0.85 -> 1.0,
   GRADE_SOFTEN_PX 1.7 -> 0.6, new GRADE_SHARPEN_K 0.8 (unsharp mask in city_map_grade, `sharpen_k`) and GRADE_BLACK_PT 0.05 (`black_pt`); both 0 in the
   shader's defaults, so the raid and other users of the shader are unchanged. Gamma 0.75 kept. Neon still pops; the tint is a little more violet-blue.
   Note: the capture's --exposure/--contrast/... flags are overwritten by BMapView._apply_grade on refresh; tune the BMapLook constants instead.
2. Zoom tilt: the street camera that renders is CityNetrunLot.parked_cam (zr_pz2_pitch_deg 9), not BStreetStage.e_cam. New config zr_cy9_tilt_deg
   (default 0 = CY8) added to its pitch. Tried +12, +20, +28, +40 (+55 breaks the facade into flat roofs). Lower-third luma (y480..710): CY8 4.7 / 3.4,
   +12 5.7, +20 6.2, +28 6.3, +40 7.2. NOT the 25-35 target: the lower third stays the Strata cut face (CY8B), the ZoomRoad plane never shows as asphalt;
   a tilt only squashes the facade and darkens the top. Frames 025/070/200 are identical in every set (the capture's wheel zoom does not animate those
   frames), so no pop is visible, but also no transition was verified.
   Recommended tilt: none shipped (0). If one is wanted regardless, +12 (facade intact, smallest change). The road needs the strata cut face removed or lowered (kit side).
3. TR1 traffic: not merged; with the road not visible at any tilt there is nothing for it to run on. Merge port-b/tr1 c0cf4a95d only after the strata fix.

## CY10 (sheet D:/rc_tmp/critic/cy10/cy10_sheet.png; capture flags `--near=`, `--road=`; `--tilt` now defaults to the config)
1. Map halfway (crop y110..595; my metric, same for all three): CY8 luma 65.4 / p5 30.5 / sharp 116, CY9 65.4 / 9.8 / 188, CY10 65.7 / 21.6 / 153.
   BMapLook: GRADE_EXPOSURE 4.35, GRADE_CONTRAST 0.925, GRADE_SOFTEN_PX 1.15, GRADE_SHARPEN_K 0.4, GRADE_BLACK_PT 0.025 (all midpoints; luma held without retune). 2x crop: crisper than CY8, speckle between CY8 and CY9.
2. Road: zr_cy9_tilt_deg 12 (default). Stripping the strata only exposes purple outer ground + debris cubes (CY8B), and the world ZoomRoad plane is not
   at the lot's street (it draws as a band across the facade), so it is not used. New: a lot-owned road plane (`CityNetrunLot._make_road`, shaders/city/city_cy10_road.gdshader,
   cfg zr_cy10_road_show / road_m 40 / road_drop_m / asphalt / sheen_k / near_m 40 / hole_m 1) at grade in front of the section's cut face, asphalt + white edge lines +
   yellow dashed centre + faint sheen, unshaded, road luma ~30. The strata stay (hidden under the plane; the cut face below it is not needed). The plane is
   cut out over the under rooms' columns (+hole_m) so they and the cut face stay visible; a road over them would hide them. The kit's near plane is zr_cy10_near_m (40) while the road
   shows (it was zr_pz2_near_m 12, which clipped the road to a 12 px strip). Side effect: the neighbouring real tower at the right of the frame now appears.
3. Frames 025/070/200 are identical to each other in CY9 and CY10 alike: the capture's wheel_zoom(false) (zoom OUT to the city) is refused by its guard in the street pose and the lot is parked
   (hold 1), so no zoom plays. Not shown: a map -> jack-in transition (needs the dive, which the capture does not drive).
4. Room pose: before/after crop on the sheet. The framing differs because the CY9 "before" has tilt 0 and CY10 tilt 12 (ruled), not because of the road; the rooms, stickers and holes read the same.
5. TR1 traffic: not merged (no time in this round). Lane traffic would run on the lot's road plane (stage x along the street, z 0..road_m), not the world ZoomRoad.

## CY11 (sheet D:/rc_tmp/critic/cy11/cy11_sheet.png; capture flags `--set=<CityConfig prop>=<value>` (repeatable), `--road=0` = no road)
1. Road: shaders/city/city_cy10_road.gdshader rewritten, lit (kit layer: LotKey + lamps), blend_mix. World-space (kit metre) noise at several scales: grit, patches,
   utility trench, clustered cracks (cellular), tyre ruts (2 per 3.5 m lane), oil, a dark gutter at the curb; worn/broken edge, lane and centre paint; puddles (fbm threshold, hard
   edge, flat normal, roughness .04) mirror the facade by a screen-space march on hint_screen/depth textures (40 steps, bisect refine), faint blurred wet reflection elsewhere.
   Config zr_cy11_* (+ zr_cy10_asphalt 0.03). Road luma (x380..1280, y440..590): CY10 37.3 -> CY11 34.2. Self-lit share zr_cy11_lift_k 1.0 (the key alone left the road ~5).
   Known: reflections of windows streak horizontally where the march hits at grazing angles; the SSR sees only what is on screen.
2. Cut: the road is ONE plane; the hole edges are projected in the shader at the cut face's top and the road is removed between those SCREEN x (vertical line at any camera).
   Measured (rows y440..580): CY10 hole edge x 369 -> 347 (slant); CY11 373 at every row. Room outline x (orange) 196..374 with the cut off (--road=0), CY10 and CY11: equal.
   The brief's "cut shifts the rooms" was not reproduced: the rooms never moved, the slanted road hole edge read as the bend.
3. Map capture IS the real in-game map view: tools/b_capture/cy8 runs res://scenes/b/b_game.tscn, game.new_campaign(seed 7), BMapView at the project's 1280x720 canvas,
   through BMapView._apply_grade (BMapLook grade, city_map_grade shader). Park: solace_park_lawn_tones (6 muted greens: dark/mid/light/yellow-green/blue-green/olive, lot-sized
   patches, CitySolaceParkKit.lawn_tone) and 19 tree colours (16 greens, 3 accents: blossom, autumn orange, red). Park crop luma 142 -> 101, saturation 0.46 -> 0.38.
   DIFFERS: the blossom/autumn trees do not show at the map zoom (trees render as ~15 % of albedo through the toon ramp: a pure red test tree shows dark red); a visible accent needs
   a tree-shading change (not colour only).
4. Links (white heavy lines, 3D CityMapMarks MarkLink; no hover variant exists): own material, zr_cy11_link_gain 0.7 (was 2.4), width 4.5 px (7), white core 0.05 (shader uniform core_white, default 0.35 so the street is unchanged). Station footprints and the 2D red raid route unchanged.

## CY12 (sheet D:/rc_tmp/critic/cy12/cy12_sheet.png; capture flag `--set=zr_cy12_debug=1` shows the puddle mask, red = puddle, green = rim)
1. Streaks in CY11 came from (a) the wet-reflection term on the whole road (grit-bumped normals + blurred SSR, lod 3), (b) puddle noise stretched along x
   (fbm(w * vec2(0.11, 0.2))) so the puddles were horizontal bands that merged into one mirror, (c) 6 cm grit / 0.1 m cracks / paint wear noise aliasing in the 5x
   foreshortened view (grazing view: a pixel spans several cycles). Fixed: no reflection outside the puddles (wgt_w = 0, zr_cy11_wet_refl_k unused), isotropic puddle
   noise (w * 0.13 + w * 0.9 + ruts + gutter + low spots), grit fades to its mean by fwidth, normal strength 0.6, SSR lod 1.
2. Dry base: roughness 0.7-0.98, specular 0.12 (0.5 in puddles), tyre wear 0.15, trench 0.2. Puddle: roughness 0.04, flat normal, damp rim (darker, roughness 0.35).
   Puddle coverage 15.6 % of the road region (x380..1280, y440..590 of the street frame; zr_cy11_puddle_thr 0.575, refl_k 1.4).
3. Paint: widths 2x (the view compresses z), wear noise low frequency (w * vec2(0.45, 0.8)), zr_cy11_wear_k 0.55 (higher = LESS worn), paint_k 0.7. Visible, broken, faded.
4. Road luma incl. paint 40.9 (p5 19.4, p95 90); the dry asphalt alone ~35 (before the paint, 35.2). Gutter kept.

## CY13 (sheet D:/rc_tmp/critic/cy13/cy13_sheet.png; debug mask `--set=zr_cy12_debug=1`)
1. Puddles: low-frequency warped fbm (w*0.06 + a 3 m domain warp, 0.3 mid detail at 0.1 weight, no 0.9 speckle) merges them into a few big blobs, some spanning lanes; zr_cy11_puddle_thr 0.595 -> 15-17 % coverage (thr 0.585 = 20 %, 0.605 = 12.5 %). Damp rim kept.
2. Reflection: 8-tap jittered disc (per-pixel angle, radius 0.4-1.6 % of the screen growing with ray length) over mip 2; the blocky rectangles are smears, neon/windows still readable.
3. Paint: marked lines are the near and far edge, the dashed yellow centre and one dashed white divider per side; dashes have per-cell random start/length/gaps, broken edges, wear, tyre-track and grime fade (pk). Colours unchanged uniforms (config); luma incl. paint 38.4 (CY12 40.9).

## CY14 (sheet D:/rc_tmp/critic/cy14/cy14_sheet.png)
1. Puddle edge: the mask ramp is centred on the threshold (same coverage, 15-17 %) and at least max(0.03, 2.5 * fwidth(pn)) wide; the mirror weight is smootherstep of the mask (fades in over the ramp into the damp rim) and the reflection blur grows toward the edge (x1 .. x2.5).
2. Near edge line (rz = edge_m): strength 0.45 and a patchy grime fade (fbm, up to -45 %): row mean 138 -> 93 (CY13 -> CY14), the dashes read 100-160 so it no longer outshines them. Far edge, centre and dividers unchanged.
3. Top-right building "mosaic" in the CY13 capture: NOT the road. Same code, same seed, same capture flags rendered both ways (CY14 run 1 dense mosaic windows, CY14 run 2 and a re-render with the CY12 shader sparse, like CY12). The capture setup (cy8_capture.gd, city_netrun_lot.gd) did not change between CY12 and CY13, and CY13 touched only the road shader and puddle_thr. It is run-to-run variation of the lit windows of the neighbouring tower at the capture frame (not seeded by the capture). Not a regression; no road change needed.

## Ship (every seam the build must take, CY9-CY14)
Branch art/cy8-city-look. Take whole files unless noted; all tuning is CityConfig (content/config/city_config.tres, defaults below).
- Road: shaders/city/city_cy10_road.gdshader (new; CY10 plane, CY11 rewrite, CY12-CY14 finish), mounted by scripts/city3d/city_netrun_lot.gd (road plane, screen-space cut, near/far planes) with scripts/city3d/city_materials.gd (+4 lines) and city_zoom_road.gd (+4), shaders/city/city_zr_road.gdshader (+3), city_ground.gdshader (+19).
- Config keys (scripts/city3d/city_config.gd): zr_cy9_tilt_deg 12.0; zr_cy10_road_show true, road_m 40, road_drop_m 0.05, near_m 40, hole_m 1.0, sheen_k 0.1, asphalt (0.03,0.03,0.042); zr_cy11_grime_k 1.0, crack_k 0.8, gutter_k 1.0, paint_k 0.7, wear_k 0.55 (higher = less worn), puddle_thr 0.595 (higher = fewer; 0.585 = 20 %, 0.605 = 12.5 %), refl_k 1.4, wet_refl_k 0.04 (unused since CY12), rough_dry 0.5, lift_k 1.0 (the road is self-lit; the kit does not light it), edge_m 3.2, sky (0.02,0.02,0.05), ssr_steps 40, ssr_step_m 0.5, ssr_grow 1.09; zr_cy11_link_gain 0.7, link_w_px 4.5, link_core 0.05; zr_cy12_debug 0.
- content/config/city_config.tres carries 2 changed values (check the diff vs main when merging).
- Map look: scripts/ui/b/b_map_look.gd, b_map_view.gd (+2), shaders/city/city_map_grade.gdshader (grade: exposure 5.3, unsharp, black point), city_solace_park_kit.gd (lawn tones, tree colours), city_map_marks.gd + shaders/city/street_link.gdshader (links: own material, gain, width, core_white).
- Constants in the shader that are not config (CY13/CY14): puddle warp 3 m, noise scale 0.06, ramp >= 0.03, refl blur 0.4-1.6 % of the screen (x1-2.5 at the edge), 8 taps; paint: one dash divider per side, near edge 0.45 with grime fade.
- Debug levers (capture only): `--set=<CityConfig prop>=<value>` (repeatable), `--set=zr_cy12_debug=1` (puddle mask: red puddle, green rim), `--road=0`, `--tilt=`, `--near=`, `--street_only`, `--map_only`.
- Tools: tools/b_capture/cy8/* is capture only, not shipped to the build.
- Known: the SSR sees only what is on screen; reflected windows are smeared rectangles by design (fuzzy 8-tap). Capture windows of the neighbouring tower vary run to run (item 3 above).
