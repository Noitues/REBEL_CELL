# FWB18: four-wedge core synced to engine v22 (export 9366cefb2)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb18 in NEW worktree D:/rc_tmp/fwb18/wt. Pattern: FWB13 (v21 sync, 90d507701).
Export: branch claude/four-wedge-proto-abf076 @ 9366cefb2, tools/proto_web/export_fourwedge; ENGINE_ORDER.md section I has
the exact rules (designer 2026-12-08 B4 "A" phase 2 now, H1 "B" align names; game-v2 DECISIONS 8c7339270). Read with
git show / archive; never commit on that branch.
Changes to port (from the four-wedge session):
1. Board row 23 fields: CORRODE, THORNS appended after EXPOSED. Every golden changed (75 fights, 1469 steps).
2. statuses.json: CORRODE (wedge gains no block; the five block-gain places go through one function) and THORNS (helps 1;
   a wedge that hits it takes the count); both fade 1 at the tick. New state name CHARGED (= wedge holding ARMED, either
   side). New lever: thorns.
3. Two new cards (87): CORRODE (status card, VIRUS growth), THORNS (buff, DEFEND only, REFLECT growth). A DEFEND action
   now cleanses before its block lands.
4. cards.json family: POOL / CLASS / JUNK gone -> ENERGY / DRAW (pool families) or BASIC; JUNK, INNATE, SPREAD are tags.
   families.json list pool unchanged. Perk hook words: CAPTURE->TAKE, CLEAR->CLEANSE, MOVE_CARD->MOVE, ON_ENEMY_ACTS->ON_ACT.
5. Enemy id strike displays PREVENTATIVE CARE (id unchanged).
6. If the export now has corp-side elite inputs (corp hp bonus / enrage shift), wire fw_seam_config elite levers to them and
   retire elite_integrity_malus (FWB16); if not, leave FWB16 as is and say so.
Items: sync scripts/core/four_wedge + content (generated rows only via the existing importer) + fw_street_adapter for the
renamed families / hooks / the FWB18 digest; loot tables and reward offers see the two new cards through their rarity like
any other (FwLoot, GLITCH / Q / J rules unchanged). New cards have no kit face yet: they draw the existing placeholder
(art asked separately). Golden replay 75/75, 1469/1469. DECISIONS "2026-12-09 FWB18".
Owns: scripts/core/four_wedge, fw content import, fw_street_adapter, fw_seam_config, fwb tests. Not: scripts/ui/fw look,
kit files, Takeover.
Done when: `check.py pre --base <BASE>` green; golden 75/75; `run_tests --select fwb` 0 failing; campaign with --fw starts.
Stop when: 2.5 h or 140k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 12 lines, with the branch head sha and golden counts.
