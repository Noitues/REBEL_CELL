# GATE1B: finish the exported-build gate step (GATE1 leftovers)

Rules: docs/process/agent_rules/common.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/gate1b in NEW worktree D:/rc_tmp/gate1b/wt.
GATE1 (DECISIONS "2026-12-11 GATE1"): the release exe plays seeds 2 and 7 to the end headless with 0 SCRIPT ERROR, after
the .remap content fix; the windowed legs did not finish in 2 h. Tools: scripts/dev/gate1_bot.tscn (`-- <file> <seed>
[reduce]`), tools/run_windowed.py `--exe`, throwaway builds as GATE1 made them (project.godot never committed).
Items (coordinator calls, no designer question):
1. Export preset: exclude addons/gut (and any test-only folder) from the Windows preset's export; the "Cannot set object
   script" line on storing the gut .gdc goes away. Commit the preset change; test_export_no_tools_reads still green.
2. "Lambda capture ... freed" x27 in b_jack_run._tween / jack_in when apply_intent bypasses MotionSkip: fix at the source
   (bind to a live object / check is_instance_valid / kill the tween on exit), so a bot or a fast player logs none.
3. "Invalid polygon data, triangulation failed" x4: find the caller (--verbose backtrace, or guard prints around
   Geometry2D.triangulate_polygon / Polygon2D callers in the windowed path) and fix the polygon it builds (degenerate,
   duplicate points, self-crossing).
4. Windowed release exe through run_windowed.py (muted), seeds 2 and 7 with `reduce` (motion reduced), plus the real game
   export to the title and quit: each 0 SCRIPT ERROR, 0 of the errors in items 2-3. Timeout per run 2400 s; one Godot at a
   time.
5. DECISIONS "2026-12-11 GATE1B".
Owns: the preset, b_jack_run, the polygon caller, the dev bot. Not: rules, art.
Done when: `check.py pre --base <BASE>` green; item 4's runs logged with paths and counts.
Stop when: 2 h or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, per run: end / result / errors, the polygon cause.
