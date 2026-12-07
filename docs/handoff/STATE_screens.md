# STATE screens: FWB7 (B3b) handoff, 2026-12-07

Brief: port-campaign-b @ 23dc12668 docs/handoff/playtest/briefs/FWB7.md. Branch port-fw, worktree D:/rc_tmp/fwmerge/wt.
Base 37deb1ca7; pen commit 602b7ca48. Checks: `python tools/dev/check.py pre --base 37deb1ca7` (never --base main);
commit: `python tools/dev/check.py commit --pre --base 37deb1ca7 -F <msg> <files>`. (Previous FW3 state: git history of this file.)

## Done (item 1, pen half)
- scripts/ui/fw/fw_reach.gd (FwReach): reach items as the generator's reachItemsWV2 over FW.preview events. The port's events carry
  no effects, so SEND IT is replayed on a copy (resolve's outer loop and activate mirrored, each action through FwResolver.act); an
  action's targets = act_targets at its start that it changed or that are immune / mirrored, plus any other wedge it changed; gains =
  block + health gained. Replay board != FwResolver.forecast board -> from_board (no gains).
- scripts/ui/fw/fw_wheel_pen.gd (FwWheelPen.build(model, marks)): arches + help marks (wv3 forecastArches3 / archSvg3) and per-wedge
  forecast marks (wv2 forecastMarksWV2) inside penLayer; returns {svg, strokes (kit pen.json shape), glyphs}.
- FwWheelModel.from_fight adds "reach"; FwWheelSvg.layers adds role "forecast_pen" (also in "full") when the model has reach;
  model["pen_marks"] = false draws arches only.
- tests/unit/test_fwb7_pen.gd: kit board (kit_fight = wv1 loadedTurnWV on the rules port) equals idle_state.json; idle pen leaf-equal
  to the kit; idle_clean none; spin_end: every generated leaf in the kit, in order (known gap: the kit's corp VIRUS arch 5 -> 6 after
  6 is at 0, which the port's act_targets drops; the rest of the kit tail is spin playback marks, B3c); mid-SEND-IT stills draw every
  rest arch; strokes match the svg; the replay ends on the forecast and reads only.

## Left
1. Lab wiring: FwPenLayer.build(still) reads kit pen.json; add build_data(dict); FwWheelView uses FwWheelPen.build(state)["strokes"]
   when state has "reach" (_generate_layers calls from_kit_state(state): pass a live model as-is). FwKnockHalo._knock_group reads the
   kit full.svg: read FwKit.generated full when present (pen glyphs) and clear its _sites cache per rebuild.
2. Paint: FwWheelView already bakes paint / under / drips per wedge from state with own seeds, on change only (_wedge_cache); confirm
   a taken wedge (side change) re-bakes and nothing else does (PAINT_RECIPE: port seeds, no text parity).
3. Scene scenes/fw/fw_fight.tscn + scripts/ui/fw: FwFightController (RefCounted: FwFight.new_fight, FwPlay.can_play / play,
   FwResolver.end_turn, a reason for an illegal play), the view emits card_picked / wedge_clicked / send_it / number key at mouse;
   wedge hit test = angle / radius about (960, 468), R0 146..R1 372, half angle 15; legal wedges dashed; enemy panel, operative panel
   (integrity, integrity_shields), legend (legendWV2 "arches"), HAND + energy pips + FwCardView.baked_texture (placeholder face for
   ids not in kit cards_layout.json, e.g. golden 01's AMP, SPIKE), SEND IT button + Enter, end panel. Text via TextDb keys
   (assets/text/strings.csv, re-export).
4. Flow test tests/integration/test_fwb7_fight_flow.gd (manifest, tier fast): golden 01's steps through the controller reach
   test_fwb1_golden's end state. Dev launcher (--fw-fight seed enemy). Promote FwWheelView + deps from tools/fw_lab to scripts/ui/fw.
5. Capture sheet D:/rc_tmp/captures/fwb7/sheet.png (turn 1, two plays, after SEND IT, end panel) via tools/run_windowed.py.
