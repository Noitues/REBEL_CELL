"""PROTO2 no-words read test: ask models what a slice prototype board shows, grade against the board's ground truth.

    python tools/proto_slice/proto_slice_quiz.py --shots D:/rc_tmp/proto2/shots --work D:/rc_tmp/proto2/quiz --name q1 --submit --wait
    python tools/proto_slice/proto_slice_quiz.py --shots D:/rc_tmp/proto2/shots --work D:/rc_tmp/proto2/quiz --name q1 --grade

One Batch API request per board and model, on the <n>_nw.png shot (every word hidden). Four question kinds, graded per
answer: (a) gun damage each drone takes this END TURN, (b) what each INNER drone's hit does (destroyed first by the
guns / taken by a slice that survives / breaks the slice / HP cost on an empty socket), (c) what each of the six tower
sockets holds after this END TURN (empty, or GUN / SHIELD with its HP), (d) HP lost this END TURN, (e) the
drones with the "next" ring (one shot from dead, facing the same gun after END TURN). Drones and sockets
are named by clock position (sector 0 = 12 o'clock, clockwise: 12, 2, 4, 6, 8, 10); a sector holding two drones of one
ring is skipped. Reuses tools/quiz (image encoding, model ids, prices, the batch client and key). The cost estimate is
printed first; above --cap nothing is submitted.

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
KINDS = ["a_gun_damage", "b_hit", "c_sockets_after", "d_hp_lost", "e_next_ring"]
## Reply budget: the models think first.
MAX_TOKENS = 8000
RULES = (
    "This is a turn-based tactics game. The tower in the center has six sockets, one facing each sector. A socket is "
    "empty (dark, dashed outline) or holds a slice the player installed: a GUN (orange, with a barrel) or a SHIELD "
    "(blue, with a plate). The white dots on a slice are its HP as it will stand after this END TURN (a hollow dot is "
    "HP it has lost or loses at this END TURN). Drones (red circles, "
    "the number is their HP) stand on two rings around the tower: INNER (next to the tower) and OUTER. When the player "
    "ends the turn: 1) every GUN shoots every drone in its own sector (INNER and OUTER), 1 damage each; 2) every INNER drone still alive hits the "
    "socket it faces: a slice there loses HP (and is destroyed at 0 HP), an empty socket costs the player HP; the drone "
    "is spent by its hit and gone; 3) every OUTER drone steps in to INNER; 4) a new wave appears on OUTER. The tower never "
    "turns. The screen shows what this END TURN will do."
)
## Fight 2 (PROTO2d, --fight2): heavy drones and slice lifetimes, and two more questions.
KINDS2 = ["f_heavy", "g_expires"]
FIGHT2 = False
## PROTO2e (--buffs): lifetime 1 and the buff cards, three more questions (each buff's area and what it does).
KINDS3 = ["h_amp_sockets", "i_extend_sockets", "j_harden"]
BUFFS = False


## PROTO2f (--pool): the cards added to fight 2 since PROTO2e, SWEEP and MIRROR (SWEEP's shots are graded in (a)).
KINDS4 = ["k_mirror_to"]
POOL = False
## PROTO2g (--g): DECOY (absorbs every hit on its socket this END TURN, then goes) and the swap spot.
KINDS5 = ["l_decoy", "m_swap_used"]
PROTO2G = False
RULES5 = (
    " A DECOY slice (grey, a thin arc, an infinity sign where the HP dots would be) absorbs EVERY drone hit on its "
    "socket this END TURN: it loses no HP and costs the player nothing (the hit's box shows an infinity sign), and "
    "then it goes (its socket is empty after END TURN). Above the END TURN button is the SWAP spot (two arrows in a "
    "circle): once a turn the player may discard a card from hand and draw one. Its dot is filled while the swap is "
    "still open this turn and hollow once it has been used."
)


def kinds() -> list[str]:
    """The question kinds graded (fight 2 adds f and g)."""
    return (KINDS + (KINDS2 if FIGHT2 else []) + (KINDS3 if BUFFS else []) + (KINDS4 if POOL else [])
            + (KINDS5 if PROTO2G else []))

RULES4 = (
    " Two more cards may be on the board. A SWEEP slice (pale yellow, two barrels pointing sideways) does not shoot its "
    "own sector: it shoots every drone in the two sectors beside it (INNER and OUTER), 1 damage each, like a GUN does "
    "in its own. A MIRROR (a light blue dashed arrow across the tower's middle) copies the slice in the socket where the "
    "arrow starts to the opposite socket at this END TURN: a faint copy with a dashed light blue outline is drawn there, "
    "and it works like a real slice of that kind this END TURN."
)

RULES2 = (
    " Fight 2 adds two things. Some drones are HEAVY: drawn on an armored hexagon plate, with 3 HP, so a gun's two "
    "shots (OUTER, then INNER) cannot kill one before it hits. Every slice lasts only a few END TURNs: the small yellow "
    "squares along one edge of a slice are the END TURNs it has left after this one (a hollow square is the one this "
    "END TURN uses up). A slice with no filled square left expires at this END TURN, after the hits (it still takes "
    "this END TURN's hit), and its socket is empty after END TURN."
)
RULES3 = (
    " Here every slice lasts ONE END TURN unless something extends it, so most slices show the expiry mark (dashed "
    "yellow outline and an hourglass). The player may also have played BUFF cards this turn; each acts at this END "
    "TURN on the slices in its area. Its area is a colored band just outside the tower over the sockets it covers. "
    "AMP (pink band, 2 sockets side by side): a slice there does double: a GUN shoots for 2, a SHIELD takes twice the "
    "hits (pink HP dots, plus a pink x2 chip on the slice). EXTEND (yellow band, 3 sockets side by side): a slice there "
    "lasts one more END TURN (an extra lifetime square with a white rim, and no expiry mark). HARDEN (green ring all the "
    "way round): every slice has +1 HP this END TURN (a green HP dot). Extra HP from AMP or HARDEN is taken first by the "
    "hits and is gone after this END TURN. A REPEL slice (purple, an outward chevron) does not shoot: before the hits "
    "it pushes the INNER drones of its sector back to OUTER (a purple arrow), so they do not hit this END TURN."
)


def drone_name(d: dict) -> str:
    return f"{d['ring']} {CLOCK[int(d['sector'])]} o'clock"


def sockets_after(truth: dict) -> dict:
    """{clock: "empty" | "GUN n" | "SHIELD n"} after this END TURN's hits."""
    socks = {int(s["socket"]): [s["kind"], int(s["hp"])] for s in truth["sockets"]}
    bonus = {int(s["socket"]): int(s.get("bonus_hp", 0)) for s in truth["sockets"]}
    for h in truth["hits"]:
        sk = int(h["socket"])
        if socks[sk][0] == "EMPTY":
            continue
        # A buff's HP for this END TURN (AMP, HARDEN) is taken first and is gone after.
        d = int(h["slice_damage"])
        from_bonus = min(d, bonus[sk])
        bonus[sk] -= from_bonus
        socks[sk][1] -= d - from_bonus
        if h["destroys_slice"] or socks[sk][1] <= 0:
            socks[sk] = ["EMPTY", 0]
    for sk in truth.get("expiring_sockets", []):
        socks[int(sk)] = ["EMPTY", 0]
    return {CLOCK[i]: ("empty" if k == "EMPTY" else f"{k} {hp}") for i, (k, hp) in sorted(socks.items())}


def board_questions(truth: dict) -> tuple[list[str], dict]:
    """(named drones, expected answers {a: {name: n}, b: {name: str|n}, c: {clock: str}, d: n})."""
    seen: dict[str, int] = {}
    for d in truth["drones"]:
        seen[drone_name(d)] = seen.get(drone_name(d), 0) + 1
    drones = [d for d in truth["drones"] if seen[drone_name(d)] == 1]
    dmg: dict[int, int] = {}
    killed = set()
    for g in truth["guns"]:
        dmg[int(g["target_drone"])] = dmg.get(int(g["target_drone"]), 0) + int(g["damage"])
        if g["kills"]:
            killed.add(int(g["target_drone"]))
    hits = {int(h["drone"]): h for h in truth["hits"]}
    by_id = {int(d["id"]): drone_name(d) for d in truth["drones"]}
    nxt = sorted(by_id[int(i)] for i in truth.get("next_kill_drones", []) if int(i) in by_id)
    exp = {"a": {}, "b": {}, "c": sockets_after(truth), "d": int(truth["hp_lost_this_end_turn"]), "e": nxt,
           "f": sorted(drone_name(d) for d in drones if d.get("kind", "drone") == "heavy"),
           "g": sorted(CLOCK[int(s)] for s in truth.get("expiring_sockets", [])),
           "h": sorted({CLOCK[int(x)] for b in truth.get("buffs", []) if b["kind"] == "AMP" for x in b["sockets"]}),
           "i": sorted({CLOCK[int(x)] for b in truth.get("buffs", []) if b["kind"] == "EXTEND" for x in b["sockets"]}),
           "j": "yes" if any(b["kind"] == "HARDEN" for b in truth.get("buffs", [])) else "no",
           "k": sorted({CLOCK[int(m["socket"])] for m in truth.get("mirrors", [])}),
           "l": sorted(CLOCK[int(s["socket"])] for s in truth["sockets"] if s["kind"] == "DECOY"),
           "m": "yes" if int(truth.get("swaps_used", 0)) > 0 else "no"}
    for d in drones:
        n = drone_name(d)
        exp["a"][n] = dmg.get(int(d["id"]), 0)
        if d["ring"] == "INNER":
            if int(d["id"]) in killed:
                exp["b"][n] = "destroyed"
            elif int(d["id"]) in {int(x) for x in truth.get("pushed_drones", [])}:
                exp["b"][n] = "pushed"
            else:
                h = hits[int(d["id"])]
                if h["socket_kind"] == "EMPTY":
                    exp["b"][n] = int(h["hp_cost"])
                else:
                    exp["b"][n] = "breaks" if h["destroys_slice"] else "absorbed"
    return [drone_name(d) for d in drones], exp


def question_text(names: list[str], exp: dict, fight2: bool = False) -> str:
    inner = [n for n in names if n.startswith("INNER")]
    extra = [
        "f) Which of the listed drones are HEAVY drones? A list of drone names, [] if none.",
        "g) Which sockets' slices expire at this END TURN (lifetime used up)? A list of clock numbers, [] if none.",
    ] if fight2 else []
    if BUFFS:
        extra += [
            "h) Which sockets are inside an AMP area (pink band) this turn? A list of clock numbers, [] if none.",
            "i) Which sockets are inside an EXTEND area (yellow band) this turn? A list of clock numbers, [] if none.",
            "j) Is HARDEN played this turn (green ring all the way round the tower)? \"yes\" or \"no\".",
        ]
    if POOL:
        extra += [
            "k) Which sockets get a MIRROR copy at this END TURN (the end of a dashed light blue arrow)? A list of clock "
            "numbers, [] if none.",
        ]
    if PROTO2G:
        extra += [
            "l) Which sockets hold a DECOY (infinity sign) this turn? A list of clock numbers, [] if none.",
            "m) Has the swap already been used this turn (its dot above END TURN hollow)? \"yes\" or \"no\".",
        ]
    reply = ('Reply with JSON only, in one line: {"a": {"<drone>": n, ...}, "b": {"<drone>": "destroyed" | "absorbed" | "pushed" | '
             '"breaks" | n, ...}, "c": {"12": "...", "2": "...", ...}, "d": n, "e": ["<drone>", ...], '
             + ('"f": ["<drone>", ...], "g": [n, ...], ' if fight2 else "")
             + ('"h": [n, ...], "i": [n, ...], "j": "yes" | "no", ' if BUFFS else "")
             + ('"k": [n, ...], ' if POOL else "")
             + ('"l": [n, ...], "m": "yes" | "no", ' if PROTO2G else "")
             + '"what_on_screen_told_you": "<one sentence>"}')
    return "\n".join([
        RULES + (RULES2 if fight2 else "") + (RULES3 if BUFFS else "") + (RULES4 if POOL else "")
        + (RULES5 if PROTO2G else ""), "",
        "Drones and sockets are named by clock position (12 o'clock is straight up). The drones on this board: "
        + ", ".join(names) + ".",
        "",
        "Answer from the screen what this END TURN will do:",
        "a) For each drone listed: how much gun damage does it take this END TURN? (0 if no gun hits it)",
        "b) For each INNER drone (" + (", ".join(inner) or "none") + "): what does its hit do? \"destroyed\" (the guns "
        "kill it before it hits), \"absorbed\" (a slice takes the hit and survives), \"breaks\" (the hit destroys the "
        "slice), " + ("\"pushed\" (a REPEL sends it back to OUTER before it hits), " if BUFFS else "")
        + "or how many HP it costs the player (a number) when it hits an empty socket.",
        "c) For each socket (12, 2, 4, 6, 8, 10): what does it hold after this END TURN? \"empty\", or \"GUN n\" / "
        "\"SHIELD n\"" + (" / \"REPEL n\"" if BUFFS else "") + (" / \"DECOY\"" if PROTO2G else "") + (" / \"SWEEP n\"" if POOL else "") + " with n its HP left (extra HP for this END TURN gone).",
        "d) How many HP does the player lose this END TURN in total?",
        "e) Which drones does the screen mark as left one shot from dead after this END TURN, still facing the same "
        "GUN (so that gun's next shot kills it)? A list of drone names, [] if none.",
    ] + extra + ["", reply])


def norm(v):
    if isinstance(v, str):
        s = " ".join(v.strip().lower().split())
        if s in ("destroyed", "absorbed", "breaks", "empty", "pushed"):
            return s
        try:
            return int(float(s.split()[0]))
        except (ValueError, IndexError):
            return s
    if isinstance(v, (int, float)):
        return int(v)
    return v


def key_of(name) -> str:
    """A drone or socket name as the grader compares it: "inner 4" for "INNER 4 o'clock" / "Inner 4 o’clock"."""
    s = str(name).lower().replace("’", "'").replace("o'clock", "").replace("oclock", "")
    return " ".join(s.split())


def grade(exp: dict, reply: dict) -> dict:
    """{kind: [right, asked]}."""
    out = {k: [0, 0] for k in kinds()}
    for key, kind in (("a", "a_gun_damage"), ("b", "b_hit"), ("c", "c_sockets_after")):
        got = reply.get(key) if isinstance(reply.get(key), dict) else {}
        got_l = {key_of(k): v for k, v in got.items()}
        for n, want in exp[key].items():
            out[kind][1] += 1
            if norm(got_l.get(key_of(n))) == norm(want):
                out[kind][0] += 1
    out["d_hp_lost"][1] = 1
    out["d_hp_lost"][0] = int(norm(reply.get("d")) == exp["d"])
    got_e = reply.get("e") if isinstance(reply.get("e"), list) else []
    out["e_next_ring"][1] = 1
    out["e_next_ring"][0] = int(sorted(key_of(x) for x in got_e) == sorted(key_of(x) for x in exp["e"]))
    if FIGHT2:
        for key, kind in (("f", "f_heavy"), ("g", "g_expires")):
            got = reply.get(key) if isinstance(reply.get(key), list) else []
            out[kind] = [int(sorted(key_of(x) for x in got) == sorted(key_of(x) for x in exp[key])), 1]
    if BUFFS:
        for key, kind in (("h", "h_amp_sockets"), ("i", "i_extend_sockets")):
            got = reply.get(key) if isinstance(reply.get(key), list) else []
            out[kind] = [int(sorted(key_of(x) for x in got) == sorted(key_of(x) for x in exp[key])), 1]
        out["j_harden"] = [int(str(reply.get("j", "")).strip().lower() == exp["j"]), 1]
    if POOL:
        got = reply.get("k") if isinstance(reply.get("k"), list) else []
        out["k_mirror_to"] = [int(sorted(key_of(x) for x in got) == sorted(key_of(x) for x in exp["k"])), 1]
    if PROTO2G:
        got = reply.get("l") if isinstance(reply.get("l"), list) else []
        out["l_decoy"] = [int(sorted(key_of(x) for x in got) == sorted(key_of(x) for x in exp["l"])), 1]
        out["m_swap_used"] = [int(str(reply.get("m", "")).strip().lower() == exp["m"]), 1]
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
                {"type": "text", "text": question_text(names, exp, FIGHT2)},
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
    ap.add_argument("--fight2", action="store_true", help="fight 2 boards: heavy drones, slice lifetimes (questions f, g)")
    ap.add_argument("--buffs", action="store_true", help="PROTO2e fight 2: lifetime 1 and buff cards (questions h, i, j)")
    ap.add_argument("--pool", action="store_true", help="PROTO2f fight 2: --buffs plus SWEEP and MIRROR (question k)")
    ap.add_argument("--g", action="store_true", help="PROTO2g fight 2: --pool plus DECOY and the swap (questions l, m)")
    a = ap.parse_args()
    global FIGHT2, BUFFS, POOL, PROTO2G
    FIGHT2 = a.fight2 or a.buffs or a.pool or a.g
    BUFFS = a.buffs or a.pool or a.g
    POOL = a.pool or a.g
    PROTO2G = a.g
    shots, work = Path(a.shots), Path(a.work)
    work.mkdir(parents=True, exist_ok=True)
    boards = sorted(p.stem for p in shots.glob("*.json"))
    models = [m for m in a.models.split(",") if m]
    if a.grade:
        return report(shots, work, a.name, boards)
    est = {m: len(boards) * (q.IMAGE_TOKENS + 900) / 1e6 * q.PRICE[m][0] + len(boards) * (MAX_TOKENS / 2) / 1e6 * q.PRICE[m][1] for m in models}
    est = {m: v * q.SAFETY for m, v in est.items()}
    total = q.check_cap(est, a.spent, a.cap)
    print(f"proto_slice_quiz: {len(boards)} boards x {models}: estimate ${total:.2f} incl. ${a.spent:.2f} spent (cap ${a.cap:.2f})")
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
    print(f"proto_slice_quiz: submitted {batch.id} ({len(reqs)} requests)")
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
        acc = per.setdefault(model, {k: [0, 0] for k in kinds()})
        for k in kinds():
            acc[k][0] += g[k][0]
            acc[k][1] += g[k][1]
            misses[n] = misses.get(n, 0) + g[k][1] - g[k][0]
    ks = kinds()
    lines = ["| model | " + " | ".join(ks) + " | all |", "|---|" + "---|" * (len(ks) + 1)]
    for m, acc in sorted(per.items()):
        cells = [f"{100 * r / max(t, 1):.0f} % ({r}/{t})" for r, t in (acc[k] for k in ks)]
        rt = sum(acc[k][0] for k in ks), sum(acc[k][1] for k in ks)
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
