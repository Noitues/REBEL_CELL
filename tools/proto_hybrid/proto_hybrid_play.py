"""Turn-by-turn driver of hybrid prototype P4 for tester agents (no code reading needed).

    python tools/proto_hybrid/proto_hybrid_play.py <session_dir> new --seed N [--fight easy|hard] [--deck main|guns|shields|tempo]
                                                                    [--consistency swap|keep]
                                                                    start a fight (--deck: fight 2 with that deck; --consistency: the
                                                                    hand move, swap one card a turn or keep one card)
    python tools/proto_hybrid/proto_hybrid_play.py <session_dir> move <id>      play one move (ids are in moves.txt)
    python tools/proto_hybrid/proto_hybrid_play.py <session_dir> undo           take back the last move of this turn
    python tools/proto_hybrid/proto_hybrid_play.py <session_dir> restart         the same fight from its start
    python tools/proto_hybrid/proto_hybrid_play.py <session_dir> show            redraw the files, change nothing

After every command <session_dir> holds board.png (the board, 1280x720, normal words), moves.txt (the state and
every legal move: id and words) and, after an END TURN (move end_turn), log.txt (one plain line per resolved step).
The state is the seed plus the move list in session.json; each call replays it in a fresh windowed-quiet Godot
process (tools/run_windowed.py), so a call takes a few seconds. Exit code 0 = done, 1 = the move was refused (the
reason is printed and the state is unchanged), 2 = bad usage.
"""

from __future__ import annotations

import json
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
SCENE = "res://tools/proto_hybrid/proto_hybrid.tscn"
END_ID = "end_turn"
# Moves that draw cards (PROTO2g: a draw cannot be taken back; swap_<kind> too).
DRAW_MOVES = ("draw",)
CALL_TIMEOUT = 90


def load(sd: Path) -> dict:
    p = sd / "session.json"
    if not p.exists():
        print("No session here yet: run  new --seed N  first.")
        sys.exit(2)
    return json.loads(p.read_text(encoding="utf-8"))


def save(sd: Path, sess: dict) -> None:
    (sd / "session.json").write_text(json.dumps(sess), encoding="utf-8")


def replay(sd: Path, sess: dict) -> dict:
    """Runs Godot over the session; returns result.json's dict ({applied, error, outcome, hp, seed})."""
    save(sd, sess)
    for name in ("result.json", "board.png"):
        (sd / name).unlink(missing_ok=True)
    log = sd / "godot.log"
    cmd = [sys.executable, str(ROOT / "tools" / "run_windowed.py"), "--log", str(log), "--timeout", str(CALL_TIMEOUT),
           "--", SCENE, "--resolution", "1280x720", "--", "--play=" + sd.as_posix()]
    t0 = time.time()
    subprocess.run(cmd, cwd=str(ROOT), check=False)
    res = sd / "result.json"
    if not res.exists():
        print("The board did not render; see", log)
        sys.exit(2)
    out = json.loads(res.read_text(encoding="utf-8"))
    out["seconds"] = round(time.time() - t0, 1)
    return out


def main(argv: list[str]) -> int:
    if len(argv) < 2:
        print(__doc__)
        return 2
    sd = Path(argv[0]).resolve()
    cmd = argv[1]
    rest = argv[2:]
    sd.mkdir(parents=True, exist_ok=True)
    (sd / "log.txt").unlink(missing_ok=True)
    if cmd == "new":
        seed = 1
        fight = "easy"
        deck = ""
        cons = ""
        i = 0
        while i + 1 < len(rest):
            if rest[i] == "--seed":
                seed = int(rest[i + 1])
            elif rest[i] == "--fight":
                fight = rest[i + 1]
            elif rest[i] == "--deck":
                deck = rest[i + 1]
                fight = "hard"
            elif rest[i] == "--consistency":
                cons = rest[i + 1]
            i += 2
        sess = {"seed": seed, "fight": fight, "deck": deck, "consistency": cons, "moves": []}
    elif cmd == "show":
        sess = load(sd)
    elif cmd == "restart":
        sess = load(sd)
        sess["moves"] = []
    elif cmd == "undo":
        sess = load(sd)
        if not sess["moves"]:
            print("Nothing to undo.")
            return 1
        if sess["moves"][-1] == END_ID:
            print("The last move was END TURN; that cannot be taken back (restart to redo the fight).")
            return 1
        if sess["moves"][-1] in DRAW_MOVES or sess["moves"][-1].startswith("swap_"):
            print("The last move drew cards; a draw cannot be taken back.")
            return 1
        sess["moves"].pop()
    elif cmd == "move":
        if not rest:
            print("Usage: move <id>")
            return 2
        sess = load(sd)
        sess["moves"].append(rest[0])
    else:
        print(__doc__)
        return 2
    want = len(sess["moves"])
    res = replay(sd, sess)
    code = 0
    if res["applied"] < want:
        sess["moves"] = sess["moves"][: res["applied"]]
        save(sd, sess)
        print("Refused:", res["error"])
        code = 1
        # The board on disk shows the state with the refused move left out.
    print("seed %d, %d moves played, HP %d, %s (%.1f s). Files: %s" % (res["seed"], res["applied"], res["hp"],
          res["outcome"] or "fight on", res["seconds"], sd))
    return code


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
