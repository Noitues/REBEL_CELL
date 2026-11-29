# STATE city (PZ2A + PZ2B + PZ2C), branch port-b/pz2a

Briefs: docs/handoff/playtest/briefs/PZ2A.md, PZ2B.md (plan PZ2_PLAN.md); PZ2C = coordinator review of the PZ2B sheet (items:
grade, rooms visible, overview, perf, sheet). DECISIONS "PZ2A", "2026-11-28 Designer: the netrun is the final stretch ...",
"PZ2B", "PZ2C". Temp: D:/rc_tmp/port_b/pz2a, pz2b, pz2c. Flag `zr_pz2_on` stays false.

## Done (PZ2B, merged port-campaign-b 5468fb818)
- Rules: BCityMap.final_stretch + BStreetRun.place_final / final_columns (one lot per layer, rows top storey down); PNB1 holds.
- Lot: NetrunLotSlice column x + stack_columns; CityNetrunLot overview_cam / focus_cam / glide / foreground; BStreetView wiring.

## Done (PZ2C)
- Perf: CityNetrunLot.set_window(cols, mode): the kit in full over the focus window only ("focus", current + next column),
  the overview's cheap kit over every column ("over": plain facades via dims.facade_plain, zr_pz2_over_drop keys dropped);
  buildings clipped to the window + zr_pz2_clip_pad_m; the old window freed at once (shader instance slots); rooms built first.
  BStreetView builds "over" at the jack-in, "focus" on every layer change. Seed 7: 27k parts / 7-33 s -> 2.8k over 0.3 s,
  5.2k focus 0.4 s.
- Grade: the city's screen post (its night grade washed the kit blue) off past the band's half; CityZoomDress (shop signs),
  CityZoomRoad (wet road + reflection) and every chunk ground / lane mesh over the street in front of the window hidden under
  the lot (rescanned every RESCAN_FRAMES: chunk rebuilds). Diag shots proved the post was the blue, the chunk ground (a sloped
  street's terrain / ramp) was the slab across the frame.
- Framing: near plane zr_pz2_near_m out from the facade at the aim's height (near_of; blend keeps the cut); every room up and
  down framed; bottom-anchored (zr_pz2_floor_pad_m, FRAME_TOP_SHARE); kit on its columns' mean grade (seed 11 was under the
  hill); kit street + section run zr_pz2_section_pad_m past the window. Test tests/unit/test_pz2c_lot_framing.gd (fast).
- Capture: pz2b_capture.tscn prints PZ2BCAP roombox (same node in plate and focus), --diag=1 (env, ray hits, hide groups).
  Sheet: `python D:/rc_tmp/port_b/pz2c/sheet.py D:/rc_tmp/port_b/pz2c/cap D:/rc_tmp/port_b/pz2c/pz2c_sheet.png 7 11 5`.

## Open (next agent)
1. Rooms small where a column's rows span far vertically (seed 11: top storey to a deep drop, frame height-limited, room
   ~63 px vs the plate's ~190): a placement question (compress the rows / cap the drop) for the designer.
2. Overview of 8 columns (~430 m): rooms ~40 px; the city's towers above the kit read flat lavender without the post.
3. Shader instance buffer still overflows a little (~100-300 errors a run) with city + 5-7k kit parts: merge the window panes.
4. BStreetMotion moves / PCN1 cine still drive the city camera under the lot; pen / wall dissolve on 3D rooms = next slice.
