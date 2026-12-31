# PSA1: SEND IT animations (CB20, CB30.7; designer playtest 2026-11-24, build step 8)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/combat.md
Record: docs/handoff/playtest/DESIGNER_PT_2026-11-24.md rows CB20 and CB30 item 7 (RULING); DECISIONS "2026-11-24 Designer answers to
the playtest sheet" item 2 (the remaining effects = one shared family). Designer 2026-11-26: "Start SEND IT". Kit first: the binary-bits
look of PCN1 / PCN2 (BStreetCine, n3d_bits_dissolve shader, b_fight_cine.gd, fight_wheel_unfold shader, BRoomFx), the fight view's
FxLayer, MotionSkip, ui_motion. Base: port-campaign-b (sha in the prompt).

Owns: the fight view's playback of a resolved turn (scripts/ui/b/b_fight_view.gd and a new helper beside b_fight_cine.gd), the
      ui_motion entries it reads, the shaders it needs, captures, the tests it moves.
Not:  rules (scripts/core, scripts/state: the resolver's event list is read, never changed; if an effect has no event to read, report it),
      the forecast marks (PTK1 / CB30 1-6, 8), pointer rule (CB22), center gauge (CB19), city, netrun.

Items: after SEND IT, each resolved step plays in resolver order, one at a time, then the board lands on the real end state.
1. Attack: the source wedge rotates / moves toward the target, bumps it, small bounce, binary-bit sparks at the impact edge, returns.
2. Corp takes a segment: the segment dissolves to bits. Player takes one: operative-colored bits fill it from center to edge.
3. Defense added: a shimmer shield across the wedge. Hit on defense: shimmer if it holds; tiny white bits shatter if it breaks.
4. Block (CB30.7, no shimmer for block): the block sticker lifts and runs into the incoming damage, rebounds with its new value if it
   survives, tears in two and dissolves to bits if overcome.
5. Heal: green bits from the source to the target value, then the value rises.
6. The shared family: statuses = purple bits from the source, then the status glyph stamps onto the wedge; gains (draw, RAM, power) =
   bits fly into the sticker sheet / wheel center; nudge = the wheel physically turns. Corp specials: a plain fallback (a short flash)
   and a list of them in the DECISIONS entry for later.
7. Preview = result: the end state after playback equals the resolver's (assert in a test). One press skips the rest of the turn's
   playback to the end state (MotionSkip); headless / reduce effects = end state at once. No input is taken mid-playback except skip.
8. Pace: a whole turn stays short (target <= 3 s for a typical turn; knob); steps on different wedges may overlap if that keeps it
   readable. Durations in ui_motion; no magic numbers.
DECISIONS entry "PSA1" (event -> animation table, what had no event).

Checks: QUICK=1 commits + run_tests --select (repeat the flag) over every test you touch plus test_pcn2_cine, test_deface_look,
test_ptb1_fight_input, test_ptk1_fight_pen, test_js1_jump_starts, test_b_screens_flow, test_visual_lint_static, test_campaign_golden,
test_street_golden, test_motion; no check.py pre, no full suite. Captures via tools/run_windowed.py (reuse tools/b_capture/pcn2_capture),
one windowed Godot at a time. Before handing back: godot_procs --kill-mine AND no run_tests.py of yours left.
Done when: 1-8 hold; sheet D:/rc_tmp/port_b/psa1/psa1_sheet.png (each effect type: 3-4 labeled frames from start to landed state);
commit(s) on port-b/psa1.
Stop when: 3 h -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines, a pass / fail line per item.
