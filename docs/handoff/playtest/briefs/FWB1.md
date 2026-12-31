# FWB1: four-wedge rules core, part 1: import + state + setup (integration plan B1/B2)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: branch port-fw (fresh four-wedge integration branch off port-campaign-b; designer 12-03 "1 B"). Branch port-b/fwb1 from it.
Export (read-only, four-wedge session): fetch claude/four-wedge-proto-abf076 @ 05b6fe9d4 from D:/Godot/rebel_cell;
tools/proto_web/export_fourwedge/ (README, ENGINE_ORDER.md, data/*.json, golden/ 26 fights / 494 steps, replay_golden.js).
Copy the export folder in at that exact sha (as Campaign B's export is). Engine source of truth: tools/proto_web/four_wedge.html
FW block at 1fd03b7f0. Names: tag sheet v4 (claude/tag-template-9cb5a5 @ 70d088d71): guard flags REFLECTING / COUNTER /
MIRROR / LEECH; MIRROR IMAGE state COPYING.
Owns: new code only, next to Takeover (do not touch takeover_* or street_session): scripts/core/four_wedge/ (pure RefCounted,
seeded via RngService streams), scripts/data/ fw_* schema classes (+ schema smoke checks + DECISIONS line each),
tools/import_fw/ (importer + check, generated content/fourwedge/*.tres), tests/unit/test_fwb1_* + golden fixtures.
Not: views, Takeover code / content / tests, Campaign B export, art.

Items:
1. Import: cards, statuses / states, families, targets, enemies, config, rng -> .tres via tools/import_fw (never hand-edited),
   with a check script (counts + content hash vs the export), like tools/import_b.
2. Core part 1: FwState (wheel of 12 wedges, sides, health, block, statuses w.st with cap, named states, hand / deck / energy,
   needles, integrity modes), fight setup from an enemy + config, the per-step state digest exactly as the README's layout,
   the wheel turning and the corp script / enrage per ENGINE_ORDER.
3. Golden harness: a test that replays each golden fight's moves and compares the digest per step; part 1 passes every
   step that needs no card effect (setup, spin, corp opening, enrage); card effects stub = HANDOFF list for FWB2.
4. DECISIONS "2026-12-0x FWB1".
Done when: `check.py pre --base <launch sha>` green; import check green; the golden harness runs, with the passing / pending
step counts in the report.
Stop when: 2 h or 150k context -> commit, HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
