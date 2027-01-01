# PRS1: start pick, recruiting as a netrun-complete reward, raid bots (CY3, HQ9; designer answers 2026-11-24 5C, 6B)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md and screens.md
Record: DESIGNER_PT_2026-11-24.md rows CY3, HQ9, HQ7 (empty crew slots hold a BOT icon); DECISIONS "2026-11-24 Designer answers" items 5
(C: the start offers 3 random operatives, each paired with a random implant; the player picks one pair; seeded; recruiting opens after the
first netrun) and 6 (B: raid bots' strength and count are config knobs set by the raid balancing session; build the mechanism with
placeholder values). HQ9: RECRUIT leaves the HQ; recruiting is a reward on its own netrun-complete reward screen (operatives, upgraded
implants, weapons, raid / game-wide upgrades; never single stickers). Standing: "no hired guns" (bots are weak placeables, never kept).
Designer 2026-11-26: "Start those updates". Base: port-campaign-b.

Owns: campaign start state + its screen, the netrun-complete reward (rules + a screen in the PNA1 / PTD1 notebook style), removal of HQ
      RECRUIT, raid bot placeables (raid setup state + view only as far as placing them), content / config knobs, bots / jump driver /
      flow driver, tests and goldens (legacy goldens under proto_replay).
Not:  combat rules, city look, raid balance numbers (placeholders only).

Items
1. CY3 start: 3 seeded operative + implant pairs (RngService stream, ties by id); pick one; no recruiting before the first netrun completes.
2. HQ9: RECRUIT gone from HQ. On netrun complete (boss room cleared), a reward screen offers a seeded choice drawn from: operatives,
   upgraded implants, weapons, raid / game-wide upgrades; never single stickers; cost rule = "what you can afford" (credits, existing price
   rules). Propose the offer rule (how many, which pools) as the default and log it "default, designer to confirm".
3. Raid bots: empty crew slots offer weak bot operatives as raid placeables; never kept after the raid; strength + count in config with
   placeholder values; list the knob names in the DECISIONS entry for the raid balancing session.
4. Bots / jump starts / goldens green; new golden for the start pick.
DECISIONS entry "PRS1".

Checks: QUICK=1 commits + run_tests --select over every test you touch plus test_js1_jump_starts, test_b_screens_flow, test_s8b_hq_flow,
test_sc1_hq_screens, test_campaign_golden, test_street_golden, test_b_campaign_mouse, schema smoke and validate_content; no full suite.
Done when: 1-4 hold; sheet D:/rc_tmp/port_b/prs1/prs1_sheet.png (start pick, netrun-complete reward, HQ without RECRUIT, raid setup with
bot placeables); commit(s) on port-b/prs1.
Stop when: 3 h -> HANDOFF.  Report: the RESULT block of common.md, <= 15 lines.
