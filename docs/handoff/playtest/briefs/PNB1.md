# PNB1: netrun branching paths (NR1; designer playtest 2026-11-24)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Record: docs/handoff/playtest/DESIGNER_PT_2026-11-24.md row NR1 ("Branching paths like Slay the Spire: several start rooms
converging on one boss room"), NR19 (pen paths between every pair of connected rooms, all shown), standing rule "a netrun is one
straight street" (rooms sit along the one street; branching is in the room graph, not in new streets). DECISIONS "PNB1 defaults".
Base: port-campaign-b (sha in the prompt).

Owns: the street generator and state (scripts/state/street_state.gd, the street generation in scripts/core, b_city_map room placement
      only as far as more rooms need), content/config knobs, the bots / jump driver / flow driver that walk the street, the tests and
      replay goldens they move; the netrun map pen only as far as it must draw the new links.
Not:  room / city look, combat, raid, mainframe, stash.

Items
1. Read how the street graph is built now (layers + links; StreetState.next_nodes) and report the current shape (starts per layer,
   links per node, depth) in the DECISIONS entry.
2. NR1: several start rooms in the first layer (default 3, config), layers branch and cross like a Slay the Spire map (each node 1-2
   links forward, no crossing link pairs if the map pen would draw an X, every node reachable from some start and reaching the boss),
   converging to ONE boss room as the last layer. Same depth and room-type mix rules as now unless they break; deterministic from the
   street seed via RngService streams; ties by node id.
3. Rooms still fit along the one straight street (b_city_map room placement): more rooms per layer must find buildings / underground
   rooms on either side; if placement can't fit, cap starts by config and say so.
4. Preview = result; seeded replays match. Legacy goldens keep their recorded street under proto_replay if the shape change would break
   them (as PTO1 / PTU1 did); new golden for the branching shape.
5. Jump starts (docs/handoff/playtest/JUMP_STARTS.md) still reach all four states: test_js1_jump_starts green; bots still finish.
6. The netrun map pen draws every link (NR19 colors) for the new shape; capture it.
Values in config; no magic numbers. DECISIONS entry "PNB1".

Checks: QUICK=1 commits + run_tests --select (repeat the flag) over every test you touch plus test_js1_jump_starts,
test_ptn1_map_pen, test_b_street_run_side, test_b_campaign_mouse, test_b_city_campaign_mouse, test_campaign_golden,
test_street_golden, test_city_a2; no check.py pre, no full suite. One windowed Godot at a time. Before handing back:
godot_procs --kill-mine AND no run_tests.py of yours left.
Done when: 1-6 hold; sheet D:/rc_tmp/port_b/pnb1/pnb1_sheet.png (netrun map before / after on two seeds, the street with its rooms);
commit(s) on port-b/pnb1.
Stop when: 2.5 h -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
