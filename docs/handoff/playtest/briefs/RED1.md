# RED1: fast-tier reds after the four-wedge default (triage + fix)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/red1 in NEW worktree D:/rc_tmp/red1/wt.
`python tools/run_tests.py --tier fast` at c1a23c547: 3091 tests, 118 failing in 37 scripts, each fails alone too
(log D:/rc_tmp/tmp/fast1210.log). Likely causes, newest first: FWB34 (fw_only perks in the four-wedge pools: start picks,
offers, campaign goldens), FWB32 (four-wedge became the shipped street fight: tests that play Takeover moves such as
`play:0@2` under the default, Takeover view APIs), JUMPFIX, and older reds nobody saw since full suites are skipped.
The scripts:
- test_av1_assists_screens (5)
- test_b7_end_screen (14)
- test_b_raid_flow (5)
- test_b_screens_flow (5)
- test_campaign_golden (1)
- test_card_icons (1)
- test_city_merge (1)
- test_deface_look (6)
- test_fxw1_stops (5)
- test_hud1_one_bar (1)
- test_no_bare_id_sort (1)
- test_pcn2_cine (2)
- test_pcw1_cell_doctrine (1)
- test_prp1_pointer_empower (1)
- test_psa1_send_play (3)
- test_ptb1_fight_input (3)
- test_ptf1_forecast (6)
- test_pth1_sticker_handling (4)
- test_ptk1_fight_pen (6)
- test_pv1_golden_parity (1)
- test_pz2c_lot_framing (1)
- test_raid_armory (1)
- test_raid_brief_api (2)
- test_raid_look (1)
- test_raid_marks_flow (11)
- test_raid_plan (1)
- test_raid_route (3)
- test_sc1_hq_screens (1)
- test_sc2_raid_moments (8)
- test_sc3_reward_screens (3)
- test_sc4a_dev_strip (1)
- test_sc5e_pick_flown (3)
- test_sc7a_hand_page (2)
- test_sy12_gap1129 (1)
- test_sy18_tag_census (1)
- test_sy30_g3_campaign (3)
- test_takeover_view_api (3)
Items:
1. Triage: run these scripts at 8982b363d (before FWB32; temp worktree, import first) to split them into NEW (green
   there) and OLD (red there too). For NEW, bisect quickly over the merges since (FWB32 086db3f74, JUMPFIX 7c7f2c735,
   FWB33 018257993, FWB34 c1a23c547).
2. Fix NEW reds: a test that needs Takeover states it (the `--takeover` / seam setting FWB32 added); a flow test that
   should cover the shipped game plays four-wedge; a golden that moved because the pools changed is re-pinned only
   after you confirm the change is the fw_only rows and nothing else (say so per golden in DECISIONS). Never weaken an
   assertion to pass; if a red is a real bug in the code, fix the code (rules area) and say so.
3. OLD reds: fix the simple ones (stale expectation after an approved change: cite the DECISIONS entry); list the rest
   with a one-line cause each in the report. Do not start large work.
4. DECISIONS "2026-12-10 RED1" with the NEW / OLD table.
Owns: tests, test helpers, and code only where a red is a real bug.
Not: art, content.
Done when: every script in the list is green or listed as OLD with a cause; `check.py pre --base <BASE>` green;
`run_tests --select fwb` 0 failing.
Stop when: 2 h or 150k context -> commit, HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines, head sha, NEW fixed / OLD fixed / OLD left counts.
