"""RQ1: build, price-check, submit and fetch the readability-quiz batches (one Batch API request per item and model).

    python tools/quiz/make_quiz_batch.py --items D:/rc_tmp/rq1/capture/quiz_items.jsonl --models haiku,sonnet --name pass1 --submit --wait
    python tools/quiz/make_quiz_batch.py --items ... --models opus --only-ids D:/rc_tmp/rq1/sonnet_wrong.txt --name opus --spent 1.20 --submit --wait

Writes <work>/<name>.jsonl (the payload), <name>.batch_id and <name>.results.jsonl (as the API returns them). The cost estimate is
printed first; above the cap (default $15, --spent counts earlier passes) nothing is submitted. Key: ANTHROPIC_API_KEY or the Windows
user variable of that name (never printed). The wait polls every 2 minutes, at most 90 minutes.

Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import argparse
import json
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(HERE.parent / "batch"))
import quiz_lib as q  # noqa: E402

POLL_S = 120
WAIT_CAP_S = 90 * 60


def load_items(path: Path) -> list[dict]:
    return [json.loads(l) for l in path.read_text(encoding="utf-8").splitlines() if l.strip()]


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--items", required=True)
    ap.add_argument("--image-dir", default="")
    ap.add_argument("--models", default="haiku,sonnet")
    ap.add_argument("--name", default="pass1")
    ap.add_argument("--work", default="D:/rc_tmp/rq1")
    ap.add_argument("--only-ids", default="", help="a text file of item ids (one per line) to ask")
    ap.add_argument("--spent", type=float, default=0.0, help="dollars already spent by earlier passes")
    ap.add_argument("--cap", type=float, default=q.CAP_USD)
    ap.add_argument("--submit", action="store_true")
    ap.add_argument("--wait", action="store_true")
    ap.add_argument("--fetch", action="store_true", help="wait for and fetch the batch whose id <work>/<name>.batch_id holds")
    a = ap.parse_args()
    if a.fetch:
        import anthropic
        from ingest_drafts import api_key

        client = anthropic.Anthropic(api_key=api_key())
        return wait_and_fetch(client, (Path(a.work) / f"{a.name}.batch_id").read_text(encoding="utf-8").strip(), Path(a.work) / f"{a.name}.results.jsonl")

    items_path = Path(a.items)
    image_dir = Path(a.image_dir) if a.image_dir else items_path.parent
    items = load_items(items_path)
    if a.only_ids:
        want = {l.strip() for l in Path(a.only_ids).read_text(encoding="utf-8").splitlines() if l.strip()}
        items = [i for i in items if i["id"] in want]
    models = [m for m in a.models.split(",") if m]
    est = {m: q.estimate_usd(len(items), m) for m in models}
    print(f"quiz: {len(items)} items x {models}: estimate " + ", ".join(f"{m} ${v:.2f}" for m, v in est.items()))
    total = q.check_cap(est, a.spent, a.cap)
    print(f"quiz: estimate incl. earlier spend ${total:.2f} (cap ${a.cap:.2f})")
    work = Path(a.work)
    work.mkdir(parents=True, exist_ok=True)
    payload = work / f"{a.name}.jsonl"
    with payload.open("w", encoding="utf-8", newline="\n") as fh:
        for m in models:
            for it in items:
                fh.write(json.dumps(q.build_request(it, m, image_dir)) + "\n")
    print(f"quiz: wrote {payload} ({payload.stat().st_size // 1024} KiB)")
    if payload.stat().st_size > 200 * 1024 * 1024:
        raise SystemExit("quiz: payload is above 200 MiB; split it")
    if not a.submit:
        return 0

    import anthropic
    from ingest_drafts import api_key

    client = anthropic.Anthropic(api_key=api_key())
    reqs = [json.loads(l) for l in payload.read_text(encoding="utf-8").splitlines() if l.strip()]
    batch = client.messages.batches.create(requests=reqs)
    (work / f"{a.name}.batch_id").write_text(batch.id, encoding="utf-8")
    print(f"quiz: submitted {batch.id} ({len(reqs)} requests)")
    if not a.wait:
        return 0
    return wait_and_fetch(client, batch.id, work / f"{a.name}.results.jsonl")


def wait_and_fetch(client, batch_id: str, out: Path) -> int:
    """Polls every 2 minutes (at most 90), then writes the results as the API returns them."""
    t0 = time.time()
    while True:
        b = client.messages.batches.retrieve(batch_id)
        if b.processing_status == "ended":
            break
        if time.time() - t0 > WAIT_CAP_S:
            print(f"quiz: still {b.processing_status} after 90 minutes; fetch later with --fetch")
            return 2
        print(f"  {b.processing_status}: {b.request_counts}")
        time.sleep(POLL_S)
    counts: dict[str, int] = {}
    with out.open("w", encoding="utf-8", newline="\n") as fh:
        for r in client.messages.batches.results(batch_id):
            fh.write(r.model_dump_json() + "\n")
            counts[r.result.type] = counts.get(r.result.type, 0) + 1
    print(f"quiz: wrote {out} {counts}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
