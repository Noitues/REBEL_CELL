# FWB46: boss phase panel as a stolen, partly redacted corp document (art NF40-NF41)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check (parity).
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb46 in NEW worktree D:/rc_tmp/fwb46/wt. Pattern: FWB42.
Designer 2026-12-11 "Send it" (art-pass DECISIONS "boss panel = stolen, partially redacted corporate document (NF40)" and
"boss document panel look A, larger; switched-off ability redacted (NF41 kit)"). Kit: D:/rc_art/art-pass @ c30d853a,
docs/handoff/art_fw1/port/refs/boss_doc/ (paper / letterhead / tape / fold, 9-slice bar, clock recipe, 21 ability icons
svg + png + @2x, grease circle, boss_doc.json: rect, line slots, fonts, colors, the field -> FwBossModel.boss_panel binding,
the bar rules; golden/: AUTOCLAVE p1, AUTOCLAVE p2 with LONG SEALS off, THE WARD p1); README "NF41 boss document panel";
compositor + check tools/art_pipeline/port_export/export_nf41.py. Read with `git -C D:/rc_art/art-pass show`.
Scope: Solace only. AUTOCLAVE is the only boss in the game; the kit's other-corp mappings (BLOOM / WARD / CONSENT, by
slot order) are imported but not wired or tested beyond loading.
Look: paper 332x408 at (938,179), -0.8 deg; phase boxes, barrier clock, seal length and mend chips; NOW / THEN / AFTER seal
clocks; 5 ability lines (icon, name, checkbox); rebel grease circles on the current phase and the NOW clock.
Bar rules (from boss_doc.json, driven by the fight state): an ability switched off by a held tier 3 site = a black bar
with an empty box for the whole fight; ON abilities printed from the start; phase 2 / 3 boxes and the mend line barred
until the boss reaches that phase, and a lifted bar stays lifted; clocks and seal length never barred.
Items:
1. Import the kit as is into assets/fw/kit/boss_doc/.
2. Replace FWB37's text boss panel with the document, every value from boss_doc.json and FwBossModel.boss_panel; the rect
   stays clear of the wheel, the NF28 legend and SEND IT (check in Godot).
3. Tests: the bar rules over a seeded AUTOCLAVE fight (held site -> its ability barred all fight; phase 2 lifts the
   phase 2 box and it stays lifted; clocks never barred); every label cap >= 10 px; no overlap with the wheel / legend /
   SEND IT rects.
4. Parity: AUTOCLAVE p1 and p2 (LONG SEALS off) vs golden (tools/run_windowed.py only, muted); sheet
   D:/rc_tmp/fwb46/parity_sheet.png; captures D:/rc_tmp/fwb46/autoclave_p1.png and held_site.png (a campaign-held site).
5. DECISIONS "2026-12-11 FWB46".
Owns: the boss panel view, imported files, tests. Not: boss rules, art content, other corps.
Done when: `check.py pre --base <BASE>` green; selected tests (fwb37 included) 0 failing; captures exist.
Stop when: 2 h or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, parity numbers, capture paths.
