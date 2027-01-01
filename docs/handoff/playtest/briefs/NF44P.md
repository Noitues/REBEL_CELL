# NF44P: guide tape, bench assist sheet, corp boss marks (art NF44)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check (parity).
Base: port-campaign-b @ <BASE> (after IMP1). NEW branch port-b/nf44p in NEW worktree D:/rc_tmp/nf44p/wt.
Designer "Start all" (art-pass audit item 9). Kit: D:/rc_art/art-pass @ dd4c670d (defaults e2b98756); README "NF44";
compositor + check tools/art_pipeline/port_export/export_nf44.py. Read with `git -C D:/rc_art/art-pass show`.
Port only these three (the fight end panel and roster slots are proposals awaiting the designer: do NOT port them):
1. refs/fight_guide/ (cell side): guide text on a masking-tape strip in marker, the grease-pen arrow, SKIP GUIDE as a small
   sticker. Replaces scripts/ui/fw/fw_guide_overlay.gd:57 (FWB36 overlay; keep its behavior and forced-step pulses).
2. refs/bench_assist/ (cell side): a taped graph-paper sheet with one operative sticker per class (picto + name + uses left
   as tally marks), a used one greyed; sheet 246 px tall (accepted). Replaces scripts/ui/fw/fw_fight_view.gd:211-253
   (FWB37 panel; keep canAssist gating, the rules' refusal words on hover, the slot pick).
3. refs/boss_marks/ (corp side): crisp cyan barrier rule, hazard-print BARRIER tag (cap >= 10 px), the hatch veil and
   SEALED n tags. Replaces scripts/ui/fw/fw_fight_overlay.gd:85-105.
Stickers: the paper rim and shadow are the sticker body; no added outline (standing rule); lift + shadow on hover / select
until NF43.
Tests: guide steps still forced and pulsing; assist gating and tallies read the rules; seal / barrier marks read the
board; no Label clipped; existing fwb36 / fwb37 / fwb46 tests green.
Parity vs the kit's goldens (tools/run_windowed.py only, muted); captures D:/rc_tmp/nf44p/guide.png,
boss_assist.png (a boss fight with bench assist), sealed.png; sheet D:/rc_tmp/nf44p/parity_sheet.png; every file on disk.
DECISIONS "2026-12-11 NF44P".
Done when: `check.py pre --base <BASE>` green; selected tests 0 failing; captures exist.
Stop when: 2 h or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, parity numbers, capture paths.
