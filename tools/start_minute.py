"""How long does the game take to start on this computer? One command, nothing to press.

    python tools/start_minute.py
    python tools/start_minute.py --godot "C:/path/to/Godot.exe"

It first lets Godot read in the files that are new since the last time, then starts the game once to warm up and six times to measure, the old way and
the new way by turns, without sound. Every start ends by itself once the title's words stand. The answer is start_minute.txt in the project's folder.
The game runs in an empty folder of its own (APPDATA / XDG_DATA_HOME), so saves and settings are neither read nor written.
"""

from __future__ import annotations

import argparse
import json
import os
import statistics
import subprocess
import sys
import tempfile
from pathlib import Path

import card_minute

ROOT = Path(__file__).resolve().parent.parent
ANSWER = ROOT / "start_minute.txt"
LOG = ROOT / "start_minute.log"
IMPORT_LOG = ROOT / "start_minute_import.log"
WAYS = {"old": "--at-once", "new": "--on-a-thread"}
TURNS = ["old", "new"] * 3
RUN_SECONDS = 120
WARM_SECONDS = 300
MOST_LATER = 0.5  # seconds the title's words may come later the new way


def start(godot: str, way: str, home: Path, seconds: int) -> dict | None:
    """One start; its times in milliseconds, or None when it did not get to the title."""
    out = home / "times.json"
    out.unlink(missing_ok=True)
    env = dict(os.environ, APPDATA=str(home), XDG_DATA_HOME=str(home))
    subprocess.run([sys.executable, str(ROOT / "tools" / "run_windowed.py"), "--allow-main-checkout", "--godot", godot, "--timeout", str(seconds),
                    "--log", str(LOG), "--", "--resolution", "1920x1080", "--", WAYS[way], "--start-times=" + out.as_posix()],
                   cwd=str(ROOT), env=env, check=False)
    try:
        return json.loads(out.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None


def verdict(rows: list[tuple[str, dict]]) -> str:
    """One plain sentence, from the middle one of each way's starts."""
    def middle(way: str, what: str) -> float:
        return statistics.median(t[what] for w, t in rows if w == way) / 1000.0
    city = middle("old", "city") - middle("new", "city")
    words = middle("new", "words") - middle("old", "words")
    when = "%.1f s %s" % (abs(words), "later" if words > 0 else "sooner")
    return "The new way shows the city %.1f s %s and the title's words %s: %s." % (
        abs(city), "sooner" if city >= 0 else "later", when, "the new way is good enough to switch on" if words <= MOST_LATER and city > 0 else "the old way stays")


def table(rows: list[tuple[str, dict]]) -> str:
    """The whole answer."""
    first = rows[0][1]
    lines = ["Start of the game, run from the project's folder. Seconds after the program began.",
             "Card: %s (%s). Processor: %s." % (first["card"], first["way"], first["processor"]), "",
             "%-6s%-5s%12s%12s%12s%18s" % ("start", "way", "first line", "city seen", "words seen", "longest freeze *")]
    for i, (way, t) in enumerate(rows):
        lines.append("%-6d%-5s%12.1f%12.1f%12.1f%18.2f" % (i + 1, way, t["first"] / 1000, t["city"] / 1000, t["words"] / 1000, t["freeze"] / 1000))
    lines += ["", "* the longest time without a new picture, from the city until one second after the words", "", verdict(rows), ""]
    return "\n".join(lines)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    args = ap.parse_args()
    ANSWER.unlink(missing_ok=True)
    print("1 of 2: Godot reads in the new files. The first time this can take ten minutes or more.", flush=True)
    card_minute.IMPORT_LOG = IMPORT_LOG
    try:
        if not card_minute.read_in(args.godot):
            print("Godot reported errors in the files; measuring anyway.", flush=True)
    except FileNotFoundError:
        print('Godot was not found. Add where it is: python tools/start_minute.py --godot "C:/path/to/Godot.exe"')
        return 1
    except subprocess.TimeoutExpired:
        print("Godot did not finish reading in the files. Please send %s" % IMPORT_LOG)
        return 1
    print("2 of 2: the game starts seven times and ends by itself. Please leave the computer alone for about two minutes.", flush=True)
    rows = []
    with tempfile.TemporaryDirectory(prefix="start_minute_", ignore_cleanup_errors=True) as home:
        if start(args.godot, "new", Path(home), WARM_SECONDS) is None:
            print("It did not get to the title. Please send these two files: %s and %s" % (LOG, IMPORT_LOG))
            return 1
        for i, way in enumerate(TURNS):
            print("  start %d of %d" % (i + 1, len(TURNS)), flush=True)
            times = start(args.godot, way, Path(home), RUN_SECONDS)
            if times is None:
                print("Start %d did not get to the title. Please send %s" % (i + 1, LOG))
                return 1
            rows.append((way, times))
    ANSWER.write_text(table(rows), encoding="utf-8")
    print(rows and table(rows))
    print("Done. The file to send: %s" % ANSWER)
    return 0


if __name__ == "__main__":
    sys.exit(main())
