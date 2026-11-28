# STATE city (PZ2A), branch port-b/pz2a (base 2dc5ed7d0)

Brief: docs/handoff/playtest/briefs/PZ2A.md (plan PZ2_PLAN.md). Temp: D:/rc_tmp/port_b/pz2a. DECISIONS "2026-11-28 PZ2A".

## Done
- S0 scripts/city3d/netrun_lot_frame.gd (NetrunLotFrame.of_run, to_world / to_stage / along_x / lots_x / xform).
- S1 scripts/city3d/netrun_lot_slice.gd (NetrunLotSlice.from_run, room_states, window). 240 streets green except PNB1 order
  (237 of 240 cross: city room seating, test pending, needs a ruling).
- S2 scripts/city3d/city_netrun_lot.gd (CityNetrunLot: build, band_weight, look, parked_cam, game_def). Hide bit:
  CityView3D.set_prism_hide / hide_seed / set_lot_band / sun; city_building.gdshader `pz2_lot` + pz2_seed. Config zr_pz2_*.
- Test tests/unit/test_pz2a_lot.gd (fast, manifest).
- Capture tools/b_capture/pz2a_capture.tscn (--seed, --out). Sheet D:/rc_tmp/port_b/pz2a/pz2a_sheet.png (seeds 7, 11;
  `python D:/rc_tmp/port_b/pz2a/sheet.py <cap> <png> 7 11`). Build ~0.7 s, ~11k kit nodes for 3 lots.

## Open (next agent)
- Item 5 perf: perf_flow_probe street_idle / street_settle with the flag on vs off: NOT RUN. The flag is not wired into
  BStreetView yet (the capture tool builds the lot itself); wiring = in BStreetView after _place_stage when zr_pz2_on: build
  CityNetrunLot on `_city`, hide the plate picture, park the camera.
- Look: the city's own shop band (CityNetrunPlate shops) stands in front of the kit; the near-side towers block the parked
  camera on seed 11 (flatten the near side as the plate pose does); the HUD top bar stays in the capture; ground cut for the
  under section (S5); per-lot grade; neon of the replaced prisms; ink pass.
- Scale (designer Q in DECISIONS): 60 m lots, one room per lot, 3 lots ~180 m wide: kit detail reads small. Frame 1-2 lots?
