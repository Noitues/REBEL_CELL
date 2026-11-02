"""RB1 raid bots: the seed sweep of the raid layer (headless Godot, at most --jobs processes at once).

    python tools/bot/raid_sweep.py --seeds 1-30 --profiles novice,greedy,search --variants all --jobs 2 --out D:/rc_tmp/rb1/sweep

Splits the seeds into --jobs chunks, runs tools/bot/run_raid.gd for each chunk (its own user:// through APPDATA, Godot's output to a
log file, never piped; a wall-clock cap per process), then joins the JSON lines into <out>/raids.jsonl. Exit 0 when every process
exited 0. Report: tools/bot/raid_report.py. Written as a file on purpose: never run Python from stdin.
"""

from __future__ import annotations

import argparse
import os
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent


def seeds_of(s: str) -> list[int]:
    out: list[int] = []
    for part in s.split(","):
        if "-" in part:
            a, b = part.split("-")
            out.extend(range(int(a), int(b) + 1))
        elif part:
            out.append(int(part))
    return out


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--project", default=str(ROOT))
    ap.add_argument("--seeds", default="1-30")
    ap.add_argument("--profiles", default="novice,greedy,search")
    ap.add_argument("--variants", default="all")
    ap.add_argument("--jobs", type=int, default=2)
    ap.add_argument("--timeout", type=float, default=3600, help="wall-clock cap for the whole sweep (s)")
    ap.add_argument("--out", required=True)
    ap.add_argument("--set", default="", help="RD1 lever runs: config keys for the sweep, 'key=value;key=value' (ints joined by |)")
    a = ap.parse_args()
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    seeds = seeds_of(a.seeds)
    jobs = max(1, min(a.jobs, 3, len(seeds)))
    chunks = [seeds[i::jobs] for i in range(jobs)]
    procs = []
    for i, chunk in enumerate(chunks):
        app = out / ("appdata%d" % i)
        app.mkdir(exist_ok=True)
        env = dict(os.environ)
        env["APPDATA"] = str(app)
        part = out / ("part%d.jsonl" % i)
        log = open(out / ("godot%d.log" % i), "w", encoding="utf-8")
        cmd = ["godot", "--headless", "--path", a.project, "-s", "res://tools/bot/run_raid.gd", "--",
               "--seeds", ",".join(str(s) for s in chunk), "--profile", a.profiles, "--variants", a.variants,
               "--out", str(part).replace("\\", "/")]
        if a.set:
            cmd += ["--set", a.set]
        procs.append((subprocess.Popen(cmd, stdout=log, stderr=subprocess.STDOUT, env=env), log, part))
    t0 = time.time()
    rc = 0
    for p, log, _part in procs:
        left = max(1.0, a.timeout - (time.time() - t0))
        try:
            code = p.wait(timeout=left)
        except subprocess.TimeoutExpired:
            p.kill()
            code = -9
            print("raid_sweep: process %d hit the wall-clock cap" % p.pid)
        log.close()
        if code != 0:
            rc = 1
            print("raid_sweep: process %d exited %d" % (p.pid, code))
    with open(out / "raids.jsonl", "w", encoding="utf-8") as f:
        n = 0
        for _p, _log, part in procs:
            if part.exists():
                for line in part.read_text(encoding="utf-8").splitlines():
                    if line.strip():
                        f.write(line + "\n")
                        n += 1
    print("raid_sweep: %d raids in %.0f s -> %s" % (n, time.time() - t0, out / "raids.jsonl"))
    return rc


if __name__ == "__main__":
    sys.exit(main())
