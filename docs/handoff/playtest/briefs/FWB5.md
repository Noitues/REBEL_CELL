# FWB5: four-wedge core sync to export v18 (FIELD MEDIC rework)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-fw @ ea0408612 (FWB4). Continue on port-fw. Pattern: FWB4 commit + DECISIONS entry.
Export: claude/four-wedge-proto-abf076 @ 6efe19ffb, tools/proto_web/export_fourwedge (ENGINE_ORDER.md section F is the
spec). Read it with `git show` / `git archive`; never check that branch out. Re-run tools/import_fw; never hand-edit
generated content.
What changed vs cf73e6f89 (four-wedge session, designer feedback 2026-12-07):
1. FIELD MEDIC targets TG_ANY_WEDGE like WALL MODE. On a corp wedge: sd = 2, info reads type HEAL (WALL MODE stays
   sd = true = DEFEND); cleared at turn end with the corp WALL MODE; SOLDER does nothing there. Digest board row field 14
   is now 0 / 1 (WALL MODE) / 2 (FIELD MEDIC).
2. FIELD MEDIC on your wedge: after the buff is pushed (or the SOLDER type change), the wedge does one base HEAL action at
   once, same path as FIRE NOW (info read with buffs = ["MEDIC"], SOLDER: []; a JAM is spent instead; queue emptied;
   "just taken" cleared on your wedges; outcome checked). Skipped if the wedge is "just taken". The buff stays the turn.
3. No other rule, card count (70) or lever changed. Goldens renumbered: 34 fights / 659 steps, 7 lever fights;
   27_rewire_firebreak_grown_greedy_s111 = corp case, 25_drain_purge_class_cover_s103_block = own case.
Designer: EXPLOIT and SIDE EFFECT stay as built (no longer DRAFT).
Owns / Not: as FWB4.
Items:
1. Import + data (card target change; no schema change expected; if one is needed, schema_smoke + DECISIONS line).
2. Rules per section F; forecast = result holds, including the forecast of FIELD MEDIC on a corp wedge.
3. Golden: 34/34 end states, 659/659 steps. Unit tests: FIELD MEDIC on a corp wedge (HEAL read, turn-end clear, SOLDER
   no-op), on own wedge (immediate HEAL, JAM spent, just-taken skip).
4. DECISIONS entry "2026-12-07 FWB5" (incl. the EXPLOIT / SIDE EFFECT ruling).
Done when: `check.py pre --base ea0408612` green; test_fwb1_golden, test_fwb4_status and the new tests pass.
Stop when: 90 min or 120k context -> commit, HANDOFF. A golden that disagrees after 2 attempts: stop, report fight, step, field.
Report: the RESULT block of common.md, <= 15 lines.
