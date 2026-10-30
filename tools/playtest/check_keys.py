"""Check: one blackbox.py key press reaches Godot as exactly one pressed key event (T1, critic r10).

Launches tools/playtest/key_probe.tscn quietly through blackbox.py (so through tools/run_windowed.py), presses a few keys
and counts the pressed=true InputEventKey lines the probe logged per key. Exits 1 on any key that arrived twice or not
at all. Windows only; needs an imported project.

    python tools/playtest/check_keys.py [--project <worktree>]
"""

from __future__ import annotations

import argparse
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
KEYS = {"4": 52, "z": 90, "q": 81, "space": 32}  # chord -> expected Godot keycode


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--project", default=str(ROOT))
    a = ap.parse_args()
    work = Path(tempfile.mkdtemp(prefix="check_keys_"))
    session, log = work / "sess", work / "keys.txt"
    bb = [sys.executable, str(ROOT / "tools" / "playtest" / "blackbox.py"), "--session", str(session),
          "--no-shot", "--settle", "2"]

    def run(*args: str) -> None:
        subprocess.run(bb + list(args), capture_output=True, text=True, timeout=120)

    failed = False
    try:
        run("start", "--project", a.project, "--", "res://tools/playtest/key_probe.tscn", "--",
            "--key-log=" + str(log).replace("\\", "/"))
        for k in KEYS:
            run("key", k)
            time.sleep(0.4)
    finally:
        run("stop")
    lines = log.read_text().splitlines() if log.exists() else []
    for chord, code in KEYS.items():
        n = sum(1 for ln in lines if ("keycode=%d " % code) in ln and "pressed=true" in ln)
        ok = n == 1
        failed = failed or not ok
        print("%s %-6s pressed events: %d (want 1)" % ("ok  " if ok else "FAIL", chord, n))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
