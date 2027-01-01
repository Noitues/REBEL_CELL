"""Run a Blender Python script headless, with a log and a short summary. No MCP connection needed.

The Blender MCP server was used ~10 times in two months and was disconnected at the 2026-11-18 review; agents that need
Blender (asset export, mood frames, plate renders from Godot's city export) can run it as a plain command instead.

    python tools/dev/blender_run.py --script tools/dev/blender_probe.py --log D:/rc_tmp/bl/probe.log
    python tools/dev/blender_run.py --blend scene.blend --script render.py --log D:/rc_tmp/bl/r.log -- --out D:/rc_tmp/bl/a.png
    python tools/dev/blender_run.py --version

Finds Blender from $RC_BLENDER, PATH, or C:/Program Files/Blender Foundation/Blender */blender.exe (newest).
Everything after `--` goes to the script (read it from sys.argv after "--"). Runs `blender -b [file] --factory-startup
-noaudio --python-exit-code 1 --python <script> -- <args>`, so a Python exception gives a non-zero exit. Prints exit code,
time, Python tracebacks and the last lines (via logsum). Default timeout 570 s.
Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import argparse
import glob
import os
import shutil
import subprocess
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import logsum  # noqa: E402


def find_blender() -> str:
    exe = os.environ.get("RC_BLENDER") or shutil.which("blender")
    if exe:
        return exe
    hits = sorted(glob.glob(r"C:/Program Files/Blender Foundation/Blender */blender.exe"))
    if hits:
        return hits[-1]
    sys.exit("blender_run: Blender not found (set RC_BLENDER)")


def main(argv: list[str] | None = None) -> int:
    argv = sys.argv[1:] if argv is None else argv
    script_args: list[str] = []
    if "--" in argv:
        i = argv.index("--")
        argv, script_args = argv[:i], argv[i + 1:]
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--script")
    ap.add_argument("--blend")
    ap.add_argument("--log")
    ap.add_argument("--timeout", type=float, default=570)
    ap.add_argument("--version", action="store_true")
    a = ap.parse_args(argv)
    exe = find_blender()
    if a.version:
        out = subprocess.run([exe, "-b", "--version"], capture_output=True, text=True, timeout=120)
        print(out.stdout.strip().splitlines()[0] if out.stdout.strip() else out.stderr.strip()[:200])
        return out.returncode
    if not a.script or not a.log:
        ap.error("--script and --log are required")
    log = Path(a.log)
    log.parent.mkdir(parents=True, exist_ok=True)
    cmd = [exe, "-b"] + ([a.blend] if a.blend else []) + ["--factory-startup", "-noaudio", "--python-exit-code", "1",
                                                          "--python", str(Path(a.script).resolve()), "--"] + script_args
    t0 = time.monotonic()
    with open(log, "w", encoding="utf-8", errors="replace") as f:
        try:
            rc = subprocess.run(cmd, stdout=f, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, timeout=a.timeout).returncode
        except subprocess.TimeoutExpired:
            f.write(f"\nblender_run: TIMEOUT after {a.timeout:.0f}s\n")
            rc = 124
    print(f"blender_run: exit={rc} {time.monotonic() - t0:.0f}s log={log}")
    text = log.read_text(encoding="utf-8", errors="replace")
    if "Traceback (most recent call last)" in text:
        tb = text[text.rfind("Traceback (most recent call last)"):].splitlines()[:14]
        print("python traceback:\n  " + "\n  ".join(l[:200] for l in tb))
    out, _ = logsum.summarize(log, None, 20)
    print("\n".join(out[1:]))
    return rc


if __name__ == "__main__":
    sys.exit(main())
