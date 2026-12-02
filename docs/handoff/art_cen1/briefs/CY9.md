# CY9 — city: sharper map at the same brightness; jack-in zoom camera tilt (review capture)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Base: worktree D:/rc_art/cy8, branch art/cy8-city-look at 99d72e83e (CY8 d2b2c94ef + CY8B). Not merged; waits for the designer.
Notes: docs/handoff/art_cy8/CY8_NOTES.md (read CY8 + CY8B). Capture: tools/b_capture/cy8/cy8_capture.tscn (same cameras).
Rulings (art-pass DECISIONS 2026-12-02): hills approved (do not touch). Map: "same brightness but with the city a little
sharper" (less haze). Zoom road: "Let's try the camera tilt and see how it all looks".
Owns: BMapLook grade, city_map_grade / grade shaders, the jack-in zoom camera pose (find where the street / jack-in zoom
camera is posed; config-driven tilt), tools/b_capture/cy8/*, CY8_NOTES.md. Not: hills, generators, netrun kit / strata
materials, traffic (build's TR1), rules.

Items:
1. Map sharper, same brightness: keep map-pose crop luma ~66 (±3); cut the haze: deeper blacks (black floor well below
   today's ~19), more local contrast / micro-contrast on building edges, less soften blur (GRADE_SOFTEN_PX), crisper windows;
   neon still pops; streets uncolored. Report luma, black floor (p5), and an edge-sharpness number before / after.
2. Zoom tilt: at the jack-in zoom, tilt the camera down (config number, e.g. 12-25° pitch, try 2-3 values) so the ZoomRoad
   plane is seen from above: asphalt, lane marks and wet sheen read (road luma ~25-35), the strata cut face shrinks to a
   thin band or leaves the frame, the netrun street still reads as one straight street. Keep the zoom transition smooth
   (no pop between zoom steps: show frames 025/070/200 plus the final pose).
3. If TR1 traffic can be merged in a scratch copy (port-b/tr1 c0cf4a95d), add one tilted frame with traffic; else say how.

## Done when
Sheet D:/rc_tmp/critic/cy9/cy9_sheet.png: map pose plate | CY8 | CY9 (luma / p5 / sharpness labels) + crop 2x; zoom frames
025/070/200/final at CY8 vs each tilt value. CY8_NOTES "CY9" section; QUICK `python tools/dev/check.py pre --base 8786c0ce7`
green; test_city_plate_parity green; `QUICK=1 git commit` on art/cy8-city-look. Windowed only via tools/run_windowed.py
holding D:/rc_tmp/critic/godot_slot3.lock (noclobber, own tag; if taken, wait with tools/dev/wait_for.py; remove only if
yours). Never run python with cwd D:/rc_tmp.

## Stop when
90 min, or 30 min without progress → HANDOFF. Report: RESULT block ≤ 10 lines with the sheet path and the tilt you recommend.
