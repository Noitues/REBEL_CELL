"""Runs tools/raid_b/campaigns.gd over many seeds, a few in each process (a process keeps every city it made), and prints how the raids went.

    python tools/raid_b/run_campaigns.py --seeds 1-100 --out <folder> [-j 2] [--each 6]     seeds that are done already are not played again
    python tools/raid_b/run_campaigns.py --out <folder> --read                              only prints
"""
import argparse
import concurrent.futures as cf
import glob
import json
import os
import subprocess


def rows(out):
    got = {}
    for path in sorted(glob.glob(os.path.join(out, "*.jsonl"))):
        with open(path, encoding="utf-8") as f:
            for line in f:
                try:
                    r = json.loads(line)
                except ValueError:
                    continue
                got[(r["seed"], r["upgrades"])] = r
    return got


def play(out, seeds, more):
    name = os.path.join(out, "s%04d" % seeds[0])
    with open(name + ".log", "w", encoding="utf-8") as log:
        subprocess.run(["godot", "--headless", "--path", ".", "-s", "tools/raid_b/campaigns.gd", "--", "--seeds=" + ",".join(map(str, seeds)),
                        "--out=%s.jsonl" % name] + more, stdout=log, stderr=subprocess.STDOUT, timeout=3600, check=False)


def tell(got):
    both = sorted(s for s, up in got if up and (s, False) in got)
    print("%d seeds, each with and without upgrades" % len(both))
    for up in (True, False):
        rs = [got[(s, up)] for s in both]
        raids = [q for r in rs for q in r["raids"]]
        n = max(1, len(raids))
        print("%-9s campaigns won %d of %d, stuck %d, HQ at the end %.1f | raids %d: all burned %d, two thirds or more %d, evidence left %.1f, HQ lost %.1f%%, caught %d" % (
            "upgrades" if up else "none", sum(r["won"] for r in rs), len(rs), sum(r["failure"] != "" for r in rs),
            sum(r.get("hq", 0) for r in rs) / max(1, len(rs)), len(raids), sum(q["clean"] for q in raids), sum(q["band"] > 0 for q in raids),
            sum(q["left"] for q in raids) / n, sum(q["cost"] for q in raids) / n, sum(q["caught"] for q in raids)))
        for turn in range(max([len(r["raids"]) for r in rs] or [0])):
            at = [r["raids"][turn] for r in rs if len(r["raids"]) > turn]
            print("   raid %d: %d, evidence left %.1f, two thirds or more %d, all burned %d" % (turn + 1, len(at), sum(q["left"] for q in at) / len(at), sum(q["band"] > 0 for q in at), sum(q["clean"] for q in at)))
    a = [(q["left"], w["left"]) for s in both for q, w in zip(got[(s, True)]["raids"], got[(s, False)]["raids"])]
    print("same raid, less evidence left with upgrades %d, the same %d, more %d" % (sum(x < y for x, y in a), sum(x == y for x, y in a), sum(x > y for x, y in a)))


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--seeds", default="1-100")
    p.add_argument("--out", required=True)
    p.add_argument("-j", type=int, default=2)
    p.add_argument("--each", type=int, default=6)
    p.add_argument("--more", action="append", default=[], help="an argument for campaigns.gd, such as --more=--buys=1")
    p.add_argument("--read", action="store_true")
    a = p.parse_args()
    os.makedirs(a.out, exist_ok=True)
    got = rows(a.out)
    if not a.read:
        first, last = map(int, a.seeds.split("-"))
        todo = [s for s in range(first, last + 1) if not {(s, True), (s, False)} <= got.keys()]
        with cf.ThreadPoolExecutor(a.j) as pool:
            list(pool.map(lambda i: play(a.out, todo[i:i + a.each], a.more), range(0, len(todo), a.each)))
        got = rows(a.out)
    tell(got)


if __name__ == "__main__":
    main()
