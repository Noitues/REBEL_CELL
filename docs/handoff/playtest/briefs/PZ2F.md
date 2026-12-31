# PZ2F: wall dissolve, pen and stickers on the 3D netrun rooms (PZ2 plan S6-S7, behind zr_pz2_on)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Record: docs/handoff/playtest/briefs/PZ2_PLAN.md sections 3 and 5 (S6, S7); DECISIONS "2026-11-28 Designer review of the PZ1 zoom"
item 1 ("when we park at the street ... we should then start to see the individual room walls between the camera and the interior of
the netrun room nodes dissolve away, then all the steps after"), NB1W 2.1 (pen stops at room outlines), "PZ2B"-"PZ2E". State:
docs/handoff/STATE_city_pz2.md. Art-pass owns the look (art/pz2-look, re-framing now): do not touch palette / framing composition.
Base: port-campaign-b (sha in the prompt).

Owns: the room wall plugs and their dissolve (one shared material, instance uniform `open`), CityStreetRooms SRC_MAX / data texture as
      needed, BStreetCine ARRIVE / DEPART on the lot path, NetrunN3dMarks fed by a camera projector (unproject_position) on the lot path,
      BStreetView hit tests from the same projection, tests, captures.
Not:  look, room placement, PCN1 flag-off behaviour.

Items
1. S6: on park (overview and focus), the walls between the camera and each open room's interior dissolve (bit cells with a burning edge,
   n3d_bits_dissolve look in 3D), staggered start to boss; underground rooms open through the section plane; DEPART seals them back.
   One press lands the end state; headless = end state.
2. S7: pen links, room outlines and stickers drawn over the 3D rooms through the camera projection; pen stops at the outlines; hover and
   click hit the same projected rects; re-laid on each camera move (overview -> focus -> next focus).
3. Flag off: unchanged (PCN1 / PZ1 tests green). Flag on: test_pcn1_jack beats re-pinned for the lot path (park, walls, pen, stickers).
DECISIONS entry "PZ2F".

Checks: QUICK=1 commits + run_tests --select over every test you touch plus test_pz2a_lot .. test_pz2e_stretch, test_pz1_zoom,
test_pcn1_jack, test_js1_jump_starts, test_ptn1_map_pen, test_netrun_n3d_marks, test_b_street_run_side, test_street_golden; no full suite.
One windowed Godot at a time (wait for art-pass's, cap 20 min).
Done when: 1-3 hold; sheet D:/rc_tmp/port_b/pz2f/pz2f_sheet.png (seed 7: park -> walls dissolving -> pen drawn -> stickers, overview and
focus); commit(s) on port-b/pz2f.
Stop when: 3 h or low context -> commit, STATE, HANDOFF.  Report: the RESULT block, <= 15 lines.
