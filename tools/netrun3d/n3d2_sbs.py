"""N3D spike 2: spike 1 against spike 2 (n3d2_sbs.jpg): wide and close of each, labelled.

    python tools/netrun3d/n3d2_sbs.py D:/rc_tmp/critic/netrun_3d

Written as a file on purpose: never run Python from stdin on this machine.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

TILE = (960, 540)


def main() -> None:
    root = Path(sys.argv[1])
    tiles = [
        (root / "spike1/n3d_wide.png", "spike 1 wide"),
        (root / "spike2/n3d2_wide.png", "spike 2 wide (layers + pencil + stickers)"),
        (root / "spike1/n3d_close.png", "spike 1 close"),
        (root / "spike2/n3d2_close.png", "spike 2 close"),
    ]
    sheet = Image.new("RGB", (TILE[0] * 2, TILE[1] * 2), (12, 12, 16))
    draw = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("arial.ttf", 26)
    except OSError:
        font = ImageFont.load_default()
    for i, (path, label) in enumerate(tiles):
        im = Image.open(path).convert("RGB").resize(TILE, Image.LANCZOS)
        x, y = (i % 2) * TILE[0], (i // 2) * TILE[1]
        sheet.paste(im, (x, y))
        draw.rectangle([x, y, x + 12 + len(label) * 14, y + 40], fill=(0, 0, 0))
        draw.text((x + 8, y + 6), label, fill=(240, 240, 240), font=font)
    out = root / "spike2/n3d2_sbs.jpg"
    sheet.save(out, quality=90)
    print("wrote", out)


if __name__ == "__main__":
    main()
