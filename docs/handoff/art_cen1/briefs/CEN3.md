# CEN3 — city visual re-check: hills pan + fixed zoom step (follow-up to CEN2)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
CEN2 result: D:/rc_tmp/critic/cen2/CEN2_REPORT.md + cen2_sheet.png (partial: map grade 1-5 % darker; zoom road frames were
not the same camera moment; hills never reached; plate crops were title UI). Same changes under test: PTN1 281d9f47e,
PTN2 2afc78f53 (CY6 grade, CY7 dark rock hills, NR18 zoom road at the jack-in zoom).
Worktree: D:/rc_art/cen1 (detached 1253de009); before = a detached D:/rc_art/cen0 at 281d9f47e^ (create from
D:/rc_art/godot_look, remove after). Read-only: no commits, no city fixes. Reuse CEN2's capture route (b_ptn1_capture /
title1_capture) and extend it in place, uncommitted.

Items:
1. Hills: pan / orbit the map camera until the mountains fill at least a third of the frame; same camera both trees.
   Crop 2x on the ridge. Check: dark rock with ridge relief, no building sprawl on the slopes, reads as terrain.
2. Zoom road: one fixed zoom step sequence (same camera path, same frame indices, traffic on) from district to the
   jack-in zoom on both trees; 3 frames each. Check: the road appears at the jack-in zoom, asphalt reads (not a black
   void), streets not colored, only fast traffic. Report the asphalt luma both trees at the same frame.
3. Map grade: before / after at the map pose, mean luma + contrast numbers, and the title plate city crop with the title UI
   masked (compare look, not UI). CY6 intent: "lit not hazed".
4. Verdict per change: MATCH / CLOSER / OFF with confidence; what to fix and where, if OFF.

Deliver: D:/rc_tmp/critic/cen3/cen3_sheet.png + CEN3_REPORT.md (<= 50 lines, verdict first).

## Done when / Stop when
Sheet + report exist; cen0 removed; slot lock released. Windowed only via tools/run_windowed.py holding
D:/rc_tmp/critic/godot_slot3.lock (noclobber, own tag, remove only if yours). Never run python with cwd D:/rc_tmp.
Stop at 75 min or 30 min without progress -> HANDOFF. Report: RESULT block <= 10 lines.
