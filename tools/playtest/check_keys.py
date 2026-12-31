"""Check: one blackbox.py key press reaches Godot as exactly one pressed key event, with the right modifiers.

Launches tools/playtest/key_probe.tscn quietly through blackbox.py (so through tools/run_windowed.py), presses a few keys
and counts the pressed=true InputEventKey lines the probe logged per key (T1, critic r10). A chord's main key must also
carry shift_pressed / ctrl_pressed = true, and a plain key must not. Exits 1 on any miss. Windows only; needs an
imported project.

    python tools/playtest/check_keys.py [--project <worktree>]
"""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
# chord -> (expected Godot keycode of the main key, shift, ctrl)
KEYS = {
    "4": (52, False, False),
    "z": (90, False, False),
    "q": (81, False, False),
    "space": (32, False, False),
    "shift+1": (49, True, False),
    "shift+z": (90, True, False),
    "ctrl+z": (90, False, True),
}


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--project", default=str(ROOT))
    a = ap.parse_args()
    work = Path(tempfile.mkdtemp(prefix="check_keys_"))
    session, log = work / "sess", work / "keys.txt"
    bb = [sys.executable, str(ROOT / "tools" / "playtest" / "blackbox.py"), "--session", str(session),
          "--no-shot", "--raw-input", "--settle", "2"]  # GA1: our own interactivity probe (testers have no input commands)

    def run(*args: str) -> None:
        subprocess.run(bb + list(args), capture_output=True, text=True, timeout=120)

    failed = False
    spans: dict[str, tuple[int, int]] = {}
    try:
        run("start", "--project", a.project, "--", "res://tools/playtest/key_probe.tscn", "--",
            "--key-log=" + str(log).replace("\\", "/"))
        n = 0
        for k in KEYS:
            before = len(log.read_text().splitlines()) if log.exists() else 0
            run("key", k)
            time.sleep(0.4)
            spans[k] = (before, len(log.read_text().splitlines()) if log.exists() else before)
            n += 1
    finally:
        run("stop")
    lines = log.read_text().splitlines() if log.exists() else []
    for chord, (code, shift, ctrl) in KEYS.items():
        mine = [ln for ln in lines[spans[chord][0]:spans[chord][1]]
                if re.search(r"keycode=%d " % code, ln) and "pressed=true" in ln]
        ok = len(mine) == 1 and ("shift=%s" % shift).lower() in mine[0] and ("ctrl=%s" % ctrl).lower() in mine[0]
        failed = failed or not ok
        print("%s %-8s pressed events: %d (want 1) %s" % ("ok  " if ok else "FAIL", chord, len(mine),
                                                         mine[0][-30:] if mine else ""))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
