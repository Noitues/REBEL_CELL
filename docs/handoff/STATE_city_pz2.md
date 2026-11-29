# STATE city (PZ2A + PZ2B + PZ2C + PZ2D), branch port-b/pz2a

Briefs: docs/handoff/playtest/briefs/PZ2A.md, PZ2B.md, PZ2D.md (plan PZ2_PLAN.md); PZ2C = coordinator review of the PZ2B sheet.
DECISIONS "PZ2A", "2026-11-28 Designer: the netrun is the final stretch ...", "PZ2B", "PZ2C", "2026-11-28 Designer answers on
the PZ2C sheet", "PZ2D". Temp: D:/rc_tmp/port_b/pz2a .. pz2d. Flag `zr_pz2_on` stays false.

## Done (PZ2B, PZ2C): see DECISIONS. Final-stretch rules, lot + cameras, grade, framings, window cut (focus / over).

## Done (PZ2D)
- Rules: rows band (final_band_storeys 3, final_under_rooms 1, shallowest seat first, end room in band); "deep" fallback 2 %.
- Lot: NetrunLotSlice.band_y (rooms at their real level, not the plate's box): focus room min 186 / median 187 px (30 streets).
- Overview markers (CityNetrunLot.marker_rect via BStreetView._lot_rects, zr_pz2_marker_px); tower dim (zr_pz2_dim, shader pz2_dim).
- Perf: CityNetrunLot.merge_static / merge_plan / mm_buffer (MultiMesh per material, panes on n3d_window_merged);
  BStreetMotion.lot_cam. Tests: test_pz2d_rows_band, test_pz2d_lot (fast).
- Captures: python D:/rc_tmp/port_b/pz2d/caps.py [seed,pz2,dim ...]; sheet: python D:/rc_tmp/port_b/pz2d/sheet.py
  D:/rc_tmp/port_b/pz2d/cap D:/rc_tmp/port_b/pz2d/pz2d_sheet.png 7 7 11 5. Perf: python D:/rc_tmp/port_b/pz2d/perf.py off|on.

## Open (next agent)
1. "Too many instances using shader instance variables" still shows in the capture tool's back-and-forth window switches
   (over -> focus -> over ...; 300-900 lines a run), none on the plain game path of the capture. Not the panes (merged now):
   suspects n3d_emit's `life` (every emit part takes a slot) and the city ground's class_rough; slots of freed parts may be
   given back late. Next: count instance-uniform parts per layer in the trace; merge emit parts whose `life` is unset.
2. PCN1 cine still drives the camera under the lot (out of scope of PZ2D); pen / wall dissolve on 3D rooms.
3. Look match against today's plate goes to art-pass (designer 4A).
