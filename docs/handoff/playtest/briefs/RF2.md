# RF2: two reds in test_b_screens_flow on port-campaign-b

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ 3f9f98b7f (after SY36). The two fail identically before SY36 (at ac777effe), so they came in
earlier; `git log -- tests/integration/test_b_screens_flow.gd` and the screens they drive narrow it down.
Reds (from the SY36 report):
1. "heal refused: unknown_move" - a heal move the flow sends is no longer a known move (a renamed / removed move id?).
2. "TERMINAL offers the UPGRADE sticker" - the TERMINAL stop's offer no longer includes UPGRADE (content or offer rule
   changed?).
Item: for each, find the commit that turned it red and decide: the test is stale (update it to the current rule, citing
the DECISIONS line or drop that made the change) or the screen / data regressed (fix it). Never loosen an assert to pass.
Owns: tests/integration/test_b_screens_flow.gd and the screen / controller file at fault. Not: generated content, rules
under scripts/core unless the regression is there (then say so before changing it).
Done when: `check.py pre --base 3f9f98b7f` green; test_b_screens_flow passes; the report names the causing commit for each.
Stop when: 60 min or 80k context -> HANDOFF.
Report: the RESULT block of common.md, <= 10 lines.
