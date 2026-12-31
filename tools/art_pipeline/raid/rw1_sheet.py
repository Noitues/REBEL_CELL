"""RW1 review sheet: the eight C6 weapon glyphs at 1x (shelf 24 px, board 18 px) and 3x beside the six look-alikes,
the status pips on one unit of each type, and the PRISM beam colour default + 2 alternatives.

    python tools/art_pipeline/raid/rw1_sheet.py --out D:/rc_tmp/critic/rw1/rw1_sheet.png
"""
from __future__ import annotations

import argparse
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent.parent.parent
GLYPHS = ROOT / "assets" / "raid" / "glyphs"
ICONS = ROOT / "assets" / "raid" / "icons"
BG = (20, 24, 32)
GLASS = (8, 12, 23)
INK = (12, 10, 22)
TXT = (220, 220, 224)
NEW = ["emp", "wormp", "gauss", "sonic", "cryo", "therm", "tesla", "prism"]
OLD = ["rail", "coil", "pulse", "shock", "flamer", "jammer"]
TYPES = ["fast", "heavy", "special", "flying", "walker", "walker_shield", "rover", "crawler", "swarm", "swarm2", "swarm1"]
STATUSES = ["none", "slowed", "frozen", "burning", "corrupted", "disrupted", "stunned"]
# PRISM beam colours, Palette tokens (kit/palette.gd), none red
BEAMS = [("default: TERMINAL_TEXT #CFF6FF (cool white, the light before the split)", (207, 246, 255)),
         ("alt A: CELL_ACID #D4FF00", (212, 255, 0)),
         ("alt B: NEON_VIOLET #B04DFF", (176, 77, 255))]


def glyph(name: str) -> Image.Image:
    return Image.open(GLYPHS / ("raid_%s.png" % name)).convert("RGBA")


def drawn(name: str, box: int, bg=GLASS) -> Image.Image:
    """Like RaidGlyphs.draw: white fill over a dark outline of max(1, box * 0.075) px, on a square cell."""
    pad = 4
    n = box + pad * 2
    a = glyph(name).split()[3].resize((box, box), Image.LANCZOS)
    full = Image.new("L", (n, n), 0)
    full.paste(a, (pad, pad))
    r = max(1.0, box * 0.075)
    ink = full.filter(ImageFilter.MaxFilter(2 * int(math.ceil(r)) + 1))
    cell = Image.new("RGBA", (n, n), bg + (255,))
    cell.paste(Image.new("RGBA", (n, n), INK + (255,)), (0, 0), ink)
    cell.paste(Image.new("RGBA", (n, n), (255, 255, 255, 255)), (0, 0), full)
    return cell


def icon(corp: str, t: str, st: str) -> Image.Image:
    if t == "rover_hidden":
        return Image.open(ICONS / ("%s_rover_hidden.png" % corp)).convert("RGBA")
    return Image.open(ICONS / ("%s_%s_%s_hp100.png" % (corp, t, st))).convert("RGBA")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    W = 2000
    sheet = Image.new("RGB", (W, 2700), BG)
    d = ImageDraw.Draw(sheet)
    y = 10
    d.text((10, y), "RW1 weapon glyphs: 1x = shelf sticker 24 px and board 18 px (RaidGlyphs look: white over dark outline on glass); 3x = 3 x the 24 px box.  NEW (top row of each block) beside the six look-alikes.", fill=TXT)
    y += 22
    # block A: 1x
    for title, names, mark in (("NEW 1x 24 px | 18 px", NEW, True), ("existing 1x 24 px | 18 px", OLD, False)):
        d.text((10, y), title, fill=(255, 140, 220) if mark else (120, 220, 210))
        x = 220
        for n in names:
            g24, g18 = drawn(n, 24), drawn(n, 18)
            sheet.paste(g24.convert("RGB"), (x, y - 2))
            sheet.paste(g18.convert("RGB"), (x + 36, y + 3))
            d.text((x + 64, y + 6), n, fill=TXT)
            x += 150
        y += 40
    # side by side 1x mixed, as on a shelf: new next to the old
    d.text((10, y), "shelf row, 24 px, mixed", fill=TXT)
    x = 220
    for n in NEW + OLD:
        sheet.paste(drawn(n, 24).convert("RGB"), (x, y - 2))
        x += 40
    y += 44
    # 3x
    for title, names, mark in (("NEW 3x (72 px)", NEW, True), ("existing 3x (72 px)", OLD, False)):
        d.text((10, y), title, fill=(255, 140, 220) if mark else (120, 220, 210))
        x = 200
        for n in names:
            sheet.paste(drawn(n, 72).convert("RGB"), (x, y - 4))
            d.text((x + 24, y + 82), n, fill=TXT)
            x += 150
        y += 110
    y += 10
    # beside, 3x at 96 for the closest look-alikes
    d.text((10, y), "closest pairs 96 px: tesla / coil, emp / jammer, sonic / pulse, gauss / rail, therm / flamer, prism / pulse", fill=TXT)
    y += 20
    x = 10
    for p, q in (("tesla", "coil"), ("emp", "jammer"), ("sonic", "pulse"), ("gauss", "rail"), ("therm", "flamer"), ("prism", "pulse")):
        sheet.paste(drawn(p, 96).convert("RGB"), (x, y))
        sheet.paste(drawn(q, 96).convert("RGB"), (x + 112, y))
        x += 232
    y += 120
    # statuses
    d.text((10, y), "unit statuses (solace, hp 100; the game icon is the 2x bake at half size): none | slowed | frozen | burning | corrupted | disrupted | stunned.  New pips: disrupted (acid, broken arc + spark), stunned (gold, sound ring).", fill=TXT)
    y += 20
    cell = 112
    for t in TYPES:
        x = 10
        d.text((x, y + 40), t, fill=TXT)
        x = 110
        for st in STATUSES:
            im = icon("solace", t, st)
            im = im.resize((int(im.width * 0.8), int(im.height * 0.8)), Image.LANCZOS)
            sheet.paste(Image.new("RGB", (cell, cell), (34, 38, 48)), (x, y))
            sheet.paste(im, (x + (cell - im.width) // 2, y + (cell - im.height) // 2), im)
            x += cell + 4
        y += cell + 4
        if t in ("flying", "crawler"):
            pass
    # 1x strip of the new pips on three types (the game size = half the bake)
    y += 6
    d.text((10, y), "game size (1x) pips, fast / walker / swarm", fill=TXT)
    x = 360
    for t in ("fast", "walker", "swarm"):
        for st in STATUSES:
            im = icon("solace", t, st)
            one = im.resize((im.width // 2, im.height // 2), Image.LANCZOS)
            sheet.paste(Image.new("RGB", (one.width + 4, one.height + 4), (34, 38, 48)), (x, y))
            sheet.paste(one, (x + 2, y + 2), one)
            x += one.width + 8
        x += 16
    y += 90
    # PRISM beams
    d.text((10, y), "PRISM beam colour (open designer question; none red): default + 2 alternatives, on the road", fill=TXT)
    y += 22
    x = 10
    for label, col in BEAMS:
        panel = Image.new("RGBA", (620, 220), (30, 34, 44, 255))
        pd = ImageDraw.Draw(panel)
        pd.rectangle([0, 150, 620, 220], fill=(52, 56, 66, 255))
        c = (230, 110)
        beam = Image.new("RGBA", panel.size, (0, 0, 0, 0))
        bd = ImageDraw.Draw(beam)
        bd.line([(0, 110), (c[0], 110)], fill=col + (255,), width=6)
        for ang in (-24, 0, 24):
            t = math.radians(ang)
            bd.line([(c[0], c[1]), (c[0] + 400 * math.cos(t), c[1] + 400 * math.sin(t))], fill=col + (255,), width=6)
        glow = beam.filter(ImageFilter.GaussianBlur(5))
        panel.alpha_composite(glow)
        panel.alpha_composite(beam)
        g = drawn("prism", 120, bg=(30, 34, 44)).convert("RGBA")
        panel.alpha_composite(g, (c[0] - g.width // 2 - 30, c[1] - g.height // 2))
        sheet.paste(panel.convert("RGB"), (x, y))
        d.text((x + 8, y + 196), label, fill=TXT)
        x += 640
    y += 240
    Path(a.out).parent.mkdir(parents=True, exist_ok=True)
    sheet.crop((0, 0, W, y)).save(a.out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
