# Common rules for every REBEL_CELL agent (stable; referenced by path from briefs)

Read this file, then your area file (`docs/process/agent_rules/<area>.md`), then the brief footer.
Do not read DECISIONS.md whole (a hook blocks it): `grep -rn "<topic>" docs/DECISIONS.md docs/decisions/` and read the lines you need; finished months are archived in `docs/decisions/<YYYY-MM>.md`.
Do not read source files whole before you need to edit them:
`python tools/batch/context_slice.py --deps <file>` gives signatures and doc comments.

## Start
1. `git log -1` — your worktree must be at or above the base sha in the footer; else `git merge main`.
2. `python tools/dev/check.py import` (always after a merge that adds class_names).
3. Work only on the items in the footer, in the files you own. A fix that needs another area's file:
   smallest change, say so in the report.

## Code rules (CLAUDE.md, enforced by tests)
Deterministic core (`scripts/core/`, `scripts/state/` pure RefCounted, no Nodes); randomness only via
`RngService` streams passed in; loaded Resources are read-only (runtime values in `scripts/state/`);
Signal Up / Call Down (views never change state); no magic numbers (tuning in `content/config/*.tres`;
motion timings in `content/config/ui_motion.tres` with a REQUIRED_IDS entry and a lab demo); ties by
content id then node id; static typing, snake_case, `##` on public functions, one class per file.
Every **rule** gets a test (preview == result, rewind never crosses a checkpoint, seeded replay
matches). View glue needs no unit test; a flow test per screen and the playtest gate cover it.
The game speaks English only: words stand plainly in the code, the content's words in the content
(`ContentText`). No `tr()`, no word list. Mouse and keyboard only, no gamepad. Layout holds at text scale 1.0 only; 1.6 / 2.0, high contrast and accessibility are DEFERRED until gameplay is final (designer 2026-10-13): do not test, capture or fix them, and never let them block a slice;
reduce effects = end state; headless never waits.

## Tests
- A change that breaks a jump start (`test_js1_jump_starts`) fixes the driver (`scripts/dev/b_jump_driver.gd`) in the same commit.
- New test script → `tests/test_manifest.json` with a tier (`fast` for rules, `full` for sweeps).
- Bounded waits only (`tests/helpers/bounded_wait.gd`); no frame-signal lambdas; restore every
  Settings value you change; MotionSkip registration for anything that animates.
- Iterate and commit with the QUICK tier (`python tools/dev/check.py commit --pre -m ... <files>`, `python tools/dev/check.py pre`): parse + your own changed test scripts only, minutes. Hand back when
  that QUICK check is green; the orchestrator runs ONE full diff-selected check per wave batch (designer 2026-10-13). **Do not run the full suite or the full precommit**; the orchestrator
  runs it once at the gate.

- **A visual slice is not DONE without its capture sheet** (D20). If the machine is loaded and you cannot capture,
  say so in the report (`status: DONE-NO-CAPTURE`, one line why); the orchestrator queues a capture agent for it.
  Never silently skip the capture or report DONE without it.

## Shell shape (2026-11-18 review: ~3,000 refused calls, ~350 h of polling)
Worktree isolation refuses commands it cannot verify: `$TEMP`/variable paths, heredoc Python, `cmd > log; tail log`,
`git add ...; git commit ...; bash ...` chains. One plain command per call, literal paths:
- import / check / commit: `python tools/dev/check.py import` · `check.py pre` · `check.py commit --pre -m "<msg>" <files>`
- read a log: `python tools/dev/logsum.py <log>` (never `cat` it; `--grep <regex>` for your own markers)
- wait: `python tools/dev/wait_for.py --grep "<regex>" --in <log>` (or `--file`, `--pid`, `--count`, `--quiet-for`);
  never `sleep N; tail`. Monitor needs `ToolSearch select:Monitor` first.
- processes: `python tools/dev/godot_procs.py --mine` / `--kill-mine`
- edits: the Edit tool (Read the lines first). A patch script goes in a file with a literal path, then `python <path>`.

## Machine rules (non-negotiable)
- Never `python -` (hangs on stdin). Write a `.py` file and run it.
- Never pipe Godot output: redirect to a file under `%TEMP%\<tag>\` and wrap in `timeout`.
- Windowed runs ONLY via `python tools/run_windowed.py --log <file> -- <godot args>` from your
  worktree (never the main checkout, never a bare windowed godot: it steals focus and plays sound).
  Make the Movie Maker folder first. Read frames as a contact sheet, not one by one; delete them after.
- One Godot window at a time; kill only PIDs you started; never `taskkill /IM godot.exe`.
- Disk: check `df -h /c`; under 5 GB free, stop capturing and say so. Delete your `%TEMP%\<tag>\`
  folder before hand-back, except the report files.
- Git: stage explicitly (never `git add -A`); never touch `project.godot`, `docs/reference/`,
  `.claude/`, `docs/ART_*.md`, `docs/VISUAL_*.md`. Small commits "<round tag> <area>: <criterion>",
  ending with the Co-Authored-By line from the footer. Do not push.
- Context: at 60 % of your window, stop, write `docs/handoff/STATE_<area>.md` from
  `docs/process/templates/STATE_HANDOFF.md`, commit, and report `status: HANDOFF`.

## Report (your final message; the orchestrator reads only this)
```
RESULT <round tag> <area>
status: DONE | HANDOFF | BLOCKED
commit: <sha> on <branch>
checks: precommit=<0/1> (sha <sha>)
items: <n> done / <n> listed
- <item id>: done — <test name or capture path>
- <item id>: differs — <one line why>
notes: <≤ 5 lines: files outside the area, NEEDS lines, Q: questions>
```
