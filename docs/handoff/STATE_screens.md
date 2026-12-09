# STATE screens: FWB8 (B3c), 2026-12-07

Brief: port-campaign-b docs/handoff/playtest/briefs/FWB8.md. Branch port-fw, worktree D:/rc_tmp/fwmerge/wt. Base d6ec19db1.
Checks: `python tools/dev/check.py pre --base d6ec19db1` (never --base main).

## Done (FWB8)
- Timeline (83b1c4e0a): FwSenditTimeline = wv3.js buildTurn3 / scheduleEvents3 / boardAt3 + pk_wheel.js pkMotion tracks, timings from
  kit port_params.json (send_it / spin); FwSenditPlayback = the core's events + the state after each event -> timeline events (type at
  turn start, corp THREAT from the turn-start model, flips = owner diffs) + one wheel model per board (FwWheelModel.from_board, no pen).
  test_fwb8_sendit_motion: the kit turn (test_fwb7_pen.kit_fight) on the core = sendit_motion.json (24 steps, 5 cameras, caps, total,
  every track value at every 1/60 s tick within its tolerances).
- Core hook (outside the area, no rule): FwResolver.emit (every event append) copies the state into FwState.trace when FwState.tracing.
- Playback (123441022): FwSenditPlayer (scripts/ui/fw) over the wheel: wind-up, travel along the forecast arch, corp flash + chromatic
  shake on our wedge, sparks, splat, BLOCK / PATCH stickers, number-change puff / wipe, TAKEN / LOST stamps, THREAT / late rings,
  camera push-in (wheel + fx scaled about the focus), spin ratchet (FwWheelView.spin_deg: backdrop and needles stay), drips grow
  (FwWheelView.drip_k), THREAT arrow + corp buff ticks at the spin end. Boards switch at each event's number change; the last is
  controller.model(). MotionSkip: one press lands it; view + screen ignore input while it plays; end panel waits for the landing.
  Off when Motion.animating() is false (headless, reduce effects): SEND IT snaps as in FWB7.
- Flow: test_fwb8_sendit_flow (golden 01 with playback on, skipped by Space each SEND IT; runs to its end by itself); test_fwb7_fight_flow = off.
- Capture: tools/fw_lab/fw_sendit_capture.tscn -> D:/rc_tmp/captures/fwb8/strip.png (6 frames of the kit turn's SEND IT).

## Left / known
- Not drawn (spec "window only" or simplified): take-hold (the taken wedge at hp 0 for .45 s), stencil / peel / squeegee of the big
  beats, late stopwatch, virus tick fx, streak fade, the pen crossing off arches mid-playback (mid boards draw no pen at all).
- The fx are vector stand-ins (circles, arcs, polylines, rect stickers), not the kit's sticker art; parity to mid_sendit_* stills is not measured.
- FwCardView.baked_texture errors "get_tree on a freed instance" when a test frees the scene mid-bake (FwFightView._show_hand's await; logged in test_fwb8_sendit_flow, tests still pass).
- From FWB7: placeholder faces; spin_end arch artifact; kit must move out of tools/ before an export build.
