# M9RAIDEND: the raid's end moment (alpha audit M9)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/m9raidend in NEW worktree D:/rc_tmp/m9raidend/wt.
Audit M9 (docs/handoff/gates/ALPHA_AUDIT.md): the raid ends on "THE RAID IS OVER" in a thin text panel on the blueprint
(scripts/ui/raid/b_raid_view.gd) before the report.
Items:
1. Replace the text bar with an end moment built ONLY from pieces that already exist: the four-wedge end stamp look
   (tools/fw_lab end stamp / the end-screen folder tween from named constants, A-138, MotionSkip) and scripts/ui/kit
   stickers + grease pen. Read those first; no new art, no new look.
2. Content: one big stamp with the outcome (the raid rules' own result: held / breached / HQ hit, words through
   strings.csv), and on the blueprint, grease-pen marks on what decided it (sites lost, the HQ damage if any, leaks),
   taken from the raid result, not recomputed. Then the existing report, unchanged. A press skips the motion
   (MotionSkip register_passive).
3. No walls of text: at most one line of words besides the stamp; numbers ride on the marks.
4. Tests: the stamp's outcome equals the raid result for a held, a breached and an HQ-hit seeded raid; a press lands the
   end state at once; the report still opens.
5. Capture: D:/rc_tmp/m9raidend/held.png, breached.png, hq_hit.png (tools/run_windowed.py only).
6. DECISIONS "2026-12-10 M9RAIDEND".
Owns: b_raid_view end phase, a small raid end node under scripts/ui/raid, strings.csv rows, tests. Not: raid rules, art,
the report screen.
Done when: `check.py pre --base <BASE>` green; selected tests 0 failing; captures exist.
Stop when: 90 min or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, capture paths.
