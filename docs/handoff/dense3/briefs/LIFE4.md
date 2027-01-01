# LIFE4: traffic on the netrun street and in the title city

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Ruling: designer 2026-11-24 "Yes bring them in" (DECISIONS "traffic on the netrun street and the title"; STANDING_RULES Look:
the city looks alive on every screen). Census + background: DECISIONS "LIFE2", "LIFE3".
Base: bd6945334 (port-campaign-b).

Today: netrun street hides street cars (CityZoomStreet._cars, "street cars go with the foreground for good"; LIFE2 added
resync_cars for the board case) and sky cars are off in the netrun view. Title: whole_pose hides sky lanes and street cars
(WHOLE_HIDE); the title is a baked picture (assets/title/title_city.png) + a baked life scene (assets/title/title_life.scn,
tools/b_capture/bake_backdrop_city.gd life_nodes / life_scene) drawn additively (scripts/ui/kit/blurred_city_backdrop.gd).

Owns: scripts/city3d/city_zoom_street.gd, city_motion_layers.gd, city_view_3d.gd (pose hide lists), city_config.gd +
      content/config/city_config.tres / city_motion_config.tres knobs, tools/b_capture/bake_backdrop_city.gd, the title
      rebake (assets/title/*), tests/unit/test_life1_overlay.gd or a new test (manifest + tier), tools/b_capture/perf_flow_probe.gd
Not: scripts/core, scripts/state, kit stage / rooms, the board overlay behaviour LIFE3 built (keep it working)

Items
1. Netrun street: colored fast street traffic (ruling 2026-11-23) on the lanes in frame and sky-lane cars above, without
   cars driving through the runner's foreground / kit stage or the street's readable marks. Find why street cars were hidden
   (git log / DECISIONS) and keep that reason satisfied (e.g. cars only on far lanes, cross streets, or behind the cut).
2. Title: street and sky cars visible in the title city; rebake title_city.png + title_life.scn so the cars live in the
   life scene (moving), not frozen in the picture. Keep everything else in the title look as it is.
3. Test: rule test for which motion groups show in the street and title poses (headless).
4. Sheet D:/rc_tmp/port_b/life4/life4_sheet.png: netrun street and title, frames A / B 1.2 s apart + difference (x6).
   Done only if cars move in the difference column on both.
5. A/B (ruling 2A): PERF4 base D:/rc_tmp/wt_perf4_base vs this branch, perf_flow_probe --seed=7, back to back; every phase
   the probe reports (street ones included) within base + 10 %. Report the title's frame time too if the probe can.

Checks: QUICK=1 commits + your own test script(s) via run_tests --select. Do NOT run `check.py pre` (times out; the
coordinator checks at merge). Before handing back: `python tools/dev/godot_procs.py --kill-mine` and no run_tests.py of yours left.
Done when: items 1-5 hold, commit on port-b/life4, DECISIONS entry "LIFE4" (append, short).
Stop when: 2 h -> report HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
