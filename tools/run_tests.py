"""Parallel GUT runner for REBEL_CELL (docs/TEST_SUITE.md).

Splits the test scripts into N shards balanced by the measured script times in
tests/test_manifest.json, runs one headless Godot per shard, merges the results and
exits non-zero on any failure, crash or timeout.

    python tools/run_tests.py                 # full suite, 4 shards
    python tools/run_tests.py -j 2            # full suite, 2 shards
    python tools/run_tests.py --tier fast     # the fast tier only (iteration)
    python tools/run_tests.py --tier importer # only the Campaign B importer test (also in the full run)
    python tools/run_tests.py --tier deferred # only the deferred scripts (text scale > 1.0, high contrast, gamepad, colour-blind)
    python tools/run_tests.py --select pass24 # scripts whose path contains "pass24"
    python tools/run_tests.py --update-times  # also write measured times to the manifest
    python tools/run_tests.py --no-isolate    # don't rerun failing scripts alone
    python tools/run_tests.py --shard 2/6 -j 2  # CI: the 2nd of 6 global shards, run in 2 processes

A script that fails in its shard is run again alone (ANIM-R5): when it passes alone its
result depends on what ran before it in the shard (state leaking between scripts), and it
is reported as ORDER-DEPENDENT. The run still fails either way. ANIM-R6: so is a script
that did not run in its shard (a crash before it, or results that are missing, empty or
cut short): alone, it says whether it runs and passes.

A shard whose results.xml is empty or truncated (a crash while writing, a full disk) is
reported as a problem of that shard; the other shards' results still count. Before the
run the free disk space where the logs go is checked: under --min-free-gb the run stops
at once with a clear message, under --warn-free-gb it warns (a full disk cut results
short and lost a whole run before).

    python tools/test_run_tests.py            # the runner's own unit tests

Each shard gets its own user:// directory (APPDATA / XDG_DATA_HOME point into the
shard's output folder), so save slots, profiles and GUT's temp files never collide
between shards or with a game or test run elsewhere on the machine. The single-process
command in CLAUDE.md stays valid; this runner only splits the same scripts.

Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MANIFEST = ROOT / "tests" / "test_manifest.json"
TEST_DIRS = ["tests/unit", "tests/integration", "tests/netrun_art"]
# A script missing from the manifest (added on another branch) is still run; it is
# scheduled with this estimate and reported so it can be added.
DEFAULT_SECONDS = 10.0
# ANIM-R6: free disk space (GB) where the logs go: under FAIL the run does not start,
# under WARN it warns. A full run writes a few hundred MB (logs, each shard's user://);
# the Godot shader and import caches grow meanwhile.
DISK_FAIL_GB = 1.0
DISK_WARN_GB = 5.0
GB = 1024.0 ** 3
# ANIM-R6: the suite guard (GUT's pre- and post-run hook): Settings left as found by each
# script, no node left outside the tree at the end (docs/TEST_SUITE.md).
GUARD = "res://tests/helpers/suite_guard.gd"


def discover() -> list[str]:
    out: list[str] = []
    for d in TEST_DIRS:
        for p in sorted((ROOT / d).glob("test_*.gd")):
            out.append("res://" + p.relative_to(ROOT).as_posix())
    return out


def load_manifest() -> dict:
    with open(MANIFEST, encoding="utf-8") as f:
        return json.load(f)


def balance(scripts: list[str], seconds: dict[str, float], n: int, keep_empty: bool = False) -> list[list[str]]:
    """Longest-processing-time-first: the slowest script goes to the emptiest shard.
    Empty shards are dropped unless `keep_empty` (so shard K of N always exists)."""
    shards: list[list[str]] = [[] for _ in range(n)]
    load = [0.0] * n
    # Ties broken by path so the split is deterministic.
    for s in sorted(scripts, key=lambda p: (-seconds.get(p, DEFAULT_SECONDS), p)):
        i = min(range(n), key=lambda k: (load[k], k))
        shards[i].append(s)
        load[i] += seconds.get(s, DEFAULT_SECONDS)
    return shards if keep_empty else [sh for sh in shards if sh]


def parse_shard(text: str) -> tuple[int, int]:
    """CI: "K/N" -> (K, N) with 1 <= K <= N. Raises ValueError on anything else."""
    parts = text.split("/")
    if len(parts) != 2 or not all(p.strip().isdigit() for p in parts):
        raise ValueError(f"--shard wants K/N (e.g. 2/6), got {text!r}")
    k, n = int(parts[0]), int(parts[1])
    if n < 1 or not 1 <= k <= n:
        raise ValueError(f"--shard K/N needs 1 <= K <= N, got {text!r}")
    return k, n


def pick_shard(scripts: list[str], seconds: dict[str, float], k: int, n: int) -> list[str]:
    """CI: the scripts of global shard K (1-based) of N, from the same balancing as a local
    N-shard run. The N shards are disjoint and together hold every script exactly once."""
    return balance(scripts, seconds, n, keep_empty=True)[k - 1]


def shard_env(user_root: Path) -> dict[str, str]:
    env = dict(os.environ)
    user_root.mkdir(parents=True, exist_ok=True)
    # Godot's user:// lives under APPDATA on Windows and XDG_DATA_HOME on Linux.
    env["APPDATA"] = str(user_root)
    env["XDG_DATA_HOME"] = str(user_root)
    return env


def read_results(path: Path) -> tuple[dict | None, str]:
    """ANIM-R6: a shard's JUnit results, or (None, why) when they are missing, empty or cut
    short (unparseable). Never raises: one shard's broken file must not lose the others."""
    if not path.exists():
        return None, "wrote no results (crash or compile error)"
    try:
        if path.stat().st_size == 0:
            return None, "wrote an empty results file (a crash while writing, or a full disk)"
        return parse_junit(path), ""
    except ET.ParseError as e:
        return None, f"wrote results that are cut short or broken ({e}; a crash while writing, or a full disk)"
    except OSError as e:
        return None, f"results could not be read ({e})"


def free_gb(path: Path) -> float:
    """Free space (GB) on the disk holding `path` (its nearest existing parent)."""
    p = path
    while not p.exists() and p.parent != p:
        p = p.parent
    return shutil.disk_usage(p).free / GB


def disk_check(free: float, fail_gb: float, warn_gb: float) -> tuple[str, str]:
    """ANIM-R6: ("fail" | "warn" | "ok", message) for `free` GB against the thresholds."""
    if free < fail_gb:
        return "fail", (f"only {free:.1f} GB free where the logs go (need {fail_gb:.1f} GB): free some disk space; "
                        "a full disk cuts the shards' results short")
    if free < warn_gb:
        return "warn", f"only {free:.1f} GB free where the logs go (under {warn_gb:.1f} GB): results may be cut short"
    return "ok", f"{free:.1f} GB free"


def rerun_list(failures: list, not_run: list[str]) -> list[str]:
    """ANIM-R6: the scripts to run alone: every failing script and every script that did
    not run in its shard, each once, sorted."""
    return sorted({name for name, _t, _m in failures} | set(not_run))


GUARD_MARKS = ("SETTINGS LEAK ", "ORPHAN LEFT ")
# ANIM-R6 D10: the engine's own report of what a run left allocated when it quit.
EXIT_LEAK_MARKS = ("leaked at exit", "were leaked.", "still in use at exit")


def guard_lines(log: Path) -> list[str]:
    """ANIM-R6: the suite guard's findings in a shard's log (a script that left Settings
    changed, a node left outside the tree) and the engine's exit-leak lines (objects,
    RIDs or resources still allocated when the run quit), without the log's colour codes."""
    out: list[str] = []
    try:
        text = log.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return out
    for line in text.splitlines():
        clean = line.replace("\x1b[0m", "").strip()
        for mark in GUARD_MARKS:
            k = clean.find(mark)
            if k >= 0:
                out.append(clean[k:])
        if any(m in clean for m in EXIT_LEAK_MARKS):
            out.append("EXIT LEAK " + clean)
    return out


def parse_junit(path: Path) -> dict:
    res = {"tests": 0, "failures": [], "pending": 0, "times": {}, "test_times": []}
    root = ET.parse(path).getroot()
    for suite in root.iter("testsuite"):
        name = "res://" + suite.get("name", "")
        total = 0.0
        for tc in suite.iter("testcase"):
            t = float(tc.get("time") or 0.0)
            total += t
            res["tests"] += 1
            res["test_times"].append((t, name, tc.get("name")))
            if tc.get("status") == "pending":
                res["pending"] += 1
            fail = tc.find("failure")
            if fail is not None:
                res["failures"].append((name, tc.get("name"), (fail.text or "").strip()))
        res["times"][name] = total
    return res


def godot_cmd(args, scripts: list[str], xml: Path) -> list[str]:
    # Headless already means no window and the Dummy audio driver; the flag says so.
    return [args.godot, "--headless", "--audio-driver", "Dummy", "--path", str(ROOT), "-s", "addons/gut/gut_cmdln.gd",
            "-gconfig=", "-gexit", "-glog=1", "-gtest=" + ",".join(scripts),
            "-gjunit_xml_file=" + str(xml), "-gpre_run_script=" + GUARD, "-gpost_run_script=" + GUARD] + args.gut_arg


def isolate(scripts: list[str], out: Path, args, not_run: list[str] | None = None) -> None:
    """Runs each failing script alone (at most --jobs at once) and says whether it passes
    alone: then its failure depends on the scripts before it in its shard. ANIM-R6: a script
    that did not run in its shard (`not_run`) is run alone too."""
    not_run = not_run or []
    print()
    print(f"run_tests: rerunning {len(scripts)} failing or not-run script(s) alone to spot order dependence")
    todo = list(enumerate(scripts))
    running: list[dict] = []
    while todo or running:
        while todo and len(running) < max(1, args.jobs):
            k, s = todo.pop(0)
            d = out / f"alone{k}"
            if d.exists():
                shutil.rmtree(d)
            d.mkdir(parents=True)
            log = open(d / "gut.log", "w", encoding="utf-8", errors="replace")
            p = subprocess.Popen(godot_cmd(args, [s], d / "results.xml"), cwd=str(ROOT), stdout=log,
                                 stderr=subprocess.STDOUT, env=shard_env(d / "userdata"))
            running.append({"s": s, "p": p, "log": log, "dir": d, "start": time.monotonic()})
        for r in list(running):
            rc = r["p"].poll()
            if rc is None and time.monotonic() - r["start"] > args.timeout:
                r["p"].kill()  # only this runner's own child process
                rc = r["p"].wait()
            if rc is None:
                continue
            r["log"].close()
            running.remove(r)
            res, why = read_results(r["dir"] / "results.xml")
            alone_fails = res["failures"] if res is not None else None
            if alone_fails is None:
                print(f"  ALONE {r['s']}: {why} (log {r['dir'] / 'gut.log'})")
            elif res["tests"] == 0:
                print(f"  ALONE {r['s']}: ran no test alone either (does it parse? log {r['dir'] / 'gut.log'})")
            elif alone_fails:
                print(f"  ALONE {r['s']}: fails alone too ({len(alone_fails)} failing)")
            elif r["s"] in not_run:
                print(f"  ALONE {r['s']}: runs and passes alone; it did not run in its shard (what ran before it crashed or cut the results short)")
            else:
                print(f"  ORDER-DEPENDENT {r['s']}: passes alone; it fails after the scripts before it in its shard")
        time.sleep(0.5)


def tier_selected(script_tier: str | None, wanted: str) -> bool:
    """Whether a script of `script_tier` runs under --tier `wanted`: the deferred tier runs only
    under --tier deferred and in no other run (designer ruling 2026-10-13)."""
    if wanted == "all":
        return script_tier != "deferred"
    return script_tier == wanted


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("-j", "--jobs", type=int, default=4, help="number of shards (Godot processes)")
    ap.add_argument("--tier", choices=["all", "fast", "importer", "deferred"], default="all",
                    help="all = every script except the deferred tier; fast; importer = the Campaign B importer scripts; deferred = only the deferred scripts (text scale > 1.0, high contrast, gamepad, colour-blind)")
    ap.add_argument("--select", action="append", default=[], help="only scripts whose path contains this text (repeatable: any match)")
    ap.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    ap.add_argument("--timeout", type=float, default=3600.0, help="seconds per shard")
    ap.add_argument("--out", default="", help="folder for shard logs and results (default: a new temp folder)")
    ap.add_argument("--update-times", action="store_true", help="write measured script times to the manifest")
    ap.add_argument("--shard", default="", metavar="K/N", help="CI: run only global shard K of N (balanced like -j N); -j then splits it into local processes")
    ap.add_argument("--list", action="store_true", help="print the shards and exit")
    ap.add_argument("--gut-arg", action="append", default=[], help="extra GUT argument for every shard (repeatable), e.g. --gut-arg=-gunit_test_name=foo")
    ap.add_argument("--no-isolate", action="store_true", help="don't rerun failing scripts alone to spot order-dependent ones")
    ap.add_argument("--min-free-gb", type=float, default=DISK_FAIL_GB, help="stop before running when less disk space (GB) is free where the logs go")
    ap.add_argument("--warn-free-gb", type=float, default=DISK_WARN_GB, help="warn when less disk space (GB) is free where the logs go")
    args = ap.parse_args()

    manifest = load_manifest()
    entries: dict = manifest["scripts"]
    found = discover()
    unlisted = [s for s in found if s not in entries]
    missing = [s for s in entries if s not in found]
    scripts = [s for s in found if tier_selected(entries.get(s, {}).get("tier"), args.tier)]
    if args.select:
        scripts = [s for s in scripts if any(sel in s for sel in args.select)]
    if not scripts:
        print("run_tests: no scripts selected")
        return 2
    seconds = {s: float(entries.get(s, {}).get("seconds", DEFAULT_SECONDS)) for s in scripts}
    if args.shard:
        try:
            k, n = parse_shard(args.shard)
        except ValueError as e:
            print(f"run_tests: {e}")
            return 2
        scripts = pick_shard(scripts, seconds, k, n)
        print(f"run_tests: global shard {k}/{n}: {len(scripts)} scripts, ~{sum(seconds[s] for s in scripts):.0f}s measured")
        if not scripts:
            print("run_tests: this shard has no scripts (nothing to do)")
            return 0
    shards = balance(scripts, seconds, max(1, args.jobs))

    if args.list:
        for i, sh in enumerate(shards):
            print(f"shard {i}: ~{sum(seconds[s] for s in sh):.0f}s, {len(sh)} scripts")
            for s in sh:
                print(f"    {seconds[s]:7.1f}s  {s}")
        return 0

    level, msg = disk_check(free_gb(Path(args.out) if args.out else Path(tempfile.gettempdir())), args.min_free_gb, args.warn_free_gb)
    if level == "fail":
        print(f"run_tests: FAILED before running: {msg}")
        return 2
    if level == "warn":
        print(f"run_tests: WARNING {msg}")
    out = Path(args.out) if args.out else Path(tempfile.mkdtemp(prefix="rebel_cell_tests_"))
    out.mkdir(parents=True, exist_ok=True)
    print(f"run_tests: {len(scripts)} scripts in {len(shards)} shard(s); logs in {out}")
    for s in unlisted:
        print(f"run_tests: WARNING {s} is not in tests/test_manifest.json (scheduled at {DEFAULT_SECONDS:.0f}s)")
    for s in missing:
        print(f"run_tests: WARNING manifest lists {s}, which does not exist")

    procs = []
    t0 = time.monotonic()
    for i, sh in enumerate(shards):
        shard_dir = out / f"shard{i}"
        if shard_dir.exists():
            shutil.rmtree(shard_dir)
        shard_dir.mkdir(parents=True)
        xml = shard_dir / "results.xml"
        cmd = godot_cmd(args, sh, xml)
        log = open(shard_dir / "gut.log", "w", encoding="utf-8", errors="replace")
        p = subprocess.Popen(cmd, cwd=str(ROOT), stdout=log, stderr=subprocess.STDOUT,
                             env=shard_env(shard_dir / "userdata"))
        procs.append({"i": i, "p": p, "log": log, "xml": xml, "dir": shard_dir, "start": time.monotonic(), "end": None, "timed_out": False})

    pending = list(procs)
    while pending:
        for s in list(pending):
            rc = s["p"].poll()
            if rc is None and time.monotonic() - s["start"] > args.timeout:
                s["p"].kill()  # only this runner's own child process
                s["timed_out"] = True
                rc = s["p"].wait()
            if rc is not None:
                s["end"] = time.monotonic()
                s["rc"] = rc
                s["log"].close()
                pending.remove(s)
                print(f"run_tests: shard {s['i']} finished in {s['end'] - s['start']:.0f}s (exit {rc})")
        time.sleep(0.5)
    wall = time.monotonic() - t0

    total_tests = 0
    total_pending = 0
    failures: list = []
    problems: list[str] = []
    measured: dict[str, float] = {}
    not_run_all: list[str] = []
    for s in procs:
        sh = shards[s["i"]]
        if s["timed_out"]:
            problems.append(f"shard {s['i']} timed out after {args.timeout:.0f}s (log {s['dir'] / 'gut.log'})")
        r, why = read_results(s["xml"])
        if r is None:
            # ANIM-R6: reported as this shard's problem; the other shards still count, and
            # its scripts are run alone below.
            problems.append(f"shard {s['i']} {why}; {free_gb(s['dir']):.1f} GB free now (log {s['dir'] / 'gut.log'})")
            not_run_all.extend(sh)
            continue
        total_tests += r["tests"]
        total_pending += r["pending"]
        failures.extend(r["failures"])
        measured.update(r["times"])
        not_run = [x for x in sh if x not in r["times"]]
        not_run_all.extend(not_run)
        for x in not_run:
            problems.append(f"shard {s['i']}: {x} did not run (log {s['dir'] / 'gut.log'})")
        for g in guard_lines(s["dir"] / "gut.log"):
            problems.append(f"shard {s['i']}: {g}")
        if s["rc"] != 0 and not r["failures"]:
            problems.append(f"shard {s['i']} exited {s['rc']} without a failing test (log {s['dir'] / 'gut.log'})")

    print()
    print(f"run_tests: {total_tests} tests, {len(failures)} failing, {total_pending} pending, wall {wall:.0f}s")
    for name, test, msg in failures:
        print(f"  FAIL {name} :: {test}")
        for line in msg.splitlines()[:4]:
            print(f"       {line}")
    for p in problems:
        print(f"  ERROR {p}")

    if args.update_times and measured:
        for s, t in measured.items():
            if s in entries:
                entries[s]["seconds"] = round(t, 1)
        with open(MANIFEST, "w", encoding="utf-8", newline="\n") as f:
            json.dump(manifest, f, indent="\t", sort_keys=True)
            f.write("\n")
        print(f"run_tests: updated times for {len(measured)} scripts in {MANIFEST.relative_to(ROOT)}")

    again = rerun_list(failures, not_run_all)
    if again and not args.no_isolate:
        isolate(again, out, args, not_run_all)

    ok = not failures and not problems
    print("run_tests: PASSED" if ok else "run_tests: FAILED")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
