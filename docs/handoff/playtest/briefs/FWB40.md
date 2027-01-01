# FWB40: harder racks and the NULL wedge (four-wedge engine v28)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md and docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb40 in NEW worktree D:/rc_tmp/fwb40/wt. Pattern: FWB38.
Export: claude/four-wedge-proto-abf076 @ 9cbc4008d (engine 6c93edc77), tools/proto_web/export_fourwedge (ENGINE_ORDER.md
section N). Designer 2026-12-10 (that branch's DECISIONS "v28"): racks made harder with one new rule. Numbers are
placeholders.
Engine changes vs v27: a corp script entry may name one of YOUR slots with a mode ([slot, "MEDIC"|"NULL"|...]): that wedge
acts as that type for one turn (wedge field sd, as for your mode cards on corp wedges). NULL = sd 5, a disabled type: no
action, no event, not a status, nothing cleanses it. A mode card of yours on that wedge clears it (canPlay now allows the
card of the wedge's own type there). Digest / board layout unchanged (sd can be 5 and non-zero on your wedges).
enemies.json: dialysis (11 health, six-turn loop, forced HEAL + corp DRAIN), surgical (13), sterile (13, a NULL wedge each
turn from turn 3). Goldens: 97 fights, 2017 steps.
Items:
1. Sync core + generated content to v28 through the importer (never hand-edit generated content). Golden 97/97 fights,
   2017/2017 steps.
2. Fight view: a wedge of yours with a corp-forced mode shows that mode for the turn (the existing mode look). NULL uses the art-pass kit (D:/rc_art/art-pass @ e673b118, designer "A, muted spray",
   DECISIONS "NULL wedge = NF23 look A, muted spray (NF24 kit)"): a fifth wedge type in the same format as the four
   (PAINT_RECIPE stack, WHUE NULL, mist_NULL, wedge_NULL_{ink,type,outlined,white} icons; numbers in the PAINT_RECIPE
   "NULL wedge" note). Import it as is through the kit path the four types use. Default (designer to confirm): it keeps
   its hp ring and status stickers; no value or zz drawn. Rule on hover in the rules' words. The forecast reads it like the engine does.
3. Tests: golden; a sterile fight nulls a wedge from turn 3 and a mode card clears it (forecast == result); dialysis
   forces a HEAL on your wedge; seeded replays equal.
4. Capture: D:/rc_tmp/fwb40/null_wedge.png, dialysis_heal.png (tools/run_windowed.py only).
5. DECISIONS "2026-12-10 FWB40".
Owns: scripts/core/four_wedge, fw content import, scripts/ui/fw wedge drawing, fwb tests. Not: the seam, art, raids.
Done when: `check.py pre --base <BASE>` green (smoke included); golden 97/97; `run_tests --select fwb` 0 failing;
captures exist.
Stop when: 2 h or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, golden counts, capture paths.
