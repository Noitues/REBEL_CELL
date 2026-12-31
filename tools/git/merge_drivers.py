"""Git merge drivers for the two files every parallel branch touches.

Churn in 60 days: docs/DECISIONS.md 610 commits, tests/test_manifest.json 264.
Sessions resolved their conflicts with throwaway scripts (union_conflict.py, resolve_keep_both.py, res6.py ...),
often several hours of agent time per merge wave. These drivers do it at `git merge` time:

  manifest  tests/test_manifest.json   3-way merge of the "scripts" map: entries added on either side are kept;
                                       for an entry changed on both sides, tier from ours if it differs from base
                                       else theirs, seconds = max. Other top-level keys: ours unless only theirs changed.
  (DECISIONS.md uses git's built-in `merge=union`: it is an append-only log.)

Install once per clone (writes .git/config, shared by all worktrees of that clone):
    python tools/git/merge_drivers.py install
The attributes live in .gitattributes (committed). Git calls the drivers as:
    python tools/git/merge_drivers.py manifest %O %A %B %P
Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

DRIVERS = {
    "rc-manifest": ("REBEL_CELL test manifest 3-way JSON merge", "manifest"),
}


def read(p: str) -> str:
    return Path(p).read_text(encoding="utf-8", newline="")


def merge_manifest(base_p: str, ours_p: str, theirs_p: str, path: str) -> int:
    try:
        base, ours, theirs = (json.loads(read(p) or "{}") for p in (base_p, ours_p, theirs_p))
    except json.JSONDecodeError as e:
        print(f"rc-manifest: {path} is not valid JSON on one side ({e}); leaving the conflict to you", file=sys.stderr)
        return 1
    out = dict(ours)
    for k in set(theirs) - {"scripts"}:
        if k not in ours or (ours.get(k) == base.get(k) and theirs.get(k) != base.get(k)):
            out[k] = theirs[k]
    bs, os_, ts = base.get("scripts", {}), ours.get("scripts", {}), theirs.get("scripts", {})
    merged = {}
    for key in list(os_) + [k for k in ts if k not in os_]:
        b, o, t = bs.get(key), os_.get(key), ts.get(key)
        if o is None:  # only theirs has it now
            if b is not None and t == b:
                continue  # we deleted it, they did not change it
            merged[key] = t
        elif t is None:
            if b is not None and o == b:
                continue  # they deleted it
            merged[key] = o
        else:
            e = dict(o)
            if isinstance(o, dict) and isinstance(t, dict):
                bt = (b or {}).get("tier")
                if o.get("tier") == bt and t.get("tier") is not None:
                    e["tier"] = t["tier"]
                so, st = o.get("seconds"), t.get("seconds")
                if isinstance(so, (int, float)) and isinstance(st, (int, float)):
                    e["seconds"] = max(so, st)
                for kk, vv in t.items():
                    e.setdefault(kk, vv)
            merged[key] = e
    out["scripts"] = merged
    Path(ours_p).write_text(json.dumps(out, indent="\t", ensure_ascii=False) + "\n", encoding="utf-8", newline="")
    return 0


def install() -> int:
    for name, (desc, sub) in DRIVERS.items():
        subprocess.run(["git", "config", f"merge.{name}.name", desc], check=True)
        subprocess.run(["git", "config", f"merge.{name}.driver",
                        f"python tools/git/merge_drivers.py {sub} %O %A %B %P"], check=True)
    print("merge drivers installed in", subprocess.run(["git", "rev-parse", "--git-common-dir"],
                                                       capture_output=True, text=True).stdout.strip())
    return 0


def main(argv: list[str]) -> int:
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__)
        return 0
    if argv[0] == "install":
        return install()
    fn = {"manifest": merge_manifest}.get(argv[0])
    if not fn or len(argv) < 5:
        print(__doc__)
        return 2
    return fn(*argv[1:5])


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
