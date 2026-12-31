"""RU1 review sheet: the new raid unit icons at 1x and 3x beside the existing four, every state variant.

    python tools/art_pipeline/raid/ru1_sheet.py --out D:/rc_tmp/critic/ru1/ru1_sheet.png
"""
from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image, ImageDraw

ICONS = Path(__file__).resolve().parent.parent.parent.parent / "assets" / "raid" / "icons"
BG = (20, 24, 32, 255)
ROWS = [
    ("existing", ["fast", "heavy", "special", "flying"]),
    ("walker shield down / up", ["walker", "walker_shield"]),
    ("rover revealed / hidden", ["rover", "rover_hidden"]),
    ("crawler", ["crawler"]),
    ("swarm 3 / 2 / 1", ["swarm", "swarm2", "swarm1"]),
]


def load(t: str, hp: int = 100, st: str = "none", up: bool = False) -> Image.Image:
    if t == "rover_hidden":
        return Image.open(ICONS / "solace_rover_hidden.png").convert("RGBA")
    n = "solace_%s_up_hp100.png" % t if up else "solace_%s_%s_hp%03d.png" % (t, st, hp)
    return Image.open(ICONS / n).convert("RGBA")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    cell = 150
    # 1x = the game's icon (the 2x bake shown at 70 px = half); 3x = the bake at 1.5x
    cols = 11
    H = 3000
    sheet = Image.new("RGBA", (cols * cell + 20, H), BG)
    d = ImageDraw.Draw(sheet)
    y = 10
    for title, types in ROWS:
        d.text((10, y), title, fill=(220, 220, 220, 255))
        y += 16
        x = 10
        for t in types:
            variants = [(100, "none", False), (75, "none", False), (50, "none", False), (25, "none", False), (0, "none", False),
                        (100, "slowed", False), (100, "frozen", False), (100, "none", True)]
            if t == "rover_hidden":
                variants = [(100, "none", False)]
            for hp, st, up in variants:
                im = load(t, hp, st, up)
                sheet.alpha_composite(im, (x + (cell - im.width) // 2, y + (cell - im.height) // 2))
                x += cell
                if x > sheet.width - cell:
                    x, y = 10, y + cell
            x += 10
        y += cell + 4
    # scale strip: 1x (70 px) and 3x (210 px) of each new type
    d.text((10, y), "1x (game size) and 3x", fill=(220, 220, 220, 255))
    y += 16
    x = 10
    for t in ["fast", "heavy", "special", "flying", "walker", "walker_shield", "rover", "rover_hidden", "crawler", "swarm", "swarm2", "swarm1"]:
        im = load(t)
        one = im.resize((im.width // 2, im.height // 2), Image.LANCZOS)
        sheet.alpha_composite(one, (x, y))
        x += one.width + 6
    y += 80
    x = 10
    for t in ["walker", "walker_shield", "rover", "rover_hidden", "crawler", "swarm", "swarm2", "swarm1"]:
        im = load(t)
        three = im.resize((int(im.width * 1.5), int(im.height * 1.5)), Image.LANCZOS)
        if x + three.width > sheet.width:
            x, y = 10, y + three.height
        sheet.alpha_composite(three, (x, y))
        x += three.width
    Path(a.out).parent.mkdir(parents=True, exist_ok=True)
    sheet.crop((0, 0, sheet.width, y + 240)).convert("RGB").save(a.out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
