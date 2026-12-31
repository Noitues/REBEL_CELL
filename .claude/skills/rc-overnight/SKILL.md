---
name: rc-overnight
description: Plan and run an unattended REBEL_CELL session (overnight, "proceed as far as you can", "don't wait for me", away for hours). Use when the designer hands off work to run without them.
---

# Unattended runs

The review found ~25 overnight hand-offs. Bounded ones with an inspectable deliverable worked ("have them both ready by
morning" → playable builds). Open-ended iterate-until-good runs did not: four critic loops ended in "stagnating", "only
very minor tuning", "nearly unplayable"; one night ran idle ("Why is nothing running?"); one crashed the PC twice (solver
memory).

## Before the designer leaves, write `docs/handoff/OVERNIGHT_<date>.md` and show it (5 lines min, 15 max):
```
Goal: <one sentence, tied to a pillar>
Deliverable at 08:00: <a thing to open: build / capture sheet / doc> at <path>
In scope: <items>                Out of scope: new designs, other corps, art beyond <x>, pillar changes
Order: <item 1> -> <item 2> -> ... (if 1 blocks, skip to 2; never sit idle)
Stop rules: score not up >= 2 points in 2 rounds -> stop polishing, write 3 alternative directions;
            any step stalled 2 h -> report top 3 gaps with crops; any limit hit (memory, disk, refusal) -> stop that lane
Resources: solvers via tools/run_solver.py only; <= 4 Godot; D: only
Decisions: take the default, log it as "OVERNIGHT default, designer to confirm" in DECISIONS
```
Ask the designer to confirm it in one word. Without a confirmed plan, do only the In-scope items of the last ruling.

## During
- A heartbeat: append one line per hour to `docs/handoff/OVERNIGHT_<date>.md` (time, what ran, what finished).
- Every wait is bounded (`tools/dev/wait_for.py`); every background job has a timeout.

## Morning report (top of the same file, read first)
1. What to open, with paths (images inline as a contact sheet).
2. Done / not done against the plan, one line each.
3. Defaults taken, as a decision sheet (skill `rc-designer-questions`).
4. What you recommend next, one paragraph.
