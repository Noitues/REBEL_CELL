"""PreToolUse hook on Bash / PowerShell / Monitor: steer the shell shapes that failed most (2026-11-18 review).

Denies, with a reason naming the one-command replacement in tools/dev/:
  - `sleep N` / `Start-Sleep N` with N >= 30, and `timeout 5xx bash -c 'sleep ...'`   -> tools/dev/wait_for.py
    (~620 harness-blocked sleeps, ~350 agent-hours of polling)
  - `bash tools/precommit.sh` combined with redirection / `;` / `&&` / env exports      -> tools/dev/check.py pre
    (the most common worktree-isolation refusal)
  - `godot ... --import > "$TEMP/..."`                                                -> tools/dev/check.py import
  - `python -` (reads stdin and hangs on this machine)
  - a Monitor call without `description` (the schema was not loaded: 130 failures)    -> ToolSearch select:Monitor
Everything else is allowed. Never raises: on any parsing problem it allows.
Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import json
import re
import sys

SLEEP = re.compile(r"(?:^|[;&|(\s])(?:sleep|Start-Sleep(?:\s+-Seconds)?)\s+(\d+)", re.I)
SLEEP_TIMEOUT = re.compile(r"timeout\s+\d+\s+bash\s+-c\s+['\"]sleep", re.I)
PRECOMMIT = re.compile(r"precommit\.sh")
COMPOUND = re.compile(r"(>|;|&&|\|\||\bexport\b|\$TEMP|\$env:)")
IMPORT_TEMP = re.compile(r"godot[^\n]*--import[^\n]*>\s*\"?\$(TEMP|TMP|env:TEMP)", re.I)
PY_STDIN = re.compile(r"(?:^|[;&|\s])python3?(?:\.exe)?\s+-(?:\s|$)")
# check.py / lab_server.py print their own summary; redirecting them to a log and tailing it is the old chain
# (2026-11-20 rollout audit: 31 such tails in one session's agents).
SUMMARY_TOOL_REDIRECT = re.compile(r"tools/dev/(check|lab_server)\.py[^\n;&|]*>\s*\S+")


def deny(reason: str) -> None:
    print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "deny",
                                             "permissionDecisionReason": reason}}))


def main() -> int:
    try:
        data = json.load(sys.stdin)
    except Exception:
        return 0
    tool = data.get("tool_name", "")
    inp = data.get("tool_input", {}) or {}
    if tool == "Monitor":
        if not inp.get("description") and ("query" in inp or "max_results" in inp):
            deny("Monitor's schema is not loaded (you passed ToolSearch fields). Load it first with ToolSearch "
                 "query 'select:Monitor', or block in the foreground with `python tools/dev/wait_for.py ...`.")
        return 0
    if tool not in ("Bash", "PowerShell"):
        return 0
    cmd = str(inp.get("command", ""))
    if PY_STDIN.search(cmd):
        deny("Machine rule: never `python -` (it waits on stdin and hangs). Write the script to a .py file and run it.")
        return 0
    m = SLEEP.search(cmd)
    if (m and int(m.group(1)) >= 30) or SLEEP_TIMEOUT.search(cmd):
        deny("Waiting rule: no long sleeps or poll loops. Block on the condition in one call: "
             "`python tools/dev/wait_for.py --grep \"<regex>\" --in <log> --tail 5` (or --file / --pid / --count / "
             "--quiet-for; default timeout 570 s, call again to keep waiting). For a job you started, use run_in_background.")
        return 0
    if PRECOMMIT.search(cmd) and COMPOUND.search(cmd):
        deny("Use `python tools/dev/check.py pre` (QUICK precommit vs main; `--full` for the diff-selected run; "
             "`check.py commit --pre -m <msg> <files>` to stage, check and commit). It writes the log to a literal "
             "path and prints a summary, so worktree isolation can verify it.")
        return 0
    if IMPORT_TEMP.search(cmd):
        deny("Use `python tools/dev/check.py import` (godot --import with a literal log path and a summary).")
        return 0
    if SUMMARY_TOOL_REDIRECT.search(cmd):
        deny("Run check.py / lab_server.py bare (no `> log`, no tail): they write their own log to a literal path and "
             "print the verdict, failures and that path. Long run: add `--timeout N` or use run_in_background.")
        return 0
    return 0


if __name__ == "__main__":
    sys.exit(main())
