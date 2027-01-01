"""PROTO3 no-words read test: ask models what a lane wheel prototype board shows, grade against the board's truth.

    python tools/proto_lanewheel/proto_lanewheel_quiz.py --shots D:/rc_tmp/proto3/shots_hard --work D:/rc_tmp/proto3/quiz --name q1 --submit --wait
    python tools/proto_lanewheel/proto_lanewheel_quiz.py --shots D:/rc_tmp/proto3/shots_hard --work D:/rc_tmp/proto3/quiz --name q1 --grade

One Batch API request per board and model, on the <n>_nw.png shot (every word hidden; digits and enemy letters stay).
Questions, graded per answer: (a) gun damage each enemy takes this END TURN, (b) what each enemy on column 1 does when it
reaches the wheel (destroyed first by a gun / blocked by a slice that survives / breaks the slice / HP cost on an empty
socket), (c) HP lost this END TURN, (d) where each enemy stands after END TURN (row and column, or gone), (e) HP lost if
the wheel were turned one step up, and one step down. Reuses tools/quiz (image encoding, model ids, prices, the batch
client and key). The cost estimate is printed first; above --cap nothing is submitted.

Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "quiz"))
sys.path.insert(0, str(HERE.parent / "batch"))
import quiz_lib as q  # noqa: E402
from make_quiz_batch import wait_and_fetch  # noqa: E402

KINDS = ["a_gun_damage", "b_reach", "c_hp_lost", "d_next_cell", "e_rotate"]
MAX_TOKENS = 8000
RULES = (
    "This is a turn-based lane defense game. The player's wheel stands on the LEFT edge: a column of six sockets, one "
    "per row (rows 1-6 from the top). A socket is empty (dark, dashed outline) or holds a GUN (orange square with a "
    "barrel pointing right) or a SHIELD (blue plate). White dots on a slice are its HP as it will stand after this END "
    "TURN (a hollow dot is HP it loses at this END TURN). The rows are lanes; the columns 1-6 (numbered at the top) are "
    "distance, column 1 next to the wheel. Enemies (red circle = walker, dark hexagon with a light rim = tough, purple "
    "diamond with a small down arrow = drifter) carry a letter; the dots above an enemy are its HP (hollow = HP the "
    "guns take this END TURN). The dashed column at the far right shows the next wave, which enters column 6. When the "
    "player ends the turn: 1) every GUN shoots the nearest enemy in its own row, 1 damage (yellow line with the damage; "
    "a yellow X on an enemy it kills); 2) every enemy on column 1 still alive reaches the wheel and hits the socket of "
    "its row (an arrow into the socket): a slice there loses 1 HP (a light grey -1 box; a red X on the slice when it "
    "breaks), an empty socket costs the player HP (a red box with the cost); the enemy is spent; 3) every other enemy "
    "steps one column left (a grey arrow to a dashed outline: where it will stand; a drifter also moves one row down, "
    "and the bottom row wraps to the top row); 4) the next wave enters column 6. The big number on the right is the HP "
    "lost this END TURN. The player may turn the wheel one step up or down (the two buttons left of the wheel): every "
    "slice moves one row up or down, the top row's slice wrapping to the bottom row and the other way round."
)


def board_questions(truth: dict) -> dict:
    """Expected answers {a: {letter: n}, b: {letter: str|n}, c: n, d: {letter: str}, e: {up: n, down: n}}."""
    dmg: dict[str, int] = {}
    killed = set()
    for g in truth["guns"]:
        dmg[g["target"]] = dmg.get(g["target"], 0) + int(g["damage"])
        if g["kills"]:
            killed.add(g["target"])
    hits = {h["enemy"]: h for h in truth["hits"]}
    exp = {"a": {}, "b": {}, "c": int(truth["hp_lost_this_end_turn"]), "d": {},
           "e": {"up": int(truth["hp_lost_after_one_step"]["up"]), "down": int(truth["hp_lost_after_one_step"]["down"])}}
    for e in truth["enemies"]:
        n = e["letter"]
        exp["a"][n] = dmg.get(n, 0)
        if int(e["col"]) == 1:
            if n in killed:
                exp["b"][n] = "destroyed"
            else:
                h = hits[n]
                if h["socket_kind"] == "EMPTY":
                    exp["b"][n] = int(h["hp_cost"])
                else:
                    exp["b"][n] = "breaks" if h["destroys_slice"] else "blocked"
        nx = e["next"]
        exp["d"][n] = "gone" if nx == "gone" else f"row {int(nx['lane']) + 1} column {int(nx['col'])}"
    return exp


def question_text(exp: dict) -> str:
    names = sorted(exp["a"])
    col1 = sorted(exp["b"])
    reply = ('Reply with JSON only, in one line: {"a": {"<letter>": n, ...}, "b": {"<letter>": "destroyed" | "blocked" | '
             '"breaks" | n, ...}, "c": n, "d": {"<letter>": "row r column c" | "gone", ...}, "e": {"up": n, "down": n}, '
             '"what_on_screen_told_you": "<one sentence>"}')
    return "\n".join([
        RULES, "",
        "The enemies on this board: " + ", ".join(names) + ".", "",
        "Answer from the screen what this END TURN will do:",
        "a) For each enemy: how much gun damage does it take this END TURN? (0 if no gun hits it)",
        "b) For each enemy on column 1 (" + (", ".join(col1) or "none") + "): what happens when it reaches the wheel? "
        "\"destroyed\" (a gun kills it first), \"blocked\" (a slice takes the hit and survives), \"breaks\" (the hit "
        "destroys the slice), or the HP it costs the player (a number) at an empty socket.",
        "c) How many HP does the player lose this END TURN in total?",
        "d) For each enemy: where does it stand after this END TURN? \"row r column c\", or \"gone\" (killed or spent).",
        "e) If the player first turned the wheel one step UP (every slice one row up), how many HP would this END TURN "
        "cost? And one step DOWN instead?", "", reply])


def norm(v):
    if isinstance(v, str):
        s = " ".join(v.strip().lower().split())
        if s in ("destroyed", "blocked", "breaks", "gone"):
            return s
        if s.startswith("row"):
            return s.replace(",", "")
        try:
            return int(float(s.split()[0]))
        except (ValueError, IndexError):
            return s
    if isinstance(v, (int, float)):
        return int(v)
    return v


def grade(exp: dict, reply: dict) -> dict:
    out = {k: [0, 0] for k in KINDS}
    for key, kind in (("a", "a_gun_damage"), ("b", "b_reach"), ("d", "d_next_cell")):
        got = reply.get(key) if isinstance(reply.get(key), dict) else {}
        got_u = {str(k).strip().upper(): v for k, v in got.items()}
        for n, want in exp[key].items():
            out[kind][1] += 1
            if norm(got_u.get(n)) == norm(want):
                out[kind][0] += 1
    out["c_hp_lost"] = [int(norm(reply.get("c")) == exp["c"]), 1]
    got_e = reply.get("e") if isinstance(reply.get("e"), dict) else {}
    out["e_rotate"] = [int(norm(got_e.get("up")) == exp["e"]["up"]) + int(norm(got_e.get("down")) == exp["e"]["down"]), 2]
    return out


def build(shots: Path, model: str, n: str) -> dict:
    truth = json.loads((shots / f"{n}.json").read_text(encoding="utf-8"))
    exp = board_questions(truth)
    media, data = q.encode_image(shots / f"{n}_nw.png")
    return {
        "custom_id": f"{model}__{n}",
        "params": {
            "model": q.MODELS[model],
            "max_tokens": MAX_TOKENS,
            "system": [{"type": "text", "text": q.SYSTEM_TEXT, "cache_control": {"type": "ephemeral"}}],
            "messages": [{"role": "user", "content": [
                {"type": "image", "source": {"type": "base64", "media_type": media, "data": data}},
                {"type": "text", "text": question_text(exp)},
            ]}],
        },
    }


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--shots", required=True)
    ap.add_argument("--work", required=True)
    ap.add_argument("--name", default="q1")
    ap.add_argument("--models", default="haiku,sonnet")
    ap.add_argument("--spent", type=float, default=0.0)
    ap.add_argument("--cap", type=float, default=1.5)
    ap.add_argument("--submit", action="store_true")
    ap.add_argument("--wait", action="store_true")
    ap.add_argument("--grade", action="store_true")
    ap.add_argument("--fetch", action="store_true", help="wait for the submitted batch (its .batch_id) and grade it")
    a = ap.parse_args()
    shots, work = Path(a.shots), Path(a.work)
    work.mkdir(parents=True, exist_ok=True)
    boards = sorted(p.stem for p in shots.glob("[0-9][0-9].json"))
    models = [m for m in a.models.split(",") if m]
    if a.grade:
        return report(shots, work, a.name)
    if a.fetch:
        import anthropic
        from ingest_drafts import api_key

        client = anthropic.Anthropic(api_key=api_key())
        bid = (work / f"{a.name}.batch_id").read_text(encoding="utf-8").strip()
        rc = wait_and_fetch(client, bid, work / f"{a.name}.results.jsonl")
        return rc or report(shots, work, a.name)
    est = {m: len(boards) * (q.IMAGE_TOKENS + 1100) / 1e6 * q.PRICE[m][0] + len(boards) * (MAX_TOKENS / 2) / 1e6 * q.PRICE[m][1] for m in models}
    est = {m: v * q.SAFETY for m, v in est.items()}
    total = q.check_cap(est, a.spent, a.cap)
    print(f"proto_lanewheel_quiz: {len(boards)} boards x {models}: estimate ${total:.2f} incl. ${a.spent:.2f} spent (cap ${a.cap:.2f})")
    payload = work / f"{a.name}.jsonl"
    with payload.open("w", encoding="utf-8", newline="\n") as fh:
        for m in models:
            for n in boards:
                fh.write(json.dumps(build(shots, m, n)) + "\n")
    if not a.submit:
        return 0
    import anthropic
    from ingest_drafts import api_key

    client = anthropic.Anthropic(api_key=api_key())
    reqs = [json.loads(l) for l in payload.read_text(encoding="utf-8").splitlines() if l.strip()]
    batch = client.messages.batches.create(requests=reqs)
    (work / f"{a.name}.batch_id").write_text(batch.id, encoding="utf-8")
    print(f"proto_lanewheel_quiz: submitted {batch.id} ({len(reqs)} requests)")
    if not a.wait:
        return 0
    rc = wait_and_fetch(client, batch.id, work / f"{a.name}.results.jsonl")
    return rc or report(shots, work, a.name)


def report(shots: Path, work: Path, name: str) -> int:
    per: dict[str, dict[str, list[int]]] = {}
    misses: dict[str, int] = {}
    cost = 0.0
    for line in (work / f"{name}.results.jsonl").read_text(encoding="utf-8").splitlines():
        r = json.loads(line)
        model, n = r["custom_id"].split("__", 1)
        exp = board_questions(json.loads((shots / f"{n}.json").read_text(encoding="utf-8")))
        reply = {}
        if r["result"]["type"] == "succeeded":
            msg = r["result"]["message"]
            reply = q.parse_reply("".join(c.get("text", "") for c in msg["content"] if c.get("type") == "text"))
            cost += q.request_cost(msg.get("usage", {}), model)
        g = grade(exp, reply)
        acc = per.setdefault(model, {k: [0, 0] for k in KINDS})
        for k in KINDS:
            acc[k][0] += g[k][0]
            acc[k][1] += g[k][1]
            misses[n] = misses.get(n, 0) + g[k][1] - g[k][0]
    lines = ["| model | " + " | ".join(KINDS) + " | all |", "|---|" + "---|" * (len(KINDS) + 1)]
    for m, acc in sorted(per.items()):
        cells = [f"{100 * r / max(t, 1):.0f} % ({r}/{t})" for r, t in (acc[k] for k in KINDS)]
        rt = sum(acc[k][0] for k in KINDS), sum(acc[k][1] for k in KINDS)
        lines.append(f"| {m} | " + " | ".join(cells) + f" | {100 * rt[0] / max(rt[1], 1):.0f} % |")
    worst = sorted(misses.items(), key=lambda kv: (-kv[1], kv[0]))[:3]
    lines += ["", "Most misses (both models): " + ", ".join(f"{shots / (n + '_nw.png')} ({c})" for n, c in worst),
              f"Cost: ${cost:.3f}"]
    text = "\n".join(lines)
    (work / f"{name}.report.md").write_text(text + "\n", encoding="utf-8")
    print(text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
