# PTK2: forecast fixes, red $ credit costs, UPGRADE tag, reward tidy, black-circle shots (designer review 2026-11-25, PTK1/PTO1 sheets)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/combat.md and screens.md
Record: docs/handoff/playtest/DESIGNER_PT_2026-11-24.md "Designer review 2026-11-25 (PTK1 + PTO1 sheets)" (FC1-FC7, RW18, RW19, UP1,
PN3, BC1, CR1, CR2). Base: port-campaign-b (sha in the prompt). Builds on PTK1 (forecast, hub) and PTO1 (BCostPen cobalt number).

Owns: the fight view forecast + hub, BCostPen / credit price pen (kit, every screen), the reward page, the sticker's upgrade mark (kit),
      DefaceLook / look knobs, flow tests, player text
Not: scripts/core rules (read only); the netrun map / city (another agent is on them now: do not touch city3d, BMapView, the street
     view); SEND IT animations (later); the upgrade RULE (UPGRADE sticker as a buyable item is a later rules step)

Items
1. Forecast (FC1-FC5, FC7): damage "-2" BESIDE the target wedge's number; block = arrow from the source icon to the target wedge's NAME
   with "BLOCK x3" above / below the line, no BLOCK sticker tag in the forecast; no purple "TAKEN"; SEND IT preview strikes only the
   "-2" (no final value written); gained wedge = a green oval enclosing the whole wedge; lost wedge = a red X aligned to the wedge
   (outer top-left to inner bottom-right, and the opposite).
2. FC6: the hub's integrity and RAM numbers read left to right, not rotated.
3. CR1 + CR2: every CREDIT cost (REROLL, shop prices and kraft tags, HQ prices, services, workshop) is red grease pen with "$" in
   front; "FREE" becomes "$0" everywhere. Sticker RAM cost stays PTO1's cobalt number. Red + "$" in the look resource / text db.
4. RW19: remove "YOU HAVE n CR" from the reward page.
5. UP1: identify the black box with a white number on stickers (fight hand NUDGE shows "1"); report what it is. If it marks an
   upgraded sticker: replace it with an "UPGRADE" sticker tag, yellow with black text, askew on the top-right of the sticker's name
   (for NUDGE: slanting down from the middle, over the "GE", partly clipping the E). If it is something else, leave it and say what.
6. PN3: no black grease pen anywhere (the Slap Stack "x2" counts excepted): list any black pen left after 1-5 and recolor it with the
   nearest ruled color (cobalt for sticker info, red for credits, white on dark).
7. BC1: screenshots only, no change: a labeled crop of each remaining black circle (wheel hub disc, HQ operative sticker discs, lock /
   no-entry badges, counter rivets, any other) in D:/rc_tmp/port_b/ptk2/black_circles.png.
Colors, sizes, offsets, angles in config / look resources; no magic numbers.

Checks: QUICK=1 commits + run_tests --select (repeat the flag): test_ptk1_fight_pen, test_pto1_cobalt_cost, test_ptf1_forecast,
test_pth1_sticker_handling, test_ptr1_reward_stash, test_sc3_reward_screens, test_s8b_hq_flow, test_kraft_tag, test_deface_look,
test_b_screens_flow, test_b_campaign_mouse, test_js1_jump_starts, test_visual_lint_static; replay tests set
TakeoverFightConfig.proto_replay; no check.py pre. Jump starts help captures (`-- --jump=netrun_boss` = a fight). One windowed Godot
at a time (another agent may be capturing: wait for its window to close). Before handing back: godot_procs --kill-mine AND no
run_tests.py / precommit.sh of yours left.
Done when: 1-7 hold; sheet D:/rc_tmp/port_b/ptk2/ptk2_sheet.png (damage + block hover, SEND IT preview with X + oval + struck -2,
hub numbers, red $ prices on reward / shop / HQ, $0, the UPGRADE tag or what the box is) + black_circles.png; commit on port-b/ptk2;
DECISIONS entry "PTK2".
Stop when: 2.5 h -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
