# LEAK1: ObjectDB leaks at exit (alpha audit M12 remainder)

Rules: docs/process/agent_rules/common.md, then the area file of the code each leak comes from
Base: port-campaign-b @ <BASE>. NEW branch port-b/leak1 in NEW worktree D:/rc_tmp/leak1/wt.
Audit M12 (docs/handoff/gates/ALPHA_AUDIT.md): the S8a capture pack run logged 82 ObjectDB leaks at exit (83 after;
the 45 freed-lambda errors are already fixed). Unattributed so far.
Items:
1. Reproduce: a short scripted campaign (tests/integration/test_tools2_bot.gd's fast path, or tools/b_capture run through
   tools/run_windowed.py, muted) with `--verbose` so Godot names the leaked objects / resources at exit. Count them.
2. Attribute each leak class to its owner (an orphan Node never added to the tree, a RefCounted cycle, a static cache
   holding resources, an autoload not cleared, a Tween / Viewport left alive). Fix at the source: queue_free orphans,
   break cycles (weakref or clear on exit), clear static caches in an exit hook. No behavior change.
3. A guard test: the scripted run ends with 0 "ObjectDB instances leaked" (or a documented floor if part is engine-side,
   with the reason).
4. DECISIONS "2026-12-11 LEAK1": the leak classes found and their fixes.
Owns: the files each leak needs, the guard test. Not: rules, art.
Done when: `check.py pre --base <BASE>` green; the guard run's log shows 0 leaks (or the documented floor).
Stop when: 2 h or 120k context -> commit, HANDOFF with the leaks left and their owners.
Report: the RESULT block of common.md, <= 10 lines, head sha, leaks before / after, classes found.
