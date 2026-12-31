"""PSA1 sheet: one row per SEND IT effect kind, 3 frames through its beat (start, middle, late) and the landed frame after it.

Reads <cap>/frames.csv and the frames psa1_capture.gd filmed; a kind seen in a real turn (turn_N) is taken from there, else from
the demo step (labelled DEMO). Usage: python tools/b_capture/psa1_sheet.py <cap dir> <out png>
"""
import csv
import os
import sys

from PIL import Image, ImageDraw, ImageFont

CROP = (390, 40, 890, 540)
SCALE = 0.56
SHARES = (0.12, 0.45, 0.8)
LANDED_AFTER = 3
ORDER = ["attack", "hit", "take_us", "take_corp", "shield", "shatter", "block", "block_tear", "heal", "status", "gain", "health",
         "spin", "flash"]


def main(cap: str, out: str) -> None:
    rows = list(csv.DictReader(open(os.path.join(cap, "frames.csv"), encoding="utf-8")))
    by_step: dict = {}
    for r in rows:
        by_step.setdefault(r["step"], []).append(r)
    found: dict = {}
    for step in sorted(by_step, key=lambda s: (s == "demo", s)):
        frames = by_step[step]
        for idx, r in enumerate(frames):
            for tok in (r["beats"] or "").split():
                kind, tgt, u = tok.split(":")
                key = kind
                if key in found and found[key]["step"] != step:
                    continue
                f = found.setdefault(key, {"step": step, "tgt": tgt, "hits": [], "last": idx})
                if f["tgt"] != tgt or f["step"] != step:
                    continue
                if f["hits"] and idx - f["hits"][-1][0] > 2:
                    continue  # a later beat of the same kind: keep the first
                f["hits"].append((idx, float(u), r["i"]))
                f["last"] = idx
    cw, ch = int((CROP[2] - CROP[0]) * SCALE), int((CROP[3] - CROP[1]) * SCALE)
    kinds = [k for k in ORDER if k in found]
    sheet = Image.new("RGB", (cw * 4 + 10 * 5, (ch + 26) * len(kinds) + 10), (18, 18, 24))
    d = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("arial.ttf", 15)
    except OSError:
        font = ImageFont.load_default()
    for row, k in enumerate(kinds):
        f = found[k]
        frames = by_step[f["step"]]
        picks = []
        for s in SHARES:
            best = min(f["hits"], key=lambda h: abs(h[1] - s))
            picks.append((frames[best[0]]["i"], "u=%.2f" % best[1]))
        li = min(f["last"] + LANDED_AFTER, len(frames) - 1)
        picks.append((frames[li]["i"], "landed"))
        y = 10 + row * (ch + 26)
        tag = "%s  (%s)" % (k.upper(), "DEMO" if f["step"] == "demo" else f["step"])
        for col, (fi, lab) in enumerate(picks):
            p = os.path.join(cap, f["step"], "f_%04d.jpg" % int(fi))
            x = 10 + col * (cw + 10)
            if os.path.exists(p):
                im = Image.open(p).crop(CROP).resize((cw, ch))
                sheet.paste(im, (x, y + 22))
            d.text((x, y + 3), ("%s  %s" % (tag, lab)) if col == 0 else lab, fill=(240, 240, 240), font=font)
    sheet.save(out)
    print("sheet", out, "kinds", ",".join(kinds))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
