"""CO2 cohesion sweep: captures every in-scope screen and state in one run (A-202 "the sweep").

Runs the existing capture scenes (tools/b_capture/*, plus the art branches' own capture tools for the screens
those branches own) one after another through each checkout's own `tools/run_windowed.py`, so every
iteration repeats the same shots. Each windowed run holds the slot-3 lock (D:/rc_tmp/critic/godot_slot3.lock)
and waits (capped) while two windowed Godot processes are already up. Then it writes:
  <out>/raw/<job>/...                 the capture packs' own PNGs
  <out>/manifest.json, manifest.md    area | screen | state | source branch@sha | file | status
  <out>/sheet_<area>.png              one contact sheet per area (in-scope shots only)
Skipped shots (city views until the procgen stack sha, the HQ fights / HQ design, dev-only frames) stay in the
manifest with their reason and stay off the sheets.

    python tools/cohesion/sweep_all.py --out D:/rc_tmp/critic/cohesion/sweep1 [--only job,job] [--sheets-only]

Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import argparse
import fnmatch
import json
import os
import subprocess
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
LOCK = Path("D:/rc_tmp/critic/godot_slot3.lock")
LOCK_WAIT_S = 600
SLOT_WAIT_S = 600
MAX_GODOT = 2
POLL_S = 10

JOBS_FILE = HERE / "sweep_jobs.json"


def sh(cmd: list[str], cwd: Path) -> str:
    return subprocess.run(cmd, cwd=str(cwd), capture_output=True, text=True).stdout.strip()


def git_info(project: Path) -> dict:
    return {
        "branch": sh(["git", "rev-parse", "--abbrev-ref", "HEAD"], project),
        "sha": sh(["git", "rev-parse", "--short=9", "HEAD"], project),
    }


def godot_count() -> int:
    """Windowed Godot processes up (headless test shards, e.g. build's, do not take a window slot)."""
    if os.name != "nt":
        return 0
    ps = ("Get-CimInstance Win32_Process -Filter \"Name='godot.exe'\" | "
          "Where-Object { $_.CommandLine -notmatch '--headless' } | Measure-Object | ForEach-Object { $_.Count }")
    out = subprocess.run(["powershell", "-NoProfile", "-Command", ps], capture_output=True, text=True).stdout.strip()
    return int(out) if out.isdigit() else 0


def take_lock(job: str) -> bool:
    t0 = time.time()
    while time.time() - t0 < LOCK_WAIT_S:
        try:
            fd = os.open(str(LOCK), os.O_CREAT | os.O_EXCL | os.O_WRONLY)
            os.write(fd, ("cohesion CO2 pid %d job %s since %s\n" % (os.getpid(), job, time.ctime())).encode())
            os.close(fd)
            return True
        except FileExistsError:
            print("sweep: slot-3 lock held (%s); waiting" % LOCK.read_text(errors="replace").strip())
            time.sleep(POLL_S)
    return False


def drop_lock() -> None:
    try:
        if LOCK.read_text(errors="replace").startswith("cohesion CO2 pid %d " % os.getpid()):
            LOCK.unlink()
    except FileNotFoundError:
        pass


def wait_slot() -> bool:
    t0 = time.time()
    while time.time() - t0 < SLOT_WAIT_S:
        if godot_count() < MAX_GODOT:
            return True
        print("sweep: %d Godot processes up; waiting" % godot_count())
        time.sleep(POLL_S)
    return False


def run_job(job: dict, out: Path, logs: Path) -> dict:
    project = Path(job["project"])
    raw = out / "raw" / job["id"]
    raw.mkdir(parents=True, exist_ok=True)
    args = [a.replace("{RAW}", raw.as_posix()).replace("{OUT}", out.as_posix()) for a in job["args"]]
    log = logs / ("%s.log" % job["id"])
    cmd = [sys.executable, str(project / "tools" / "run_windowed.py"), "--project", str(project),
           "--log", str(log), "--timeout", str(job.get("timeout", 600)), "--"] + args
    rec = {"job": job["id"], "cmd": cmd, "start": time.ctime()}
    if not take_lock(job["id"]):
        rec["code"] = "lock-timeout"
        return rec
    try:
        if not wait_slot():
            rec["code"] = "slot-timeout"
            return rec
        print("sweep: run", job["id"])
        rec["code"] = subprocess.run(cmd, cwd=str(project)).returncode
    finally:
        drop_lock()
    rec["end"] = time.ctime()
    print("sweep: %s exit %s" % (job["id"], rec["code"]))
    return rec


def classify(job: dict, rel: str) -> dict:
    for rule in job["shots"]:
        if fnmatch.fnmatch(rel, rule["glob"]):
            return rule
    return {"area": "unmapped", "screen": "?", "state": Path(rel).stem, "skip": "unmapped shot"}


def build_manifest(jobs: list[dict], out: Path) -> list[dict]:
    rows = []
    for job in jobs:
        raw = out / "raw" / job["id"]
        if not raw.exists():
            continue
        info = git_info(Path(job["project"]))
        for p in sorted(raw.rglob("*.png")):
            rel = p.relative_to(raw).as_posix()
            if any(fnmatch.fnmatch(rel, g) for g in job.get("ignore", [])):
                continue
            r = classify(job, rel)
            rows.append({
                "area": r["area"], "screen": r["screen"], "state": r.get("state") or p.stem,
                "source": "%s@%s" % (info["branch"], info["sha"]), "job": job["id"],
                "variant": job.get("variant", ""),
                "file": p.as_posix(), "status": ("skip: " + r["skip"]) if r.get("skip") else "in",
            })
    (out / "manifest.json").write_text(json.dumps(rows, indent=1), encoding="utf-8")
    lines = ["# CO2 sweep manifest", "", "| area | screen | state | source | file | status |", "|---|---|---|---|---|---|"]
    for r in rows:
        st = r["state"] + ((" [" + r["variant"] + "]") if r["variant"] else "")
        lines.append("| %s | %s | %s | %s | %s | %s |" % (r["area"], r["screen"], st, r["source"], r["file"], r["status"]))
    (out / "manifest.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    return rows


def build_sheets(rows: list[dict], out: Path) -> list[Path]:
    from PIL import Image, ImageDraw, ImageFont
    W, COLS, LABEL = 640, 3, 34
    try:
        font = ImageFont.truetype("consola.ttf", 16)
    except OSError:
        font = ImageFont.load_default()
    areas: dict[str, list[dict]] = {}
    for r in rows:
        if r["status"] == "in":
            areas.setdefault(r["area"], []).append(r)
    made = []
    for area, items in sorted(areas.items()):
        thumbs = []
        for r in items:
            im = Image.open(r["file"]).convert("RGB")
            h = round(im.height * W / im.width)
            thumbs.append((r, im.resize((W, h), Image.LANCZOS)))
        cell_h = max(t.height for _, t in thumbs) + LABEL
        rows_n = (len(thumbs) + COLS - 1) // COLS
        sheet = Image.new("RGB", (COLS * W + (COLS + 1) * 8, rows_n * (cell_h + 8) + 8 + 40), (18, 18, 22))
        d = ImageDraw.Draw(sheet)
        d.text((8, 10), "CO2 sweep1 | %s | %d shots" % (area, len(thumbs)), fill=(230, 230, 230), font=font)
        for i, (r, t) in enumerate(thumbs):
            x = 8 + (i % COLS) * (W + 8)
            y = 48 + (i // COLS) * (cell_h + 8)
            sheet.paste(t, (x, y))
            tag = "%s / %s%s  (%s)" % (r["screen"], r["state"], (" [" + r["variant"] + "]") if r["variant"] else "",
                                       r["source"].split("@")[0])
            d.text((x + 4, y + t.height + 8), tag[:72], fill=(220, 220, 220), font=font)
        p = out / ("sheet_%s.png" % area)
        sheet.save(p)
        made.append(p)
    return made


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", required=True)
    ap.add_argument("--only", default="", help="comma-separated job ids to (re)capture")
    ap.add_argument("--sheets-only", action="store_true", help="skip the captures; rebuild manifest and sheets")
    a = ap.parse_args()
    out = Path(a.out)
    logs = out / "logs"
    logs.mkdir(parents=True, exist_ok=True)
    jobs = json.loads(JOBS_FILE.read_text(encoding="utf-8"))
    for j in jobs:
        j["project"] = j.get("project", str(ROOT)).replace("{ROOT}", ROOT.as_posix())
    only = set(filter(None, a.only.split(",")))
    runs = []
    if not a.sheets_only:
        for j in jobs:
            if only and j["id"] not in only:
                continue
            runs.append(run_job(j, out, logs))
        with open(logs / "runs.jsonl", "a", encoding="utf-8") as f:
            for r in runs:
                f.write(json.dumps(r) + "\n")
    rows = build_manifest(jobs, out)
    sheets = build_sheets(rows, out)
    print("sweep: %d rows (%d in), %d sheets" % (len(rows), sum(r["status"] == "in" for r in rows), len(sheets)))
    bad = [r for r in runs if r.get("code") != 0]
    for r in bad:
        print("sweep: job %s exit %s" % (r["job"], r.get("code")))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
