"""N3D spike 4: spike 3 against spike 4 on seed 6 (overview hover, close hover), and spike 4 on the next seed (n3d4_sbs.jpg).

    python tools/netrun3d/n3d4_sbs.py D:/rc_tmp/critic/netrun_3d

Written as a file on purpose: never run Python from stdin on this machine.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

TILE = (960, 540)


def main() -> None:
    root = Path(sys.argv[1])
    tiles = [
        (root / "spike3/n3d3_02_mid_run_hover.png", "spike 3, seed 6: overview hover"),
        (root / "spike4/n3d4_s6_02_mid_run_hover.png", "spike 4, seed 6: overview hover"),
        (root / "spike3/n3d3_03_close_hover.png", "spike 3, seed 6: close hover"),
        (root / "spike4/n3d4_s6_03_close_hover.png", "spike 4, seed 6: close hover"),
        (root / "spike4/s7/n3d4_s7_02_mid_run_hover.png", "spike 4, seed 7: overview hover"),
        (root / "spike4/s7/n3d4_s7_03_close_hover.png", "spike 4, seed 7: close hover"),
    ]
    rows = (len(tiles) + 1) // 2
    sheet = Image.new("RGB", (TILE[0] * 2, TILE[1] * rows), (12, 12, 16))
    draw = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("arial.ttf", 24)
    except OSError:
        font = ImageFont.load_default()
    for i, (path, label) in enumerate(tiles):
        if not path.exists():
            continue
        im = Image.open(path).convert("RGB").resize(TILE, Image.LANCZOS)
        x, y = (i % 2) * TILE[0], (i // 2) * TILE[1]
        sheet.paste(im, (x, y))
        draw.rectangle([x, y + TILE[1] - 38, x + 14 + len(label) * 13, y + TILE[1]], fill=(0, 0, 0))
        draw.text((x + 8, y + TILE[1] - 33), label, fill=(240, 240, 240), font=font)
    out = root / "spike4/n3d4_sbs.jpg"
    sheet.save(out, quality=90)
    print("wrote", out)


if __name__ == "__main__":
    main()
