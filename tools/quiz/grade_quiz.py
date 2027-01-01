"""RQ1: grade the readability quiz answers and write the report (docs/design/_reviews/RQ1_2026-11-01.md) and the contact sheet.

    python tools/quiz/grade_quiz.py --items <quiz_items.jsonl> --results haiku=<pass1.results.jsonl> --results sonnet=... --wrong-out <ids.txt>
    python tools/quiz/grade_quiz.py --items ... --results pass1.results.jsonl --results opus.results.jsonl --report docs/design/_reviews/RQ1_2026-11-01.md

A results file is the Batch API's one-object-per-line output; the model key is read from each custom_id ("<model>__<item id>"). With
--wrong-out the ids Sonnet answered wrong are written (for the Opus pass) and nothing else is. Written as a file on purpose: never run
Python from stdin on this machine.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import quiz_lib as q  # noqa: E402


def load_results(paths: list[str]) -> tuple[dict[tuple[str, str], dict], dict[str, float], dict[str, int]]:
    """{(model, item id): {reply, text, ok}}, cost per model, failed requests per model."""
    out: dict[tuple[str, str], dict] = {}
    cost: dict[str, float] = defaultdict(float)
    failed: dict[str, int] = defaultdict(int)
    for p in paths:
        for line in Path(p).read_text(encoding="utf-8").splitlines():
            if not line.strip():
                continue
            r = json.loads(line)
            model, _, iid = r["custom_id"].partition("__")
            res = r["result"]
            if res["type"] != "succeeded":
                failed[model] += 1
                continue
            msg = res["message"]
            text = "".join(b.get("text", "") for b in msg["content"] if b.get("type") == "text")
            cost[model] += q.request_cost(msg.get("usage", {}), model)
            out[(model, iid)] = {"text": text, "reply": q.parse_reply(text)}
    return out, dict(cost), dict(failed)


def pct(a: int, b: int) -> str:
    return f"{a}/{b} ({100 * a // b}%)" if b else "-"


def contact_sheet(items: list[dict], image_dir: Path, out: Path, cols: int = 6, cell: tuple[int, int] = (320, 180)) -> int:
    from PIL import Image, ImageDraw

    names = sorted({i["image"] for i in items})
    rows = (len(names) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cell[0], rows * (cell[1] + 14)), (20, 20, 24))
    d = ImageDraw.Draw(sheet)
    for n, name in enumerate(names):
        im = Image.open(image_dir / name).convert("RGB").resize(cell)
        x, y = (n % cols) * cell[0], (n // cols) * (cell[1] + 14)
        sheet.paste(im, (x, y + 14))
        d.text((x + 2, y + 1), name.replace(".png", ""), fill=(220, 220, 220))
    out.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out, "JPEG", quality=80)
    return len(names)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--items", required=True)
    ap.add_argument("--results", action="append", default=[])
    ap.add_argument("--wrong-out", default="")
    ap.add_argument("--report", default="")
    ap.add_argument("--sheet", default="")
    ap.add_argument("--skipped", default="")
    args = ap.parse_args()

    items_path = Path(args.items)
    items = [json.loads(l) for l in items_path.read_text(encoding="utf-8").splitlines() if l.strip()]
    by_id = {i["id"]: i for i in items}
    paths = [r.split("=", 1)[-1] for r in args.results]
    res, cost, failed = load_results(paths)
    models = [m for m in ("haiku", "sonnet", "opus") if any(k[0] == m for k in res)]

    def ok(model: str, iid: str) -> bool | None:
        r = res.get((model, iid))
        return None if r is None else q.grade(by_id[iid], r["reply"])

    if args.wrong_out:
        wrong = [i["id"] for i in items if ok("sonnet", i["id"]) is False]
        Path(args.wrong_out).write_text("\n".join(wrong) + "\n", encoding="utf-8")
        print(f"grade: {len(wrong)} Sonnet-wrong ids -> {args.wrong_out}")
        return 0

    lines: list[str] = ["# RQ1: readability quizzes (2026-11-01)", ""]
    lines += ["A newcomer model sees one real, seeded screen (1280x720 screenshot) and one question whose answer the game knows exactly. "
              "The score of a screen is how often the model reads it right. Haiku = careless newcomer, Sonnet = careful newcomer, "
              "Opus = rerun of Sonnet's misses (is it the screen or the model?). Images were sent as JPEG q90. "
              "Questions are built from the game-move listing and the game state (`tools/quiz/capture_quiz_runner.gd`); the model sees the image only.", ""]
    lines += ["## Totals", "", "| model | right | cost (batch, actual) | failed requests |", "|---|---|---|---|"]
    for m in models:
        asked = [i for i in items if (m, i["id"]) in res]
        right = sum(1 for i in asked if ok(m, i["id"]))
        lines.append(f"| {m} | {pct(right, len(asked))} | ${cost.get(m, 0):.2f} | {failed.get(m, 0)} |")
    lines += [f"| total | | ${sum(cost.values()):.2f} | |", ""]

    main_models = [m for m in models if m != "opus"]
    lines += ["## Score per screen", "", "| screen | items | " + " | ".join(main_models) + " |", "|---|---|" + "---|" * len(main_models)]
    screens = sorted({i["screen"] for i in items})
    for s in screens:
        its = [i for i in items if i["screen"] == s]
        cells = [pct(sum(1 for i in its if ok(m, i["id"])), len([i for i in its if (m, i["id"]) in res])) for m in main_models]
        lines.append(f"| {s} | {len(its)} | " + " | ".join(cells) + " |")
    lines.append("")

    lines += ["## Score per question", "", "| question | screen | items | " + " | ".join(main_models) + " |", "|---|---|---|" + "---|" * len(main_models)]
    qids = sorted({(i["screen"], _qkey(i)) for i in items})
    for screen, key in qids:
        its = [i for i in items if i["screen"] == screen and _qkey(i) == key]
        cells = [pct(sum(1 for i in its if ok(m, i["id"])), len([i for i in its if (m, i["id"]) in res])) for m in main_models]
        lines.append(f"| {key} | {screen} | {len(its)} | " + " | ".join(cells) + " |")
    lines.append("")

    if "opus" in models:
        sw = [i for i in items if ok("sonnet", i["id"]) is False and ("opus", i["id"]) in res]
        fixed = [i for i in sw if ok("opus", i["id"])]
        still = [i for i in sw if not ok("opus", i["id"])]
        lines += ["## Screen or model?", "",
                  f"Sonnet missed {len([i for i in items if ok('sonnet', i['id']) is False])} items; Opus was asked {len(sw)} of them. "
                  f"Opus got {len(fixed)} right (a stronger reader finds it: model-limited) and {len(still)} wrong (the screen does not give the answer "
                  "to a careful reader either: screen-limited).", ""]
        if still:
            lines += ["Screen-limited (Sonnet and Opus both wrong): " + ", ".join(f"`{i['id']}`" for i in still), ""]

    def score(i: dict) -> tuple[float, str]:
        vals = [ok(m, i["id"]) for m in models]
        vals = [v for v in vals if v is not None]
        return (sum(1 for v in vals if v) / len(vals) if vals else 1.0, i["id"])

    ranked = sorted(items, key=score)
    wrongs = [i for i in ranked if score(i)[0] < 1.0]
    lines += ["## The 10 worst items", ""]
    for i in wrongs[:10]:
        lines += _item_block(i, res, models)
    lines += ["## Least readable screen elements (ranked by items missed, then by models that missed)", "",
              "| rank | element (screen / question) | items missed | miss rate over models x items |", "|---|---|---|---|"]
    agg: dict[tuple[str, str], list[int]] = defaultdict(lambda: [0, 0, 0])
    for i in items:
        a = agg[(i["screen"], _qkey(i))]
        a[2] += 1
        for m in models:
            v = ok(m, i["id"])
            if v is not None:
                a[1] += 1
                a[0] += 0 if v else 1
    order = sorted(agg.items(), key=lambda kv: (-kv[1][0] / max(kv[1][1], 1), -kv[1][0], kv[0]))
    for n, ((screen, key), (miss, tot, nit)) in enumerate(order, 1):
        lines.append(f"| {n} | {screen} / {key} | {nit} items | {miss}/{tot} ({100 * miss // max(tot, 1)}%) |")
    lines.append("")
    lines += ["## All wrong answers, with what on screen told the model", ""]
    for i in wrongs:
        lines += _item_block(i, res, models)
    if args.skipped and Path(args.skipped).exists():
        sk = json.loads(Path(args.skipped).read_text(encoding="utf-8"))
        kinds = defaultdict(int)
        for s in sk:
            m = re.match(r"seed \d+: (?:\S+ )?(\w+):", s)
            kinds[m.group(1) if m else s] += 1
        lines += ["## Questions skipped (no exact truth, or no distractor)", "", f"{len(sk)} skips; by kind:", ""]
        for k, n in sorted(kinds.items()):
            lines.append(f"- {k}: {n}")
        lines.append("")
    Path(args.report).parent.mkdir(parents=True, exist_ok=True) if args.report else None
    text = "\n".join(lines) + "\n"
    if args.report:
        Path(args.report).write_text(text, encoding="utf-8", newline="\n")
        print(f"grade: wrote {args.report}")
    else:
        print(text)
    if args.sheet:
        n = contact_sheet(items, items_path.parent, Path(args.sheet))
        print(f"grade: contact sheet of {n} screenshots -> {args.sheet}")
    return 0


def _qkey(i: dict) -> str:
    """The question kind without the fight/turn tag: fight_f1_t2_end_hp -> end_hp."""
    k = i["qid"]
    if i["screen"] == "fight":
        parts = k.split("_", 3)  # fight f1 t2 rest
        return parts[3] if len(parts) == 4 else k
    return k


def _item_block(i: dict, res: dict, models: list[str]) -> list[str]:
    out = [f"### `{i['id']}` ({i['screen']}, image `{i['image']}`)", "", f"Q: {i['question']}", ""]
    if i["kind"] == "choice":
        out.append("Options: " + "; ".join(f"{o['letter']}) {o['text']}" for o in i["options"]))
        out.append("")
    out.append(f"Truth: {q.truth_text(i)} (from {i['truth_source']})")
    out.append("")
    for m in models:
        r = res.get((m, i["id"]))
        if r is None:
            continue
        mark = "right" if q.grade(i, r["reply"]) else "WRONG"
        told = str(r["reply"].get("what_on_screen_told_you", "")).replace("\n", " ")
        out.append(f"- {m} ({mark}): {q.answer_text(i, r['reply'])}; confidence {r['reply'].get('confidence', '?')}; told it: \"{told}\"")
    out.append("")
    return out


if __name__ == "__main__":
    sys.exit(main())
