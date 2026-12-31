"""FXW1 sheet: one 4-frame strip per new hook (stop kinds on the wheel, the HUD stickers): start, middle, late and landed.

Reads <cap>/frames.csv and the frames fxw1_capture.gd filmed (demo/ for the wheel hooks, hud_<item>/ for the HUD ones). A board hook's
frames are picked from the demo log (the beat's share u), a HUD hook's from its own step.
Usage: python tools/b_capture/fxw1_sheet.py <cap dir> <out png>
"""
import csv
import os
import sys

from PIL import Image, ImageDraw, ImageFont

BOARD_CROP = (390, 40, 890, 540)
HUD_CROP = (560, 0, 1280, 110)
HUD_CROPS = {"hud_heat": (100, 0, 580, 110)}  # the Heat gauge sits top-left, not with the stat tags
SCALE = 0.56
SHARES = (0.1, 0.3, 0.55)
LANDED_AFTER = 0  # the beat's own last frame: the next beat starts right after it
BOARD = ["seal", "bulwark", "firewall", "tick", "expire", "double"]
HUD = ["hud_credits", "hud_crew", "hud_heat"]


def main(cap: str, out: str) -> None:
    rows = list(csv.DictReader(open(os.path.join(cap, "frames.csv"), encoding="utf-8")))
    by_step: dict = {}
    for r in rows:
        by_step.setdefault(r["step"], []).append(r)
    found: dict = {}
    for step, frames in by_step.items():
        for idx, r in enumerate(frames):
            for tok in (r["beats"] or "").split():
                kind, tgt, u = tok.split(":")
                f = found.setdefault(kind, {"step": step, "hits": [], "last": idx})
                if f["hits"] and idx - f["hits"][-1][0] > 2:
                    continue
                f["hits"].append((idx, float(u), r["i"]))
                f["last"] = idx
    cw = int((BOARD_CROP[2] - BOARD_CROP[0]) * SCALE)
    kinds = [k for k in BOARD + HUD if k in found]
    heights = {k: int((HUD_CROPS.get(k, HUD_CROP)[3] - HUD_CROPS.get(k, HUD_CROP)[1]) * cw / (HUD_CROPS.get(k, HUD_CROP)[2] - HUD_CROPS.get(k, HUD_CROP)[0])) if k in HUD else int((BOARD_CROP[3] - BOARD_CROP[1]) * SCALE) for k in kinds}
    sheet = Image.new("RGB", (cw * 4 + 10 * 5, sum(heights[k] + 26 for k in kinds) + 10), (18, 18, 24))
    d = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("arial.ttf", 15)
    except OSError:
        font = ImageFont.load_default()
    y = 10
    for k in kinds:
        f = found[k]
        frames = by_step[f["step"]]
        picks = []
        for s in SHARES:
            best = min(f["hits"], key=lambda h: abs(h[1] - s))
            picks.append((frames[best[0]]["i"], "u=%.2f" % best[1]))
        li = min(f["last"] + LANDED_AFTER, len(frames) - 1)
        picks.append((frames[li]["i"], "landed"))
        crop = HUD_CROPS.get(k, HUD_CROP) if k in HUD else BOARD_CROP
        for col, (fi, lab) in enumerate(picks):
            p = os.path.join(cap, f["step"], "f_%04d.jpg" % int(fi))
            x = 10 + col * (cw + 10)
            if os.path.exists(p):
                sheet.paste(Image.open(p).crop(crop).resize((cw, heights[k])), (x, y + 22))
            d.text((x, y + 3), ("%s  %s" % (k.upper(), lab)) if col == 0 else lab, fill=(240, 240, 240), font=font)
        y += heights[k] + 26
    sheet.save(out)
    print("sheet", out, "kinds", ",".join(kinds))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
