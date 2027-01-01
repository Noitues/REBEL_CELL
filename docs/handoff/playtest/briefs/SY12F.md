# SY12F: legacy lever pin lost across save / load (after SY12)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-campaign-b 704593d3c. Branch port-b/sy12f.
Owns: scripts/core, scripts/state, save code, the two tests below. Not: views, generated .tres, export/.

Red (both fail alone too, log D:/rc_tmp/tmp/sy12_replay):
- test_b_campaign_save :: test_save_load_continue_equals_the_no_save_run: after a save / load, at the first raid deploy,
  start.hpPct port 411 vs golden 339 (3 goldens, legacy golden_port set, proto_replay).
- test_raid_route :: test_a_route_replays_and_saves_inside_a_later_stop: same, port 411 vs golden 339.
Ratio 411/339 = 170/140 = the gap1129 siteRaidHp25 change. Hypothesis: SY12 pins the legacy v56 levers
(pin_legacy_levers / TakeoverContent.LEGACY_V56 / BRaidState.gap1129) at session start under proto_replay, but a loaded
session does not re-apply the pin (or gap1129 is not saved / restored). Fix at the root (the loaded session must equal the
no-save run); no test relaxing. Save format: bump only if a new field must be saved (log it).
Done when: both tests pass; test_campaign_golden, test_raid_golden, test_pv1_golden_parity, test_sy12_gap1129 pass;
`check.py pre --base 704593d3c` green. DECISIONS one line under "SY12" (append, "2026-11-30 SY12F").
Stop when: 75 min -> HANDOFF.
Report: the RESULT block of common.md, <= 12 lines.
