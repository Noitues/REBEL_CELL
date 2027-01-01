---
name: rc-brief
description: Write a sub-agent brief or pick the lane (sub-agent, separate session, Workflow, Batch API) for REBEL_CELL work. Use before every Agent spawn, start_session, or batch, and whenever splitting work across agents or sessions.
---

# Brief and routing for REBEL_CELL

The 2026-11-18 review: sub-agents made 86 % of all turns, at ~250k cached tokens per turn; 67 % ran on Opus although
the pinned types are Sonnet; 313 judge/critic runs went to Opus or writable agents; acceptance criteria were in 0 % of
November briefs; some agents lived 70–96 h on SendMessage. Brief length was not the cost driver. Run length was.

## 1. Pick the lane
| Work | Lane |
|---|---|
| One item, own files, < 1 h, needs the repo | sub-agent of a pinned type in a worktree |
| Score / judge / critic / review / rank (read-only) | `judge` (Sonnet, no worktree) — or the Batch API for N options x one rubric |
| Same change or question over many files / options / failing tests | Batch API (`tools/batch/make_batch.py`) |
| Fixed multi-step pipeline (capture → sheet → judge → aggregate) | Workflow |
| Multi-day workstream with its own designer contact (art, port, prototype) | separate session, registered in `docs/handoff/SESSIONS.md` |
| Find / read across many files, answer only | Explore |
Never let a sub-agent spawn sub-agents (the hook denies it). Max 5 worktree agents live; merge and remove finished ones.

## 2. The brief (≤ 2,000 chars in the prompt; long item lists in a committed file under `docs/handoff/<round>/briefs/`)
```
Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/<area>.md
Base: <sha> (<branch>)    Round tag: <tag>
Owns: <files or globs>    Not: <files it must not touch>
Items: <ids, or the committed brief file>
Done when: <acceptance ids / test names / capture sheet path>   (required: no brief without it)
Stop when: <budget: e.g. 90 min or 120k context or 2 h without progress> -> report HANDOFF with what is left
Report: the RESULT block of common.md, ≤ 15 lines
OPUS-BECAUSE: <only if needed; 30+ chars naming what Sonnet would get wrong>
```
Do NOT restate machine rules, `python -`, "do not push" or test policy: they are in common.md and the SessionStart hook.
Do NOT put the brief in `D:/rc_tmp` (outside git and outside the hook's view).

## 3. Lifetime
- An agent ends when its items are done. No keeping an agent alive across rounds: after ~15 SendMessages or a new
  round, start a fresh one from its STATE file.
- Long jobs: `run_in_background` and end the turn with `status: WAITING <what>`; the orchestrator resumes it.
- Messages to sessions by `local_` id only; one-line pings that point at the mailbox entry.
