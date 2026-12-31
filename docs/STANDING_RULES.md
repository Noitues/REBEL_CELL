# STANDING RULES (injected into every session at start, resume, clear and compaction)

Designer rulings that span sessions. The 2026-11-18 review found ~110 prompts where the designer had to restate one of
these, clustered right after resumes and handoffs. `tools/hooks/session_start.py` prints this file into context, so a
new or compacted session starts with them. Keep it under ~60 lines: a ruling that only one area needs goes to
`docs/process/agent_rules/<area>.md`. Change a line only on a designer ruling and log it in `docs/DECISIONS.md`.

## Scope
- One vertical: **Solace only** until the designer widens it. Do not design, render or discuss other corps.
- Text scale 1.0, mouse and keyboard only. Accessibility, high contrast, colour-blind, gamepad, phone width: DEFERRED.
- Gameplay feel before art: no new art or port work on a mechanic the designer has not played and accepted.
- Non-negotiable design pillars: `docs/DESIGN_PILLARS.md`. A critic or design lab may not break them.

## Look
- Match the approved plate for the screen (`docs/APPROVED_PLATES.md`). Deviating needs the designer's approval.
- One real 3D city everywhere (campaign map, netrun, raid); nothing faked or painted over it. A netrun is one straight street.
- The city looks alive on every screen that shows it, behind boards too: traffic, sky-lane cars, holo signs, aviation lights move (designer 2026-11-24).
- No black circles, pretty much anywhere; no black grease pen (designer 2026-11-25). Credit costs: red grease pen with a $ ($0, never FREE); sticker RAM cost: cobalt number.
- Hide or flatten every obstacle between the camera and the subject.
- Mixed media: stickers for static things and buttons (stickers never go holo); grease pen for paths and marks.
- Every sticker, everywhere (designer 2026-12-11): hover = a corner peels back; select / move = it lifts; execute /
  drop = it slams down and dissolves into bits. Never an acid-green (or any) outline on a sticker.
- No people anywhere in art. No walls of text: the visuals carry the information.
- A picture is not a hand-off: a look is locked only after it is rebuilt from Godot tools (A-202). Port contract: `docs/process/PORT_CONTRACT.md`.

## Tokens and compute
- Lowest model that can do the job: pinned agent types (`.claude/agents/`); judges are `judge` (Sonnet, read-only).
  Batch API for "for each option / file / test" work. Opus only with a real OPUS-BECAUSE.
- No full suite except at a User-Ready Gate, once. Agents hand back on `python tools/dev/check.py pre` (QUICK).
- Scratch, logs and captures on D: (`D:/rc_tmp`), never C:. Solvers only via `tools/run_solver.py` (memory guard).
- One windowed Godot at a time, via `tools/run_windowed.py`. Kill only your own PIDs (`tools/dev/godot_procs.py --mine`).

## Working with the designer
- Ask in plain language: what the thing is, where the player sees it, an image if it is visual, options + your default.
  At most 7 questions per sheet; no internal ids without saying what they mean. (Skill: `rc-designer-questions`.)
- Every approval or ruling goes into `docs/DECISIONS.md` the same turn ("if I approved something it should be in a document").
- Stay in your session's lane (`docs/handoff/SESSIONS.md`). Cross-session messages go through the orchestrator,
  addressed by `local_` id, never by title.
- Unattended runs follow the overnight template (skill `rc-overnight`): scope, out of scope, stop rules, morning report.

## Shell (agents)
- One plain command per call, literal paths: `tools/dev/check.py`, `wait_for.py`, `logsum.py`, `godot_procs.py`.
  No `python -`, no `sleep N; tail`, no `$TEMP` arithmetic, no `cmd > log; tail log` chains. Never `cat` a log.
