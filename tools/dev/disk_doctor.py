"""Find what is eating disk and worktree slots, and (only with --apply) clean the safe parts.

Seen in the logs: "running low on storage space again", "Drive C: is down to about 1 GB free" (test runs and
captures crashed), the agent cap hook refusing spawns 21 times because finished worktrees were still alive,
6.7 GB of abandoned git tmp_pack_* files, 4.5 GB of packs, D:/rc_tmp with 1,200+ folders.

    python tools/dev/disk_doctor.py                   # report only (fast: no folder sizes)
    python tools/dev/disk_doctor.py --sizes           # plus sizes of worktrees and their .godot caches (slower)
    python tools/dev/disk_doctor.py --apply worktrees # git worktree remove every CLEAN worktree whose branch is merged
    python tools/dev/disk_doctor.py --apply godot-cache   # delete .godot/ of worktrees idle > --days (re-import rebuilds it)
    python tools/dev/disk_doctor.py --apply git-garbage   # delete .git/objects/pack/tmp_pack_* (only when no git is running)
    python tools/dev/disk_doctor.py --apply rc-tmp --days 14   # delete D:/rc_tmp/<entry> untouched for 14+ days

Never touches: dirty worktrees, unmerged branches, locked worktrees, the main checkout, anything a running godot or
git process has open under it (checked by command line), the Claude session logs (reported only).
"Merged" = the branch tip is an ancestor of any of --into (default: main, game-v2, art-pass).
Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
import time
from pathlib import Path

GB = 1e9


def git(*args: str, cwd: Path | None = None) -> str:
    r = subprocess.run(["git", *args], capture_output=True, text=True, cwd=cwd)
    return r.stdout.strip() if r.returncode == 0 else ""


def size_of(p: Path) -> int:
    total = 0
    stack = [p]
    while stack:
        d = stack.pop()
        try:
            with os.scandir(d) as it:
                for e in it:
                    try:
                        if e.is_dir(follow_symlinks=False):
                            stack.append(Path(e.path))
                        else:
                            total += e.stat(follow_symlinks=False).st_size
                    except OSError:
                        pass
        except OSError:
            pass
    return total


def free(drive: str) -> str:
    try:
        u = shutil.disk_usage(drive)
        return f"{drive} {u.free / GB:.0f} GB free of {u.total / GB:.0f}"
    except OSError:
        return f"{drive} n/a"


def running_cmdlines() -> list[str]:
    if os.name != "nt":
        return []
    ps = ("Get-CimInstance Win32_Process -Filter \"Name like 'godot%' or Name like 'git%' or Name like 'python%'\" | "
          "ForEach-Object { $_.CommandLine }")
    r = subprocess.run(["powershell", "-NoProfile", "-NonInteractive", "-Command", ps], capture_output=True, text=True)
    return [l.lower().replace("\\", "/") for l in r.stdout.splitlines() if l.strip()]


def worktrees(root: Path) -> list[dict]:
    out, cur = [], {}
    for line in git("worktree", "list", "--porcelain", cwd=root).splitlines() + [""]:
        if not line:
            if cur:
                out.append(cur)
            cur = {}
            continue
        k, _, v = line.partition(" ")
        cur[k] = v or True
    return out


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--repo", default=str(Path(__file__).resolve().parents[2]))
    ap.add_argument("--into", action="append", default=None)
    ap.add_argument("--sizes", action="store_true")
    ap.add_argument("--days", type=float, default=7)
    ap.add_argument("--rc-tmp", default="D:/rc_tmp")
    ap.add_argument("--apply", action="append", default=[],
                    choices=["worktrees", "godot-cache", "git-garbage", "rc-tmp"])
    a = ap.parse_args(argv)
    into = a.into or ["main", "game-v2", "art-pass"]
    repo = Path(git("rev-parse", "--path-format=absolute", "--git-common-dir", cwd=Path(a.repo)) or a.repo).parent
    print("disk:", " | ".join(free(d) for d in ("C:/", "D:/", "E:/") if Path(d).exists()))
    busy = running_cmdlines()
    now = time.time()
    targets = [b for b in into if git("rev-parse", "--verify", "-q", b, cwd=repo)]

    # 1. worktrees
    wts = worktrees(repo)
    registered = {os.path.normcase(os.path.normpath(w["worktree"])) for w in wts}
    print(f"\nworktrees of {repo}: {len(wts)} (merge targets: {', '.join(targets)})")
    removable = []
    for w in wts[1:]:
        p = Path(w["worktree"])
        br = str(w.get("branch", "")).replace("refs/heads/", "") or "(detached)"
        head = str(w.get("HEAD", ""))
        dirty = bool(git("status", "--porcelain", "--untracked-files=no", cwd=p)) if p.exists() else False
        merged = br not in targets and bool(head) and any(
            subprocess.run(["git", "merge-base", "--is-ancestor", head, t], cwd=repo).returncode == 0 for t in targets)
        age = git("log", "-1", "--format=%cr", head, cwd=repo)
        in_use = any(str(p).lower().replace("\\", "/") in c for c in busy)
        sz = f" {size_of(p) / GB:5.1f} GB (.godot {size_of(p / '.godot') / GB:.1f})" if a.sizes and p.exists() else ""
        flags = [x for x, on in (("DIRTY", dirty), ("merged", merged), ("LOCKED", "locked" in w),
                                 ("IN-USE", in_use), ("MISSING", not p.exists())) if on]
        print(f"  {br[:38]:<38} {age:<16}{sz} {' '.join(flags)}  {p}")
        if merged and not dirty and "locked" not in w and not in_use:
            removable.append(p)
    orphans = []
    wt_dir = repo / ".claude" / "worktrees"
    if wt_dir.is_dir():
        for d in wt_dir.iterdir():
            if d.is_dir() and os.path.normcase(os.path.normpath(d)) not in registered:
                orphans.append(d)
    print(f"  -> {len(removable)} clean+merged (removable with --apply worktrees); "
          f"{len(orphans)} folder(s) in .claude/worktrees not registered with git (check by hand): "
          + ", ".join(o.name for o in orphans[:8]))
    if "worktrees" in a.apply:
        for p in removable:
            r = subprocess.run(["git", "worktree", "remove", str(p)], cwd=repo, capture_output=True, text=True)
            print(f"  remove {p.name}: {'ok' if r.returncode == 0 else r.stderr.strip()[:150]}")
        subprocess.run(["git", "worktree", "prune"], cwd=repo)

    # 2. idle .godot caches
    caches = []
    for w in wts[1:]:
        g = Path(w["worktree"]) / ".godot"
        if g.is_dir():
            idle = (now - g.stat().st_mtime) / 86400
            if idle > a.days and not any(str(g.parent).lower().replace("\\", "/") in c for c in busy):
                caches.append(g)
    print(f"\n.godot caches idle > {a.days:.0f} days: {len(caches)} (each ~0.4 GB; --apply godot-cache)")
    if "godot-cache" in a.apply:
        for g in caches:
            shutil.rmtree(g, ignore_errors=True)
            print(f"  deleted {g}")

    # 3. git garbage and pack size
    pack = repo / ".git" / "objects" / "pack"
    tmp = list(pack.glob("tmp_pack_*")) + list(pack.glob(".tmp-*"))
    packs = sum(p.stat().st_size for p in pack.glob("*.pack"))
    git_busy = any(c.startswith(("git", '"c:/program files/git')) or "/git.exe" in c for c in busy)
    print(f"\ngit: packs {packs / GB:.1f} GB; abandoned tmp packs {sum(p.stat().st_size for p in tmp) / GB:.1f} GB "
          f"({len(tmp)} files){' — a git process is running, not touching them' if git_busy else ''}")
    print(f"  branches: {len(git('branch', '--format=%(refname:short)', cwd=repo).splitlines())} local; "
          f"merged into main: {len(git('branch', '--merged', 'main', cwd=repo).splitlines())}")
    if "git-garbage" in a.apply and not git_busy:
        for p in tmp:
            p.unlink(missing_ok=True)
            print(f"  deleted {p.name}")

    # 4. D:/rc_tmp
    rt = Path(a.rc_tmp)
    if rt.is_dir():
        old = []
        for e in rt.iterdir():
            try:
                if (now - e.stat().st_mtime) / 86400 > a.days:
                    old.append(e)
            except OSError:
                pass
        old_busy = [e for e in old if any(str(e).lower().replace("\\", "/") in c for c in busy)]
        print(f"\n{rt}: {sum(1 for _ in rt.iterdir())} entries; {len(old)} untouched > {a.days:.0f} days "
              f"(--apply rc-tmp; sizes not computed, folder is large)")
        if "rc-tmp" in a.apply:
            for e in old:
                if e in old_busy or e.name in ("claude", "checks", "tmp"):
                    continue
                (shutil.rmtree(e, ignore_errors=True) if e.is_dir() else e.unlink(missing_ok=True))
            print(f"  deleted {len(old) - len(old_busy)} entries")

    # 5. Claude logs (report only)
    proj = Path.home() / ".claude" / "projects"
    if proj.is_dir():
        big = sorted(((f.stat().st_size, f) for f in proj.glob("*/*.jsonl")), reverse=True)[:5]
        print("\nlargest Claude session logs (report only; delete a session in the app to drop its log):")
        for s, f in big:
            print(f"  {s / GB:5.2f} GB  {f.parent.name[-40:]}/{f.name[:8]}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
