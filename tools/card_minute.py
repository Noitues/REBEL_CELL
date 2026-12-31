"""How fast does the game run on this computer? One command, nothing to press.

    python tools/card_minute.py
    python tools/card_minute.py --godot "C:/path/to/Godot.exe"

It first lets Godot read in the files that are new since the last time (without that the game does not start), then plays the city, a street, a fight
and the raid board for a minute each, without sound. The answer is card_minute.txt in the project's folder.
What follows "--" goes to the picture's settings, e.g. `-- --edges=2x`. See docs/handoff/raid_reintegration/CARD_MINUTE.md.
"""

from __future__ import annotations

import argparse
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCENE = "res://tools/transition_lab/card_minute.tscn"
ANSWER = ROOT / "card_minute.txt"
LOG = ROOT / "card_minute.log"
IMPORT_LOG = ROOT / "card_minute_import.log"
IMPORT_SECONDS = 3600
RUN_SECONDS = 900
BROKEN = re.compile(r"Parse Error|Compile Error|Failed to load script")


def read_in(godot: str) -> bool:
    """Lets Godot read in what is new. The first time of all, scripts are read before their names are known: then it is done once more."""
    for _again in range(2):
        with open(IMPORT_LOG, "w", encoding="utf-8", errors="replace") as log:
            subprocess.run([godot, "--headless", "--path", str(ROOT), "--import"], cwd=str(ROOT), stdout=log, stderr=subprocess.STDOUT,
                           timeout=IMPORT_SECONDS, check=False)
        if not BROKEN.search(IMPORT_LOG.read_text(encoding="utf-8", errors="replace")):
            return True
    return False


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    ap.add_argument("more", nargs=argparse.REMAINDER, help="-- then settings of the picture")
    args = ap.parse_args()
    more = args.more[1:] if args.more[:1] == ["--"] else args.more
    ANSWER.unlink(missing_ok=True)
    print("1 of 2: Godot reads in the new files. The first time this can take ten minutes or more.", flush=True)
    try:
        clean = read_in(args.godot)
    except FileNotFoundError:
        print('Godot was not found. Add where it is: python tools/card_minute.py --godot "C:/path/to/Godot.exe"')
        return 1
    except subprocess.TimeoutExpired:
        print("Godot did not finish reading in the files. Please send %s" % IMPORT_LOG)
        return 1
    if not clean:
        print("Godot reported errors in the files; measuring anyway.", flush=True)
    print("2 of 2: it plays by itself for about five minutes. Please leave the computer alone.", flush=True)
    run = [sys.executable, str(ROOT / "tools" / "run_windowed.py"), "--allow-main-checkout", "--godot", args.godot, "--timeout", str(RUN_SECONDS),
           "--log", str(LOG), "--", "--resolution", "1920x1080", SCENE]
    subprocess.run(run + (["--"] + more if more else []), cwd=str(ROOT), check=False)
    if ANSWER.exists():
        print("Done. The file to send: %s" % ANSWER)
        return 0
    print("It did not get to the end. Please send these two files: %s and %s" % (LOG, IMPORT_LOG))
    return 1


if __name__ == "__main__":
    sys.exit(main())
