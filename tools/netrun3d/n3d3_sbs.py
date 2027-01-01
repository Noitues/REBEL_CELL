"""N3D spike 3: the real game's netrun street, R2c (the 2D kit stage) against spike 3 (the layered 3D stage on the same
composer and HUD): overview hover and close hover, labelled (n3d3_sbs.jpg).

    python tools/netrun3d/n3d3_sbs.py D:/rc_tmp/critic

Written as a file on purpose: never run Python from stdin on this machine.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

TILE = (960, 540)


def main() -> None:
    root = Path(sys.argv[1])
    tiles = [
        (root / "netrun_E/r2c/netrun_e_02_mid_run_hover.png", "R2c 2D kit: overview hover"),
        (root / "netrun_3d/spike3/n3d3_02_mid_run_hover.png", "spike 3 layered 3D: overview hover"),
        (root / "netrun_E/r2c/netrun_e_03_close_hover.png", "R2c 2D kit: close hover"),
        (root / "netrun_3d/spike3/n3d3_03_close_hover.png", "spike 3 layered 3D: close hover"),
    ]
    sheet = Image.new("RGB", (TILE[0] * 2, TILE[1] * 2), (12, 12, 16))
    draw = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("arial.ttf", 24)
    except OSError:
        font = ImageFont.load_default()
    for i, (path, label) in enumerate(tiles):
        im = Image.open(path).convert("RGB").resize(TILE, Image.LANCZOS)
        x, y = (i % 2) * TILE[0], (i // 2) * TILE[1]
        sheet.paste(im, (x, y))
        draw.rectangle([x, y + TILE[1] - 38, x + 14 + len(label) * 13, y + TILE[1]], fill=(0, 0, 0))
        draw.text((x + 8, y + TILE[1] - 33), label, fill=(240, 240, 240), font=font)
    out = root / "netrun_3d/spike3/n3d3_sbs.jpg"
    sheet.save(out, quality=90)
    print("wrote", out)


if __name__ == "__main__":
    main()
