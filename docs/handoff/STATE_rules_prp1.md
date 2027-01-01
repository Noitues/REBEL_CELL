# STATE rules prp1 (done)

Branch port-b/prp1 from 077f79bee. Items 1-4 of docs/handoff/playtest/briefs/PRP1.md are built and green.
- Rule: TakeoverHit.fire(pointed) + TakeoverOpContext.emp; multiplier in content/config/b_pointer_config.tres (BPointerConfigData), copied to TakeoverFightConfig.pointer_mult (1 under proto_replay).
- View: BFightView._draw_action_icons + acting outline; look fields in DefaceLook / deface_look.tres.
- Tests: tests/unit/test_prp1_pointer_empower.gd (golden md5, forecast == result, bot plays), test_takeover_golden_fights sets pointer_mult 1.
- Capture: tools/b_capture/b_prp1_capture.tscn; sheet D:/rc_tmp/port_b/prp1/prp1_sheet.png.
- DECISIONS "PRP1". Open: per-card / implant / enemy overrides not built (per-type `empowered` slot only).
