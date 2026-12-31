"""A1 click-coverage check: every pressable control on every main screen takes a REAL click (no LLM, deterministic).

For each screen, `tools/playtest/click_coverage.tscn` mounts it, the game's PlaytestBridge (scripts/ui/kit/playtest_bridge.gd) lists its
controls (label, kind, enabled, rect), and this script clicks each enabled control's centre through blackbox.py (posted mouse messages,
the path a tester's `click` takes), then asks the bridge whether the screen reacted (its text, a button state or a custom control's own
state changed, or the list of controls did). A control whose click changed nothing, twice (the second after a pause, so a running motion
that eats a press does not count against it), is DEAD. Between clicks that changed the screen the driver rebuilds it (`reset`).

    python tools/playtest/check_all_clicks.py [--project <worktree>] [--only title,hq,fight] [--list] [--keep <dir>]

Prints a table (controls, clicked, reacted, dead, disabled per screen) and the dead controls; exits 1 when an enabled control is dead.
Windows only; needs an imported project. A private APPDATA per screen (blackbox.py does this), never the real profile. About 20 minutes.
Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import argparse
import subprocess
import sys
import tempfile
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import blackbox as bb  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent.parent
SCENE = "res://tools/playtest/click_coverage.tscn"
SCREENS = ["title", "setup", "hq", "hq_crew", "hq_market", "hq_defense", "route", "fight", "fight_armed", "fight_set", "loot",
           "shop", "raid_plan", "raid_forecast", "raid_response", "end", "pause"]
# Clicks that legitimately change nothing (checked by hand, A1 2026-10-30): (screen, label prefix) -> why. Reported as NOOP, never dead.
KNOWN_NOOP = {
    ("hq_market", "MARKET"): "the tab that is already open",
    ("hq_defense", "DEFENSE"): "the tab that is already open",
    ("hq_crew", "Breaker 1"): "the runner that is already picked",
    ("end", "Main menu"): "the driver runs with scene switching off (RunManager.go_to_title does nothing)",
}
READY_TIMEOUT = 240
SETTLE_AFTER_CLICK = 0.9
RETRY_PAUSE = 1.6
RESET_TIMEOUT = 240
BASELINE_GAP = 1.2
ENTRANCE_WAIT = 60


class Screen:
    def __init__(self, name: str, work: Path, project: str):
        self.name = name
        self.session_dir = work / name
        self.project = project
        self.sess: bb.Session | None = None
        self.cli = [sys.executable, str(ROOT / "tools" / "playtest" / "blackbox.py"), "--session", str(self.session_dir), "--no-shot",
                    "--raw-input", "--settle", "1"]  # GA1: our own interactivity probe (testers have no input commands)

    def run(self, *args: str) -> None:
        subprocess.run(self.cli + list(args), capture_output=True, text=True, timeout=240)

    def start(self) -> bool:
        ready = self.session_dir / "bridge" / "ready.txt"
        ready.unlink(missing_ok=True)
        self.run("start", "--project", self.project, "--", SCENE, "--", "--screen=" + self.name)
        deadline = time.time() + READY_TIMEOUT
        while time.time() < deadline and not ready.exists():
            time.sleep(1)
        self.sess = bb.Session(self.session_dir)
        return ready.exists()

    def stop(self) -> None:
        self.run("stop")

    def alive(self) -> bool:
        st = bb.Session(self.session_dir).state
        return bool(st.get("launcher_pid") and bb._alive(st["launcher_pid"]))

    def scan(self, op: str = "scan", timeout: float = 15.0) -> dict:
        assert self.sess is not None
        return bb.bridge_call(self.sess, op, timeout=timeout)

    def click_rect(self, rect: list[int]) -> None:
        assert self.sess is not None
        x, y, w, h = rect
        bb.click(self.sess.hwnd(), int(x + w / 2), int(y + h / 2), False, False)


def rows_sig(actions: list[dict]) -> str:
    return "|".join("%s:%s" % (a["id"], a["enabled"]) for a in actions if a["kind"] != "inert")


def check_screen(name: str, work: Path, project: str) -> dict:
    sc = Screen(name, work, project)
    out = {"screen": name, "controls": 0, "clicked": 0, "reacted": 0, "dead": [], "disabled": 0, "notes": [], "exited": [], "noop": []}
    try:
        if not sc.start():
            out["notes"].append("screen never became ready")
            return out
        time.sleep(2.0)
        # A page's entrance (a loading overlay, a transition) covers its controls for a while: wait until one can be pressed.
        deadline = time.time() + ENTRANCE_WAIT
        base = sc.scan()
        while time.time() < deadline and not any(x["enabled"] for x in base.get("actions", [])):
            time.sleep(1.0)
            base = sc.scan()
        time.sleep(BASELINE_GAP)
        base2 = sc.scan()
        noisy = base.get("sig") != base2.get("sig")
        if noisy:
            out["notes"].append("live text (sig moves by itself): reactions judged by the control list too")
        actions = base2.get("actions", [])
        out["controls"] = len(actions)
        out["disabled"] = sum(1 for a in actions if not a["enabled"])
        inert = [a["label"] for a in actions if a["kind"] == "inert"]
        if inert:
            out["notes"].append("inert (a Button nothing listens to): " + ", ".join(x[:24] for x in inert))
        actions = [a for a in actions if a["kind"] != "inert"]
        out["controls"] = len(actions)
        targets = [(a["id"], a["label"]) for a in actions if a["enabled"]]
        home_rows = rows_sig(actions)  # a rebuild (slow) only when a click changed WHICH controls the screen offers
        for ident, label in targets:
            cur = sc.scan()
            row = next((a for a in cur.get("actions", []) if a["id"] == ident), None)
            if row is None:
                out["notes"].append("%s vanished before its turn" % ident)
                continue
            sig0, list0 = cur.get("sig"), rows_sig(cur["actions"])
            reacted = False
            after = cur
            for attempt in (1, 2):
                sc.click_rect(row["rect"])
                time.sleep(SETTLE_AFTER_CLICK)
                if not sc.alive():
                    out["exited"].append(ident)
                    reacted = True
                    break
                after = sc.scan()
                if after.get("sig") != sig0 or rows_sig(after.get("actions", [])) != list0:
                    reacted = True
                    break
                if attempt == 1:
                    time.sleep(RETRY_PAUSE)
                    again = sc.scan()
                    row = next((a for a in again.get("actions", []) if a["id"] == ident), row)
            out["clicked"] += 1
            if reacted:
                out["reacted"] += 1
            else:
                why = next((w for (scr, pre), w in KNOWN_NOOP.items() if scr == name and label.startswith(pre)), "")
                if why:
                    out["noop"].append("%s (%s): %s" % (ident, label[:30], why))
                else:
                    out["dead"].append("%s (%s)" % (ident, label))
            if not sc.alive():
                sc.stop()
                if not sc.start():
                    out["notes"].append("restart after %s failed" % ident)
                    break
                time.sleep(2.0)
            elif reacted and rows_sig(after.get("actions", [])) != home_rows:
                res = sc.scan("reset", RESET_TIMEOUT)
                if not res.get("ok", True):
                    out["notes"].append("reset after %s did not answer" % ident)
                    break
    finally:
        sc.stop()
    return out


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--project", default=str(ROOT))
    ap.add_argument("--only", default="", help="comma-separated screens (default: all)")
    ap.add_argument("--list", action="store_true", help="print the screen names and stop")
    ap.add_argument("--keep", default="", help="keep the session folders here (default: a temp folder)")
    a = ap.parse_args()
    if a.list:
        print("\n".join(SCREENS))
        return 0
    names = [n for n in a.only.split(",") if n] or SCREENS
    unknown = [n for n in names if n not in SCREENS]
    if unknown:
        sys.exit("check_all_clicks: unknown screen(s) %s" % ", ".join(unknown))
    work = Path(a.keep) if a.keep else Path(tempfile.mkdtemp(prefix="check_all_clicks_"))
    work.mkdir(parents=True, exist_ok=True)
    results = [check_screen(n, work, a.project) for n in names]
    print("%-16s %8s %8s %8s %5s %9s  %s" % ("screen", "controls", "clicked", "reacted", "dead", "disabled", "notes"))
    bad = 0
    for r in results:
        print("%-16s %8d %8d %8d %5d %9d  %s" % (r["screen"], r["controls"], r["clicked"], r["reacted"] + len(r["noop"]), len(r["dead"]), r["disabled"],
                                                  "; ".join(r["notes"])))
        bad += len(r["dead"])
    for r in results:
        for d in r["dead"]:
            print("DEAD  %-14s %s" % (r["screen"], d))
        for d in r["noop"]:
            print("NOOP  %-14s %s" % (r["screen"], d))
        for d in r["exited"]:
            print("EXIT  %-14s %s (the game quit: a Quit control working as meant)" % (r["screen"], d))
    print("dead enabled controls:", bad)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
