# PZ1: one continuous zoom, map to netrun street and back (designer playtest 2026-11-28)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Record: designer 2026-11-28: "The cinematic zoom in and out has a break and I dont get why. I asked for a continuous zoom from city wide
to the city street that is the netrun on the actual buildings and such. Right now it seems to cut to a new city location." CY5 / NR14
rows in docs/handoff/playtest/DESIGNER_PT_2026-11-24.md; DECISIONS "PCN1" (it notes the street city's city pose sits lower than the map
camera and a 0.6 s fade bridges it: that bridge is the break). Base: port-campaign-b (sha in the prompt).

Likely cause (verify): the jack-in switches views (BGame._jack_in -> _set_view) and the street view's dive starts at
CityZoomTo.city_pose(fin), a synthetic camera over the lot with the street's yaw and zr_to_city_ppb, not the map view's live camera
(its center, yaw, pitch, ortho). The street view may also build its own city around the street (another CityView3D / LOD set), so the
first frames show other buildings. The jack-out mirrors it (city_pose -> fade -> map).

Owns: CityZoomToRun / CityZoomTo start and end poses, BJackRun, the jack calls in b_game.gd, the street view's city hand-off (sharing or
      matching the map's CityView3D), CityZoomMotion exit, motion entries, tests, captures.
Not:  city generation / look, netrun rules, PCN2 / PSA1.

Items
1. Jack-in: the dive starts from the map's exact live camera (same city, same buildings on screen, same center / yaw / pitch / ortho at
   frame 0 of the dive) and moves continuously to the netrun street pose over the real buildings of that lot: no fade, no cut, no
   jump of any building between two frames. Best: one CityView3D carried from map to street; else the street's city must be the same model
   and the same chunks drawn at the hand-off frame. CY5 beats 1-12 keep their order (pulse, LOD rise, occluder hide, underground reveal,
   facades -> bits -> plate, pen, stickers).
2. Jack-out: the exact reverse, landing on the map's camera as the player left it; the map UI fades in over a continuous picture.
3. A frame-continuity check (test or tool): over the captured jack-in and jack-out, the largest frame-to-frame image change stays under a
   threshold except the planned dissolve beats; report the per-frame curve.
4. Frame time inside the PERF6 budget; MotionSkip / headless still land the end states; test_pcn1_jack + jump starts green.
DECISIONS entry "PZ1" with the cause found.

Checks: QUICK=1 commits + run_tests --select over every test you touch plus test_pcn1_jack, test_js1_jump_starts, test_city_zoom_rules,
test_b_street_run_side, test_b_city_campaign_mouse, test_plu1_room_life, test_life4_traffic, test_visual_lint_static; no full suite.
Captures via tools/run_windowed.py, one windowed Godot at a time; --fixed-fps 30 frame dumps.
Done when: 1-4 hold; sheets D:/rc_tmp/port_b/pz1/pz1_in_sheet.png and pz1_out_sheet.png (every 4th frame, labeled, the hand-off frames
marked) plus the continuity curve png; commit(s) on port-b/pz1.
Stop when: 3 h or low context -> commit, HANDOFF with STATE file docs/handoff/STATE_city_pz1.md.
Report: the RESULT block of common.md, <= 15 lines.
