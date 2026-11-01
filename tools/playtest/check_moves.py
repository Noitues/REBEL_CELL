"""GA1 check: every screen the v2 game shows exposes game moves (or says it is waiting), and every move acted changes something.

    python tools/playtest/check_moves.py [--project <worktree>] [--timeout 600]

Runs tools/playtest/check_moves.gd headless (MovesWalk: the title through a whole netrun, game moves only, seeded; the same walk
as tests/unit/test_ga1_game_moves.gd) and prints the table

    screen -> moves (most listed) -> acted -> changed -> dead -> waiting

then the walk's coverage and its failures. Exit 0 only with 0 dead screens, 0 refused or unchanged moves and a finished walk.
Like check_all_clicks.py for the interactivity side: this one checks the gameplay side the testers use (designer 2026-11-01).
Godot's output goes to a log file next to the JSON (never piped). Written as a file on purpose: never run Python from stdin.
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--project", default=str(ROOT))
    ap.add_argument("--timeout", type=float, default=900)
    a = ap.parse_args()
    work = Path(tempfile.mkdtemp(prefix="check_moves_"))
    out, log = work / "moves.json", work / "godot.log"
    env = dict(os.environ)
    env["APPDATA"] = str(work / "appdata")  # its own user:// (saves, settings, profile)
    (work / "appdata").mkdir()
    with open(log, "w", encoding="utf-8") as f:
        r = subprocess.run(["godot", "--headless", "--path", a.project, "-s", "res://tools/playtest/check_moves.gd", "--",
                            "--out=" + str(out).replace("\\", "/")], stdout=f, stderr=subprocess.STDOUT, env=env,
                           timeout=a.timeout)
    if not out.exists():
        print("check_moves: no result (exit %d); see %s" % (r.returncode, log))
        return 1
    data = json.loads(out.read_text(encoding="utf-8"))
    print(data["text"])
    dead = sum(int(row["dead"]) for row in data["table"].values())
    print("\ncoverage: " + ", ".join("%s=%s" % kv for kv in sorted(data["did"].items())))
    print("steps: %d, dead screens: %d, failures: %d" % (data["steps"], dead, len(data["failures"])))
    for line in data["failures"]:
        print("  FAIL " + line)
    print("log: %s" % log)
    return 0 if dead == 0 and not data["failures"] and r.returncode == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
