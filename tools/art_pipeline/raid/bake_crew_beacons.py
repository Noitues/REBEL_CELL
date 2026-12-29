"""First version of the beacons of the raid's four classes (GUNNER, SAPPER, HACKER, FIXER; roadmap L13).

The light cone and its idle loop are the approved concept's own (the strips `bake_beacons.py` baked): each class takes over the
cone of the class whose colour it wears. Only the emblem above it is new: the line sign the crew list shows for the class
(`RaidBoardGlyphs.crew_lines`, the same points), lit and bobbing as the old one did.

    python tools/art_pipeline/raid/bake_crew_beacons.py      # writes assets/raid/beacons/<class>.png
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

DIR = Path(__file__).resolve().parents[3] / "assets" / "raid" / "beacons"
W, H, FRAMES = 220, 260, 16
# new class: (the strip whose cone it takes, its colour)
TAKES = {
    "gunner": ("breaker", (255, 84, 200)), "sapper": ("wrecker", (255, 150, 60)),
    "hacker": ("ghost", (96, 226, 255)), "fixer": ("rigger", (110, 255, 110)),
}
# The old emblem reached into the back half of the cone's ring: above this row the ring is drawn anew (centre, half axes).
CUT = 105
RING = (110, 105, 32.5, 10.5)
MID, R, BOB = (110, 62), 25, 2.5
S = 4


def ring(cx, cy, r, a0, a1, n):
    return [(cx + r * math.cos(a0 + (a1 - a0) * i / n), cy + r * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]


def lines(cls):
    if cls == "gunner":
        return [ring(0, 0, 0.62, 0, math.tau, 40)] + [[(0.3 * math.cos(a), 0.3 * math.sin(a)), (math.cos(a), math.sin(a))] for a in (0, math.pi / 2, math.pi, math.pi * 1.5)]
    if cls == "sapper":
        return [[(-0.75, -0.8), (0.55, -0.8), (0.95, -0.45), (0.55, -0.28), (-0.75, -0.28), (-0.75, -0.8)], [(-0.16, -0.28), (-0.16, 0.95), (0.16, 0.95), (0.16, -0.28)]]
    if cls == "hacker":
        return [[(-0.8, -0.65), (-0.05, 0.0), (-0.8, 0.65)], [(0.15, 0.65), (0.9, 0.65)]]
    jaw = ring(0, -0.45, 0.5, -math.pi / 2 + 0.55, -math.pi / 2 + math.tau - 0.55, 24)
    return [[(0.16, -0.5)] + jaw + [(-0.16, -0.5)], [(-0.14, 0.05), (-0.14, 0.95), (0.14, 0.95), (0.14, 0.05)]]


def emblem(cls, color, frame):
    dy = BOB * math.sin(math.tau * frame / FRAMES)
    mask = Image.new("L", (W * S, H * S), 0)
    d = ImageDraw.Draw(mask)
    for line in lines(cls):
        d.line([((MID[0] + x * R) * S, (MID[1] + dy + y * R) * S) for x, y in line], fill=255, width=5 * S, joint="curve")
    cx, cy, rx, ry = RING
    d.line([((cx + rx * math.cos(a)) * S, (cy + ry * math.sin(a)) * S) for a in (math.pi + math.pi * i / 40 for i in range(41))], fill=235, width=int(2.4 * S), joint="curve")
    mask = mask.resize((W, H), Image.LANCZOS)
    glow = mask.filter(ImageFilter.GaussianBlur(5)).point(lambda v: min(255, int(v * 1.1)))
    core = mask.filter(ImageFilter.MinFilter(3))
    out = Image.new("RGBA", (W, H), color + (0,))
    out.putalpha(ImageChops.lighter(glow, mask))
    white = Image.new("RGBA", (W, H), tuple(int(c + (255 - c) * 0.6) for c in color) + (0,))
    white.putalpha(core)
    return Image.alpha_composite(out, white)


def main():
    for cls, (cone, color) in TAKES.items():
        strip = Image.open(DIR / f"{cone}.png").convert("RGBA")
        out = Image.new("RGBA", strip.size)
        for f in range(FRAMES):
            cell = strip.crop((W * f, 0, W * (f + 1), H))
            cell.paste((0, 0, 0, 0), (0, 0, W, CUT))
            out.paste(Image.alpha_composite(emblem(cls, color, f), cell), (W * f, 0))
        out.save(DIR / f"{cls}.png", optimize=True)
        print(cls, out.size)


if __name__ == "__main__":
    main()
