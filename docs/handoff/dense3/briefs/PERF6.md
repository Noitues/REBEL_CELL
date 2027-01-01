# PERF6: the map-to-street jack-in zoom is 2.5x over the PERF4 budget (find the commit, fix it)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Ruling: designer 2026-11-24 "ensure the game timings still fall in thresholds"; gate = A/B vs the PERF4 commit fa8357567,
head within base + 10 % (ruling 2A). Base worktree already imported: D:/rc_tmp/wt_perf4_base.
Base: c0315cd7e (port-campaign-b).

Finding (LIFE4, logs D:/rc_tmp/port_b/life4/ab_*.log, probe perf_flow_probe --seed=7 at 1920x1080):
  map_to_street mean 28.0 ms (base) -> 72.6 / 78.8 (head) -> 71.3 (head, netrun_traffic off) ; draws 1718 -> ~3900,
  nodes 3097 -> ~9000, gpu 5.4 -> ~10. back_to_map 31.1 -> 34-36 (+12-17 %). Every other phase is within budget or faster.
  Not caused by LIFE4's traffic. Candidates (first-parent since fa8357567): e40d37720 look1 metropolis density,
  93175e6ad cov1 merge, 09e42b554 riv1, c0490a07e perf5f (staged motion layers), 157a66df1 perf5g, ef487e6ce FROZEN,
  f0b5825e3 / 9d19aa94e / c0315cd7e life1-4.

Owns: scripts/city3d/* and scripts/ui/b/b_street_view.gd / b_game.gd transition code, content/config/city*.tres knobs,
      tools/b_capture/perf_flow_probe.gd, a perf rule test if the fix is rule-bearing
Not: scripts/core, scripts/state, the look (no visible change: the city must look the same; a capture pair proves it)

Items
1. Bisect: probe the candidates (git worktree per commit under D:/rc_tmp/wt_perf6_<sha>, import first; remove them after).
   Name the commit(s) and the cause (what draws / which nodes) with numbers.
2. Fix so map_to_street and back_to_map are within base + 10 % with no visible change (e.g. build or stage the cost before
   the zoom starts, hide what the zoom cannot see, cap draws). Keep every other phase within budget.
3. A/B: base vs fix, back to back, two runs of the fix; table of every phase.
4. Capture pair (before / after the fix) of the street at the end of the zoom: D:/rc_tmp/port_b/perf6/perf6_sheet.png.

Checks: QUICK=1 commits + your own test(s) via run_tests --select; no `check.py pre`. One windowed Godot at a time.
Before handing back: godot_procs --kill-mine, no run_tests.py of yours left, bisect worktrees removed.
Done when: items 1-4 hold, commit on port-b/perf6, DECISIONS entry "PERF6".
Stop when: 2 h, or the cause found but no fix within budget after 2 tries -> HANDOFF with numbers.
Report: the RESULT block of common.md, <= 15 lines.
