# PTU1: the UPGRADE sticker rule (MF5 + ST2 rules; designer 2026-11-25)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md (if missing: core.md / the closest rules file)
Record: docs/handoff/playtest/DESIGNER_PT_2026-11-24.md rows MF4, MF5, MF6, ST2; DECISIONS "Designer review 2026-11-25" (UPGRADE sticker
bullet) and "PTU1 defaults" (added with this brief).
Base: port-campaign-b (sha in the prompt).

Owns: scripts/core (price_rules, reward_rules, b_campaign_session and the shop / stash / offer rules they hold), scripts/state,
      content/config knobs for these, the move strings + bots/drivers that use them (scripts/dev/b_jump_driver.gd, campaign bots),
      the tests and replay goldens they move; the minimum view hookup in scripts/ui/b so the mainframe and stash stay playable.
Not:  the mainframe / stash LOOK (pegboard rows, cardboard boxes, post-its: batches D and E); city; combat.

Items
1. MF5: the "1 FREE MOVE" offer leaves the rules (the clerk's free first-visit move and its FREE x1 stamp). No compensation.
2. MF5: a new UPGRADE sticker is sold on the mainframe pegboard. Buying it = choosing one un-upgraded sticker in the deck; it is
   upgraded at once (no inventory item). Price: the existing upgrade price rule (rising per upgrade, rulings 2026-11-12). It replaces
   any other card-upgrade route in the shop (one way to upgrade in the mainframe). An all-upgraded deck = the UPGRADE sticker unusable
   (with a why, like other unusable offers).
3. ST2: the netrun stash offers ONE UPGRADE sticker as one of its options (beside implant / heal Integrity): free, applied to any
   un-upgraded sticker in the deck the player picks. It replaces whatever upgrade option the stash has now. Keep the one-pick rule.
4. Preview = result for both (the why/price functions and the move agree); seeded replays match. Update the replay goldens only for
   these moves, and say which in the report. Keep proto_replay behaviour for the existing goldens where it exists.
5. Jump starts (docs/handoff/playtest/JUMP_STARTS.md) still reach all four states: test_js1_jump_starts green.
6. View hookup: the mainframe shows the UPGRADE sticker as a buyable offer (placeholder is fine: the kit sticker with "UPGRADE"),
   picking a target opens the existing deck picker; the stash shows the UPGRADE option. No black circles, credits in red "$N".
Values in config; no magic numbers. DECISIONS entry "PTU1".

Checks: QUICK=1 commits + run_tests --select (repeat the flag) over every test you touch plus test_js1_jump_starts,
test_b_campaign_mouse, test_b_city_campaign_mouse, test_b_screens_flow, test_sc3_reward_screens, test_ptc1_hover_zoom and the
golden replay tests; no check.py pre, no full suite. Before handing back: godot_procs --kill-mine AND no run_tests.py of yours left.
Done when: 1-6 hold; one capture sheet D:/rc_tmp/port_b/ptu1/ptu1_sheet.png (mainframe with the UPGRADE sticker, the deck picker, the
upgraded sticker after; the stash with the UPGRADE option); commit(s) on port-b/ptu1.
Stop when: 2 h -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
