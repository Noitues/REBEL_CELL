# STATE combat psa1 (SEND IT animations, CB20 / CB30.7)

Branch port-b/psa1 from c38a806b7. Status: DONE (first pass), awaiting the designer's playtest.

- Code: scripts/ui/b/b_fight_play.gd (BFightPlay: timeline from the trace + end board, schedule, land, draw), b_fight_view.gd
  (play start / end, seg_angle + spin_off, play_landed, lifted stickers), ui_motion `psa1_*` (+ REQUIRED_IDS).
- Test: tests/unit/test_psa1_send_play.gd (preview = result vs the real END TURN, budget, skip, headless).
- Capture: tools/b_capture/psa1_capture.gd + psa1_sheet.py; sheet D:/rc_tmp/port_b/psa1/psa1_sheet.png.
- DECISIONS "PSA1 (2026-11-26)": event -> animation table, what had no event, corp specials list.
- Left / open: block order unknown (ev.gb untraced); seal / bulwark-stopped hits have no event; corp specials are a plain flash.
