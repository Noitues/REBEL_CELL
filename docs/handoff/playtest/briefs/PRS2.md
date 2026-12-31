# PRS2: operative always offered, sell operatives, bench of 6 / 4 active, bots without traits (designer rulings 2026-11-26)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md and screens.md
Record: DECISIONS "2026-11-26 Designer rulings: pointers B, netrun reward, bench, bots" (designer: "Always include operative even if roster
full. User can sell operatives for credits to make room. Also recommend we have a bench of operatives like say 6 but only 4 can be
active in a raid. Allows for potentially some bench passive powers to be built"; "Offer should not scale"; "Bots have no traits");
DECISIONS "PRS1" (the start pick, BNetrunRewardView, b_start_config, raid bots). Base: port-campaign-b (sha in the prompt).

Owns: the netrun-complete offer rule, the roster / crew state (cap, active set), the raid setup's crew selection, the ROSTER notebook
      (PNA1) as far as bench / active / sell need, the HQ crew panel, b_start_config / config knobs, tests and goldens.
Not:  fight rules, city, bench passive powers (later design: leave a clear hook only, no effect).

Items
1. Netrun-complete offer always holds at least one operative, even when the roster is full; no scaling with tier.
2. Sell an operative for credits (price rule from the existing price tables or a config value; log it); a sold operative's weapons and
   implants: say what happens (default: return to the stash) in DECISIONS. Selling the last operative is refused.
3. Bench: roster cap 6 (config), at most 4 active in a raid (config). The player picks the active 4 before a raid (raid setup) and can
   change them at HQ / ROSTER; bench operatives do not fight. Taking a 7th operative when full asks to sell or skip.
4. Raid bots have no traits (level + weapon only); bots fill only empty ACTIVE places.
5. Bots / jump starts / goldens green; tests for each rule.
DECISIONS entry "PRS2".

Checks: QUICK=1 commits + run_tests --select over every test you touch plus test_prs1_start_reward_bots, test_prs1_screens,
test_js1_jump_starts, test_b_screens_flow, test_s8b_hq_flow, test_sc1_hq_screens, test_b_raid_flow, test_raid_route, test_campaign_golden,
test_street_golden, test_b_campaign_mouse, test_b_campaign_save, schema smoke and validate_content; no full suite.
Done when: 1-5 hold; sheet D:/rc_tmp/port_b/prs2/prs2_sheet.png (reward with an operative on a full roster, sell, ROSTER with bench /
active, raid setup choosing the active 4); commit(s) on port-b/prs2.
Stop when: 3 h -> HANDOFF.  Report: the RESULT block of common.md, <= 15 lines.
