# PCW1: Doctrine on /root, per-wedge /root damage with choosable repair, BENCH-tag talents (designer rulings 2026-11-28)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md and screens.md
Record: docs/design/campaign_b/CELL_AND_ARCHIVE_PLAN.md Part 1 (B Doctrine, C Bench); DECISIONS "2026-11-28 Designer answers: cell-wide
layers, ARCHIVE access, PZ2 direction" (B yes, with /root damage on specific wedges and REPAIR choosing the wedge; combos 2A; damaged
sector switches its doctrine off 3A; C = talents carry a BENCH tag whose effect applies while benched, nothing new). Concept capture:
D:/rc_tmp/port_b/pcw0/shots/c3_wheel_doctrine.png, c4_roster_bench.png. Standing: the corp never scales off the player build; no
hired guns; raid slots never added; deterministic. Base: port-campaign-b (sha in the prompt).

Owns: campaign state for doctrine + /root wedge damage, the doctrine content (scripts/data schema minimal + content .tres + schema smoke +
      DECISIONS), the milestone grants, the REPAIR move (choose a wedge), the HQ /root wheel view, BENCH-tag talents (content + rule), the
      ARCHIVE OUR CELL cell-wide section data, tests, goldens (legacy under proto_replay).
Not:  Contacts (hologram capture to approve first), raid FX.

Items
1. /root damage lands on specific wedges (raid HQ damage picks wedges deterministically, seeded; ties by index); REPAIR offers the damaged
   wedges and the player picks which one.
2. Doctrine: 6 slots on /root opened by milestones (tier 1 cleared, first site held through a raid, corp HQ hit, 5 netruns; config);
   each milestone offers a pick of 3 doctrine stickers; stickers on touching wedges that share a tag combine into a stronger version; a
   damaged wedge switches its doctrine off until repaired. Start content: the plan's examples (GHOST PROTOCOL, SCORCHED EARTH, OPEN SOURCE,
   HARDLINE, CELL DISCIPLINE) + one combo (LEAK), values in content; log any rule you had to decide as "OVERNIGHT default".
3. BENCH-tag talents: a talent with the BENCH tag applies its bench effect while its operative is benched (e.g. QUIET WORK: each active
   operative +1 XP after a netrun); 2-3 such talents in content; shown with the BENCH tag sticker on the ROSTER spread.
4. HQ: the /root wheel shows doctrine stickers, combos, damaged wedges grayed; REPAIR picks a wedge. ARCHIVE OUR CELL gets the doctrine
   wheel + bench talents.
5. Saves round-trip; bots / jump starts / goldens green; preview = result where a doctrine changes a fight.
DECISIONS entry "PCW1".

Checks: QUICK=1 commits + run_tests --select over every test you touch plus test_s8b_hq_flow, test_sc1_hq_screens, test_pth1_hq_look,
test_prs2_bench_sell, test_b_campaign_save, test_campaign_golden, test_street_golden, test_js1_jump_starts, test_b_screens_flow,
test_raid_route, schema smoke, validate_content; no full suite. One windowed Godot at a time.
Done when: 1-5 hold; sheet D:/rc_tmp/port_b/pcw1/pcw1_sheet.png (/root with doctrine, a combo, a damaged wedge + repair pick, a BENCH
talent on the ROSTER, the milestone pick); commit(s) on port-b/pcw1.
Stop when: 3 h or low context -> commit, STATE docs/handoff/STATE_rules_pcw1.md, HANDOFF.  Report: the RESULT block, <= 15 lines.
