"""ENT1 capture driver: holds the slot-3 lock, runs the windowed sheet scene quietly, drops the lock.

Usage: python tools/b_capture/ent1_capture.py [--out D:/rc_tmp/critic/ent1] -> <out>/ent1_sheet.png
"""
import argparse
import os
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LOCK = Path("D:/rc_tmp/critic/godot_slot3.lock")
LOCK_WAIT_S = 900


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="D:/rc_tmp/critic/ent1")
    args = ap.parse_args()
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    mine = "ent1 capture pid %d\n" % os.getpid()
    t0 = time.time()
    while True:
        try:
            fd = os.open(str(LOCK), os.O_CREAT | os.O_EXCL | os.O_WRONLY)
            os.write(fd, mine.encode())
            os.close(fd)
            break
        except FileExistsError:
            if time.time() - t0 > LOCK_WAIT_S:
                print("ent1_capture: lock held too long")
                return 2
            time.sleep(10)
    try:
        log = out / "ent1_run.log"
        cmd = [sys.executable, str(ROOT / "tools/run_windowed.py"), "--log", str(log), "--",
               "res://tools/b_capture/ent1_sheet.tscn", "--", "--out=" + str(out)]
        return subprocess.call(cmd, cwd=str(ROOT))
    finally:
        try:
            if LOCK.read_text(errors="replace") == mine:
                LOCK.unlink()
        except FileNotFoundError:
            pass


if __name__ == "__main__":
    sys.exit(main())
