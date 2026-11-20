"""List and stop Godot processes by the worktree that started them. One plain command.

The logs showed ~1,000 agent calls of Get-CimInstance / tasklist / Stop-Process / taskkill hunting Godot PIDs,
some refused by auto mode ("Interfere With Workloads") because the target could not be shown to be the agent's own.
This tool attributes every godot process to a project folder (its --path, else its working-directory-like args)
so "kill only PIDs you started" is checkable.

    python tools/dev/godot_procs.py                  # table: pid, MB, minutes, kind, project folder
    python tools/dev/godot_procs.py --mine           # only processes of this worktree
    python tools/dev/godot_procs.py --kill-mine      # stop this worktree's headless processes (never windowed editors)
    python tools/dev/godot_procs.py --kill-mine --windowed   # include this worktree's windowed runs too
    python tools/dev/godot_procs.py --json

It never stops a process whose project folder is not this worktree, and never one without --headless unless
--windowed is given (the person's editor is a windowed godot). Windows only (PowerShell CIM).
Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path

PS = ("Get-CimInstance Win32_Process -Filter \"Name like 'godot%'\" | "
      "Select-Object ProcessId,ParentProcessId,WorkingSetSize,CreationDate,CommandLine | ConvertTo-Json -Compress")


def norm(p: str) -> str:
    return os.path.normcase(os.path.normpath(p.strip("\"' ").replace("/", os.sep))).rstrip(os.sep)


def project_of(cmd: str) -> str:
    m = re.search(r"--path\s+(\"[^\"]+\"|\S+)", cmd)
    if m:
        return norm(m.group(1))
    return ""


def kind_of(cmd: str) -> str:
    c = cmd.lower()
    if "--headless" in c:
        m = re.search(r"-s\s+(\S+)", cmd)
        if m:
            name = Path(m.group(1).strip("\"'")).name
            return "gut" if "gut_cmdln" in name else name
        return "import" if "--import" in c else "headless"
    if "--write-movie" in c:
        return "movie"
    if "-e" in c.split() or "--editor" in c:
        return "EDITOR"
    return "windowed"


def list_procs() -> list[dict]:
    if os.name != "nt":
        sys.exit("godot_procs: Windows only")
    out = subprocess.run(["powershell", "-NoProfile", "-NonInteractive", "-Command", PS],
                         capture_output=True, text=True, timeout=60)
    txt = out.stdout.strip()
    if not txt:
        return []
    data = json.loads(txt)
    if isinstance(data, dict):
        data = [data]
    now = datetime.now(timezone.utc)
    procs = []
    for d in data:
        cmd = d.get("CommandLine") or ""
        created = d.get("CreationDate")
        mins = None
        if isinstance(created, str) and created.startswith("/Date("):
            ms = int(re.findall(r"-?\d+", created)[0])
            mins = (now - datetime.fromtimestamp(ms / 1000, timezone.utc)).total_seconds() / 60
        procs.append({"pid": d["ProcessId"], "ppid": d.get("ParentProcessId"),
                      "mb": round((d.get("WorkingSetSize") or 0) / 1e6), "minutes": round(mins) if mins is not None else None,
                      "kind": kind_of(cmd), "project": project_of(cmd), "cmd": cmd})
    return sorted(procs, key=lambda p: p["project"])


def this_root() -> str:
    r = subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True)
    return norm(r.stdout.strip()) if r.returncode == 0 else norm(os.getcwd())


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--mine", action="store_true")
    ap.add_argument("--kill-mine", action="store_true")
    ap.add_argument("--windowed", action="store_true", help="with --kill-mine: windowed runs of this worktree too")
    ap.add_argument("--json", action="store_true")
    a = ap.parse_args(argv)
    root = this_root()
    procs = list_procs()
    mine = [p for p in procs if p["project"] == root]
    show = mine if (a.mine or a.kill_mine) else procs
    if a.json:
        print(json.dumps(show, indent=1))
    else:
        total = sum(p["mb"] for p in procs)
        print(f"godot_procs: {len(procs)} godot process(es), {total / 1000:.1f} GB working set; {len(mine)} in {root}")
        for p in show:
            tag = "*" if p["project"] == root else " "
            print(f" {tag}{p['pid']:>7} {p['mb']:>6} MB {str(p['minutes']) + 'm':>6} {p['kind']:<22} {p['project'] or '(no --path)'}")
    if a.kill_mine:
        rc = 0
        for p in mine:
            if p["kind"] == "EDITOR" or (p["kind"] in ("windowed", "movie") and not a.windowed):
                print(f"  keep {p['pid']} ({p['kind']})")
                continue
            r = subprocess.run(["taskkill", "/PID", str(p["pid"]), "/T", "/F"], capture_output=True, text=True)
            print(f"  stop {p['pid']} ({p['kind']}): {'ok' if r.returncode == 0 else r.stderr.strip()[:120]}")
            rc |= r.returncode
        return rc
    return 0


if __name__ == "__main__":
    sys.exit(main())
