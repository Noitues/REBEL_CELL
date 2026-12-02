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
