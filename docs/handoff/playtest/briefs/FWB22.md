# FWB22: four-wedge engine v23 (five elite enemies) + elite table from the export

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb22 in NEW worktree D:/rc_tmp/fwb22/wt. Pattern: FWB18 (af624c6ce).
Export: claude/four-wedge-proto-abf076 @ 13f5ac94b, tools/proto_web/export_fourwedge (ENGINE_ORDER.md section I item 10).
Designer (four-wedge session 2026-12-09 "1B 2A 3A 4A 5A"): five more elite enemies, 9 health, enrage from turn 7, may use
the new statuses, working names, the two elite inputs stay 0. Port ruling: DECISIONS "Designer answers to the overnight
defaults" item 1 (elites = own enemy set).
Items:
1. Sync core + generated content to v23: data/enemies.json has 11 enemies and a list `elites` = warden, contra
   (CONTRAINDICATION), scar (SCAR TISSUE), crash (CRASH CART), sedate (SEDATION WARD), lifesup (LIFE SUPPORT). Rule change:
   a DEFEND gives THORNS 1 per THORNS card it holds (info().thorns is a count). Golden 77/77 fights, 1497/1497 steps.
2. fw_seam_config `elite_enemies` comes from the export's `elites` list through the importer (not hand-typed); elite and
   rack street nodes pick from it on a seeded RngService stream (replace FWB18's seed-modulo pick), ties by id.
   Normal wheel tables never contain an elite.
3. Tests: elite pick spread over seeds covers all six; a normal node never draws an elite; the THORNS count rule.
4. DECISIONS "2026-12-09 FWB22".
Owns: scripts/core/four_wedge, fw content import, fw_street_adapter, fw_seam_config, fwb tests. Not: scripts/ui/fw, kit.
Done when: `check.py pre --base <BASE>` green; golden 77/77; `run_tests --select fwb` 0 failing.
Stop when: 2 h or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, with the branch head sha and golden counts.
