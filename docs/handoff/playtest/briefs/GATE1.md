# GATE1: the exported Windows build played end to end (alpha gate step 1)

Rules: docs/process/agent_rules/common.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/gate1 in NEW worktree D:/rc_tmp/gate1/wt.
Designer 2026-12-11 (DECISIONS "Crew cap, gate start, combat backdrop order"): start the gate on a busy machine; the
designer will ask for a pause in a couple of hours -> stop cleanly when told, committing what is done.
Context: EXPORT1 + "Export templates installed (designer 4B)": the stock preset exports with the installed 4.7.2 mono
templates (`godot --headless --path . --export-release "Windows Desktop" <out>.exe`). Release templates refuse a scene on
the command line (disable_path_overrides), so EXPORT1's exe smoke swaps the main scene for one throwaway export only.
TOOLS2's MovesB + test_tools2_bot play a seeded campaign title -> HQ boss.
Items:
1. A throwaway export (to D:/rc_tmp/gate1/build/, NOT committed: the main scene swapped for that export only) whose main
   scene runs the TOOLS2 bot campaign on seed 2 (and seed 7) inside the exported build, frames awaited between moves,
   quitting with a summary line (end screen reached, win/loss, moves, errors). Reuse MovesB / the bot; add only a small
   dev scene under scripts/dev if needed (dev-only list of test_export_no_tools_reads).
2. Run the exe through tools/run_windowed.py (muted, quiet window) and headless too if the exe allows it; logs to
   D:/rc_tmp/gate1/. Read them with tools/dev/logsum.py.
3. Also a plain release export of the real game (normal main scene): launch through run_windowed.py, wait for the title,
   quit; log 0 script errors.
4. Pass = both seeds reach the end screen in the exe with 0 SCRIPT ERROR lines; engine-side exit leaks (LEAK1) are known
   and do not fail it. Any failure: find the cause (export-only: a res:// read under tools/, an import not shipped, a
   missing .import sidecar) and fix it in the game, not in the throwaway build.
5. DECISIONS "2026-12-11 GATE1": what ran, results, sizes, fixes.
Owns: the dev bot scene, export fixes the run demands. Not: rules, art.
Done when: `check.py pre --base <BASE>` green (if code changed); the pass line above, with log paths.
Stop when: 2 h or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, per seed: end reached / result / moves / errors, exe size.
