"""N3D spike: the side-by-side sheet (n3d_sbs.jpg) of the lit 3D captures beside the E7 close, the 2D r2b close and the HQ.

    python tools/netrun3d/n3d_sbs.py D:/rc_tmp/critic/netrun_3d/spike1

Written as a file on purpose: never run Python from stdin on this machine.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

CRITIC = Path("D:/rc_tmp/critic")
TILE = (960, 540)


def main() -> None:
    out = Path(sys.argv[1])
    tiles = [
        (out / "n3d_wide.png", "N3D wide (lit 3D, Godot)"),
        (out / "n3d_close.png", "N3D close (room 1)"),
        (CRITIC / "alts/netrun_E/alt_E7_close.png", "E7 close (approved 2D alt)"),
        (CRITIC / "netrun_E/r2b/netrun_e_03_close_hover.png", "r2b close (current 2D)"),
        (CRITIC / "ui/hq_b9_ig7/hq_a8_rich.png", "HQ a8 (8.5)"),
    ]
    cols, rows = 3, 2
    sheet = Image.new("RGB", (TILE[0] * cols, TILE[1] * rows), (12, 12, 16))
    draw = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("arial.ttf", 26)
    except OSError:
        font = ImageFont.load_default()
    for i, (path, label) in enumerate(tiles):
        im = Image.open(path).convert("RGB").resize(TILE, Image.LANCZOS)
        x, y = (i % cols) * TILE[0], (i // cols) * TILE[1]
        sheet.paste(im, (x, y))
        draw.rectangle([x, y, x + 12 + len(label) * 14, y + 40], fill=(0, 0, 0))
        draw.text((x + 8, y + 6), label, fill=(240, 240, 240), font=font)
    sheet.save(out / "n3d_sbs.jpg", quality=90)
    print("wrote", out / "n3d_sbs.jpg")


if __name__ == "__main__":
    main()
