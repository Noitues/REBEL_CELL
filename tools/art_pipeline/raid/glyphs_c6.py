"""RW1: the eight C6 raid weapon glyphs (EMP, WORMP, GAUSS, SONIC, CRYO, THERM, TESLA, PRISM).

Same grammar as the art-pass `glyphs_hq.py` (raid_v3 raid_icons.py, bible 3.5): one flat white silhouette on a 512 grid,
few dark cut-outs, strokes >= 36/512 and cut-outs >= 24/512, the dark rounded outline is added at draw time by RaidGlyphs.
Saved 256 px, white on transparent (alpha = coverage), the full canvas. Machines only, no words, no people.

    python tools/art_pipeline/raid/glyphs_c6.py            # writes assets/raid/glyphs/raid_<id>.png + manifest entries
"""
from __future__ import annotations

import json
import math
from pathlib import Path

from PIL import Image, ImageDraw

S = 512
ROOT = Path(__file__).resolve().parent.parent.parent.parent
OUT = ROOT / "assets" / "raid" / "glyphs"

IDS = {
    "EMP": "Arc Disruptor: dish on a tripod, crackling arcs",
    "WORMP": "Worm Projector: bulky projector, glowing port, cable",
    "GAUSS": "Gauss Railgun: twin rails between two capacitor banks",
    "SONIC": "Sonic Resonator: ring of speaker cones on a pole",
    "CRYO": "Cryo Projector: coolant tank, wide nozzle, frost cut",
    "THERM": "Thermite Trap: flat plate, powder canister, spark",
    "TESLA": "Tesla Coil: ribbed spire ringed with arcs",
    "PRISM": "Prism Laser: prism on a gimbal splitting a beam",
}


def fname(i: str) -> str:
    return "raid_" + i.lower()


def layer():
    m = Image.new("L", (S, S), 0)
    return m, ImageDraw.Draw(m)


def bar(d, a, b, w, fill=255):
    (x0, y0), (x1, y1) = a, b
    dx, dy = x1 - x0, y1 - y0
    n = math.hypot(dx, dy) or 1
    px, py = -dy / n * w / 2, dx / n * w / 2
    d.polygon([(x0 + px, y0 + py), (x1 + px, y1 + py), (x1 - px, y1 - py), (x0 - px, y0 - py)], fill=fill)


def disc(d, c, r, fill=255):
    d.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill=fill)


def ring(d, c, ro, ri):
    disc(d, c, ro)
    disc(d, c, ri, 0)


def arcband(d, c, r, w, a0, a1):
    d.arc([c[0] - r, c[1] - r, c[0] + r, c[1] + r], a0, a1, fill=255, width=w)


def bolt(d, x, y, s=1.0, flip=1):
    pts = [(0, 0), (-46, 80), (-6, 76), (-40, 170), (48, 60), (6, 64), (40, 0)]
    d.polygon([(x + flip * px * s, y + py * s) for px, py in pts], fill=255)


def draw(i: str) -> Image.Image:
    m, d = layer()
    if i == "EMP":
        # bowl dish, emitter prong with a ball, splayed tripod, a bolt either side
        d.pieslice([86, 120, 426, 360], 0, 180, fill=255)
        d.rectangle([232, 100, 280, 200], fill=255)
        disc(d, (256, 94), 46)
        disc(d, (256, 94), 18, 0)
        bar(d, (256, 330), (110, 486), 40)
        bar(d, (256, 330), (402, 486), 40)
        bar(d, (256, 330), (256, 486), 40)
        bolt(d, 80, 20, 0.8, 1)
        bolt(d, 432, 20, 0.8, -1)
        d.rectangle([160, 200, 352, 224], fill=0)        # dish seam
    elif i == "WORMP":
        d.rounded_rectangle([150, 130, 430, 330], radius=34, fill=255)         # bulky body
        d.polygon([(420, 170), (500, 120), (500, 340), (420, 290)], fill=255)  # flared emitter
        disc(d, (330, 230), 58, 0)
        disc(d, (330, 230), 30)                                                # glowing port
        d.rectangle([180, 160, 214, 300], fill=0)                              # vent slot
        for k in range(26):                                                    # the worm: a fat cable along a sine
            t = k / 25
            disc(d, (150 - 120 * t, 250 + 210 * t + 38 * math.sin(t * 5.2 * math.pi)), 24)
        d.rectangle([240, 330, 330, 450], fill=255)                            # foot
    elif i == "GAUSS":
        d.polygon([(16, 214), (420, 214), (496, 256), (420, 298), (16, 298)], fill=255)    # barrel, pointed
        d.rectangle([60, 244, 400, 268], fill=0)                                           # rail gap (twin rails)
        for x in (110, 290):                                                               # capacitor banks
            d.rounded_rectangle([x, 96, x + 100, 416], radius=22, fill=255)
            d.rectangle([x + 32, 140, x + 68, 196], fill=0)
            d.rectangle([x + 32, 316, x + 68, 372], fill=0)
        d.rectangle([60, 440, 440, 484], fill=255)                                         # base rail
    elif i == "SONIC":
        d.rectangle([60, 40, 104, 470], fill=255)                                          # pole
        d.polygon([(10, 486), (154, 486), (130, 440), (34, 440)], fill=255)               # base
        for cy in (100, 240, 380):                                                         # stacked speaker horns
            d.rectangle([100, cy - 22, 190, cy + 22], fill=255)                            # throat
            d.polygon([(180, cy - 26), (490, cy - 56), (490, cy + 56), (180, cy + 26)], fill=255)   # bell
            d.rectangle([420, cy - 28, 452, cy + 28], fill=0)                              # mouth slot
    elif i == "CRYO":
        d.rounded_rectangle([30, 160, 270, 410], radius=60, fill=255)                       # frosted tank
        for a in (0, 60, 120):                                                              # snowflake cut-out
            t = math.radians(a)
            bar(d, (150 - 76 * math.cos(t), 285 - 76 * math.sin(t)), (150 + 76 * math.cos(t), 285 + 76 * math.sin(t)), 28, fill=0)
        d.rectangle([128, 110, 172, 168], fill=255)                                         # valve stem
        d.rounded_rectangle([92, 80, 208, 120], radius=14, fill=255)                        # valve wheel
        d.rectangle([260, 250, 336, 320], fill=255)                                         # neck
        d.polygon([(330, 224), (486, 110), (486, 462), (330, 346)], fill=255)               # wide nozzle
        d.polygon([(380, 252), (440, 212), (440, 360), (380, 320)], fill=0)                 # nozzle mouth
    elif i == "THERM":
        d.rounded_rectangle([20, 396, 492, 462], radius=16, fill=255)                       # flat plate
        for x in (60, 452):
            disc(d, (x, 429), 12, 0)                                                        # rivets
        d.rounded_rectangle([140, 196, 372, 410], radius=28, fill=255)                      # canister
        d.rectangle([140, 270, 372, 316], fill=0)                                           # label band cut
        d.rectangle([180, 160, 332, 206], fill=255)                                         # lid
        d.polygon([(256, 14), (322, 100), (340, 150), (172, 150), (190, 100)], fill=255)  # powder flame
        d.polygon([(256, 96), (290, 150), (222, 150)], fill=0)
    elif i == "TESLA":
        d.polygon([(232, 230), (280, 230), (376, 480), (136, 480)], fill=255)               # spire
        for y in (290, 340, 390, 440):                                                      # ribs
            d.rectangle([120, y, 392, y + 24], fill=0)
        disc(d, (256, 180), 52)
        for r in (100, 168):
            arcband(d, (256, 180), r, 40, 150, 210)
            arcband(d, (256, 180), r, 40, 330, 390)
    elif i == "PRISM":
        c = (270, 256)
        ring(d, c, 200, 164)                                                                # gimbal ring
        d.polygon([(c[0] - 112, c[1] + 100), (c[0] + 112, c[1] + 100), (c[0], c[1] - 104)], fill=255)  # prism
        d.polygon([(c[0] - 54, c[1] + 68), (c[0] + 54, c[1] + 68), (c[0], c[1] - 34)], fill=0)       # glass hollow
        d.rectangle([0, 230, 210, 282], fill=0)                                             # beam in from the left breaks the ring
        bar(d, (0, 256), (180, 256), 36)
        for ang in (-30, 0, 30):                                                            # three beams out
            t = math.radians(ang)
            ln = (500 - c[0]) / math.cos(t)
            p0 = (c[0] + 84 * math.cos(t), c[1] + 84 * math.sin(t))
            p1 = (c[0] + ln * math.cos(t), c[1] + ln * math.sin(t))
            bar(d, p0, p1, 56, fill=0)
            bar(d, p0, p1, 34)
    return m


def save_all(out: Path = OUT) -> None:
    for i in IDS:
        m = draw(i).resize((256, 256), Image.LANCZOS)
        im = Image.new("RGBA", (256, 256), (255, 255, 255, 0))
        im.putalpha(m)
        im.save(out / (fname(i) + ".png"))
    mf = out / "manifest.json"
    j = json.loads(mf.read_text(encoding="utf-8"))
    j["source"]["rw1"] = "tools/art_pipeline/raid/glyphs_c6.py (RW1, the eight C6 weapons; same grammar as glyphs_hq.py)"
    for i, idea in IDS.items():
        j["files"][fname(i) + ".png"] = "rw1: weapon " + idea
    mf.write_text(json.dumps(j, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    save_all()
    print("wrote %d glyphs" % len(IDS))
