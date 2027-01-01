# FWB28: four-wedge engine v24 (29 perk lines become fight rules)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb28 in NEW worktree D:/rc_tmp/fwb28/wt. Pattern: FWB22.
Export: claude/four-wedge-proto-abf076 @ 339ad002c, tools/proto_web/export_fourwedge (ENGINE_ORDER.md section J;
designer ruling "toss them all into the game" and the engine session's readings: its docs/DECISIONS.md 2026-12-09 v24).
Changes vs v23: 105 FIGHT perks (only REGULATOR stays dropped): 8 majors, 7 minors, 6 implants with new ids, plus
I_DEADMAN, I_FILTER, I_PLATED, I_ETCHING, I_SNAPNUDGE and the integrity implants I_RECLAIM, I_BALLAST, I_LASTLINE.
Board row 24 fields (new last field sr, FIELD REFIT). healOn now takes the fight.
Items:
1. Sync core + generated content to v24 through the importer (never hand-edit generated content). Golden 88/88 fights,
   1728/1728 steps.
2. Perk rows: every perk the export marks FIGHT is a fight rule in the port (FwPerkData.state); the FWB11 smoke count
   (perk rows / FIGHT rows) and any count checks follow the export. New implant ids reach the implant offer the same
   way the existing ones do (no hand-typed lists).
3. Integrity implants (RECLAIM, BALLAST, LASTLINE) touch the port's fight integrity (fw_seam_config integrity_scale):
   read how the seam maps integrity into the fight. BALLAST is "+1 free shield pip" in the engine; if pips scale with
   fight integrity in the port, scale it the same way as the existing pip mapping, behind config, and log the number;
   if they do not scale, keep +1. Same reading for RECLAIM / LASTLINE.
4. Tests: golden; each new FIGHT perk applies in a seeded street fight (one smoke-level test over the list is enough);
   the integrity implants' mapping.
5. DECISIONS "2026-12-09 FWB28" with the integrity readings.
Owns: scripts/core/four_wedge, fw content import, fw_street_adapter, fw_seam_config, fwb tests, schema smoke counts.
Not: scripts/ui/fw, kit.
Done when: `check.py pre --base <BASE>` green (smoke included); golden 88/88; `run_tests --select fwb` 0 failing.
Stop when: 2 h or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, golden counts, the integrity readings.
