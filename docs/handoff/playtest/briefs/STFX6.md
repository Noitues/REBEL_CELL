# STFX6: slam-only state + the implant star / plus snapshot bug

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/stfx6 in NEW worktree D:/rc_tmp/stfx6/wt.
Art-pass on STFX5 (kit mirror: D:/rc_art/art-pass @ 6a43c04ad, refs/sticker_fx/sticker_fx.json; read-only):
1. Slam-only state: a sticker that stays on screen after use (title verbs BREACH / OVERTHROW, sticker buttons, any
   StickerButton / VinylSticker / BAdvanceSticker that is not consumed) gets the slam on execute (fall, squash, rebound,
   dust) and NO dissolve; consumed stickers (played hand cards, dropped talent ghosts, slapped BLOCK / PATCH) keep slam +
   dissolve. Sync content/config/sticker_fx.json with the kit's json at 6a43c04ad (min_fold_px 18, min_fold_cap 0.30, the
   slam-only rule) and read it from there; MotionSkip lands it.
2. Bug: an implant chip shows a star glyph at rest but a plus glyph in the peeled snapshot (STFX5 frames
   D:/rc_tmp/stfx5/frames/implant_00_rest.png vs implant_01_hover_peel_minfold.png). Find why the snapshot paints a
   different glyph (wrong painter, stale texture, a default glyph in the snapshot path) and fix it; a test that the snapshot
   matches the resting draw for an implant chip.
3. DECISIONS "2026-12-12 STFX6".
Done when: `check.py pre --base <BASE> --timeout 3000` green; selected tests 0 failing; frames at D:/rc_tmp/stfx6/ of a title
verb click (slam, stays), a sticker button press, and the implant chip rest + peel showing the same glyph
(tools/run_windowed.py only, muted), every file on disk.
Stop when: 90 min or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, the bug's cause, capture paths.
