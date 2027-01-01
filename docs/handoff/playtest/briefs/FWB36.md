# FWB36: the guided first fight (four-wedge engine v25, alpha audit B5)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md and docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb36 in NEW worktree D:/rc_tmp/fwb36/wt. Pattern: FWB28 (engine sync).
Export: claude/four-wedge-proto-abf076 @ 0f903ef1f, tools/proto_web/export_fourwedge (ENGINE_ORDER.md section K,
data/guide.json, enemies.json `training` with guide: true). Designer ruled the draft "all defaults" (4A 5A 6A; that
branch's docs/design/v2/FOUR_WEDGE_BOSS_GUIDED_DRAFT.md + DECISIONS 2026-12-10).
Engine changes vs v24: newFight on a guide enemy ignores deck, perks, holster and enBonus (fixed deck, fixed draw order,
no shuffle before the first reshuffle); while a step is left canPlay allows only that move and endTurn returns null
unless the step is a send; digest has one more field (steps done, gi) before the board; 3 goldens end in `_guided`.
Items:
1. Sync core + generated content to v25 through the importer (never hand-edit generated content). Golden 91/91 fights,
   1751/1751 steps.
2. Campaign seam (coordinator default, designer to confirm): the guided fight is an EXTRA fight on the first street of
   every new campaign, before its first room, with a SKIP button (6A). It gives no reward, and the run's integrity is not
   changed by it (the page's rule). SKIP or a finished guided fight (win or loss) goes on to the first room as today. It is
   part of the save (seed + inputs), so Continue resumes inside it. Takeover mode (`--takeover`) has no guided fight.
3. Fight view: for each step show its line(s) (guide.json `line`, `pre` read one by one, `after` by turn) on one short
   sticker and a grease-pen arrow at `at` (card, send, forecast, needle, taken, corp, defend, wheel), using the view's
   existing anchors. A refused move during a forced step does nothing but pulse the arrow. Text from guide.json goes
   through strings.csv (tr). Reuse scripts/ui/kit and the four-wedge kit look; no new art.
4. Tests: golden; a guided campaign start plays the four steps through BGame intents then free play; SKIP lands in
   room 1 with credits / integrity / deck unchanged; save + load mid-guide replays equal; Takeover has none.
5. Capture: D:/rc_tmp/fwb36/step1.png .. step4.png and free_play.png (tools/run_windowed.py only).
6. DECISIONS "2026-12-10 FWB36".
Owns: scripts/core/four_wedge, fw content import, fw_street_adapter / b campaign seam for the guided room, scripts/ui/fw
guide overlay, strings.csv rows, fwb tests. Not: other rules, art, the rack, the HQ boss.
Done when: `check.py pre --base <BASE>` green (smoke included); golden 91/91; `run_tests --select fwb` and the
selected seam / save tests 0 failing; captures exist.
Stop when: 2.5 h or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, golden counts, capture paths.
