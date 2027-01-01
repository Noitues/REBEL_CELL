"""N3D spike 5: the 25 % thumbnail check for rooms at overview.

    python tools/netrun3d/n3d5_thumb.py <shot.png> <rooms_<tag>_<state>.json> [--min 8]

Scales the shot to 25 %, reads each room's value pattern (mean luminance on a 3 x 3 grid inside its rect, from the
capture's --dump room rects) and lists every adjacent pair (left / right, above / below) whose patterns are closer than
--min (mean absolute difference, 0..255). Writes <shot>_thumb25.png with each room's grid drawn on it. Exit 1 if any
pair is too close. Written as a file on purpose: never run Python from stdin on this machine.
"""
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageStat

K = 0.25


def grid(lum: Image.Image, r: dict) -> list:
    x, y, w, h = r["x"] * K, r["y"] * K, r["w"] * K, r["h"] * K
    out = []
    for j in range(3):
        for i in range(3):
            box = (int(x + w * i / 3), int(y + h * j / 3), max(int(x + w * (i + 1) / 3), int(x + w * i / 3) + 1),
                   max(int(y + h * (j + 1) / 3), int(y + h * j / 3) + 1))
            c = lum.crop(box)
            out.append(ImageStat.Stat(c).mean[0])
    return out


def adjacent(a: dict, b: dict) -> bool:
    ax1, ay1 = a["x"] + a["w"], a["y"] + a["h"]
    bx1, by1 = b["x"] + b["w"], b["y"] + b["h"]
    gap_x = max(b["x"] - ax1, a["x"] - bx1)
    gap_y = max(b["y"] - ay1, a["y"] - by1)
    over_y = min(ay1, by1) - max(a["y"], b["y"])
    over_x = min(ax1, bx1) - max(a["x"], b["x"])
    side = 0 <= gap_x < 0.5 * min(a["w"], b["w"]) and over_y > 0.5 * min(a["h"], b["h"])
    stack = 0 <= gap_y < 0.5 * min(a["h"], b["h"]) and over_x > 0.5 * min(a["w"], b["w"])
    return side or stack


def main() -> int:
    shot, rooms_path = Path(sys.argv[1]), Path(sys.argv[2])
    lim = float(sys.argv[sys.argv.index("--min") + 1]) if "--min" in sys.argv else 8.0
    im = Image.open(shot).convert("RGB")
    th = im.resize((int(im.width * K), int(im.height * K)), Image.LANCZOS)
    lum = th.convert("L")
    rooms = [r for r in json.loads(rooms_path.read_text()) if r["w"] > 4 and r["h"] > 4
             and r["x"] >= 0 and r["y"] >= 0 and r["x"] + r["w"] <= im.width and r["y"] + r["h"] <= im.height]
    g = {r["id"]: grid(lum, r) for r in rooms}
    bad = []
    pairs = 0
    for i, a in enumerate(rooms):
        for b in rooms[i + 1:]:
            if adjacent(a, b):
                pairs += 1
                d = sum(abs(p - q) for p, q in zip(g[a["id"]], g[b["id"]])) / 9.0
                if d < lim:
                    bad.append((a["id"], b["id"], round(d, 1)))
    dr = ImageDraw.Draw(th)
    for r in rooms:
        x, y, w, h = r["x"] * K, r["y"] * K, r["w"] * K, r["h"] * K
        dr.rectangle([x, y, x + w, y + h], outline=(255, 255, 255))
    for a, b, _d in bad:
        for r in rooms:
            if r["id"] in (a, b):
                x, y, w, h = r["x"] * K, r["y"] * K, r["w"] * K, r["h"] * K
                dr.rectangle([x, y, x + w, y + h], outline=(255, 40, 40), width=2)
    out = shot.with_name(shot.stem + "_thumb25.png")
    th.save(out)
    print("rooms %d, adjacent pairs %d, too close %d (min %.1f): %s" % (len(rooms), pairs, len(bad), lim, bad))
    print("wrote", out)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
