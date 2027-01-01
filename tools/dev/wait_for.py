"""Block until a condition holds, then print a short verdict. One plain command, no shell loops.

Replaces `sleep N; tail log`, `until grep ...; do sleep 5; done` and `timeout 595 bash -c 'sleep 590'`
(blocked by the harness, refused by worktree isolation, or ~350 agent-hours of polling in the logs).

    python tools/dev/wait_for.py --file D:/rc_tmp/x/out.json
    python tools/dev/wait_for.py --grep "tests=|PASSED|FAILED" --in D:/rc_tmp/x/pc.log --tail 5
    python tools/dev/wait_for.py --pid 1234 --pid 5678
    python tools/dev/wait_for.py --count "^seed " --in D:/rc_tmp/bot1/a.log --in D:/rc_tmp/bot1/b.log --at-least 20
    python tools/dev/wait_for.py --quiet-for 60 --in D:/rc_tmp/x/run.log      # log stopped growing

Conditions combine with AND (--any for OR). Default --timeout 570 s keeps one call under the Bash tool's
10-minute limit; call it again to keep waiting. Exit 0 = met, 124 = timed out (state printed either way),
2 = bad arguments. Never reads a whole log into the output: --tail N lines only, each cut to 300 chars.

Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import argparse
import os
import re
import sys
import time
from pathlib import Path


def pid_alive(pid: int) -> bool:
    if os.name == "nt":
        import ctypes
        k = ctypes.windll.kernel32
        h = k.OpenProcess(0x1000, False, pid)  # PROCESS_QUERY_LIMITED_INFORMATION
        if not h:
            return False
        code = ctypes.c_ulong()
        k.GetExitCodeProcess(h, ctypes.byref(code))
        k.CloseHandle(h)
        return code.value == 259  # STILL_ACTIVE
    try:
        os.kill(pid, 0)
        return True
    except OSError:
        return False


def read_text(p: Path) -> str:
    try:
        return p.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""


def tail(p: Path, n: int) -> list[str]:
    if n <= 0 or not p.exists():
        return []
    try:
        with open(p, "rb") as f:
            f.seek(0, 2)
            size = f.tell()
            f.seek(max(0, size - 64 * 1024))
            lines = f.read().decode("utf-8", errors="replace").splitlines()
    except OSError:
        return []
    return [l[:300] for l in lines[-n:]]


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--file", action="append", default=[], help="wait until this file exists and is non-empty")
    ap.add_argument("--gone", action="append", default=[], help="wait until this file no longer exists")
    ap.add_argument("--pid", action="append", type=int, default=[], help="wait until this process has exited")
    ap.add_argument("--grep", help="regex that must appear in every --in file")
    ap.add_argument("--count", help="regex; with --at-least N, total matching lines across --in files")
    ap.add_argument("--at-least", type=int, default=1)
    ap.add_argument("--quiet-for", type=float, help="seconds the --in files must stay unchanged")
    ap.add_argument("--in", dest="inputs", action="append", default=[], help="file(s) for --grep/--count/--quiet-for")
    ap.add_argument("--any", action="store_true", help="met when ANY condition holds (default: all)")
    ap.add_argument("--timeout", type=float, default=570)
    ap.add_argument("--poll", type=float, default=3)
    ap.add_argument("--tail", type=int, default=3, help="lines of each --in file to print at the end")
    a = ap.parse_args(argv)

    if not (a.file or a.gone or a.pid or a.grep or a.count or a.quiet_for):
        ap.error("give at least one condition")
    if (a.grep or a.count or a.quiet_for) and not a.inputs:
        ap.error("--grep/--count/--quiet-for need --in <file>")
    rx = re.compile(a.grep, re.M) if a.grep else None
    crx = re.compile(a.count, re.M) if a.count else None
    ins = [Path(p) for p in a.inputs]
    last_sig = None
    still_since = time.monotonic()
    t0 = time.monotonic()

    def check() -> tuple[bool, list[str]]:
        nonlocal last_sig, still_since
        res: list[tuple[str, bool]] = []
        for f in a.file:
            p = Path(f)
            res.append((f"file {p.name}", p.exists() and p.stat().st_size > 0))
        for f in a.gone:
            res.append((f"gone {Path(f).name}", not Path(f).exists()))
        for pid in a.pid:
            res.append((f"pid {pid} exited", not pid_alive(pid)))
        if rx:
            res.append((f"grep /{a.grep}/", all(rx.search(read_text(p)) for p in ins)))
        if crx:
            n = sum(len(crx.findall(read_text(p))) for p in ins)
            res.append((f"count /{a.count}/ = {n} (>= {a.at_least})", n >= a.at_least))
        if a.quiet_for:
            sig = tuple((p.stat().st_size, p.stat().st_mtime) if p.exists() else None for p in ins)
            if sig != last_sig:
                last_sig, still_since = sig, time.monotonic()
            q = time.monotonic() - still_since
            res.append((f"quiet {q:.0f}s (>= {a.quiet_for:.0f}s)", q >= a.quiet_for))
        ok = any(v for _, v in res) if a.any else all(v for _, v in res)
        return ok, [f"{'OK ' if v else '.. '}{name}" for name, v in res]

    while True:
        ok, lines = check()
        el = time.monotonic() - t0
        if ok or el >= a.timeout:
            print(f"wait_for: {'MET' if ok else 'TIMEOUT'} after {el:.0f}s")
            for l in lines:
                print("  " + l)
            for p in ins:
                tl = tail(p, a.tail)
                if tl:
                    print(f"--- tail {p.name}")
                    print("\n".join(tl))
            return 0 if ok else 124
        time.sleep(a.poll)


if __name__ == "__main__":
    sys.exit(main())
