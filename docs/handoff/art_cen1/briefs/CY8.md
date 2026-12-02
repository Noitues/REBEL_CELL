# CY8 — city look fixes from CEN3: dark rock hills, map grade, zoom-road asphalt (art slice, not merged)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Base: worktree D:/rc_art/cy8, branch art/cy8-city-look from port-campaign-b 8786c0ce7.
Why: CEN3 verdict (D:/rc_tmp/critic/cen3/CEN3_REPORT.md, sheet cen3_sheet.png, numbers nums.json). Lanes: art owns the
Godot look (materials, grade, shaders); build owns generators and traffic. Target plate: docs/APPROVED_PLATES.md "City"
row: the title screen's city (docs/concepts/round33_ui_chrome/title_screen.png); city_a2_night = density/layout only.
Owns: city materials / shaders / grade config for the three items (find them from PTN2 2afc78f53: CY6 grade, CY7 hills,
NR18 zoom road), their tests' look pins, tools/b_capture/cy8/*, docs/handoff/art_cy8/CY8_NOTES.md.
Not: any generator (terrain, parcels, streets), traffic, rules, building counts (census must stay MATCH).

Items:
1. Hills (CY7): dark rock, not lavender: darker, cooler albedo; ridge relief (normal / height detail from the existing
   ridge data); reads as terrain behind the city at map and hills views; no sprawl (unchanged).
2. Map grade (CY6): "lit not hazed": raise exposure / gamma toward the title plate city (CEN3: plate luma ~65, softer
   contrast; map today 48.7 / 42.3), cut the fine speckle; neon still pops; streets not colored.
3. Zoom road (NR18): at the jack-in zoom the asphalt reads (target road luma ~25-35, not 5): lift albedo / exposure,
   lane marks, wet reflections of the neon / windows. Streets stay uncolored. Traffic is build's (NEEDS line only).
4. Numbers config-driven (no magic numbers), the look tests re-pinned with a DECISIONS-style note in CY8_NOTES (do not
   edit the port's DECISIONS.md). test_city_plate_parity must stay green.

Deliver: sheet D:/rc_tmp/critic/cy8/cy8_sheet.png: plate | 1253de009 (CEN3 after) | CY8 for map pose, hills cam B, ridge crop,
zoom frames 025/070/200 (reuse CEN3's capture script D:/rc_art/cen1/tools/b_capture/cen3_capture.gd, same cameras),
with luma / contrast labels. Notes: what changed, files, numbers, NEEDS for build.

## Done when / Stop when
Sheet + notes; QUICK `python tools/dev/check.py pre --base 8786c0ce7` green; `QUICK=1 git commit` on art/cy8-city-look
(never merged, no push). Windowed only via tools/run_windowed.py holding D:/rc_tmp/critic/godot_slot3.lock (noclobber,
own tag, remove only if yours). Never run python with cwd D:/rc_tmp. Stop at 2 h or 45 min without progress -> HANDOFF.
Report: RESULT block <= 10 lines.
