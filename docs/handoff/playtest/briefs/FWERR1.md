# FWERR1: "Parameter t is null" engine errors on the four-wedge fight view

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwerr1 in NEW worktree D:/rc_tmp/fwerr1/wt.
TOOLS1 (DECISIONS "2026-12-10 TOOLS1"): letting frames run after moves on the four-wedge fight view (scripts/ui/fw/*,
BGame four-wedge path) prints engine errors "Parameter "t" is null" (a null Texture / Tween / Theme passed to a draw or
tween call), which fail GUT, so tests/integration/test_tools1_bot.gd cannot await frames between moves.
Items:
1. Reproduce headless (a short test: start the default campaign, reach the first four-wedge fight, play a card, SEND IT,
   await ~30 frames after each). Find the call that passes null (get the GDScript backtrace: run with --verbose or
   bisect the view's _draw / tween calls) and fix it at the source (a texture not loaded headless, a tween on a freed
   node, a font lookup).
2. Also check the windowed run (tools/run_windowed.py, a short fight) logs none of them.
3. Make test_tools1_bot await frames after each move (as a real tester would) and keep it green.
4. DECISIONS "2026-12-10 FWERR1".
Owns: the four-wedge view files that cause it, test_tools1_bot.gd, a new repro test. Not: rules, art.
Done when: `check.py pre --base <BASE>` green; the repro test and test_tools1_bot pass with frames awaited; 0 "Parameter"
null errors in their logs.
Stop when: 90 min or 120k context -> commit, HANDOFF with the backtrace found.
Report: the RESULT block of common.md, <= 10 lines, head sha, the cause.
