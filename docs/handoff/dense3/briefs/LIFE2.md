# LIFE2: the city moves behind the fight / reward boards (and a census of every city screen)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Ruling: designer 2026-11-24 "keeping a city looking alive everywhere" (DECISIONS, STANDING_RULES Look).
Builds on LIFE1 (DECISIONS "LIFE1"): held city + motion overlay (CityView3D.set_life_overlay, life layer bit, BStreetView.set_under_room).
Problem: at the docked fight / reward pose the overlay draws nothing. CityZoomStreet._cars hides street traffic; sky cars are not
drawn in the netrun view; signs / aviation lights are out of frame.

Owns: scripts/city3d/city_zoom_street.gd, scripts/city3d/city_view_3d.gd, scripts/city3d/city_motion_layers.gd,
      scripts/city3d/city_config.gd + content/config/city_config.tres (new knobs), scripts/ui/b/b_street_view.gd (under-room only),
      tests/unit/test_life1_overlay.gd (+ a new test if needed, in the manifest), tools/b_capture/perf_flow_probe.gd
Not: scripts/core, scripts/state, the street view's own (non-board) look, kit stage, title bake

Items
1. While a board covers the street, street traffic and sky-lane cars are in the life layer and visible in frame (colored fast
   traffic, ruling 2026-11-23). Back on the street, the street's own traffic rule is unchanged.
2. Occlusion: a car behind a building must not show through it. Pick the cheapest that holds, e.g. the overlay draws the static
   city as a black matte (depth only) on its own layer, or keep only lanes not behind buildings. Show a crop that proves it.
3. Test: headless rule test for which groups are on the life bit and visible under a board, and restore on leave.
4. Sheet D:/rc_tmp/port_b/life2/life2_sheet.png: fight + reward, two frames 1.2 s apart + difference column (like LIFE1),
   plus an occlusion crop. Motion must be visible in the difference column, beyond the board's stickers.
5. A/B (ruling 2A): PERF4 base D:/rc_tmp/wt_perf4_base vs this branch, perf_flow_probe --seed=7, back to back:
   fight_idle, reward_idle, fight_moves each within base + 10 %. Kill nothing you did not start.
6. Census (report only, no fixes): every screen that shows the city (title, campaign map, netrun street, raid, fight, reward,
   shop / rest / other boards). For each: which moving things are in frame (traffic, sky cars, signs, aviation, other) and
   whether it reads alive. Table in the DECISIONS entry.

Done when: items 1-6 hold, commit on port-b/life2 with `python tools/dev/check.py pre` green, DECISIONS entry "LIFE2".
Stop when: 2 h, or 2 tries at occlusion failing -> report HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
