# RAIDCHK: is the first raid lethal with a sensible placement? (designer 3A: measure, do not tune)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/raidchk in NEW worktree D:/rc_tmp/raidchk/wt. Headless only.
Designer 2026-12-09 (DECISIONS "Alpha audit decisions", 3A). Audit B4: the `raid_incoming` jump start (Heat 25) with the
planner's default pieces leaked 28, HQ damage 20, campaign over (D:/rc_tmp/alpha_audit/s3/shots/0015.png, 0027, 0029).
Items:
1. Headless, from the raid_incoming state (docs/handoff/playtest/JUMP_STARTS.md) and from the first raid a real
   campaign reaches (seeds 1, 2, 3, 7): resolve the raid with (a) nothing placed, (b) the default pieces as the planner
   offers them, (c) a sensible placement: what a careful first-time player would do with what they hold (write the
   rule you used), (d) the best placement you can find by a small search over what they hold.
2. Report per seed and case: leaked, killed, core / HQ damage, sites lost, campaign over yes / no, and the HQ integrity
   left. Also: what the player holds at the first raid (pieces, credits, slots) and what the raid sends.
3. Answer: can a sensible first-time placement survive the first raid? If not, which lever bites most (what the
   player holds, what the raid sends, HQ damage per leak, integrity), with numbers. NO tuning, no content or config
   change: report only. Note anything that looks like a bug (e.g. a placed piece not counted).
4. Write docs/handoff/gates/RAIDCHK.md with the table and the answer; commit only that file (and a tool script under
   tools/ if you wrote one, no tests needed).
Owns: docs/handoff/gates/RAIDCHK.md, a tools/ script. Not: rules, content, config, tests.
Done when: the table covers 4 seeds x 4 cases + the jump start; `check.py pre --base <BASE>` green.
Stop when: 90 min or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, the one-line answer.
