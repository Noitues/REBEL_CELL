# PCN2: room -> combat and combat win cinematics (NR13, CB27; designer playtest 2026-11-24, build step 7)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/combat.md and screens.md
Record: docs/handoff/playtest/DESIGNER_PT_2026-11-24.md rows NR13 and CB27 (RULING). Designer 2026-11-26: "Start them". Kit first:
BRoomFx binary bits, the sticker slap kit, page_flip.gd, the reward notebook (PTD1), the fight wheel view (b_fight_view.gd), MotionSkip.
Base: port-campaign-b after PCN1 (sha in the prompt).

Owns: the room -> fight transition (b_game.gd fight entry, b_room_fx.gd, b_fight_view.gd entry / win), the TAKEN sticker, the reward
      notebook's rise, the ui_motion entries they read, captures, the tests they move.
Not:  rules, SEND IT step animations (CB20, a later slice), jack-in / end of netrun (PCN1), city.

Items
1. NR13: the room sticker dissolves to bits that fly to the wheel center while the camera zooms into the room and pans so the 3D room
   sits on the right; the wheel un-dissolves from the center out, landing with the camera; bits run along the rim to the top segment and
   cascade down, filling it in operative color (every starting owned segment); the notebook rises CLOSED from the bottom and flips open
   to page 1; SEND IT slaps down as the HUD appears; interaction on.
2. CB27 win: no grease pen circle around the wheel; the TAKEN sticker slaps onto the wheel, the wheel shakes a little, 0.25 s pause,
   the reward notebook rises from the bottom.
3. One press skips (MotionSkip); headless / reduce effects: end state at once. Durations in ui_motion.
Values in motion resources; DECISIONS entry "PCN2".

Checks: QUICK=1 commits + run_tests --select over every test you touch plus test_js1_jump_starts, test_b_screens_flow,
test_b_campaign_mouse, test_visual_lint_static, test_campaign_golden, test_street_golden and the fight / reward view tests; no check.py
pre, no full suite. Captures via tools/run_windowed.py, one windowed Godot at a time (`-- --jump=netrun_boss`). Before handing back:
godot_procs --kill-mine AND no run_tests.py of yours left.
Done when: 1-3 hold; sheet D:/rc_tmp/port_b/pcn2/pcn2_sheet.png (one labeled frame per beat of NR13 and CB27); commit(s) on port-b/pcn2.
Stop when: 3 h -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
