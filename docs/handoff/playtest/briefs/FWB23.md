# FWB23: flat win credits for four-wedge fights (6 normal, 10 elite)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-campaign-b @ cf9ab6f98. NEW branch port-b/fwb23 in NEW worktree D:/rc_tmp/fwb23/wt. Pattern: FWB22.
Designer 2026-12-09: "Yes, 6 and 10" (DECISIONS "Four-wedge win credits").
Today a four-wedge result reports esc 0, so no fast or overkill credits; the only credits are fr["cred"]
(HEADHUNTER / TILL). See scripts/core/street_session.gd finish_fight (~line 412).
Items:
1. fw_seam_config: add win_credits = 6 and elite_win_credits = 10 (schema in scripts/data/fw_seam_config_data.gd,
   values in content/config/fw_seam_config.tres, check() rejects negatives, schema_smoke_checks entry, DECISIONS note).
2. finish_fight: when the fight was four-wedge (fr.has("fw")) and won, add win_credits on a normal node, or
   elite_win_credits on an elite or rack node (same node test FWB22 uses for the elite pick); boss nodes and losses add 0.
   Add it to s.unb_credits and record it on the fight record as "credWin". Takeover fights unchanged.
3. Any place the reward / end screen sums or lists fight credits shows the new amount (read only; no new UI).
4. Tests (fwb tests): normal win +6, elite win +10, loss +0, boss +0, stacks with HEADHUNTER; Takeover unchanged.
5. DECISIONS "2026-12-09 FWB23".
Owns: fw_seam_config(+data), street_session finish_fight, fwb tests. Not: scripts/ui, kit, four_wedge engine.
Done when: `check.py pre --base cf9ab6f98` green apart from the known pre-existing smoke reds (PG3 city streets,
A-208 fill4 / city look, Fx autoload); `run_tests --select fwb` 0 failing.
Stop when: 90 min or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, with the branch head sha.
