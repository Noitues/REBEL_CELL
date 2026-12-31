# ONBOARDING — how a session starts using the 2026-11 workflow

Read once after a resume, then work from `docs/STANDING_RULES.md` (injected automatically at start / resume / compact).
Why these exist: `docs/process/reviews/workflow_review_2026-11-18.html`.

## 1. Get the files (once per checkout)
| You are in | Do |
|---|---|
| D:/Godot/rebel_cell (main) | nothing |
| a worktree of this repo | `git merge main` at a clean point (merge drivers are already in the shared `.git/config`) |
| a separate clone (art-pass) | `git fetch D:/Godot/rebel_cell main`, `git merge FETCH_HEAD`, then `python tools/git/merge_drivers.py install` |

Hooks, skills and agent types load at session start: after merging, the designer resumes the session. Until then, follow
the rules by hand.

## 2. Record yourself
Tell the orchestrator your role and `local_` id; it keeps `docs/handoff/SESSIONS.md`. Stay in your row's lane. Work
outside it is a `NEXT:` line for the orchestrator.

## 3. Replace these habits
| Old habit | Now |
|---|---|
| `godot --import > $TEMP/...; tail` | `python tools/dev/check.py import` |
| `QUICK=1 bash tools/precommit.sh ... > log; tail log` | `python tools/dev/check.py pre [--base main]` |
| `git commit` + precommit by hand | `python tools/dev/check.py commit -m "..." <files>` (never `git add -A`) |
| `sleep 240; tail log` / polling loops | `python tools/dev/wait_for.py --grep X --in <log>` (or `--file`, `--pid`, `--quiet-for`) |
| `cat` / `tail -200` a log | `python tools/dev/logsum.py <log>` |
| hunting godot PIDs | `python tools/dev/godot_procs.py --mine` / `--kill-mine` |
| cold windowed launch per screenshot | `python tools/dev/lab_server.py capture --scene <lab.tscn> ...` (~1 s warm; `stop` before hand-back; worktree only) |
| eyeballing "matches the plate" | `python tools/dev/parity_sheet.py --ref <plate> --test <capture> --out <dir>` |
| Blender MCP | `python tools/dev/blender_run.py --script <py> --log <log>` |
| disk full / stale worktrees | `python tools/dev/disk_doctor.py` (dry run; `--apply` only with the designer) |

## 4. Agents and skills
- Before any spawn, session or batch: skill **rc-brief** (picks the lane; briefs point at
  `docs/process/agent_rules/common.md` instead of restating it).
- Judge / critic / score / review / rank work: the **`judge`** agent (Sonnet, read-only). No Opus without a real
  `OPUS-BECAUSE:` (30+ chars). Sub-agents do not spawn sub-agents (Explore excepted).
- Questions or options for the designer: **rc-designer-questions** (plain words, images, defaults, at most 7).
- Unattended work: **rc-overnight**. Anything compared to a plate or a prototype: **rc-port-check**
  (`docs/process/PORT_CONTRACT.md`). Retrospectives: **rc-retro**.
- Every designer ruling goes into `docs/DECISIONS.md` the same turn.

## 5. Acknowledge
Reply to the orchestrator in 3 lines: role, what you change in your current work, anything that conflicts.
