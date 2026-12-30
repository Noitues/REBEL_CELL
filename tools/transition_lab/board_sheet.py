"""Draws a board sheet from stills: sheet(folder, name, title, columns, panels), used by cityraid_sheets.py.
Panel = (still, crop or None, title, time, caption, marks). Marks are in px of the 1280x720 still:
("eye", x, y, r), ("arrow", x0, y0, x1, y1, colour), ("say", x, y, words), ("box", x0, y0, x1, y1), ("no", x, y, r)."""
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "docs/storyboards/transitions"
Y, C, R, W = (252, 226, 42), (110, 230, 240), (240, 60, 70), (240, 240, 245)
ANTON, PLEX = "Anton-Regular", "IBMPlexSansCondensed-Medium"
KEY = "white dashed ring = the eye    arrows = motion    cyan box = where the frame ends up    (drawn over stills of the labs)"


def font(name, px):
    return ImageFont.truetype(str(ROOT / f"assets/fonts/{name}.ttf"), px)


def arrow(d, a, b, col):
    d.line([a, b], fill=(0, 0, 0), width=7)
    d.line([a, b], fill=col, width=3)
    t = math.atan2(b[1] - a[1], b[0] - a[0])
    d.polygon([b] + [(b[0] - 15 * math.cos(t + s), b[1] - 15 * math.sin(t + s)) for s in (0.45, -0.45)], fill=col, outline=(0, 0, 0))


def panel(src, p, w):
    still, crop, _, _, _, marks = p
    im = Image.open(src / f"{still}.png").convert("RGB")
    x0, y0, x1, y1 = crop or (0, 0, 1280, 720)
    k = w / (x1 - x0)
    im = im.crop((x0, y0, x1, y1)).resize((w, round((y1 - y0) * k)), Image.LANCZOS)
    d = ImageDraw.Draw(im)
    at = lambda x, y: ((x - x0) * k, (y - y0) * k)
    for m in marks:
        if m[0] == "eye":
            (x, y), r = at(m[1], m[2]), m[3] * k
            for i in range(0, 360, 24):
                d.arc((x - r, y - r, x + r, y + r), i, i + 14, fill=(255, 255, 255), width=3)
        elif m[0] == "arrow":
            arrow(d, at(m[1], m[2]), at(m[3], m[4]), m[5])
        elif m[0] == "box":
            d.rectangle((*at(m[1], m[2]), *at(m[3], m[4])), outline=C, width=2)
        elif m[0] == "no":
            (x, y), r = at(m[1], m[2]), m[3] * k
            d.line((x - r, y + r, x + r, y - r), fill=R, width=7)
        elif m[0] == "say":
            f = font(PLEX, 15)
            x, y = at(m[1], m[2])
            b = d.textbbox((x, y), m[3], font=f)
            d.rectangle((b[0] - 4, b[1] - 3, b[2] + 4, b[3] + 3), fill=(6, 8, 14))
            d.text((x, y), m[3], font=f, fill=C)
    return im


def sheet(src, name, title, cols, panels):
    gap, w = 7, (1600 - 7 * (cols + 1)) // cols
    h = w * 9 // 16
    row = h + 78
    rows = -(-len(panels) // cols)
    out = Image.new("RGB", (1600, 36 + rows * row), (13, 16, 24))
    d = ImageDraw.Draw(out)
    d.text((8, 2), title, font=font(ANTON, 22), fill=Y)
    d.text((28 + d.textlength(title, font=font(ANTON, 22)), 8), KEY, font=font(PLEX, 15), fill=(190, 196, 206))
    for i, p in enumerate(panels):
        x, y = gap + i % cols * (w + gap), 36 + i // cols * row
        out.paste(panel(src, p, w), (x, y))
        d.text((x + 2, y + h + 3), p[2], font=font(ANTON, 19), fill=W)
        t = font(PLEX, 16)
        d.text((x + w - 2 - d.textlength(p[3], font=t), y + h + 7), p[3], font=t, fill=Y)
        c = font(PLEX, 15)
        lines = [""]
        for word in p[4].split():
            if d.textlength(lines[-1] + " " + word, font=c) > w - 4:
                lines.append("")
            lines[-1] = (lines[-1] + " " + word).strip()
        assert len(lines) <= 2, (name, p[2], "caption too long")
        d.multiline_text((x + 2, y + h + 32), "\n".join(lines), font=c, fill=(190, 196, 206), spacing=2)
    out.save(OUT / f"{name}.jpg", quality=88)
    print(name, out.size)
