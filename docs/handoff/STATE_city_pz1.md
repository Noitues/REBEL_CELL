# STATE city (PZ1), branch port-b/pz1 (base 7bd64f0f0)

Brief: docs/handoff/playtest/briefs/PZ1.md. Temp: D:/rc_tmp/port_b/pz1 (sheet.py = sheets + continuity curve).

## Cause (verified on the base capture D:/rc_tmp/port_b/pz1/base, base_in_sheet.png)
Two cities (BMapView "CityBackdrop", BStreetView "StreetCity", same model). The dive started at CityZoomTo.city_pose(fin): a
synthetic camera on the lot at the street's yaw, 4 px/BU, perspective; the map's camera is the grid fit (ortho, yaw 135). So
frame 0 of the dive cut from the whole-city map to a close, rotated frame of another place. Jack-out: the dive back ended on
that city pose and a 0.6 s freeze-frame fade bridged it to the map.

## Done (commits ac03abd13, d64883d60)
- CityZoomTo.start_pose / from_map: the dive's first pose is the map's live camera (same target/yaw/pitch/width, lens
  zr_pz_fov0_deg 1 deg). cam_at's push now also eases heading, pitch, lens and carries the target (offset scales with the
  zoom); identical to before from the city pose. CityView3D.set_iso: far plane + sun shadow range follow a far-back eye.
- CityZoomToRun: start(..., p_map), holds on the first pose until built (<= zr_pz_hold_frames), dive x zr_pz_dive_k, the
  corridor hide melts in after the map's picture (CityZoomStreet.dive_amt, CityZoomTo.dive_melt).
- CityZoomMotion static_cam / cam_at take map_cam (ctx "map_cam"); exit_beats' dive back x zr_pz_dive_k. BStreetMotion.map_cam,
  dive_back_share. BStreetView.set_map_cam / dive_share / city_cam, band freed over the dive.
- BJackRun.map_over / map_release (+ map_released): the map view lies over the dive, its city on the dive camera's ortho twin
  (BMapView.jack_follow), picture alpha CityZoomTo.map_alpha over zr_pz_in_fade / zr_pz_out_fade, chrome hidden
  (jack_overlay). BGame: _jack_in re-adds the kept map over the street; _pz_map_under before K_EXIT; _take_kept_map tolerant;
  jack_out: no freeze frame when the map lay over, chrome fades in with the slap (BMapView.jack_chrome).
- tests/unit/test_pz1_zoom.gd (fast); test_street_motion durations updated.

## Captures (pcn1_capture --step=1; csv logs dive share w=in/out, over, the street city's camera)
- c3 = current head. Sheets D:/rc_tmp/port_b/pz1/pz1_in_sheet.png (hand-off f22 / f63 marked), pz1_out_sheet.png (f60, f166/167),
  curves pz1_in_curve.png/.csv, pz1_out_curve.png/.csv. `python sheet.py <dir> <prefix> <step> <marks> [lo-hi]`.
- Jack-in map -> street: continuous (f22-f141, same buildings, map dissolves into the street look). Per-frame mean change during the
  fast push 20-30 (motion, not a cut). Map hand-off f22: 0.2.
- Jack-out dive back -> map: continuous; switch to the map f167 d=5.0 (the chrome / look), no freeze frame.

## Open (next agent)
1. Landing jump in (f141->f142, d=40; base had it too, d=42 at base f68): the city camera does NOT change at landing (csv), the
   picture does: with dive_hide off CityZoomStreet._occluders switches from the corridor classes (+ _flat) to the staged run's classes
   (run_for(cam)) and different prisms show. Try: in the dive's last stretch use run_for(final_cam).classes() merged in, or keep the
   corridor set through the arrival hold.
2. Jack-out f56-59 black under the depart's dissolve, then the 3D city at f60 (d=73). Base shows the 3D street under the dissolve.
   Not yet found: compare _tex.visible / street city rendering during cine DEPART between base and head (maybe band_lock or the
   kept map's re-add during the jack-in).
3. Perf (item 4): run tools/b_capture/perf_flow_probe.tscn (PERF6 base: map_to_street 21 ms, back_to_map 25 ms). Not run yet.
4. Tests green: test_pz1_zoom, test_street_motion, test_city_zoom_to, test_pcn1_jack, test_js1_jump_starts, test_city_zoom_rules,
   test_b_street_run_side, test_life4_traffic, test_visual_lint_static. Not run yet: test_b_city_campaign_mouse, test_plu1_room_life.
