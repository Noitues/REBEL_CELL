# TR1b: fast traffic on the jack-in street, on the lot's road plane (follows TR1 HANDOFF c0cf4a95d)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Base: port-campaign-b d33c384ef (has art CY9-CY14). First merge branch port-b/tr1 (c0cf4a95d) into your branch.
Spec: docs/handoff/playtest/briefs/TR1.md (targets, rulings); docs/handoff/art_cy8/CY8_NOTES.md lines 37-67 and "## Ship":
TR1 found the cars never showed because they ran on the world ZoomRoad plane, which this camera sees edge-on. CY10 added a
lot-owned road plane (CityNetrunLot._make_road; stage x along the street, z 0..road_m) seen from above at the 12 degree tilt.
Owns: city traffic (scripts/city3d motion layers / zoom road lanes / city_netrun_lot traffic hook only), TR1's test and
capture tool. Not: shaders, materials, grade, the road plane's look (art-owned), street colors.

Items:
1. Run TR1's moving lanes on the lot road plane (same density / look rules as the map zoom, numbers from config). Drop or
   reroute TR1's ZoomRoad-band lanes if they would draw across the facade.
2. test_tr1_zoom_traffic: cars spawned on the lot road and moving (headless frame-diff or positions over ticks).
3. Capture: tools/run_windowed.py with tools/b_capture/tr1_capture, 3 frames at the jack-in zoom showing moving colored
   cars; sheet at D:/rc_tmp/captures/tr1/sheet.png.
Done when: `check.py pre --base d33c384ef` green; test_tr1_zoom_traffic and the city tests precommit selects pass; sheet exists.
Stop when: 2 h or 150k context -> commit, HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines, with the sheet path.
