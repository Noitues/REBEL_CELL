"""Summarize Godot / GUT / precommit / run_tests / solver logs in a few lines, so nobody reads a log whole.

    python tools/dev/logsum.py D:/rc_tmp/x/pc.log
    python tools/dev/logsum.py D:/rc_tmp/x/*.log --max 40          # several logs, one block each
    python tools/dev/logsum.py run.log --grep "HQRUN|seed "         # plus your own pattern (count + last hits)

Prints per log: size and line count, step verdicts (`parse=0`, `tests=1`, ...), the run_tests verdict and its
FAIL / ERROR / ALONE / ORDER-DEPENDENT lines, GUT totals, Godot errors grouped and counted (SCRIPT ERROR, Parse
Error, ERROR:, WARNING: once each with a count and the first `at:` location), crash markers, and the last 3 lines.
Output is capped (--max lines, default 60) so it is always safe to read. Exit code: 1 if the log shows a failure,
0 otherwise (useful in `&&` chains).

The reading-rule hook (tools/hooks/guard_reads.py) points here when it blocks a `cat` of a log.
Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import argparse
import collections
import glob
import re
import sys
from pathlib import Path

STEP = re.compile(r"^(import|guard|parse|smoke|validate|rules|tests|lint|fast|full|exit|rc)\s*[=:]\s*(-?\d+)\s*$", re.I)
RT_KEEP = re.compile(r"^(run_tests: (\d+ tests|PASSED|FAILED|FAILED before|WARNING)|\s+(FAIL|ERROR|ALONE|ORDER-DEPENDENT)\s)")
RT_DETAIL = re.compile(r"^\s{7}\S")  # the detail lines run_tests prints under a FAIL
ANSI = re.compile(r"\x1b\[[0-9;]*m")
GUT_TOTAL = re.compile(r"^(Totals|Scripts|Tests|Passing Tests|Failing Tests|Pending|Asserts|Time)\b.*\d", re.I)
GUT_FAIL = re.compile(r"^\s*\[Failed\]|^\s*- test_\w+.*(fail|FAIL)", re.I)
GERR = re.compile(r"^(SCRIPT ERROR|Parse Error|ERROR|USER ERROR|WARNING|USER WARNING|PARSE CHECK FAIL|SCHEMA SMOKE TEST|VALIDATE)\b:?\s*(.*)")
AT = re.compile(r"^\s+at:\s*(.*)")
CRASH = re.compile(r"(CrashHandlerException|Program crashed|signal 11|Segmentation fault|exit(?: code)? 139|out of memory|watchdog|MemoryError|Killed)", re.I)
FAILY = re.compile(r"(^|\s)(FAIL|FAILED|ERROR)\b|=[1-9]\d*\s*$")
NUM = re.compile(r"\d+")


def summarize(path: Path, extra: re.Pattern | None, cap: int) -> tuple[list[str], bool]:
    try:
        raw = path.read_text(encoding="utf-8", errors="replace")
    except OSError as e:
        return [f"== {path}: cannot read ({e})"], True
    lines = ANSI.sub("", raw).splitlines()
    out = [f"== {path.name}  ({len(raw) / 1024:.0f} KB, {len(lines)} lines)  {path}"]
    after_fail = False
    failed = False
    steps, rt, gut, crash, extra_hits = [], [], [], [], []
    errs: dict[str, list] = collections.OrderedDict()
    extra_n = 0
    for i, line in enumerate(lines):
        s = line.rstrip()
        m = STEP.match(s.strip())
        if m:
            steps.append(f"{m.group(1)}={m.group(2)}")
            failed |= m.group(2) != "0"
            continue
        if after_fail and RT_DETAIL.match(s):
            rt.append(s[:240])
            continue
        after_fail = False
        if s.startswith("run_tests:") or RT_KEEP.match(s):
            if RT_KEEP.match(s):
                rt.append(s[:240])
                failed |= "FAILED" in s or s.lstrip().startswith(("FAIL ", "ERROR "))
                after_fail = s.lstrip().startswith("FAIL ")
            continue
        if GUT_TOTAL.match(s.strip()):
            gut.append(s.strip()[:160])
            if re.match(r"failing tests\D*([1-9])", s.strip(), re.I):
                failed = True
            continue
        if GUT_FAIL.match(s):
            gut.append(s.strip()[:200])
            failed = True
            continue
        m = GERR.match(s.strip())
        if m:
            kind = m.group(1).upper()
            msg = m.group(2)
            key = kind + ": " + NUM.sub("N", msg)[:150]
            if key not in errs:
                at = ""
                for j in range(i + 1, min(i + 4, len(lines))):
                    am = AT.match(lines[j])
                    if am:
                        at = am.group(1)[:160]
                        break
                errs[key] = [0, f"{kind}: {msg[:180]}", at, i + 1]
            errs[key][0] += 1
            if kind in ("SCRIPT ERROR", "PARSE ERROR", "PARSE CHECK FAIL", "USER ERROR"):
                failed = True
            continue
        if CRASH.search(s):
            crash.append(f"L{i + 1}: {s.strip()[:200]}")
            failed = True
        if extra and extra.search(s):
            extra_n += 1
            extra_hits.append(f"L{i + 1}: {s.strip()[:200]}")
    if steps:
        out.append("steps: " + " ".join(steps))
    if rt:
        out.append("run_tests:")
        out += ["  " + r.strip() for r in rt[-25:]]
    if gut:
        out.append("gut:")
        out += ["  " + g for g in gut[-15:]]
    if errs:
        errors = [v for v in errs.values() if not v[1].startswith(("WARNING", "USER WARNING"))]
        warns = [v for v in errs.values() if v[1].startswith(("WARNING", "USER WARNING"))]
        if errors:
            out.append(f"errors: {sum(v[0] for v in errors)} ({len(errors)} distinct)")
            for n, msg, at, ln in sorted(errors, key=lambda v: -v[0])[:12]:
                out.append(f"  x{n} L{ln} {msg}" + (f"\n      at: {at}" if at else ""))
        if warns:
            out.append(f"warnings: {sum(v[0] for v in warns)} ({len(warns)} distinct); top:")
            for n, msg, at, ln in sorted(warns, key=lambda v: -v[0])[:4]:
                out.append(f"  x{n} L{ln} {msg}")
    if crash:
        out.append("crash markers:")
        out += ["  " + c for c in crash[:5]]
    if extra:
        out.append(f"--grep: {extra_n} matching lines; last:")
        out += ["  " + h for h in extra_hits[-8:]]
    out.append("last lines:")
    out += ["  " + l.rstrip()[:200] for l in lines[-3:]]
    if not (steps or rt or gut or errs or crash) and FAILY.search("\n".join(lines[-5:])):
        failed = True
    out.insert(1, "verdict: " + ("FAIL" if failed else "ok (no failure markers)"))
    if len(out) > cap:
        out = out[:cap - 1] + [f"... ({len(out) - cap + 1} more summary lines; raise --max)"]
    return out, failed


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("logs", nargs="+")
    ap.add_argument("--grep", help="extra regex to count and show the last hits of")
    ap.add_argument("--max", type=int, default=60, help="cap on summary lines per log")
    a = ap.parse_args(argv)
    extra = re.compile(a.grep) if a.grep else None
    paths: list[Path] = []
    for pat in a.logs:
        hits = glob.glob(pat)
        paths += [Path(h) for h in sorted(hits)] if hits else [Path(pat)]
    any_fail = False
    for p in paths:
        out, failed = summarize(p, extra, a.max)
        any_fail |= failed
        print("\n".join(out))
    return 1 if any_fail else 0


if __name__ == "__main__":
    sys.exit(main())
