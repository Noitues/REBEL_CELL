# STATE rules prp2 (done)

Branch port-b/prp2 from 52a32875e. Items 1-5 of docs/handoff/playtest/briefs/PRP2.md built and green.
- Rule: TakeoverResolver._own_acts (ascending id, pointed second activation right after the first), cfg.all_act / pointed_acts (b_pointer_config.pointed_acts = 2); PRP1 empowered path removed. Legacy goldens: all_act false.
- View: acting outline + "x2" tag (b_fight_view _draw_twice_tag, DefaceLook acting_outline*).
- Tests: tests/unit/test_prp1_pointer_empower.gd (updated), goldens unchanged. Capture tools/b_capture/b_prp2_capture.tscn; bot measure tools/b_capture/prp2_bot_turns.gd.
- DECISIONS "PRP2" (order, examples, bot turns before / after).
