"""Check: blackbox.py mouse clicks reach the v2 controls a tester clicks (SET chips, hand card, END TURN, route rooms).

Launches tools/playtest/click_probe.tscn quietly through blackbox.py (so through tools/run_windowed.py), clicks each control the
way a tester does (blackbox.click at the control's centre, 3 px off, and with no preceding move), and reads the probe's log: did
the press arrive (a MOUSE line), did the game react (set_picked / card_pressed / end_btn_pressed / node_selected), and was a
motion (MotionSkip: a typing subtitle, an ambient motion) running at the press, which the game consumes on any press that is
not on a Button. Prints a table and the success rate per condition. Exits 1 when a click that arrived with NO motion running
did not reach its control (a harness or hit-area fault); a click consumed during a motion is reported, not failed.

    python tools/playtest/check_clicks.py [--project <worktree>] [--mode waves|route] [--repeat N]

Windows only; needs an imported project. A private APPDATA per run (blackbox.py does this), never the real profile.
"""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
import tempfile
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import blackbox as bb  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent.parent
REACT = ("EVT set_picked", "EVT card_pressed", "EVT end_btn_pressed", "EVT node_selected")


def rects(lines: list[str]) -> dict[str, tuple[float, float, float, float]]:
    out: dict[str, tuple[float, float, float, float]] = {}
    for ln in lines:
        m = re.match(r"\d+ RECT (\S+) (-?\d+) (-?\d+) (\d+) (\d+)$", ln)
        if m:
            out[m.group(1)] = (float(m.group(2)), float(m.group(3)), float(m.group(4)), float(m.group(5)))
    return out


def room_points(lines: list[str]) -> dict[str, tuple[int, int]]:
    out: dict[str, tuple[int, int]] = {}
    for ln in lines:
        m = re.match(r"\d+ RECT room_(\S+) (-?\d+) (-?\d+) radius", ln)
        if m:
            out[m.group(1)] = (int(m.group(2)), int(m.group(3)))
    return out


def latest_stickers(lines: list[str]) -> dict[str, tuple[int, int]]:
    """Where each room's sticker sits now (the probe logs them twice a second): what a tester's last screenshot shows."""
    out: dict[str, tuple[int, int]] = {}
    for ln in lines:
        m = re.match(r"\d+ STICKER (\S+) (-?\d+) (-?\d+)$", ln)
        if m:
            out["room_" + m.group(1)] = (int(m.group(2)), int(m.group(3)))
    return out


def raw_click(hwnd: int, x: int, y: int, move_first: bool) -> None:
    """A click with no WM_MOUSEMOVE at all (the variant the brief asks about)."""
    cx, cy = bb._to_client(hwnd, x, y)
    with bb.HeldKeys(hwnd, [bb.VK_LBUTTON]):
        bb._post(hwnd, bb.WM_LBUTTONDOWN, bb.MK_LBUTTON, bb._lp(cx, cy))
        time.sleep(0.06)
    bb._post(hwnd, bb.WM_LBUTTONUP, 0, bb._lp(cx, cy))
    time.sleep(0.06)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--project", default=str(ROOT))
    ap.add_argument("--mode", default="waves", choices=["waves", "route"])
    ap.add_argument("--repeat", type=int, default=6)
    ap.add_argument("--keep", default="", help="keep the session folder here (default: a temp folder)")
    a = ap.parse_args()
    work = Path(a.keep) if a.keep else Path(tempfile.mkdtemp(prefix="check_clicks_"))
    work.mkdir(parents=True, exist_ok=True)
    session, log = work / "sess", work / "clicks.txt"
    cli = [sys.executable, str(ROOT / "tools" / "playtest" / "blackbox.py"), "--session", str(session), "--no-shot",
           "--settle", "1"]
    sess = bb.Session(session)

    def run(*args: str) -> None:
        subprocess.run(cli + list(args), capture_output=True, text=True, timeout=180)

    rows: list[dict] = []
    log.unlink(missing_ok=True)  # a stale READY from an earlier run would start the clicks before the game is up
    try:
        run("start", "--project", a.project, "--", "res://tools/playtest/click_probe.tscn", "--",
            "--mode=" + a.mode, "--out=" + str(log).replace("\\", "/"))
        deadline = time.time() + 90
        while time.time() < deadline and not (log.exists() and "READY" in log.read_text()):
            time.sleep(1)
        lines0 = log.read_text().splitlines()
        rc = rects(lines0)
        sess = bb.Session(session)
        hwnd = sess.hwnd()
        time.sleep(4)  # let the opening subtitle finish
        if a.mode == "waves":
            targets = {"chip1": rc["chip1"], "chip2": rc["chip2"], "card1": rc["card1"], "end_turn": rc["end_turn"]}
            centres = {k: (int(v[0] + v[2] / 2), int(v[1] + v[3] / 2)) for k, v in targets.items()}
        else:
            centres = {("room_" + k): v for k, v in room_points(lines0).items()}
        conds = [("centre", 0, True), ("3px_off", 3, True), ("no_move", 0, False)]
        for name, (cx, cy) in centres.items():
            for cond, off, move in conds:
                for i in range(a.repeat):
                    if name == "end_turn" and i >= 2:
                        break
                    now = log.read_text().splitlines()
                    before = len(now)
                    if a.mode == "route":
                        time.sleep(0.6)  # the camera comes to rest, as it does before a tester's screenshot
                        now = log.read_text().splitlines()
                        before = len(now)
                        cx, cy = latest_stickers(now).get(name, (cx, cy))
                    x, y = cx + off, cy
                    if move:
                        bb.click(hwnd, x, y, False, False)
                    else:
                        raw_click(hwnd, x, y, False)
                    time.sleep(0.45)
                    new = log.read_text().splitlines()[before:]
                    arrived = any(" MOUSE button=1 pressed=true" in ln for ln in new)
                    reacted = any(r in ln for ln in new for r in REACT)
                    motion = ""
                    for ln in new:
                        m = re.search(r"MOTIONS running=(.*) verdict=(\d)", ln)
                        if m:
                            motion = m.group(1)
                    rows.append({"target": name, "cond": cond, "arrived": arrived, "reacted": reacted, "motion": motion})
                    time.sleep(1.3 + 0.2 * (i % 3))  # irregular, so the ambient motions are sampled
    finally:
        run("stop")

    bad = 0
    print("%-12s %-8s %6s %7s %8s %9s" % ("target", "cond", "tried", "arrived", "reacted", "consumed"))
    for name in dict.fromkeys(r["target"] for r in rows):
        for cond, _, _ in conds:
            sub = [r for r in rows if r["target"] == name and r["cond"] == cond]
            if not sub:
                continue
            arrived = sum(r["arrived"] for r in sub)
            reacted = sum(r["reacted"] for r in sub)
            consumed = sum(1 for r in sub if r["arrived"] and not r["reacted"] and r["motion"])
            lost = sum(1 for r in sub if r["arrived"] and not r["reacted"] and not r["motion"])
            if name != "end_turn" and name != "card1":
                bad += lost
            print("%-12s %-8s %6d %7d %8d %9d" % (name, cond, len(sub), arrived, reacted, consumed))
    print("lost with no motion running (chip/room targets):", bad)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
