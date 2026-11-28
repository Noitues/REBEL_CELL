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

## pz1b (commits up to 261d6130f): A, B, C, E done; D perf OPEN
- A landing jump: two causes. (1) the flatten band was never set during the dive (zoom.start creates the zoom node after
  _seat_city's set_flatten found none): CityZoomStreet.land_flat given after start; zr_pz_land window blends the corridor set into
  the landed set per prism (blend_melts, test_pz1_zoom). (2) the bigger one: band_lock -1 (dive) -> NETRUN (street) at landing
  switches the LOD cap / grade: BStreetView._look_snap lays the last composited frame over and dissolves it out
  (zr_pz_look_fade_k x pcn1_land_hold); same at the dive back's start (_on_dive_back). c8 in: max 30.0 (f74, the fast push), 0 FAIL.
- B black under depart: _tex was hidden under the plate and depart() never showed it; depart() sets _tex.visible. Also
  n3d_bits_dissolve.gdshader squared the texture (COLOR already = tex x modulate): plate stepped darker/brighter at cine start/end.
- C tools/b_capture/frame_continuity.py <frames_dir> (frames.csv labels, --max 45, --spike 3 x neighbour median over --floor 12,
  --exempt <regex>), exit 1 on FAIL. c8: in 0 FAIL (max 30.0), out 0 FAIL (max 31.9). Not yet a GUT test (needs captures).
- E sheets D:/rc_tmp/port_b/pz1/pz1_in_sheet.png (hand-off f22, f142), pz1_out_sheet.png (f60, f166/167), curves
  pz1_in_cont_curve.png/.csv, pz1_out_cont_curve.png/.csv (from capture c8).
- Tests green: test_pz1_zoom, test_street_motion, test_city_zoom_to, test_b_city_campaign_mouse, test_plu1_room_life,
  test_pcn1_jack, test_js1_jump_starts.

## Open (next agent)
1. PERF REGRESSION (item 4): perf_flow_probe head (D:/rc_tmp/port_b/pz1/perf_head.log, 1080p): map_to_street mean 97.1 ms, p95 428,
   proc 481 ms (!), 41 hitches; back_to_map mean 18.7 ms p95 42.8. PERF6 base numbers: 21 / 25 ms. Base not re-run on this machine
   yet (needs a worktree at 7bd64f0f0 + import). Suspects: CityZoomStreet._hide_corridor / classify per frame with the far-back eye
   from the map pose (corridor spans the city; grid.near over a huge radius), the land blend's second classify per frame
   (_classify(cam, false) keyed on the moving eye), the map city drawing over the dive (two cities). Measure first.
