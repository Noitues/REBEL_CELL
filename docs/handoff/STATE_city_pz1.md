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

## pz1c (commit fb19557fb): perf + orange slabs
- Base 7bd64f0f0 re-run here (worktree D:/rc_tmp/wt_pz1_base, log D:/rc_tmp/port_b/pz1/pz1c/perf_base.log): map_to_street
  124.9 mean / 414.7 p95, back_to_map 14.2 / 37.7. PERF6's 21 ms is not this machine's base today (PLU1 measured 123 too).
- Profiled with PerfSpan (--perf-trace, probe --span-dump=<ms>; spans removed again). Causes in the dive: two LOD swaps of every
  chunk (_apply_building_lod 0.5-0.8 s each: MultiMesh.mesh set), the first classify from the far eye (0.4-0.65 s: disk of the
  whole eye distance), per-frame classify 10-20 ms, the road mesh rebuilt every frame (40-60 ms: zr_hidden size in its key).
- Fixes: classify reads a strip (CityPrismGrid.near_segment, same marks: test_pz1_zoom) and in the dive only the street's
  surroundings (zr_pz_classify_lots); dive key snaps to zr_pz_key_k of the eye distance; building_lod_lock (zr_pz_lod_lock) holds the
  landed LOD through the dive; prioritize_chunks(lot) first; road ignores the hidden set during the dive; neon_hold (no neon plans
  mid-dive, one at landing).
- Orange slabs = the neon / kit signs (blades, boards) of the corridor-hidden buildings (neon planned once, never re-planned while
  the set moved). pz_neon_cut.gdshaderinc: city_neon + city_neon_haze drop fragments in the corridor (dithered by the melt,
  host lots kept), CityView3D.set_neon_cut from CityZoomStreet._neon_cut.
- After (D:/rc_tmp/port_b/pz1/pz1c/perf_after.log, no trace): map_to_street 68.9 mean / 321 p95 (base 124.9 / 415),
  back_to_map 15.1 / 38.0 (base 14.2 / 37.7: +6 %). Dive frames over 50 ms: 27 of 116 (switch, first road, landing, chunk bursts).
- Capture c9 (pcn1_capture --step=1): frame_continuity in 0 FAIL (max 22.8 at f64), out 0 FAIL (max 31.8 at f136). Sheets
  D:/rc_tmp/port_b/pz1/pz1_in_sheet.png (f22, f142), pz1_out_sheet.png (f60, f166/167); curves pz1_{in,out}_cont_curve.png/.csv.
- Left (not this slice, base has them too): the street switch frame (BStreetView._place ~430 ms + CityPrismGrid.of 100 +
  set_zoom_rules 50), the landing frame (_place ~740 ms: the plate stage), first road build (~190 ms), map-side _run_stage.
