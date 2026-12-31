# FWB4: four-wedge core sync to the phase 1 export (engine v17, statuses WEAKENED / TOXIN / EXPOSED)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-fw @ e63b2fd6f (FWB3b). Continue on port-fw. Pattern: FWB1..FWB3b commits + DECISIONS entries.
Export: claude/four-wedge-proto-abf076 @ cf73e6f89, tools/proto_web/export_fourwedge (README; ENGINE_ORDER.md section E is the
spec). Re-run tools/import_fw against it; generated content is never hand-edited.
What changed (four-wedge session, 2026-12-07; designer said "Start phase 1"):
- 7 statuses (WEAKENED, TOXIN, EXPOSED join); 70 cards (+ the three status cards; EXPLOIT buff = per-different-status count;
  SIDE EFFECT power = when-you-apply-a-status trigger; both DRAFT, unplayed: port them like any card, no view work).
- Digest: the wedge row gains 3 fields at the END (WEAKENED, TOXIN, EXPOSED); fields 0..17 unchanged.
- Every golden has a "cfg" key ({} = defaults). 35 fights / 708 steps; the last 7 (_lever) run with levers off default
  (hot, probe, cascade, firestorm, sterile, weakened, exposed + exploit + sideEffect, each 2). The harness applies cfg.
- New levers (config, default 1): exposed, weakened, exploit, sideEffect.
- Old paths changed: a HEAL cleanses its statuses BEFORE healing; STERILE and DRAIN-on-STATUS run over all six reading
  statuses (data/statuses.json reading_statuses, read from data, not a list in code); SCRAMBLE spreads only to wedges still
  the corp's; every heal goes through one function (TOXIN turns it into damage).
Owns: tools/import_fw, content/fourwedge (generated), scripts/data fw_*, scripts/core/four_wedge, campaign config levers,
four-wedge tests. Not: views, tools/fw_lab, anything outside four-wedge.
Items:
1. Import + data: statuses, cards, levers; schema_smoke check per new field; DECISIONS line per schema change.
2. Rules per section E, incl. the four old-path changes; forecast = result still holds.
3. Golden: 35/35 end states, 708/708 steps, each _lever fight under its cfg. A unit test per new status, EXPLOIT,
   SIDE EFFECT, HEAL-cleanse order, TOXIN heal-to-damage.
4. DECISIONS entry "2026-12-07 FWB4".
Done when: `check.py pre --base e63b2fd6f` green; test_fwb1_golden and the new tests pass.
Stop when: 2 h or 150k context -> commit, HANDOFF with what is left. A golden that disagrees after 2 attempts: stop and
report the fight, step and field (the coordinator asks the four-wedge session).
Report: the RESULT block of common.md, <= 15 lines.
