"""PHB1 sheet: the HUD notebook dock on each screen, the three ARCHIVE sections, the cover-open effect and a right-click look-up.

Usage: python tools/b_capture/phb1_sheet.py <cap dir> <out png>
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

COLS = 3
TILE_W = 520
GROUPS = [
    ("dock on every screen", ["dock_map", "dock_hq", "dock_netrun", "dock_fight", "dock_reward_reward", "dock_event",
                              "dock_nreward", "dock_brief", "dock_raid_setup", "dock_raid_playback", "raid_roster_open"]),
    ("ARCHIVE sections (OUR CELL / FILES / INCIDENT REPORTS)", ["archive_cell", "archive_files", "archive_reports"]),
    ("cover-open effect", ["open_0", "open_1", "open_2"]),
    ("right-click look-up: before / after", ["lookup_before", "lookup_after"]),
]


def main(cap: str, out: str) -> None:
    try:
        font = ImageFont.truetype("arial.ttf", 16)
    except OSError:
        font = ImageFont.load_default()
    tiles = []
    for title, names in GROUPS:
        have = [n for n in names if os.path.exists(os.path.join(cap, n + ".png"))]
        tiles.append((title, have))
    th = int(TILE_W * 720 / 1280)
    h = 10
    for title, have in tiles:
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
