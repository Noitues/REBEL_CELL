"""RAIDCHK table: python tools/raidchk/table.py <jsonl with cases a,b> <jsonl with cases c,d> -> the markdown table (start states jump, 1, 3, jump7)."""
import json
import sys
rows = []
for l in open(sys.argv[1], encoding="utf-8"):
    r = json.loads(l)
    if r["_tag"] == "RC" and r["_case"] in "ab" and "err" not in r and r["_seed"] in ("jump", "1", "3", "jump7"):
        rows.append(r)
for l in open(sys.argv[2], encoding="utf-8"):
    r = json.loads(l)
    if r["_tag"] == "RC" and r["_seed"] in ("jump", "1", "3", "jump7"):
        rows.append(r)
name = {"jump": "raid_incoming jump (seed 2)", "1": "seed 1 (real campaign)", "3": "seed 3 (real campaign)", "jump7": "seed 7 (jump pilot)"}
order = ["jump", "1", "3", "jump7"]
rows.sort(key=lambda r: (order.index(r["_seed"]), r["_case"]))
print("| start | case | site stop: leaked / killed of units | HQ stop: leaked / killed of units | HQ damage | HQ integrity | sites lost | campaign over |")
print("|---|---|---|---|---|---|---|---|")
for r in rows:
    st = r["stops"]
    def f(s):
        return "%s / %s of %s (core %s)" % (s["leaked"], s["killed"], s["units"], s["core"])
    s1 = f(st[0])
    s2 = f(st[1]) if len(st) > 1 else "not reached (site stop held)"
    a = r["aftermath"]
    over = r.get("result2") or ""
    print("| %s | %s | %s | %s | %s | %s -> %s | %s | %s |" % (name[r["_seed"]], r["_case"], s1, s2, a["hqDmg"], r["hq_before"], r["hq2"], ", ".join(a["sitesLost"]) or "none", "YES (HQ overrun)" if over else "no"))
