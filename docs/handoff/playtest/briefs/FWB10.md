# FWB10: four-wedge core sync to export v19 (all four mode cards on corp wedges)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-fw @ e24e77b91 (FWB9). Continue on port-fw. Pattern: FWB5 commit + DECISIONS entry.
Export: claude/four-wedge-proto-abf076 @ de4dea349, tools/proto_web/export_fourwedge (ENGINE_ORDER.md section F rule 4 is
the spec). Read with `git show` / `git archive`; never check that branch out. Re-run tools/import_fw; never hand-edit
generated content.
What changed vs 6efe19ffb (designer ruling 2026-12-07, four-wedge DECISIONS):
1. WALL MODE, FIELD MEDIC, TURRET MODE, SIGNAL MODE all target TG_ANY_WEDGE. On a corp wedge: legal if the wedge is not
   already that type and sd is falsy; sets sd = true (WALL) / 2 (MEDIC) / 3 (TURRET) / 4 (SIGNAL); discard; nothing at once.
2. info reads type from sd: true DEFEND, 2 HEAL, 3 ATTACK, 4 STATUS; otherwise the wedge acts as a corp wedge of that type
   (enrage bonus + reach on ATTACK, PREDATOR aim, signature status only under a needle for STATUS). Cleared at turn end;
   SOLDER no-op on corp wedges.
3. Digest board row field 14 = 0..4. 34 golden fights / 660 steps (renumbered); 27_rewire_strike_grown_cover_s113_block
   plays all four on corp wedges.
Items:
1. Import + rules per F rule 4 (FwWedge.sd already an int from FWB5: widen to 0..4; keep true==1 semantics).
2. Golden 34/34 end states, 660/660 steps; unit tests for TURRET and SIGNAL on a corp wedge (legality, type read, enrage /
   reach / PREDATOR / needle-only status, turn-end clear, SOLDER no-op); forecast = result.
3. View: FwWheelModel / the live wheel shows a corp wedge's mode type (it reads type from the model; check the scene and
   pen draw TURRET / SIGNAL corp wedges with the right type) - no new art, tell if a mark is missing.
4. Street seam (FWB9) still green; DECISIONS "2026-12-07 FWB10".
Owns / Not: as FWB5 + the small view read in item 3.
Done when: `check.py pre --base e24e77b91` green; test_fwb1_golden, test_fwb4_status, test_fwb5_medic, test_fwb9_* and new
tests pass.
Stop when: 90 min or 120k context -> commit, HANDOFF. A golden that disagrees after 2 attempts: stop, report fight, step, field.
Report: the RESULT block of common.md, <= 12 lines.
