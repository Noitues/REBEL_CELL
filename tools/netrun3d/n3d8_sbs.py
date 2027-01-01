"""N3D spike 8: spikes 6, 7 and 8 side by side (the interiors' finish) on seeds 6, 7 and 11 (n3d8_sbs.jpg).

    python tools/netrun3d/n3d8_sbs.py D:/rc_tmp/critic/netrun_3d

One row per pose, one column per spike. Written as a file on purpose: never run Python from stdin on this machine.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

TILE = (960, 540)
SPIKES = (6, 7, 8)
POSES = [
    ("", "s6", "02_mid_run_hover", "seed 6: overview hover"),
    ("", "s6", "03_close_hover", "seed 6: close hover"),
    ("s7/", "s7", "02_mid_run_hover", "seed 7: overview hover"),
    ("s7/", "s7", "03_close_hover", "seed 7: close hover"),
    ("s11/", "s11", "01_mid_run", "seed 11: overview"),
]


def main() -> None:
    root = Path(sys.argv[1])
    sheet = Image.new("RGB", (TILE[0] * len(SPIKES), TILE[1] * len(POSES)), (12, 12, 16))
    draw = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("arial.ttf", 24)
    except OSError:
        font = ImageFont.load_default()
    for row, (sub, seed, shot, what) in enumerate(POSES):
        for col, sp in enumerate(SPIKES):
            path = root / f"spike{sp}/{sub}n3d{sp}_{seed}_{shot}.png"
            if not path.exists():
                continue
            im = Image.open(path).convert("RGB").resize(TILE, Image.LANCZOS)
            x, y = col * TILE[0], row * TILE[1]
            sheet.paste(im, (x, y))
            label = f"spike {sp}, {what}"
            draw.rectangle([x, y + TILE[1] - 38, x + 14 + len(label) * 13, y + TILE[1]], fill=(0, 0, 0))
            draw.text((x + 8, y + TILE[1] - 33), label, fill=(240, 240, 240), font=font)
    out = root / "spike8/n3d8_sbs.jpg"
    sheet.save(out, quality=88)
    print("wrote", out)


if __name__ == "__main__":
    main()
