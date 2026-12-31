---
name: rc-retro
description: Run a workflow retrospective for REBEL_CELL from the Claude session logs, git and disk (token use, tool failures, refusals, polling, reminders, agent routing, storage). Use at a gate retrospective, weekly, or when the designer asks why work is slow or expensive.
---

# Workflow retrospective

1. Mine the logs (streams GBs; 5–15 min; run in the background):
   `python tools/dev/session_miner.py --match rebel-cell --match rc-art --since <last retro date> --out D:/rc_tmp/retro/<date>.json`
2. Disk and worktrees: `python tools/dev/disk_doctor.py` (report only; `--apply` needs the designer's yes).
3. Read the JSON's `main` and `subagents` blocks. Report, against the last retro (`docs/process/retros/`):
   - turns and cached tokens per turn, main vs sub-agents; model mix of sub-agent turns (target: Opus < 30 %)
   - top tool errors by kind (`err_kinds`), hook denials, Bash families with most errors and hours
   - polling hours (`until`, `for`, `timeout`, `sleep` families), slow calls
   - agent types used (`agent_types`), any general-purpose spawns
   - `corrections_sample`: the designer's corrections and reminders — group them; each repeated one becomes a line in
     `docs/STANDING_RULES.md` or a hook, not a note
4. Write `docs/process/retros/<date>.md`: 10 lines of numbers, then at most 5 changes, each with the number it should
   move. Log accepted changes in `docs/process/CHANGELOG.md`.
