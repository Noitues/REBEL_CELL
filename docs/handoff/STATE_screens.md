# STATE screens: FWB7 (B3b), 2026-12-07 (second agent)

Brief: port-campaign-b docs/handoff/playtest/briefs/FWB7.md. Branch port-fw, worktree D:/rc_tmp/fwmerge/wt. Base 37deb1ca7.
Checks: `python tools/dev/check.py pre --base 37deb1ca7` (never --base main).

## Done
- Item 1 pen (602b7ca48): FwReach + FwWheelPen, forecast_pen role.
- Items 2-4 (0d5e982b8 + the layout fix after it): scenes/fw/fw_fight.tscn = FwFightScreen (wires) + FwFightView (Signal Up: card_picked,
  wedge_clicked(pos), number_key(h, pos), send_it_pressed, new_fight_pressed; 1920x1080 frame scaled to the window) + FwFightOverlay
  (dashed legal wedges, hover, pips, heart, shields, legend swatches) + FwHandCard (kit face or placeholder) + FwFightController
  (RefCounted seam: pick / legal_slots / refusal / play / play_picked / send_it / outcome). Wheel re-generates only when the digest changed.
- Launcher: `godot --path . res://scenes/fw/fw_fight.tscn -- --fw-seed=1 --fw-enemy=purge [--fw-family --fw-mode --fw-deck=A,B]`.
- Flow test tests/integration/test_fwb7_fight_flow.gd (fast): golden 01 through the controller = golden end; refused play; scene through
  its signals to the end panel; no bake on a pick or a no-move play.
- Lab wiring: FwWheelView draws a live model's generated pen (FwPenLayer.build_data), FwKnockHalo.sites_of(pen svg), FwKit.prune_generated.
  Lab view files moved tools/fw_lab -> scripts/ui/fw (kit data stays in tools/fw_lab/kit; export_presets excludes tools/*: the kit must
  move before an export build).
- Capture: tools/fw_lab/fw_fight_capture.tscn -> D:/rc_tmp/captures/fwb7/sheet.png.

## Left / known
- Paint re-bake key = angle + type: a spin (rot change) re-bakes every ours wedge; a pick or a play bakes nothing (tested).
- spin_end kit arch for a corp VIRUS hit on a wedge already at 0: generator artifact (ruling: not chased).
- Placeholder faces: AMP, OVERCLOCK, RANGE, SPIKE (golden 01); every card but CARRIER FORTIFY INCUBATE PAYLOAD VIRUS has no kit art.
- B3c: spin playback, THREAT arrow, buff ticks. Pen parity on the 5 stills is test_fwb7_pen (unchanged).
