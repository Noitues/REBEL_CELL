# CRASH1: segfault in FwCardView.baked_texture during windowed fights

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/crash1 in NEW worktree D:/rc_tmp/crash1/wt.
PLATES1 (2026-12-12) crashed twice with signal 11 in scripts/ui/fw/fw_card_view.gd baked_texture when real four-wedge fights
were played windowed (tools/b_capture/plates1_capture.gd, run_windowed; its run logs in D:/rc_tmp/plates1/). FWERR1 earlier
made baked_texture skip the viewport readback headless; STFX1-6 since added SubViewport snapshots (StickerFx set_painter,
snap_scale) on hand cards. A player-facing crash: top priority.
Items:
1. Reproduce windowed (tools/run_windowed.py, muted): play a few fights in a campaign (the plates1 capture path or the
   gate1 bot scene with frames awaited), and get the backtrace (the crash log / --verbose / a GDScript print bisect around
   baked_texture and the StickerFx snapshot of hand cards).
2. Fix the cause (likely a viewport texture read after its SubViewport was freed or before it rendered, a texture
   freed while a snapshot reads it, or a get_image on a released RID): keep a reference until the read finishes, read on
   the right frame, check validity, never read a viewport texture in the frame it is freed.
3. Guard test: a windowed or headless-safe test that plays several fights in a row with hand-card hover / play (the fx)
   and does not crash; the plates1 capture path runs end to end without dev:win.
4. DECISIONS "2026-12-12 CRASH1" with the cause.
Done when: `check.py pre --base <BASE> --timeout 3000` green; 3 windowed runs of the repro path end cleanly with 0
crashes (logs at D:/rc_tmp/crash1/).
Stop when: 2 h or 120k context, or the coordinator says pause -> commit, HANDOFF with the backtrace found.
Report: the RESULT block of common.md, <= 10 lines, head sha, the cause, run results.
