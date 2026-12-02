# CEN2 — visual plate check: city grade / lighting, dark rock hills, zoom road (CY6 / CY7 / NR18)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Ask: build session (port coordinator), after CEN1 (census MATCH, D:/rc_tmp/critic/cen1/CEN1_REPORT.md). Changes under test:
PTN1 281d9f47e (city lighter, no sprawl on mountains) and PTN2 2afc78f53 (map grade lit not hazed: soften, exposure 2.6 /
gamma 0.8; dark rock hills with ridge relief; zoom road fades in at the jack-in zoom with lifted asphalt).
Worktree: D:/rc_art/cen1, detached at port-campaign-b 1253de009 (read-only verdict; no commits, no city fixes). For the
"before" frames make a detached worktree D:/rc_art/cen0 at 281d9f47e^ from D:/rc_art/godot_look and remove it after.
Approved plate: docs/APPROVED_PLATES.md row "City (every view...)": look target docs/concepts/round33_ui_chrome/title_screen.png
(the title's city); golden_plates/city_a2_night.png = density/layout reference only. Use the project's existing city capture
path (find it: tools/b_capture, city_lab, the parity captures in docs/art_review/ART-parity/city_screens) with the same
seed and camera as the plate where possible.

Items:
1. Before / after frames (281d9f47e^ vs 1253de009): title view, map pose, district zoom, the jack-in zoom (road), and one
   frame showing the mountains/hills. Same camera per pair.
2. Side-by-side sheet: plate | before | after per view, plus a 2x crop on hills and on the zoom road.
3. Verdict per change: grade/lighting (closer to or further from the title plate's city: value, hue, contrast, neon pop),
   dark rock hills (read as terrain like the plate, no sprawl), zoom road (appears at jack-in zoom, asphalt reads, streets
   not colored, only fast traffic). Also eyeball the CEN1 flags: neon blades at district, the orbital HQ neon on seed 7.
   Each: MATCH / CLOSER / OFF (what and where).

Deliver: D:/rc_tmp/critic/cen2/cen2_sheet.png and D:/rc_tmp/critic/cen2/CEN2_REPORT.md (<= 50 lines, verdict line first).

## Done when / Stop when
Sheet + report exist. Windowed only via tools/run_windowed.py holding D:/rc_tmp/critic/godot_slot3.lock (noclobber, own
tag, remove only if yours; another agent (hf1) may hold it, wait with tools/dev/wait_for.py, never delete its lock).
Never run python with cwd D:/rc_tmp. Stop at 90 min or 30 min without progress -> HANDOFF. Report: RESULT block <= 10 lines.
