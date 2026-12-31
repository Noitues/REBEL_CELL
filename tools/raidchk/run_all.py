"""RAIDCHK runner: seeds x cases, one Godot at a time, headless; RC lines to <out>/raidchk.jsonl.
Usage: python tools/raidchk/run_all.py <out_dir> [seed,seed,...] [cases]"""
import json
import os
import subprocess
import sys

out = sys.argv[1]
seeds = (sys.argv[2] if len(sys.argv) > 2 else "jump,1,2,3,7").split(",")
cases = sys.argv[3] if len(sys.argv) > 3 else "abcd"
os.makedirs(out, exist_ok=True)
res = open(os.path.join(out, "raidchk.jsonl"), "a", encoding="utf-8")
for sd0 in seeds:
    sd = sd0.rstrip("t") if sd0[-1] == "t" else sd0  # "2t" = seed 2 with the takeover street fight (the pilot dies in four-wedge fights before any raid)
    for cs in cases:
        env = dict(os.environ, RC_SEED=sd, RC_CASE=cs)
        if sd0.endswith("t"):
            env["RC_FIGHT"] = "takeover"
        log = os.path.join(out, "run_%s_%s.log" % (sd, cs))
        with open(log, "w", encoding="utf-8") as f:
            try:
                subprocess.run(["godot", "--headless", "--path", ".", "res://tools/raidchk/raidchk.tscn"], env=env, stdout=f, stderr=subprocess.STDOUT, timeout=1800)
            except subprocess.TimeoutExpired:
                print("timeout", sd, cs, flush=True)
        for line in open(log, encoding="utf-8", errors="replace"):
            if line.startswith("RC ") or line.startswith("RCH "):
                tag = "RC" if line.startswith("RC ") else "RCH"
                try:
                    d = json.loads(line[len(tag) + 1:])
                except ValueError:
                    continue
                d["_tag"] = tag
                d["_seed"] = sd0
                d["_case"] = cs
                res.write(json.dumps(d) + "\n")
                res.flush()
        print("done", sd, cs, flush=True)
