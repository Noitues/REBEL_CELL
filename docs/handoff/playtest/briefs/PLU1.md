# PLU1: netrun street life + underground (NR4, NR5, NR6; designer playtest 2026-11-24, build step 9)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Record: docs/handoff/playtest/DESIGNER_PT_2026-11-24.md rows NR4 (alive: random sign / room-light flicker, dripping pipes in sewer
rooms, every room version has at least one animated effect), NR5 (underground darker, esp. the solid-ground areas; no glow), NR6
(underground built by a logical rule set, not haphazard; rules to propose). Designer 2026-11-26: "Start those updates". Standing:
city alive everywhere (motion on every city screen), rulings 2026-11-18 (empty lots -> underground buildings), PNB1 (rooms on storeys +
underground, branching). Kit first: the N3D stage (netrun_n3d_stage / BStreetCine from PCN1), netrun_module_kit, city_street_rooms,
netrun_under_stub, zr_flicker shader include, LIFE1-LIFE4 (traffic, facade life). Base: port-campaign-b (sha in the prompt).

Owns: the netrun street's rooms and underground (scripts/city3d/netrun_*, city_street_rooms, b_street_rooms / b_street_stage as far as
      they place or draw them), their shaders and look knobs (city_config / look resources), captures, the tests they move.
Not:  room / street rules beyond underground placement (StreetState graph, room types), combat, map, PCN1 cinematics (keep them working).

Items
1. NR6 first: read how the underground is laid out now and write the current rule in the DECISIONS entry. Propose a logical rule set
   (e.g. layers by depth: utility / sewer under the street, basements under each building's footprint, solid ground only where nothing is
   dug, shafts / stairs linking rooms that connect in the graph; deterministic from the street seed, ties by id). Build that as the
   default, behind config; log it "default, designer to confirm".
2. NR5: underground darker, especially the solid-ground areas; no glow (no emissive rims or bloom underground). Rooms stay readable.
3. NR4: every room version (each module / room kind, street level and underground) has at least one animated effect: random sign or
   room-light flicker, dripping pipes in sewer rooms, fans, screens, steam; seeded, per-room phase, never in sync. Census test: every room
   kind has >= 1 effect.
4. Frame budget: the street stays inside the PERF budget (DECISIONS PERF6 / PERF5g numbers); measure before / after.
5. PCN1 jack-in / end of netrun still play (test_pcn1_jack); jump starts still reach all states.
Values in config; no magic numbers. DECISIONS entry "PLU1".

Checks: QUICK=1 commits + run_tests --select (repeat the flag) over every test you touch plus test_pcn1_jack, test_js1_jump_starts,
test_b_street_run_side, test_netrun_b4_street, test_life4_traffic, test_city_zoom_rules, test_street_golden, test_campaign_golden,
test_visual_lint_static; no check.py pre, no full suite. Captures via tools/run_windowed.py, one windowed Godot at a time (`-- --jump=
netrun_boss`). Before handing back: godot_procs --kill-mine AND no run_tests.py of yours left.
Done when: 1-5 hold; sheet D:/rc_tmp/port_b/plu1/plu1_sheet.png (street before / after on two seeds, underground close-up, a frame-diff
strip showing each animated effect) and a short mp4/gif or 6-frame strip of the living street; commit(s) on port-b/plu1.
Stop when: 3 h -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines, pass / fail per item.
