# LIFE3: visible motion behind the fight / reward boards (continues LIFE2)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Ruling: designer 2026-11-24 "keeping a city looking alive everywhere" (STANDING_RULES Look; DECISIONS "LIFE1", "LIFE2").
Base: port-b/life2 6e32d1afb (overlay viewport, life layer bit, CityLifeMatte occlusion, street + sky cars on the life bit).
Problem (LIFE2): the overlay has ZERO lit pixels for 12 s at the docked fight / reward pose. The camera (67 bu, street canyon)
faces a building wall. The test boxes in LIFE2's occlusion proof did draw, so the overlay itself works.

Owns: the LIFE2 files (scripts/city3d/city_life_matte.gd, city_view_3d.gd, city_motion_layers.gd, city_zoom_street.gd,
      city_config.gd + content/config/city_config.tres knobs, scripts/ui/b/b_street_view.gd under-room only,
      the facade flicker / neon shaders it needs (shaders/lib/zr_flicker.gdshaderinc, shaders/city/zr_facade.gdshaderinc),
      tests/unit/test_life1_overlay.gd, tools/b_capture/perf_flow_probe.gd)
Not: scripts/core, scripts/state, the street view's own look when no board is up, kit stage, title bake

Items
1. Diagnose cars (cap 30 min): a car-material marker at frame center in the overlay. Does it draw? (the car shaders read
   bu_per_px / line gain set from the city camera). Is any car lane in the docked frustum? Write the answer down either way.
2. Make the frame move. Use what the frame actually holds: the wall it faces. Live facade life on the life layer:
   window / neon / holo-sign flicker and color pulses on the buildings in frame (the street's existing flicker, made live
   under the board), plus cars wherever item 1 shows they can be in frame. Cheapest thing that reads alive under the blur.
3. Test: extend tests/unit/test_life1_overlay.gd (what joins the life layer under a board; restore on leave).
4. Sheet D:/rc_tmp/port_b/life3/life3_sheet.png: fight + reward, frames A / B 1.2 s apart + difference (x6) + raw overlay.
   Done only if the difference shows city motion beyond the board's stickers.
5. A/B (ruling 2A): PERF4 base D:/rc_tmp/wt_perf4_base vs this branch, perf_flow_probe --seed=7, back to back:
   fight_idle, reward_idle, fight_moves each within base + 10 %.

Checks: QUICK=1 commits + your own test script(s) alone via run_tests --select. Do NOT run `check.py pre` (its city
selection runs 15+ min; the coordinator runs it at merge). Before handing back: `python tools/dev/godot_procs.py --kill-mine`
AND no python run_tests.py of yours left (LIFE2 left 15 shards + 2 runners).

Done when: items 1-5 hold, commit on port-b/life3, DECISIONS entry "LIFE3" (append, short).
Stop when: 2 h -> report HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
