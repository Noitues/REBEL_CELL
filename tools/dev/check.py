"""One plain command for the agent hand-back loop: import, precommit, commit. Prints a short summary.

The logs showed ~3,000 agent Bash calls refused by worktree isolation, mostly this loop written as shell:
`QUICK=1 bash tools/precommit.sh --base main > "$TEMP/x/pc.log" 2>&1; echo exit=$?; tail -25 "$TEMP/x/pc.log"`
or `git add ...; QUICK=1 git commit ...; bash tools/precommit.sh ...`. Each piece here is one argv, with
literal paths computed in Python, so the isolation checker can verify it and the hook never sees a log dump.

    python tools/dev/check.py import                       # godot --import, summary of the log
    python tools/dev/check.py pre                          # QUICK=1 precommit --base main (the agent hand-back check)
    python tools/dev/check.py pre --full --base main       # the orchestrator's diff-selected check (not QUICK)
    python tools/dev/check.py commit -m "W2 city: item 3" scripts/a.gd tests/unit/test_a.gd
    python tools/dev/check.py commit -F D:/rc_tmp/msg.txt --pre scripts/a.gd   # QUICK precommit first, commit if green

Logs go to <scratch>/<worktree folder>/ where <scratch> is $RC_SCRATCH, else D:/rc_tmp/checks if D:/rc_tmp exists,
else the system temp folder. The folder is printed. Exit code = the step's exit code.

Bash is Git for Windows' bash, found next to git: on this machine `bash` in PowerShell is WSL's bash.exe, which
cannot run precommit.sh against a Windows Godot. Written as a file on purpose: never run Python from stdin.
"""

from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import logsum  # noqa: E402


def repo_root() -> Path:
    out = subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True, cwd=os.getcwd())
    if out.returncode != 0:
        sys.exit("check: not inside a git worktree")
    return Path(out.stdout.strip())


def scratch_dir(root: Path) -> Path:
    base = os.environ.get("RC_SCRATCH")
    if not base:
        base = "D:/rc_tmp/checks" if Path("D:/rc_tmp").is_dir() else str(Path(os.environ.get("TEMP", "/tmp")) / "rc_checks")
    d = Path(base) / root.name
    d.mkdir(parents=True, exist_ok=True)
    return d


def git_bash() -> str:
    exe = os.environ.get("RC_BASH")
    if exe:
        return exe
    if os.name != "nt":
        return shutil.which("bash") or "bash"
    try:
        core = subprocess.run(["git", "--exec-path"], capture_output=True, text=True).stdout.strip()
        # <git>/mingw64/libexec/git-core -> <git>/bin/bash.exe
        cand = Path(core).parents[2] / "bin" / "bash.exe"
        if cand.exists():
            return str(cand)
    except Exception:
        pass
    for c in (r"C:\Program Files\Git\bin\bash.exe", r"C:\Program Files (x86)\Git\bin\bash.exe"):
        if Path(c).exists():
            return c
    sys.exit("check: Git for Windows bash not found (set RC_BASH)")


def godot() -> str:
    return os.environ.get("RC_GODOT") or shutil.which("godot") or "godot"


def run_logged(argv: list[str], log: Path, cwd: Path, env: dict, timeout: float) -> int:
    t0 = time.monotonic()
    with open(log, "w", encoding="utf-8", errors="replace") as f:
        try:
            p = subprocess.run(argv, cwd=cwd, env=env, stdout=f, stderr=subprocess.STDOUT,
                               stdin=subprocess.DEVNULL, timeout=timeout)
            rc = p.returncode
        except subprocess.TimeoutExpired:
            f.write(f"\ncheck: TIMEOUT after {timeout:.0f}s\n")
            rc = 124
    print(f"check: {' '.join(Path(argv[0]).name if i == 0 else a for i, a in enumerate(argv))[:160]}"
          f"  exit={rc}  {time.monotonic() - t0:.0f}s  log={log}")
    return rc


def show(log: Path, cap: int = 40) -> None:
    out, _ = logsum.summarize(log, None, cap)
    print("\n".join(out[1:]))  # header already printed by run_logged


def env_for(sp: Path, quick: bool) -> dict:
    env = dict(os.environ)
    tmp = sp / "tmp"
    tmp.mkdir(exist_ok=True)
    env.update({"SP": str(sp / "precommit").replace("\\", "/"), "TEMP": str(tmp), "TMP": str(tmp)})
    if quick:
        env["QUICK"] = "1"
    else:
        env.pop("QUICK", None)
    return env


def cmd_import(a, root: Path, sp: Path) -> int:
    log = sp / "import.log"
    rc = run_logged([godot(), "--headless", "--path", str(root), "--import"], log, root, env_for(sp, True), a.timeout)
    show(log, 25)
    return rc


def cmd_pre(a, root: Path, sp: Path) -> int:
    log = sp / ("precommit_full.log" if a.full else "precommit.log")
    argv = [git_bash(), "tools/precommit.sh"] + (["--base", a.base] if a.base else [])
    rc = run_logged(argv, log, root, env_for(sp, not a.full), a.timeout)
    show(log)
    return rc


def cmd_commit(a, root: Path, sp: Path) -> int:
    if not a.files:
        sys.exit("check commit: list the files to stage (never git add -A)")
    if not (a.m or a.F):
        sys.exit("check commit: give -m <message> or -F <file>")
    add = subprocess.run(["git", "add", "--"] + a.files, cwd=root, capture_output=True, text=True)
    if add.returncode != 0:
        print(add.stderr.strip())
        return add.returncode
    staged = subprocess.run(["git", "diff", "--cached", "--name-only"], cwd=root, capture_output=True, text=True).stdout.split()
    print(f"check: staged {len(staged)} file(s): {', '.join(staged[:8])}{' ...' if len(staged) > 8 else ''}")
    if a.pre:
        a.full = False
        rc = cmd_pre(a, root, sp)
        if rc != 0:
            print("check commit: precommit red, nothing committed (files stay staged)")
            return rc
    msg = ["-m", a.m] if a.m else ["-F", a.F]
    env = dict(os.environ)
    env["QUICK"] = "1"  # the installed pre-commit hook, if any, runs the quick tier
    c = subprocess.run(["git", "commit", "-q"] + msg, cwd=root, env=env, capture_output=True, text=True)
    if c.returncode != 0:
        log = sp / "commit.log"
        log.write_text(c.stdout + c.stderr, encoding="utf-8")
        print(f"check commit: git commit exit={c.returncode} log={log}")
        show(log, 20)
        return c.returncode
    sha = subprocess.run(["git", "log", "-1", "--format=%h %s"], cwd=root, capture_output=True, text=True).stdout.strip()
    print(f"check commit: {sha}")
    return 0


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("import")
    p.add_argument("--timeout", type=float, default=550)
    p = sub.add_parser("pre")
    p.add_argument("--base", default="main")
    p.add_argument("--full", action="store_true", help="not QUICK: rules + diff-selected tests")
    p.add_argument("--timeout", type=float, default=570)
    p = sub.add_parser("commit")
    p.add_argument("files", nargs="*")
    p.add_argument("-m")
    p.add_argument("-F")
    p.add_argument("--pre", action="store_true", help="run QUICK precommit first; commit only when green")
    p.add_argument("--base", default="main")
    p.add_argument("--timeout", type=float, default=570)
    a = ap.parse_args(argv)
    root = repo_root()
    sp = scratch_dir(root)
    return {"import": cmd_import, "pre": cmd_pre, "commit": cmd_commit}[a.cmd](a, root, sp)


if __name__ == "__main__":
    sys.exit(main())
