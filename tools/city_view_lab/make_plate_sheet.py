"""Puts the running city view under the plate it is judged by: make_plate_sheet.py <still of REST> <still of a picked place>."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
W, H, GAP = 1280, 720, 10
face = ImageFont.truetype(str(ROOT / "assets/fonts/Anton-Regular.ttf"), 24)
rows = [("The plate: city_night.jpg", ROOT / "docs/storyboards/plates/city_night.jpg"), ("Ours, running: REST", sys.argv[1]), ("Ours, running: a place picked", sys.argv[2])]
sheet = Image.new("RGB", (W + GAP * 2, (H + 40 + GAP) * len(rows)), (10, 11, 18))
draw = ImageDraw.Draw(sheet)
for n, (words, path) in enumerate(rows):
    y = n * (H + 40 + GAP)
    draw.text((GAP + 4, y + 3), words, font=face, fill=(252, 226, 42))
    sheet.paste(Image.open(path).convert("RGB").resize((W, H), Image.LANCZOS), (GAP, y + 40))
sheet.save(ROOT / "docs/storyboards/transitions/city_plate.jpg", quality=84)
