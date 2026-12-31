"""FWB19: composes the end-stamp comparison sheet from the capture frames (fw_end_stamp_capture) and the art previews.
Rows: VICTORY mine / art, DEFEAT mine / art (0, .32, .64, 1.0 s), then DEFEAT red (.64, 1.0). Usage:
  python tools/fw_lab/fw_end_stamp_sheet.py <capture dir> <out sheet.png> [art gif dir]"""
import os
import sys
from PIL import Image, ImageDraw

CROP = (360, 18, 1560, 918)   # the art preview's crop of the 1920x1080 frame
TILE = (600, 450)


def mine(d, name):
    im = Image.open(os.path.join(d, name + ".png")).convert("RGB")
    k = im.size[0] / 1920.0
    box = tuple(int(round(v * k)) for v in CROP)
    return im.crop(box).resize(TILE, Image.LANCZOS)


def art(gif, k):
    """The gif frame showing at k/25 s (identical frames are merged, so walk the durations)."""
    g = Image.open(gif)
    at = 0
    for i in range(g.n_frames):
        g.seek(i)
        at += g.info.get("duration", 40)
        if at > k * 40:
            break
    return g.convert("RGB").resize(TILE, Image.LANCZOS)


def label(im, text):
    ImageDraw.Draw(im).text((6, 4), text, fill=(255, 255, 255))
    return im


def main():
    d, out = sys.argv[1], sys.argv[2]
    gd = sys.argv[3] if len(sys.argv) > 3 else "D:/rc_tmp/critic/nf5"
    times = [(0, 0), (32, 8), (64, 16), (100, 25)]   # (capture ms/10, art gif frame at 25 fps)
    rows = []
    for word in ("VICTORY", "DEFEAT"):
        gif = os.path.join(gd, "end_stamp_%s.gif" % word.lower())
        rows.append([label(mine(d, "end_%s_%03d" % (word, c)), "GODOT %s t=%.2f" % (word, c / 100.0)) for c, _ in times])
        rows.append([label(art(gif, k), "ART %s t=%.2f" % (word, k / 25.0)) for _, k in times])
    rows.append([label(mine(d, "end_DEFEAT_red_064"), "GODOT DEFEAT red t=0.64"), label(mine(d, "end_DEFEAT_red_100"), "GODOT DEFEAT red t=1.0")])
    sheet = Image.new("RGB", (TILE[0] * 4, TILE[1] * len(rows)), (10, 12, 16))
    for r, row in enumerate(rows):
        for c, im in enumerate(row):
            sheet.paste(im, (c * TILE[0], r * TILE[1]))
    sheet.save(out)
    print("wrote", out, sheet.size)


main()
