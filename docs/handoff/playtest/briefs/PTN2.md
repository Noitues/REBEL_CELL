# PTN2: city look fix pass after PTN1 (designer 2026-11-25: "Yes do a fix pass")

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Record: DECISIONS "Designer answers: unstruck -2, black circles kept, city look fix pass"; PTN1 entry; DESIGNER_PT CY6, CY7, NR18.
Base: port-campaign-b (sha in the prompt). Look reference: the round33 title plate city (docs/APPROVED_PLATES.md, rulings 2026-11-23:
the city looks like the title plate city everywhere). Before/after crops: D:/rc_tmp/port_b/ptn1/ptn1_sheet.png.

Owns: the map grade (exposure / gamma / off-value from PTN1), the A2 terrain past the outer ring (hills -> mountains), the road / puddle
      shaders (wet_street, city_zr_road), campaign_config city look knobs, the tests they move
Not: rules; the netrun map pen, stickers, screens; Site lots must keep their buildings (test_city_a2_sweep)

Items
0. FIRST, regression: tests/unit/test_city_a2_sweep.gd (manifest ~150 s) now runs 20-30 min and climbs ~0.55 GB/min to 10-12 GB
   (seen after PTN1, which changed campaign_config city_a2_sprawl_fade 1..2 and city_a2_sprawl_streets 4). Run it alone at
   3d0ae8b40 (pre-PTN1) and at your base, watching memory (stop any run at 6 GB and note the minute); find the cause and fix it
   (a city setting choice that keeps the hills bare without the cost is fine). Report times + peak memory before / after.
1. CY6 again: the map is lighter than before PTN1 but now washed out and grainy. Target: lit, not hazed: buildings, windows and neon
   read clearly with real contrast, darks not crushed, no grain / sparkle noise; closer to the title plate city's brightness and
   contrast. Before (pre-PTN1) / PTN1 / now crops.
2. CY7 again: the left / top-left hills are bare (good) but read as pale empty ground. Make them mountains: rock / ridge shapes with
   real relief and slope shading, dark rock with a little snow or haze at the tops if it fits the plate, no city on them, the city
   edge meeting the slope naturally.
3. NR18 again: the puddle splotches are gone but the road is flat black from the zoom angle. The road surface (asphalt, lane marks,
   wet sheen) must show through puddles from above; reflection only at grazing angles (Fresnel), like the netrun street camera.
4. Keep the city alive (traffic, signs) and keep perf in mind: no new per-frame cost on the map beyond a shader tweak.
Values in config / look resources; no magic numbers.

Checks: QUICK=1 commits + run_tests --select (repeat the flag): test_city_a2_sweep, test_city_a2, test_b_street_run_side,
test_js1_jump_starts, test_ptn1_map_pen, test_b_city_map, test_city_motion, test_life4_traffic, test_city_plate_parity; no check.py
pre. Captures: `-- --jump=hq_ready` (map), the jack-in zoom (tools/b_capture/b_ptn1_capture.tscn has the puddle shots). One windowed
Godot at a time. Before handing back: godot_procs --kill-mine AND no run_tests.py / precommit.sh of yours left.
Done when: 0-3 hold (the sweep back near its manifest time, under 4 GB); sheet D:/rc_tmp/port_b/ptn2/ptn2_sheet.png (map pre-PTN1 / PTN1 / now; hills close-up before/after; puddles at the
zoom angle and the street angle, before/after); commit on port-b/ptn2; DECISIONS entry "PTN2".
Stop when: 2.5 h -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
