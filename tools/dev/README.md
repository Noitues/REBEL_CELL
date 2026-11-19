# tools/dev — agent-loop helpers (2026-11-18 workflow review)

Each tool is ONE plain command with literal arguments, so worktree isolation can verify it, the reading-rule hook never
fires, and no shell loop or `$TEMP` arithmetic is needed. They replace the shell shapes that failed most in the session
logs (Sept–Nov 2026, ~355k sub-agent turns):

| Instead of | Use | Failures it removes |
|---|---|---|
| `sleep 240; tail log`, `until grep ...; do sleep 5; done`, `timeout 595 bash -c 'sleep 590'` | `python tools/dev/wait_for.py --grep "tests=" --in <log>` | ~620 blocked sleeps, ~130 Monitor schema errors, ~350 agent-hours of polling |
| `cat <log>`, `tail -40 <log>` | `python tools/dev/logsum.py <log>` | ~320 reading-rule denials; log dumps into context |
| `QUICK=1 bash tools/precommit.sh --base main > "$TEMP/x/pc.log" 2>&1; echo $?; tail ...` | `python tools/dev/check.py pre` | most of the ~3,000 worktree-isolation refusals |
| `git add a b; QUICK=1 git commit -m ...; bash tools/precommit.sh ...` | `python tools/dev/check.py commit --pre -m "<msg>" a b` | compound-git refusals |
| `godot --headless --path . --import > "$TEMP/t/import.log" 2>&1` | `python tools/dev/check.py import` | `$TEMP` refusals |
| `Get-CimInstance Win32_Process ...`, `tasklist`, `Stop-Process` | `python tools/dev/godot_procs.py [--mine] [--kill-mine]` | ~1,000 process hunts; "Interfere With Workloads" denials |
| manual `du`, "running low on storage" | `python tools/dev/disk_doctor.py` (dry run; `--apply <what>`) | stale worktrees blocking the agent cap; 7 GB git garbage |
| hand-written conflict scripts for DECISIONS / manifest / strings | `python tools/git/merge_drivers.py install` (once per clone) | merge-wave conflict hours |
| — | `python tools/dev/session_miner.py --match rebel-cell --out r.json` | the data behind this table; re-run monthly |

Logs from `check.py` go to `D:/rc_tmp/checks/<worktree folder>/` (override with `RC_SCRATCH`). On this machine plain
`bash` in PowerShell is WSL's; `check.py` finds Git for Windows' bash next to git.

The project hooks in .claude/settings.json run through tools/hooks/run_hook.py (found from the cwd, then $CLAUDE_PROJECT_DIR): a stale project dir (removed worktree) used to make python exit 2, which blocks the tool call; now it falls back, or fails open.
