"""PCW1 sheet: the /root doctrine wheel (stickers, LEAK combo, a cracked wedge + REPAIR aimed at it), the milestone pick, a BENCH
talent on the ROSTER spread, the ARCHIVE OUR CELL cell-wide section.

Usage: python tools/b_capture/pcw1_sheet.py <cap dir> <out png>
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

COLS = 2
TILE_W = 760
GROUPS = [
    ("HQ /root: doctrine stickers, LEAK combo (GHOST + OPEN SOURCE), cracked wedges grayed, REPAIR aimed at a picked wedge",
     ["hq_doctrine"]),
    ("milestone pick (tier 1 cleared): three doctrine stickers under the wheel", ["hq_pick"]),
    ("ROSTER: a benched operative's BENCH talent / ARCHIVE OUR CELL: the cell-wide doctrine wheel and bench talents",
     ["roster_bench", "archive_cell"]),
]


def main(cap: str, out: str) -> None:
    try:
        font = ImageFont.truetype("arial.ttf", 16)
    except OSError:
        font = ImageFont.load_default()
    th = int(TILE_W * 720 / 1280)
    tiles = [(t, [n for n in ns if os.path.exists(os.path.join(cap, n + ".png"))]) for t, ns in GROUPS]
    h = 10
    for _, have in tiles:
        h += 26 + ((len(have) + COLS - 1) // COLS) * (th + 24)
    sheet = Image.new("RGB", (COLS * (TILE_W + 10) + 10, h), (18, 18, 24))
    d = ImageDraw.Draw(sheet)
    y = 10
    for title, have in tiles:
        d.text((10, y), title, fill=(255, 226, 0), font=font)
        y += 26
        for i, n in enumerate(have):
            im = Image.open(os.path.join(cap, n + ".png")).convert("RGB").resize((TILE_W, th))
            x = 10 + (i % COLS) * (TILE_W + 10)
            yy = y + (i // COLS) * (th + 24)
            sheet.paste(im, (x, yy))
            d.text((x, yy + th + 3), n, fill=(200, 200, 210), font=font)
        y += ((len(have) + COLS - 1) // COLS) * (th + 24)
    sheet.save(out)
    print("sheet", out, sheet.size)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
