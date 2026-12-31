# PTO1: over-cap removed, cobalt cost number, HQ STASH door removed (designer rulings 2026-11-25)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md and screens.md
Record: DECISIONS "Designer rulings: cobalt cost pen, no over-cap, no HQ STASH door ..." and DESIGNER_PT_2026-11-24.md (PN1, RW17,
HQ10). Base: port-campaign-b (sha in the prompt).

Owns: scripts/core/street_session.gd over-cap path + its config keys / rules data, the reward hacker's log, the sticker cost mark
      (kit; every screen with stickers), the HQ crew panel doors, flow tests, player text
Not: WEAPON ORDER, BUILD, DEPOT / VAULT (parked); the fast-win credit (stays); credit retuning (balancing session)

Items
1. RW17: remove over-cap from the rules: no credits for segments held over the per-type cap (street finish), the over / credOver
   record fields and their config / rules-data knobs go or become inert with a DECISIONS note; the hacker's log loses the OVER CAP >
   CREDITS block and its "unbanked until a rack" ring if it only explained over-cap. Goldens: the proto_replay path may keep the
   prototype rule if a golden needs it; say which in the report.
2. PN1: every sticker's cost mark is the number alone, bigger (about 2x the old digit), in cobalt grease pen (31, 79, 191), no
   circle: fight hand, Slap Stack pages, reward, shop pegboard, stash, HQ. Color and size in the look resource. The REROLL / shop
   price pen circles (BCostPen) also lose the circle and become the cobalt number.
3. HQ10: the HQ crew panel's STASH door and its S key go; the city map's MARKET door still opens that screen.
4. Jump starts must keep working (test_js1_jump_starts).

Checks: QUICK=1 commits + run_tests --select (test_js1_jump_starts, test_b_campaign_save, test_campaign_golden, test_street_golden,
test_b_screens_flow, test_b_campaign_mouse, test_sc3_reward_screens, test_ptr1_reward_stash, test_ptk1_fight_pen,
test_pth1_sticker_handling, test_s8b_hq_flow, test_sc1_hq_screens); replay tests set TakeoverFightConfig.proto_replay; no check.py
pre. One windowed Godot at a time. Before handing back: godot_procs --kill-mine AND no run_tests.py / precommit.sh of yours left.
Done when: 1-4 hold with tests; sheet D:/rc_tmp/port_b/pto1/pto1_sheet.png (fight hand + reward + shop cost numbers in cobalt,
hacker's log without OVER CAP, HQ crew panel without STASH); commit on port-b/pto1; DECISIONS entry "PTO1".
Stop when: 2 h -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
