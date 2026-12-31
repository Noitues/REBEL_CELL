# STATE city (PZ2A-PZ2F), branch port-b/pz2f (PZ2E on port-b/pz2e, PZ2A-D on port-b/pz2a)

Briefs: docs/handoff/playtest/briefs/PZ2A.md, PZ2B.md, PZ2D.md, PZ2E.md (plan PZ2_PLAN.md); PZ2C = coordinator review of the PZ2B sheet.
DECISIONS "PZ2A", "2026-11-28 Designer: the netrun is the final stretch ...", "PZ2B", "PZ2C", "2026-11-28 Designer answers on
the PZ2C sheet", "PZ2D", "2026-11-28 Designer: netrun spacing ...", "PZ2E". Temp: D:/rc_tmp/port_b/pz2a .. pz2e. Flag `zr_pz2_on` stays false.

## Done (PZ2B, PZ2C, PZ2D): see DECISIONS. Final-stretch rules, lot + cameras, grade, framings, window cut, rows band, markers, dim, perf.

## Done (PZ2E)
- Rules: BStreetRun.place_final on sub-columns (final_lot_slots 4, final_slot_step_lots 0.25; b_city_config.tres): one layer a
  sub-column inside the rows band, the fewest lots back from the end lot, _justify (least widest step). Records carry "sub".
  240 streets: lots 8 -> 2 / 3 / 7 (min / median / max), 485 m -> 121 / 182 / 424 m; PNB1 0 crossings; 0 deep, 0 fallbacks.
- Framing inputs: NetrunLotSlice.layer_spans ("spans" in from_run; CityNetrunLot.build uses them), stack_columns by (lot, sub),
  parked_cam min_w_m = zr_pz2_focus_min_m (92 m), focus_win for the kit's focus window. Focus px 183 / 184 (non-gap steps).
- Tests: test_pz2e_stretch (+ golden tests/fixtures/pz2e/final_stretch_golden.json), test_pz2b / pz2c / pz2d updated.
- Captures: python D:/rc_tmp/port_b/pz2e/caps.py; sheet: python D:/rc_tmp/port_b/pz2e/sheet.py D:/rc_tmp/port_b/pz2d/cap
  D:/rc_tmp/port_b/pz2e/cap D:/rc_tmp/port_b/pz2e/pz2e_sheet.png 7 11 5 (the capture prints PZ2EMAP for the top-down map).

## Open (next agent)
1. Designer Q (DECISIONS PZ2E): focus steps across a cross street (5 %) frame rooms at 90-153 px: (a) accept, (b) focus the next
   layer alone across the gap, (c) deep slots on small lots.
2. "Too many instances using shader instance variables" in the capture tool's window switches (PZ2D open 1).
3. DONE in PZ2F (DECISIONS "PZ2F"): wall plugs + dissolve, lot pen / stickers, cine on the lot. Next: S8 default on.
4. Look match against today's plate: art-pass (art/pz2-look re-frames on top of PZ2E).
