"""Evidence crops for the CO2 INCONSISTENCIES list.

usage: python tools/cohesion/crop.py <out_dir> <name>=<src.png>:<x0>,<y0>,<x1>,<y1> [...]
Coordinates are in the source image's pixels. Writes <out_dir>/<name>.png (a 2 px acid frame marks the crop edge).
Written as a file on purpose: never run Python from stdin on this machine.
"""
import sys
from pathlib import Path

from PIL import Image, ImageOps

out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
for spec in sys.argv[2:]:
    name, rest = spec.split("=", 1)
    src, box = rest.rsplit(":", 1)
    x0, y0, x1, y1 = (int(v) for v in box.split(","))
    im = Image.open(src).convert("RGB").crop((x0, y0, x1, y1))
    ImageOps.expand(im, border=2, fill=(212, 255, 0)).save(out / (name + ".png"))
    print(name, "->", out / (name + ".png"))
