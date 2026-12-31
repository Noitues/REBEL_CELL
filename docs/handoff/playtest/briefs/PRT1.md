# PRT1: no tooltips sweep (CB2; designer answer 2026-11-24 4A)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Record: DESIGNER_PT_2026-11-24.md row CB2; DECISIONS "2026-11-24 Designer answers" item 4 (A: no tooltips; the Slap Stack page carries the
full text; implants get tags too, tag glyphs like stickers), IM1 / IM2 (implant post-it is the one written description; tags as masking
tape). Designer 2026-11-26: "Start those updates". Base: port-campaign-b.

Owns: every screen's hover tooltips (fight, reward, stash, mainframe, HQ, ROSTER / ARCHIVE, map), the Slap Stack page text, implant tags.
Not:  rules.

Items
1. Census: list every tooltip still shown (tooltip_text, custom tooltips, hover panels with rule text) in the DECISIONS entry.
2. Remove them; where a rule needs reading, the Slap Stack page (fight) or the notebook / post-it (other screens) carries it. A refused
   card's reason stays readable without a tooltip (e.g. a short pen word on the page, per PTS1).
3. Implants show tag glyphs like stickers (masking-tape tags per IM2) everywhere they appear.
4. Lint test: no tooltip_text set in scripts/ui (allow-list only for dev tools).
DECISIONS entry "PRT1".

Checks: QUICK=1 commits + run_tests --select over every test you touch plus test_b_screens_flow, test_visual_lint_static,
test_deface_look, test_ptb1_fight_input, test_js1_jump_starts; no full suite.
Done when: 1-4 hold; sheet D:/rc_tmp/port_b/prt1/prt1_sheet.png (before / after per screen that lost a tooltip); commit(s) on port-b/prt1.
Stop when: 2 h -> HANDOFF.  Report: the RESULT block of common.md, <= 15 lines.
