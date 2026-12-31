# PRP1: pointers act empowered (CB22; designer answer 2026-11-24 1B)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md and combat.md
Record: DESIGNER_PT_2026-11-24.md row CB22; DECISIONS "2026-11-24 Designer answers to the playtest sheet" item 1 (B): every segment has a
normal and an empowered action; a pointer switches it to the empowered one, drawn big, with the normal one small and grayed (swapped when
not pointed). Default empowered action = the normal action doubled; a card, implant or enemy may define its own. Segments acting this
round are outlined. Designer: "I realize this is a balance change". Designer 2026-11-26: "Start those updates". Base: port-campaign-b.

Owns: the fight rules (scripts/core takeover resolver / forecast, scripts/state fight state), the content schema field for an optional
      empowered action (scripts/data, minimal; schema smoke check + DECISIONS), the fight view's wedge icons + outline, PSA1 playback
      only as far as a new event needs it, tests and goldens (legacy goldens keep the old rule under proto_replay, as PTU1 / PNB1 did).
Not:  city, netrun, reward / shop screens, balance tuning beyond the default doubling.

Items
1. Rule: a pointed segment resolves its empowered action (default = the normal action doubled: damage, heal, block, gain amounts x2;
   statuses x2 stacks); an unpointed one its normal action. Content may override per card / implant / enemy segment.
2. Forecast = result: the hover forecast and the SEND IT playback show the empowered numbers; test preview == result on seeded fights.
3. View: big icon = the action that will fire, small gray icon = the other; swapped when the pointer moves. Segments acting this round
   are outlined (one consistent outline, not black).
4. Bots and goldens: bots still finish a campaign; new golden for the rule; jump starts green.
Values in content / config; DECISIONS entry "PRP1" with the exact rule and two worked examples.

Checks: QUICK=1 commits + run_tests --select over every test you touch plus test_psa1_send_play, test_deface_look, test_ptk1_fight_pen,
test_ptb1_fight_input, test_js1_jump_starts, test_campaign_golden, test_street_golden, schema smoke (tools/schema_smoke_test.gd) and
validate_content; no full suite. One windowed Godot at a time for captures.
Done when: 1-4 hold; sheet D:/rc_tmp/port_b/prp1/prp1_sheet.png (a wheel before / after a pointer move with big / small icons, the outline,
a forecast with doubled numbers); commit(s) on port-b/prp1.
Stop when: 3 h -> HANDOFF.  Report: the RESULT block of common.md, <= 15 lines.
