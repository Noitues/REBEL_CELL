"""B1 and B2 in motion, twelve pictures each: make_motion_sheet.py <folder with b1.avi and b2.avi>. Takes the frames in which most moves."""
import subprocess
import sys
import tempfile
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageStat

ROOT = Path(__file__).resolve().parents[2]
FPS, W, H, GAP, HEAD = 12, 480, 270, 6, 36
FILMS = [("b1", "B1: pick a place, another one, one in passing, back"), ("b2", "B2: send somebody, swap, JACK IN")]

face = ImageFont.truetype(str(ROOT / "assets/fonts/Anton-Regular.ttf"), 22)
sheet = Image.new("RGB", (W * 4 + GAP * 5, 2 * (HEAD + 3 * (H + GAP)) + GAP), (10, 11, 18))
draw = ImageDraw.Draw(sheet)
for n, (film, words) in enumerate(FILMS):
    top = GAP + n * (HEAD + 3 * (H + GAP))
    draw.text((GAP + 4, top), words, font=face, fill=(252, 226, 42))
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(["ffmpeg", "-v", "error", "-i", str(Path(sys.argv[1]) / f"{film}.avi"), f"{tmp}/%04d.png"], check=True)
        frames = [Image.open(p).convert("RGB") for p in sorted(Path(tmp).glob("*.png"))]
    small = [f.convert("L").resize((160, 90)) for f in frames]
    moved = [0.0] + [ImageStat.Stat(ImageChops.difference(a, b)).mean[0] for a, b in zip(small[1:], small[2:])]
    total, run, picks = sum(moved), 0.0, []
    for i, m in enumerate(moved):  # equal shares of all movement
        run += m
        if len(picks) < 12 and run >= total * len(picks) / 11.5:
            picks.append(i + 1)
    for k, i in enumerate(picks):
        x, y = GAP + (k % 4) * (W + GAP), top + HEAD + (k // 4) * (H + GAP)
        sheet.paste(frames[i].resize((W, H), Image.LANCZOS), (x, y))
        draw.text((x + W - 62, y + 2), f"{i / FPS:.1f} s", font=face, fill=(252, 226, 42))
sheet.save(ROOT / "docs/storyboards/transitions/city_motion.jpg", quality=82)
