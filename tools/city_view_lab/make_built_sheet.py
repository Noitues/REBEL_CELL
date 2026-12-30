"""Puts stills of the running city view on one sheet: make_built_sheet.py <folder with one folder of stills for each edge>.
The stills come from tools/transition_lab/city_lab.tscn -- --edge=<edge> --stills=<folder>/<edge>."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
PANELS = [("b1/*b1_back", "REST: places in a lamp can be taken"), ("win/*win_before", "B2: a tier 3 place takes one power of the boss"),
    ("b1_cross/*cross_picked", "B1: this run brings a raid, along its streets"), ("b2_person/*person_over", "B2: person first, over a place"),
    ("b2_person/*person_sent", "B2: sent, JACK IN is there"), ("b2_person/*person_locked", "Locked: until when"),
    ("raid/*raid_at_hand", "A raid is at hand: nobody can be sent"), ("win/*win_open", "Their HQ can be stormed: one power gone, the gate open")]
W, GAP = 960, 8

src = Path(sys.argv[1])
face = ImageFont.truetype(str(ROOT / "assets/fonts/Anton-Regular.ttf"), 22)
sheet = Image.new("RGB", (W * 2 + GAP * 3, (540 + 36 + GAP) * 4 + GAP), (10, 11, 18))
draw = ImageDraw.Draw(sheet)
for n, (still, words) in enumerate(PANELS):
    x, y = GAP + (n % 2) * (W + GAP), GAP + (n // 2) * (576 + GAP)
    sheet.paste(Image.open(next(src.glob(still + ".png"))).convert("RGB").resize((W, 540), Image.LANCZOS), (x, y + 36))
    draw.text((x + 4, y + 2), words, font=face, fill=(252, 226, 42))
sheet.save(ROOT / "docs/storyboards/transitions/city_built.jpg", quality=84)
