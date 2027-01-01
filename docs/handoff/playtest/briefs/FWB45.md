# FWB45: talent names = content names, copy badge after the name (art NF37)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check (parity).
Base: port-campaign-b @ <BASE> (after WS1). NEW branch port-b/fwb45 in NEW worktree D:/rc_tmp/fwb45/wt. Pattern: FWB43.
Designer 2026-12-11 "Yes, fix both" (DECISIONS "Talent names and the copy badge"). Kit: D:/rc_art/art-pass @ 5aaf915d,
docs/handoff/art_fw1/port/refs/perks/talent_wheel/ (talent_wheel_look.json version nf37, content_names.json, names/*.png and
ui/tray/names/*.png rebaked, golden nine_new updated); README "NF37 changes" (and NF32 corrected numbers: highlight strokes
12-28 per slot, tray cap 30-38, sticker height max(74, text + 36)). Read with `git -C D:/rc_art/art-pass show`.
Items:
1. Re-import the kit as is (names, ui tray names, json, golden).
2. Copy badge: the 12 cross-trained copies draw the badge after the name from the new anchors (names.CT_*.<slot>.badge
   {x, y, rot_deg, d_game}; tray.names.CT_*.badge_sticker); it no longer sits before the name.
3. One name everywhere: the talent pick panel (and any screen reading w2.<id>.name) shows the content name
   (strings.csv BTalentData.<id>.display_name, the same as content_names.json). 9 ids differ today (EDGE, GHOST ...).
   Point the readers at the content name; do not hand-edit generated content (if w2 names come from the Campaign B
   import, change the reader, not the generated rows).
4. Re-check FWB44's numbers against the corrected NF32 README (tray cap, sticker height) and align if off.
5. Tests: every displayed talent name (wheel tag, tray, pick panel, archive) equals the content name for all 73; the
   badge anchor is after the name for the 12 copies.
6. Parity: nine_new + tray vs golden (tools/run_windowed.py only, muted); sheet D:/rc_tmp/fwb45/parity_sheet.png and
   D:/rc_tmp/fwb45/nine_new.png.
7. DECISIONS "2026-12-11 FWB45".
Owns: talent wheel look / ui, the pick panel name lookup, imported files, tests. Not: rules, art content, generated content.
Done when: `check.py pre --base <BASE>` green; selected tests 0 failing; parity sheet + nine_new exist.
Stop when: 90 min or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, parity numbers, capture paths.
