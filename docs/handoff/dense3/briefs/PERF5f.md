# PERF5f — timings back inside the thresholds after the denser city (designer: "ensure the game timings still fall in thresholds")

Thresholds (PERF4 fa8357567 + 10 %, DECISIONS 2026-11-24): boot <= 16.6 s; first fight worst intent <= 55 ms; fight moves
mean <= 56 ms; reward <= 138 ms; street return worst (rest_settle / reward_to_street max) <= 0.47 s; back to map worst
<= 0.29 s; map after return settles to <= 10 ms mean (map_steady) within 200 frames, no hitch > 100 ms; map idle p95 <= 16.7 ms.
Baseline: D:/rc_tmp/port_b/perf4/t16.log. Now: D:/rc_tmp/port_b/overnight_1124/perf5_merge_b.log (all misses listed in
docs/handoff/OVERNIGHT_2026-11-24.md heartbeat 02:40). Render CPU +40-60 %, GPU +30-50 %, nodes +5k, from ~31 % more lots.
Measure: python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1920x1080 res://tools/b_capture/perf_flow_probe.tscn -- --seed=7
(add --perf-trace for hitch spans). Quiet machine only: check tools/dev/godot_procs.py first.

Levers (keep the look; no visual change a capture would show at the map / street / fight cameras):
merge more of the city per block / chunk (fewer draws and nodes), LOD or hide far detail behind the fight / reward UI
(the city is covered there), build on workers what PERF4 left on the main thread, cap per-frame landing budgets.
No magic numbers (CityConfig / perf config). A test for each rule-bearing change; test_perf4 / test_perf2_city / test_perf3_city green.

Done when: two quiet probe runs both inside every threshold (table of both in STATE_city.md), before/after crops of map,
street and fight identical by eye (sheet D:/rc_tmp/port_b/perf5/perf5_sheet.png), committed on your branch, hook green.
Stop when: 2.5 h or 120k context -> HANDOFF: what is in / out, numbers.
