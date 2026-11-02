"""BOT3 job queue: runs campaign jobs (profile + seed list + extra options) on at most MAX_PROCS headless Godot processes at once.

    python tools/bot/bot3_queue.py --jobs jobs.json --outdir D:/rc_tmp/bot3/runs [--max-minutes 200]

jobs.json: [{"name": "strong_a", "profile": "strong", "seeds": "1,2", "extra": ["--seed-wall", "2400"]}, ...] in start order.
Each job writes <outdir>/<name>.json (rewritten after every seed by the entry point) and <name>.log. Output is redirected to files,
never piped. A hard minute cap kills the jobs still running (their finished seeds are kept). Prints one status line per job event.
"""
import argparse
import json
import os
import subprocess
import sys
import time
from pathlib import Path

MAX_PROCS = 3


def alive(pid):
    """True when process `pid` is running (Windows tasklist; the queue's children are godot processes)."""
    r = subprocess.run(["tasklist", "/FI", "PID eq %d" % pid, "/NH"], capture_output=True, text=True)
    return str(pid) in r.stdout


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--external-pids", default="", help="godot pids of an earlier queue still running: they hold slots until they end")
    ap.add_argument("--jobs", required=True)
    ap.add_argument("--outdir", required=True)
    ap.add_argument("--max-minutes", type=float, default=200.0)
    ap.add_argument("--procs", type=int, default=MAX_PROCS)
    ap.add_argument("--project", default=str(Path(__file__).resolve().parents[2]))
    a = ap.parse_args()
    procs = max(1, min(a.procs, MAX_PROCS))
    jobs = json.loads(Path(a.jobs).read_text(encoding="utf-8"))
    out = Path(a.outdir)
    out.mkdir(parents=True, exist_ok=True)
    pending = list(jobs)
    ext = [int(x) for x in a.external_pids.split(",") if x.strip()]
    running = []  # (job, Popen, log)
    t0 = time.time()
    status = out / "queue_status.txt"
    pids = out / "queue_pids.txt"
    while pending or running:
        override = out / "procs.txt"  # the slot count can be changed while the queue runs (never above MAX_PROCS)
        if override.exists():
            try:
                procs = max(1, min(int(override.read_text(encoding="utf-8").strip()), MAX_PROCS))
            except ValueError:
                pass
        for item in list(running):
            job, p, log = item
            if p.poll() is not None:
                log.close()
                running.remove(item)
                print("%.1f min: %s finished (exit %s)" % ((time.time() - t0) / 60, job["name"], p.returncode), flush=True)
        held = sum(1 for x in ext if alive(x))
        while pending and len(running) + held < procs:
            job = pending.pop(0)
            log = open(out / (job["name"] + ".log"), "w", encoding="utf-8")
            cmd = ["godot", "--headless", "--path", a.project, "-s", "tools/bot/run_campaign.gd", "--",
                   "--seeds", job["seeds"], "--profile", job["profile"], "--out", str(out / (job["name"] + ".json")),
                   "--slot", "q%d_%s" % (os.getpid(), job["name"])] + job.get("extra", [])
            p = subprocess.Popen(cmd, stdout=log, stderr=subprocess.STDOUT)
            running.append((job, p, log))
            print("%.1f min: %s started pid %d" % ((time.time() - t0) / 60, job["name"], p.pid), flush=True)
        pids.write_text(" ".join(str(p.pid) for _, p, _ in running), encoding="utf-8")
        status.write_text("%.1f min; running %s; pending %s" % ((time.time() - t0) / 60, [j["name"] for j, _, _ in running], [j["name"] for j in pending]), encoding="utf-8")
        if time.time() - t0 > a.max_minutes * 60:
            for _, p, _ in running:
                if p.poll() is None:
                    p.kill()
            print("TIMED OUT: killed the running jobs, dropped %d pending" % len(pending), flush=True)
            break
        time.sleep(15)
    print("queue done in %.1f min" % ((time.time() - t0) / 60), flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
