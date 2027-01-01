"""Plays whole campaigns with nothing but the mouse, and tells where a player would be stuck.

    python tools/playtest/play_by_mouse.py [--runs 1,2,3:raid_incoming,4:hq_ready] [--steps 400] [--jobs 2] [--window] [--out <folder>]

A run is a seed, or seed:where, where a save already played so far is laid in the first slot (map, netrun, fight, raid, end, raid_incoming, netrun_boss,
campaign_boss, hq_ready). It looks at the screen for signs, stickers, cards, photos and places, presses them with real mouse events, chosen by the seed, and
notes: STUCK (nothing to press, or 40 presses without the campaign going on), ERROR (every script or engine error), COVERED (a sign under another
thing), NOT THE SAME (left for the title and continued, the campaign is another), OUTSIDE (a sign outside the picture), CUT OFF (words that do not fit). Headless and as fast as the machine goes; --window draws the game (off
screen under Linux) and keeps a picture of each finding, many times slower. The same run gives the same presses.

Writes <out>/<run>/log.txt and played.json, and <out>/FINDINGS.md over all runs. Exit code 1 when a run was STUCK, had an ERROR or did not finish.
Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
SCENE = "res://tools/playtest/mouse/mouse_play.tscn"
FPS = "20"
LOOKS_S = 2
STILL_S = 150  # longer than the player's own patience, after which it says STUCK
GOES_S = 20
BAD = ("DIED AT QUITTING", "STUCK", "NOT THERE", "ERROR", "NOT FINISHED", "NOT THE SAME")


def watch(game: subprocess.Popen, log: Path, args: argparse.Namespace) -> str:
    """Waits for the game to end. When it stands still it is made to say where (Godot prints its script's backtrace), and why it was ended is told."""
    begun = moved = time.monotonic()
    size = -1
    while True:
        try:
            game.wait(LOOKS_S)
            return ""
        except subprocess.TimeoutExpired:
            pass
        now = time.monotonic()
        if log.exists() and log.stat().st_size != size:
            size = log.stat().st_size
            moved = now
        if now - begun < args.timeout and (args.window or now - moved < STILL_S):
            continue
        why = f"still playing after {args.timeout} s" if now - begun >= args.timeout else f"FROZEN: nothing for {STILL_S} s"
        if os.name == "posix" and not args.window:
            game.send_signal(signal.SIGSEGV)
            try:
                game.wait(GOES_S)
            except subprocess.TimeoutExpired:
                pass
        game.kill()
        game.wait()
        return why


def play(run: str, args: argparse.Namespace, out: Path) -> dict:
    seed, _, where = run.partition(":")
    here = out / run.replace(":", "_").replace("=", "_")
    shutil.rmtree(here, ignore_errors=True)
    user = here / "user"
    user.mkdir(parents=True)
    env = dict(os.environ, XDG_DATA_HOME=str(user), APPDATA=str(user))
    game = ["--resolution", "1280x720", "--fixed-fps", FPS, SCENE, "--", f"--seed={seed}", f"--steps={args.steps}", f"--out={here}",
            f"--seam={where[5:]}" if where.startswith("seam=") else f"--from={where or 'title'}", f"--helped={args.helped}", f"--campaigns={args.campaigns}"]
    if args.brisk:
        game.append("--brisk=1")
    if args.pictures:
        game.append("--pictures=1")
    if args.everywhere:
        game.append("--everywhere=1")
    if args.save:
        game.append(f"--save={Path(args.save).resolve()}")
    if args.window:
        cmd = [sys.executable, str(ROOT / "tools/run_windowed.py"), "--allow-main-checkout", "--timeout", str(args.timeout), "--log", str(here / "log.txt"),
               "--", *game]
        if sys.platform.startswith("linux"):
            cmd = ["xvfb-run", "-a", "-s", "-screen 0 1920x1080x24", *cmd]
    else:
        cmd = [args.godot, "--headless", "--path", str(ROOT), *game]
    why = ""
    with open(here / ("log.txt" if not args.window else "start.txt"), "w", encoding="utf-8") as log:
        game_runs = subprocess.Popen(cmd, cwd=ROOT, env=env, stdout=log, stderr=subprocess.STDOUT)
        why = watch(game_runs, here / "log.txt", args)
    told = here / "played.json"
    if not told.exists():  # the campaign as it was last saved: the find is played again from there (--save=)
        for save in user.rglob("campaign_b_*.save"):
            shutil.copy(save, here / save.name)
    shutil.rmtree(user, ignore_errors=True)
    if told.exists():
        res = json.loads(told.read_text(encoding="utf-8"))
        if not args.window and not why and game_runs.returncode not in (0, None):
            res["findings"].append({"kind": "DIED AT QUITTING", "what": f"exit code {game_runs.returncode}", "place": "", "step": res["steps"], "last": [], "times": 1, "picture": ""})
    else:
        lines = (here / "log.txt").read_text(encoding="utf-8", errors="replace").splitlines() if (here / "log.txt").exists() else []
        presses = [ln for ln in lines if ln[:4].strip().isdigit()]
        res = {"steps": len(presses), "moves": 0, "back": 0, "been": {}, "ends": [], "findings": [
            {"kind": "NOT FINISHED", "what": why or "the game went away", "place": "", "step": len(presses), "last": presses[-10:] + [ln for ln in lines if ln.strip().startswith("[") and "res://" in ln] + lines[-6:], "times": 1, "picture": ""}]}
    res["run"] = run
    print(f"{run}: {res['steps']} presses, {res['moves']} moves, ended {res['ends'] or 'not'}, {len(res['findings'])} findings", flush=True)
    return res


def report(all_runs: list[dict], out: Path) -> None:
    merged: dict[tuple, dict] = {}
    for r in all_runs:
        for f in r["findings"]:
            key = (f["kind"], f["what"] if f["kind"] != "STUCK" else (f["what"], f["place"], r["run"]))
            if key not in merged:
                merged[key] = dict(f, run=r["run"], runs=[])
            merged[key]["runs"].append(r["run"])
    order = ["NOT FINISHED", "DIED AT QUITTING", "STUCK", "NOT THERE", "NOT THE SAME", "ERROR", "BEGUN AGAIN", "ANOTHER RAID", "NOT SEEN", "NO SIGN", "COVERED", "OUTSIDE", "CUT OFF", "INNER NAME"]
    text = ["# Played by the mouse alone", "", "| Run | Presses | Moves | Continued | Ended | Where |", "|---|---|---|---|---|---|"]
    for r in all_runs:
        been = ", ".join(f"{k} {v}" for k, v in sorted(r["been"].items(), key=lambda q: -q[1]))
        text.append(f"| {r['run']} | {r['steps']} | {r['moves']} | {r['back']} | {', '.join(r['ends']) or '-'} | {been} |")
    for f in sorted(merged.values(), key=lambda q: order.index(q["kind"])):
        text += ["", f"## {f['kind']}: {f['what'].splitlines()[0][:160]}", "",
                 f"Run {f['run']}, press {f['step']}, in `{f['place']}`; in {len(set(f['runs']))} of {len(all_runs)} runs."
                 + (f" Picture: `{f['run'].replace(':', '_').replace('=', '_')}/{f['picture']}`." if f["picture"] else ""), "", "```", *f["what"].splitlines()[1:], *f["last"], "```"]
    (out / "FINDINGS.md").write_text("\n".join(text) + "\n", encoding="utf-8")


def main() -> int:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--runs", default="1,2,3:raid_incoming,4:hq_ready")
    p.add_argument("--steps", type=int, default=400)
    p.add_argument("--jobs", type=int, default=2)
    p.add_argument("--helped", type=float, default=0.85, help="share of the fights that are won for the player after three turns")
    p.add_argument("--timeout", type=int, default=1500, help="seconds for one run")
    p.add_argument("--window", action="store_true")
    p.add_argument("--brisk", action="store_true", help="look into few pages")
    p.add_argument("--pictures", action="store_true", help="with --window: keep the picture before every press")
    p.add_argument("--everywhere", action="store_true", help="go home to the title once from every kind of page, and continue")
    p.add_argument("--campaigns", type=int, default=1, help="after an end, begin a new campaign at the title")
    p.add_argument("--save", default="", help="go on from this save")
    p.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    p.add_argument("--out", type=Path, default=ROOT / "build" / "by_mouse")
    p.add_argument("--seams", default="", help="go through these seams of the campaign (all, or names of MouseSeam.ALL, or whole: one campaign from the title to its end, --steps 2000), each set up and gone straight through")
    args = p.parse_args()
    if args.seams:
        known = re.findall(r'^\t"(\w+)": \{"from"', (ROOT / "tools/playtest/mouse/mouse_seam.gd").read_text(encoding="utf-8"), re.M)
        args.runs = ",".join(f"1:seam={s}" for s in (known if args.seams == "all" else args.seams.split(",")))
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    with ThreadPoolExecutor(1 if args.window else args.jobs) as pool:
        done = list(pool.map(lambda r: play(r.strip(), args, out), args.runs.split(",")))
    report(done, out)
    print(f"-> {out / 'FINDINGS.md'}")
    return 1 if any(f["kind"] in BAD for r in done for f in r["findings"]) else 0


if __name__ == "__main__":
    sys.exit(main())
