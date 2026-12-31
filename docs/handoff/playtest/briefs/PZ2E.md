# PZ2E: shorter netrun stretch, rooms where their real buildings are (designer 2026-11-28, via art-pass)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md and city.md
Record: DECISIONS "2026-11-28 Designer: netrun spacing (shorter stretch, no shared columns)" (read first), "2026-11-28 Designer: the
netrun is the final stretch of real street before the target", "PZ2B"-"PZ2D", docs/handoff/STATE_city_pz2.md. Art-pass is doing the
look on art/pz2-look (49a5ec638) and re-frames on top of this; do not touch its look files. Base: port-campaign-b (sha in the prompt).

Owns: final-stretch lot selection and room placement (BStreetRun.place_final / final_columns, NetrunLotSlice, BCityMap rooms; legacy
      goldens under proto_replay), the framings' inputs (room bounds), tests, goldens, captures.
Not:  look / palette / framing composition (art-pass), PCN1 beats, combat.

Items
1. Shorter stretch: the netrun starts nearer the target so rooms sit closer together. Default (log it): the run spans the fewest
   consecutive real lots ending at the target whose real buildings can hold every room inside the rows band (storeys 0-2 + one
   underground level), so several layers may share a lot. Report lots used and run length in metres (min / median / max over 240 seeds),
   before vs after.
2. No shared columns: a layer's rooms need not stack in one column; each room sits in a real building on the stretch, at a real storey /
   underground slot. Keep the graph (layers, links, one boss at the target) and keep the pen links non-crossing on screen: order rooms
   along the street by layer (a later layer never sits before an earlier one), ties by id; PNB1 non-crossing check on 240 seeds.
3. Room size unchanged (rows band; focus room width >= 180 px at 1080p on the 30-street sample).
4. zr_pz2_on stays off; flag-off placement unchanged; goldens, jump starts, bots green; new golden for the new placement with it on.
DECISIONS entry "PZ2E".

Checks: QUICK=1 commits + run_tests --select over test_pz2a_lot, test_pz2b_final_stretch, test_pz2c_lot_framing, test_pz2d_rows_band,
test_pz2d_lot and every test you touch plus test_pz1_zoom, test_pcn1_jack, test_js1_jump_starts, test_street_golden, test_campaign_golden,
test_plu1_room_life, test_b_street_run_side; no full suite. One windowed Godot at a time (wait for art-pass's with tools/dev/wait_for.py,
cap 20 min).
Done when: 1-4 hold; sheet D:/rc_tmp/port_b/pz2e/pz2e_sheet.png (seeds 7, 11, 5: PZ2D overview | PZ2E overview, plus a top-down
map of the stretch with room positions); commit(s) on port-b/pz2e.
Stop when: 2.5 h or low context -> commit, STATE, HANDOFF.
Report: the RESULT block of common.md, <= 15 lines.
