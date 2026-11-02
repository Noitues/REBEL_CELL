"""BOT2 sweep: one bot layer over a seed range, spread across at most 3 Godot processes, merged into one JSON.

    python tools/bot/sweep.py --layer campaign --profile greedy --seeds 1-12 --procs 3 --out D:/rc_tmp/bot2/greedy.json \
        [--seed-wall 2700] [--max-minutes 120] [--workdir D:/rc_tmp/bot2/sweep]

Each process gets its own save folder (`--slot`) and its own log, so they share one worktree. Seeds are dealt out round robin (the
processes finish at about the same time). The merged file has the same shape as one process's file (`seeds` sorted by seed) plus
`procs` (exit codes) and `timed_out`. `--max-minutes` is a hard wall-clock cap: processes still running at the cap are killed (their
finished seeds are kept, the file is rewritten after every seed). Headless Godot only; no output is piped.
"""
import argparse
import json
import os
import subprocess
import sys
import time
from pathlib import Path

MAX_PROCS = 3
LAYERS = {"fight": "run_fight.gd", "netrun": "run_netrun.gd", "campaign": "run_campaign.gd"}


def parse_seeds(text):
    out = []
    for part in text.split(","):
        if "-" in part:
            a, b = part.split("-")
            out.extend(range(int(a), int(b) + 1))
        elif part:
            out.append(int(part))
    return out


def merge(files):
    seeds = []
    meta = {}
    for f in files:
        p = Path(f)
        if not p.exists():
            continue
        try:
            d = json.loads(p.read_text(encoding="utf-8"))
        except ValueError:
            continue  # a file caught mid-write: the next merge gets it
        meta = {k: v for k, v in d.items() if k != "seeds"}
        seeds.extend(d["seeds"])
    seeds.sort(key=lambda s: s["seed"])
    return meta, seeds


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--layer", choices=sorted(LAYERS), default="campaign")
    ap.add_argument("--profile", default="greedy")
    ap.add_argument("--seeds", required=True)
    ap.add_argument("--procs", type=int, default=MAX_PROCS)
    ap.add_argument("--out", required=True)
    ap.add_argument("--workdir", default="")
    ap.add_argument("--max-minutes", type=float, default=120.0)
    ap.add_argument("--godot", default="godot")
    ap.add_argument("--project", default=str(Path(__file__).resolve().parents[2]))
    ap.add_argument("extra", nargs="*", help="further options for the entry point, after --")
    a = ap.parse_args()
    procs = max(1, min(a.procs, MAX_PROCS))
    seeds = parse_seeds(a.seeds)
    work = Path(a.workdir or (Path(a.out).parent / ("sweep_%s_%s" % (a.layer, a.profile))))
    work.mkdir(parents=True, exist_ok=True)
    chunks = [seeds[i::procs] for i in range(procs)]
    running = []
    files = []
    for i, chunk in enumerate(chunks):
        if not chunk:
            continue
        f = work / ("part%d.json" % i)
        files.append(str(f))
        log = open(work / ("part%d.log" % i), "w", encoding="utf-8")
        cmd = [a.godot, "--headless", "--path", a.project, "-s", "tools/bot/" + LAYERS[a.layer], "--",
               "--seeds", ",".join(str(s) for s in chunk), "--profile", a.profile, "--out", str(f),
               "--slot", "sw%d_%d" % (os.getpid(), i)] + a.extra
        running.append(subprocess.Popen(cmd, stdout=log, stderr=subprocess.STDOUT))
    t0 = time.time()
    timed_out = False
    while any(p.poll() is None for p in running):
        time.sleep(20)
        meta, merged = merge(files)
        Path(a.out).write_text(json.dumps(dict(meta, seeds=merged, procs=[p.poll() for p in running], timed_out=False)), encoding="utf-8")
        if time.time() - t0 > a.max_minutes * 60:
            timed_out = True
            for p in running:
                if p.poll() is None:
                    p.kill()
            break
    meta, merged = merge(files)
    Path(a.out).write_text(json.dumps(dict(meta, seeds=merged, procs=[p.poll() for p in running], timed_out=timed_out), indent=1), encoding="utf-8")
    print("sweep: %d seeds in %.1f min, exit codes %s%s" % (len(merged), (time.time() - t0) / 60.0, [p.poll() for p in running], ", TIMED OUT" if timed_out else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main())
