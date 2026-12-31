"""RW2 review sheet: POD and ORBIT at 1x (shelf 24, board 18) and 3x beside rail, gauss, emp, prism and the BEACON glyph.

    python tools/art_pipeline/raid/rw2_sheet.py --out D:/rc_tmp/critic/rw2/rw2_sheet.png
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from rw1_sheet import BG, TXT, drawn  # noqa: E402

NEW = ["pod", "orbit"]
OLD = ["rail", "gauss", "emp", "prism", "beacon"]


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    sheet = Image.new("RGB", (1100, 420), BG)
    d = ImageDraw.Draw(sheet)
    d.text((10, 8), "RW2: POD, ORBIT (pink) beside rail, gauss, emp, prism, BEACON. 1x = shelf 24 px and board 18 px; then 3x (72 px).", fill=TXT)
    y = 34
    names = NEW + OLD
    for title, size in (("1x 24 px", 24), ("1x 18 px", 18)):
        d.text((10, y + 4), title, fill=TXT)
        x = 120
        for n in names:
            sheet.paste(drawn(n, size).convert("RGB"), (x, y))
            d.text((x + size + 14, y + 8), n, fill=TXT)
            x += 140
        y += 40
    y += 10
    d.text((10, y + 30), "3x 72 px", fill=TXT)
    x = 120
    for n in names:
        sheet.paste(drawn(n, 72).convert("RGB"), (x, y))
        d.text((x + 20, y + 86), n, fill=(255, 140, 220) if n in NEW else TXT)
        x += 140
    y += 120
    d.text((10, y + 40), "pairs 128 px", fill=TXT)
    x = 120
    for n in names:
        sheet.paste(drawn(n, 128).convert("RGB"), (x, y))
        x += 140 if False else 150
    Path(a.out).parent.mkdir(parents=True, exist_ok=True)
    sheet.crop((0, 0, 1100, y + 150)).save(a.out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
