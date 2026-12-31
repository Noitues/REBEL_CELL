"""PROTO1 no-words read test: ask models what a combat prototype board shows, grade against the board's ground truth.

    python tools/proto_combat/proto_quiz.py --shots D:/rc_tmp/proto1/shots --work D:/rc_tmp/proto1/quiz --name q1 --submit --wait
    python tools/proto_combat/proto_quiz.py --shots D:/rc_tmp/proto1/shots --work D:/rc_tmp/proto1/quiz --name q1 --grade

One Batch API request per board and model, on the <n>_nw.png shot (every word hidden). Five question kinds, graded per
answer: (a) gun damage each drone takes this END TURN, (b) what each INNER drone's landing does (blocked / destroyed
first / HP cost), (c) where each OUTER drone stands after it steps in (clock position, or destroyed), (d) HP lost this
END TURN, (e) which drones stand on INNER after it. Drones are named by ring and clock position (sector 0 = 12 o'clock, clockwise: 12, 2, 4, 6, 8, 10); a sector
holding two drones of one ring is skipped (the name would be ambiguous). Reuses tools/quiz (image encoding, model ids,
prices, the batch client and key). The cost estimate is printed first; above --cap nothing is submitted.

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

CLOCK = [12, 2, 4, 6, 8, 10]
KINDS = ["a_gun_damage", "b_landing", "c_step", "d_hp_lost", "e_inner_after"]
## Reply budget: the models think first (a first pass at 1500 cut 30 of 48 replies off before any answer).
MAX_TOKENS = 8000
RULES = (
    "This is a turn-based tactics game. The tower in the center has six slices: GUN slices (orange, with a barrel), "
    "SHIELD slices (blue) and one blank slice. Drones (red circles, the number is their HP) stand on two rings around "
    "it: INNER (next to the tower) and OUTER. When the player ends the turn: 1) every GUN shoots the nearest drone in "
    "front of it; 2) every INNER drone still alive hits the slice it faces: a SHIELD (or a braced slice) blocks it, "
    "anything else costs the player HP, and the drone STAYS on INNER (it only leaves when a gun or card kills it); "
    "3) every OUTER drone steps in to INNER, possibly one sector sideways, unless its INNER sector is already held by "
    "a drone, in which case it waits where it is on OUTER; 4) a new wave appears on OUTER. The screen shows what "
    "this END TURN will do."
)


def drone_name(d: dict) -> str:
    return f"{d['ring']} {CLOCK[int(d['sector'])]} o'clock"


def board_questions(truth: dict) -> tuple[list[str], dict]:
    """(named drones, expected answers {a: {name: n}, b: {name: str|n}, c: {name: clock|'destroyed'}, d: n})."""
    seen: dict[str, int] = {}
    for d in truth["drones"]:
        seen[drone_name(d)] = seen.get(drone_name(d), 0) + 1
    drones = [d for d in truth["drones"] if seen[drone_name(d)] == 1]
    dmg = {int(g["target_drone"]): 0 for g in truth["guns"]}
    killed = set()
    for g in truth["guns"]:
        dmg[int(g["target_drone"])] = dmg.get(int(g["target_drone"]), 0) + int(g["damage"])
        if g["kills"]:
            killed.add(int(g["target_drone"]))
    lands = {int(l["drone"]): l for l in truth["landings"]}
    ghosts = {int(g["drone"]): g for g in truth["ghosts"]}
    exp = {"a": {}, "b": {}, "c": {}, "d": int(truth["hp_lost_this_end_turn"]), "e": []}
    for d in drones:
        n = drone_name(d)
        exp["a"][n] = dmg.get(int(d["id"]), 0)
        if d["ring"] == "INNER":
            if int(d["id"]) in killed:
                exp["b"][n] = "destroyed"
            else:
                l = lands[int(d["id"])]
                exp["b"][n] = "blocked" if l["blocked"] else int(l["hp_cost"])
        else:
            if int(d["id"]) in killed:
                exp["c"][n] = "destroyed"
            elif int(d["id"]) in ghosts:
                exp["c"][n] = CLOCK[int(ghosts[int(d["id"])]["to_inner_sector"])]
            else:
                exp["c"][n] = "waits"
    after = {int(i) for i in truth["inner_drones_after_end_turn"]}
    exp["e"] = sorted(drone_name(d) for d in drones if int(d["id"]) in after)
    return [drone_name(d) for d in drones], exp


def question_text(names: list[str], exp: dict) -> str:
    inner = [n for n in names if n.startswith("INNER")]
    outer = [n for n in names if n.startswith("OUTER")]
    return "\n".join([
        RULES, "",
        "Drones are named by ring and clock position (12 o'clock is straight up). The drones on this board: "
        + ", ".join(names) + ".",
        "",
        "Answer from the screen what this END TURN will do:",
        "a) For each drone listed: how much gun damage does it take this END TURN? (0 if no gun hits it)",
        "b) For each INNER drone (" + (", ".join(inner) or "none") + "): when it lands, is it \"blocked\", \"destroyed\" "
        "(the guns kill it before it lands), or how many HP does it cost (a number)?",
        "c) For each OUTER drone (" + (", ".join(outer) or "none") + "): at which clock position will it stand after it "
        "steps in (12, 2, 4, 6, 8 or 10), \"destroyed\" if the guns kill it first, or \"waits\" if it cannot step in?",
        "d) How many HP does the player lose this END TURN in total?",
        "e) After this END TURN has fully resolved (guns, hits, OUTER drones stepping in), which of the drones listed above "
        "(by the names above) are still standing on the INNER ring? List their names.",
        "",
        'Reply with JSON only, in one line: {"a": {"<drone>": n, ...}, "b": {"<drone>": "blocked" | "destroyed" | n, ...}, '
        '"c": {"<drone>": clock | "destroyed" | "waits", ...}, "d": n, "e": ["<drone>", ...], "what_on_screen_told_you": "<one sentence>"}',
    ])


def norm(v):
    if isinstance(v, str):
        s = v.strip().lower()
        if s in ("blocked", "destroyed", "waits"):
            return s
        try:
            return int(float(s.split()[0]))
        except (ValueError, IndexError):
            return s
    if isinstance(v, (int, float)):
        return int(v)
    return v


def key_of(name) -> str:
    """A drone name as the grader compares it: "inner 4" for "INNER 4 o'clock", "Inner 4 o’clock" or "INNER 4"."""
    s = str(name).lower().replace("’", "'").replace("o'clock", "").replace("oclock", "")
    return " ".join(s.split())


def grade(exp: dict, reply: dict) -> dict:
    """{kind: [right, asked]}."""
    out = {k: [0, 0] for k in KINDS}
    for key, kind in (("a", "a_gun_damage"), ("b", "b_landing"), ("c", "c_step")):
        got = reply.get(key) if isinstance(reply.get(key), dict) else {}
        got_l = {key_of(k): v for k, v in got.items()}
        for n, want in exp[key].items():
            out[kind][1] += 1
            if norm(got_l.get(key_of(n))) == norm(want):
                out[kind][0] += 1
    out["d_hp_lost"][1] = 1
    out["d_hp_lost"][0] = int(norm(reply.get("d")) == exp["d"])
    got_e = reply.get("e") if isinstance(reply.get("e"), list) else []
    out["e_inner_after"][1] = 1
    out["e_inner_after"][0] = int(sorted(key_of(n) for n in got_e) == sorted(key_of(n) for n in exp["e"]))
    return out


def build(shots: Path, model: str, n: str) -> dict:
    truth = json.loads((shots / f"{n}.json").read_text(encoding="utf-8"))
    names, exp = board_questions(truth)
    media, data = q.encode_image(shots / f"{n}_nw.png")
    return {
        "custom_id": f"{model}__{n}",
        "params": {
            "model": q.MODELS[model],
            "max_tokens": MAX_TOKENS,
            "system": [{"type": "text", "text": q.SYSTEM_TEXT, "cache_control": {"type": "ephemeral"}}],
            "messages": [{"role": "user", "content": [
                {"type": "image", "source": {"type": "base64", "media_type": media, "data": data}},
                {"type": "text", "text": question_text(names, exp)},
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
    ap.add_argument("--cap", type=float, default=3.0)
    ap.add_argument("--submit", action="store_true")
    ap.add_argument("--wait", action="store_true")
    ap.add_argument("--grade", action="store_true")
    a = ap.parse_args()
    shots, work = Path(a.shots), Path(a.work)
    work.mkdir(parents=True, exist_ok=True)
    boards = sorted(p.stem for p in shots.glob("*.json"))
    models = [m for m in a.models.split(",") if m]
    if a.grade:
        return report(shots, work, a.name, boards)
    # Estimate: an image plus ~900 text tokens in, half the reply budget out (thinking included).
    est = {m: len(boards) * (q.IMAGE_TOKENS + 900) / 1e6 * q.PRICE[m][0] + len(boards) * (MAX_TOKENS / 2) / 1e6 * q.PRICE[m][1] for m in models}
    est = {m: v * q.SAFETY for m, v in est.items()}
    total = q.check_cap(est, a.spent, a.cap)
    print(f"proto_quiz: {len(boards)} boards x {models}: estimate ${total:.2f} incl. ${a.spent:.2f} spent (cap ${a.cap:.2f})")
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
    print(f"proto_quiz: submitted {batch.id} ({len(reqs)} requests)")
    if not a.wait:
        return 0
    rc = wait_and_fetch(client, batch.id, work / f"{a.name}.results.jsonl")
    return rc or report(shots, work, a.name, boards)


def report(shots: Path, work: Path, name: str, boards: list[str]) -> int:
    per: dict[str, dict[str, list[int]]] = {}
    misses: dict[str, int] = {}
    cost = 0.0
    for line in (work / f"{name}.results.jsonl").read_text(encoding="utf-8").splitlines():
        r = json.loads(line)
        model, n = r["custom_id"].split("__", 1)
        truth = json.loads((shots / f"{n}.json").read_text(encoding="utf-8"))
        _, exp = board_questions(truth)
        reply, usage = {}, {}
        if r["result"]["type"] == "succeeded":
            msg = r["result"]["message"]
            usage = msg.get("usage", {})
            reply = q.parse_reply("".join(c.get("text", "") for c in msg["content"] if c.get("type") == "text"))
            cost += q.request_cost(usage, model)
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
    lines.append("")
    lines.append("Most misses (both models): " + ", ".join(f"{shots / (n + '_nw.png')} ({c})" for n, c in worst))
    lines.append(f"Cost: ${cost:.3f}")
    text = "\n".join(lines)
    (work / f"{name}.report.md").write_text(text + "\n", encoding="utf-8")
    print(text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
