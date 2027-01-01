# FWB19: four-wedge end stamp (designer 2026-12-09 ruling 3, art NF5 kit)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb19 in NEW worktree D:/rc_tmp/fwb19/wt.
Ruling (DECISIONS "2026-12-09: Designer rulings on the art morning review" item 3): the plain VICTORY / DEFEAT end panel
becomes a spray-stencil stamp in the wheel art style, covering the whole wheel, slightly askew; ~1 s: stencil comes down,
paint layers go down, stencil peels away.
Kit: D:/rc_art/art-pass @ d09ad0ca, docs/handoff/art_fw1/port/: END_STAMP.md (layer order, blend, compose recipe),
end_stamp_motion.json, refs/end_stamp/{VICTORY,DEFEAT}/ (sheet, overspray, paint_1..3, word; svg, png, @2x). Preview gifs
D:/rc_tmp/critic/nf5/*.gif. Read with git -C D:/rc_art/art-pass show / archive; never commit there.
Items:
1. Copy the end-stamp files into tools/fw_lab/kit (same layout as the card kit); locked card faces untouched.
2. Replace the fight's end panel with the stamp: layers composed per END_STAMP.md, centered on the wheel, tilt -7 deg, 1.0 s
   timeline driven from end_stamp_motion.json (no hand-typed timings). Colors behind params (a config / kit param, not
   literals): DEFEAT default blue, red the alternative (art: designer has not seen it). Joins MotionSkip (a press lands the
   final frame), like the D1 end screen (test_anim_r6_rules pattern). Continue / leave controls keep working.
3. Flow test: win and loss end show the stamp, final frame after skip, continue still advances.
4. Capture via tools/run_windowed.py (one window): VICTORY and DEFEAT at 0 / 0.33 / 0.66 / 1.0 s beside the art previews:
   D:/rc_tmp/captures/fwb19/sheet.png (+ DEFEAT red variant frame).
5. DECISIONS "2026-12-09 FWB19" (kit sha, where colors live, anything approximated).
Owns: tools/fw_lab/kit (end_stamp part), scripts/ui/fw end panel, its test, capture. Not: rules, card kit, content.
Done when: `check.py pre --base <BASE>` green; `run_tests --select fwb` and `--select anim` 0 failing; sheet exists.
Stop when: 2 h or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 12 lines, with the branch head sha and sheet path.
