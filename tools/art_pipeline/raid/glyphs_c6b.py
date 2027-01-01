"""RW2: the two C6b raid weapon glyphs (POD, ORBIT). Extends the RW1 grammar of glyphs_c6.py (same helpers, same
512 grid, saved 256 px white on transparent, outline added at draw time by RaidGlyphs). Machines only, no words.

    python tools/art_pipeline/raid/glyphs_c6b.py       # writes raid_pod.png, raid_orbit.png + manifest entries
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from glyphs_c6 import OUT, bar, disc, fname, layer  # noqa: E402

IDS = {
    "POD": "Micro-Missile Pod: box launcher, honeycomb face of three cells, a small missile nose in each",
    "ORBIT": "Strike Marker: handheld laser designator, dish tilted up on a pistol grip, dotted line to the sky",
}


def hexagon(d, c, r, fill):
    d.polygon([(c[0] + r * math.cos(math.radians(60 * k + 30)), c[1] + r * math.sin(math.radians(60 * k + 30))) for k in range(6)], fill=fill)


def draw(i: str) -> Image.Image:
    m, d = layer()
    if i == "POD":
        d.rounded_rectangle([44, 70, 468, 420], radius=44, fill=255)                 # box launcher
        d.rectangle([110, 420, 160, 478], fill=255)                                  # feet
        d.rectangle([352, 420, 402, 478], fill=255)
        d.rectangle([60, 462, 452, 490], fill=255)                                   # base rail
        for c in ((166, 190), (346, 190), (256, 330)):                               # honeycomb: three cells
            hexagon(d, c, 82, 0)
            d.rectangle([c[0] - 28, c[1] - 6, c[0] + 28, c[1] + 50], fill=255)     # missile body
            d.polygon([(c[0] - 28, c[1] - 6), (c[0] + 28, c[1] - 6), (c[0], c[1] - 62)], fill=255)   # nose cone
    elif i == "ORBIT":
        d.pieslice([40, 120, 380, 340], 0, 180, fill=255)                            # dish bowl, opening up
        d.pieslice([100, 120, 320, 282], 0, 180, fill=0)                             # hollow
        d.rectangle([186, 130, 234, 250], fill=255)                                  # emitter stalk
        disc(d, (210, 120), 36)
        d.rounded_rectangle([110, 320, 310, 392], radius=24, fill=255)               # handheld body
        d.polygon([(130, 392), (250, 392), (282, 490), (176, 490)], fill=255)        # pistol grip
        for k in range(4):                                                           # dotted line to the sky
            disc(d, (270 + 60 * k, 124 - 32 * k), 21)
    return m


def save_all(out: Path = OUT) -> None:
    for i in IDS:
        m = draw(i).resize((256, 256), Image.LANCZOS)
        im = Image.new("RGBA", (256, 256), (255, 255, 255, 0))
        im.putalpha(m)
        im.save(out / (fname(i) + ".png"))
    mf = out / "manifest.json"
    j = json.loads(mf.read_text(encoding="utf-8"))
    j["source"]["rw2"] = "tools/art_pipeline/raid/glyphs_c6b.py (RW2, the two C6b weapons; extends glyphs_c6.py)"
    for i, idea in IDS.items():
        j["files"][fname(i) + ".png"] = "rw2: weapon " + idea
    mf.write_text(json.dumps(j, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    save_all()
    print("wrote %d glyphs" % len(IDS))
