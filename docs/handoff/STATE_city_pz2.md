# STATE city (PZ2A + PZ2B), branch port-b/pz2a

Briefs: docs/handoff/playtest/briefs/PZ2A.md, PZ2B.md (plan PZ2_PLAN.md). DECISIONS "PZ2A", "2026-11-28 Designer: the netrun is
the final stretch ...", "PZ2B". Temp: D:/rc_tmp/port_b/pz2a, D:/rc_tmp/port_b/pz2b. Flag `zr_pz2_on` stays false.

## Done (PZ2B, merged port-campaign-b 5468fb818)
- Rules: BCityMap.final_stretch + BStreetRun.place_final / final_columns / _under_at (one lot per layer, rows top storey down).
  Test tests/unit/test_pz2b_final_stretch.gd (fast); test_pz2a_lot runs on the final stretch, PNB1 asserted (0 of 240 cross).
- Lot: NetrunLotSlice column x + stack_columns; CityNetrunLot window over the columns, overview_cam / focus_cam / focus_cols /
  blend / glide (MotionSkip passive) / foreground. Config zr_pz2_focus_cols, _focus_k, _fg_m, _fg_pad_m, _room_gap_m.
- BStreetView: lot / _sync_lot / _drop_lot / _lot_rects / lot_active; plate (shop band) and CityStreetRooms off under the lot;
  lot foreground flattened; hold weight 1 once landed.
- Capture tools/b_capture/pz2b_capture.tscn (--seed, --out, --pz2=0|1; flips the flag for its process). Sheet:
  `python D:/rc_tmp/port_b/pz2b/sheet.py D:/rc_tmp/port_b/pz2b/cap D:/rc_tmp/port_b/pz2b/pz2b_sheet.png 7 11`.
- perf_flow_probe takes --pz2 (flag on for its run).

## Open (next agent)
1. Overview framing: obstructed (near side not flattened at ~900 BU eye: check zoom_street.set_flatten's reach / melt band,
   maybe hide the lot foreground by the lot's own hide bit without the cap); the elevated road band crosses the frame.
2. Seed 11: the overview and focus cameras look at the ground (frontage side +1 run? check NetrunLotFrame.look / aim height /
   parked_cam target y vs grade on that run).
3. Perf A/B: perf_flow_probe street_idle / street_settle with --pz2 vs without: NOT RUN. Settle 16 s -> 26-37 s (27k kit parts
   for 8 columns): build only the focus window (+ next) or async.
4. BStreetMotion moves (node zoom, combat pose) still drive the city camera under the lot (not framed by it); PCN1 cine plays on
   the hidden stage picture. Pen / wall dissolve on 3D rooms = next slice.
5. Look: very blue cast, kit under-dressing shop signs under grade, HUD top bar in captures.
