# PZ2B: the netrun on the final stretch of real street (designer ruling 2026-11-28)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md and rules.md
Record: DECISIONS "2026-11-28 Designer: the netrun is the final stretch of real street before the target" (read it first), "PZ2A",
"2026-11-28 Designer answers ... PZ2 direction" (diorama look and feel; polish = one more LOD layer past a zoom level),
docs/handoff/playtest/briefs/PZ2_PLAN.md, docs/handoff/STATE_city_pz2.md. Start from branch port-b/pz2a (5a7b32355), merged onto the
current port-campaign-b (sha in the prompt).

Owns: the street run / room placement (BCityMap rooms, StreetState / street generation as far as placement needs; legacy goldens keep the
      old placement under proto_replay), NetrunLotFrame / NetrunLotSlice / CityNetrunLot, the parked and focus cameras (BStreetView /
      b_street_stage), tests, goldens, captures.
Not:  PCN1 beats beyond the camera (wall dissolve and pen move to the 3D rooms in the next slice), combat, raid.

Items
1. Run length: the netrun uses only the last lots before the target lot: one lot per netrun column (layer), ending at the target / boss.
   Deterministic from the street seed; ties by id.
2. Real buildings only: each column's rooms are cut into the real building(s) on its lot (storeys + underground per PLU1 rules). No
   invented facades, shop fronts or host buildings on the game path (NetrunKitInput's even-spread frontage and "room%d" hosts are lab only).
   The kit dresses only the real prisms' faces (the polish LOD layer past the zoom band).
3. Row order: a column's rooms sit in row order (top storey to underground) so the pen links never cross; the PNB1 non-crossing check
   (left pending in PZ2A) passes on 240 seeds.
4. Cameras: arrival = one overview framing that shows every column of the netrun; then a focus framing on the current column + the next
   column, closer, eased along the street as the player advances (on room clear / pick). The framing and look follow the diorama (camera
   height and angle, color, glow, polish). MotionSkip lands each move.
5. The PZ2A look problems: the city's shop band no longer stands in front of the kit; near-side towers between camera and the run are hidden
   or flattened (STANDING_RULES: hide every obstacle between camera and subject).
6. Flag zr_pz2_on wired into BStreetView (default off until the designer approves the sheet); jump starts, bots, street / campaign goldens
   green with the flag off; a new golden for the new placement with it on.
DECISIONS entry "PZ2B".

Checks: QUICK=1 commits + run_tests --select over test_pz2a_lot and every test you touch plus test_pz1_zoom, test_pcn1_jack,
test_js1_jump_starts, test_street_golden, test_campaign_golden, test_pnb1 / street tests, test_plu1_room_life, test_netrun_diorama_bridge,
test_city_zoom_rules, test_b_street_run_side; no full suite. One windowed Godot at a time (wait for art-pass's with tools/dev/wait_for.py,
cap 20 min); perf_flow_probe street_idle / street_settle flag on vs off (report).
Done when: 1-6 hold; sheet D:/rc_tmp/port_b/pz2b/pz2b_sheet.png on two seeds: today's plate | overview framing | focus framing on
columns 1-2 | focus framing after advancing (columns 3-4); commit(s) on port-b/pz2a (continue that branch).
Stop when: 3 h or low context -> commit, STATE docs/handoff/STATE_city_pz2.md, HANDOFF.
Report: the RESULT block of common.md, <= 15 lines.
