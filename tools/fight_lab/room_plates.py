"""Lays the approved fight plates (docs/storyboards/plates/fight_*.jpg) into real frames of a run's room, for the boards of group_fight.md.

Room frames: <rooms>/C1_*.png (router) and C1e_*.png (elite), taken by the rooms group's lab with everything but the street view hidden;
u30, u62 = shares of the way in, m180 = standing back so far that the back wall is 1/1.8 of the picture. Pictures only, no game code.
"""
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PLATES = ROOT / "docs/storyboards/plates"
C = (640, 312)  # the ring's middle on the plates at 1280 x 720
R = 258
WALL = {"C1_u30": (618, 360, 168), "C1_u62": (640, 360, 433), "C1_m180": (640, 360, 711), "C1_u100": (640, 360, 1320), "C1e_u30": (586, 349, 217),
        "C1e_u62": (640, 360, 529), "C1e_m180": (640, 360, 711)}  # the back wall on each frame: middle and width


def anton(size):
    return ImageFont.truetype(str(ROOT / "assets/fonts/Anton-Regular.ttf"), size)


def plate(name):
    im = Image.open(PLATES / name).convert("RGB")
    return im if im.size == (1280, 720) else im.resize((1280, 720), Image.LANCZOS)


# What of a plate is a closed sheet of paper or glass (its dark inside is not background).
SHEETS = {"fight_forecast.jpg": [[(32, 28), (286, 28), (286, 118), (32, 118)], [(30, 581), (235, 577), (239, 658), (33, 665)]],
          "fight_boss_start.jpg": [[(32, 579), (237, 579), (237, 661), (32, 661)], [(941, 177), (1273, 181), (1268, 590), (935, 583)]],
          "fight_boss_midturn.jpg": [[(31, 582), (234, 577), (239, 658), (33, 665)], [(941, 177), (1273, 181), (1268, 590), (935, 583)],
                                     [(31, 200), (284, 198), (286, 442), (33, 447)]]}


def cut(name):
    """The plate without its dark ground: ring and sheets whole, everything else by how much it stands out."""
    im = plate(name)
    a = np.asarray(im).astype(float)
    key = np.clip((a.max(axis=2) - 38) / 40.0, 0, 1)
    m = Image.fromarray((key * 255).astype("uint8"))
    d = ImageDraw.Draw(m)
    d.ellipse((C[0] - 250, C[1] - 250, C[0] + 250, C[1] + 250), fill=255)
    for p in SHEETS[name]:
        d.polygon(p, fill=255)
    im.putalpha(m)
    return im


def ring(name):
    im = cut(name)
    m = Image.new("L", im.size, 0)
    ImageDraw.Draw(m).ellipse((C[0] - R, C[1] - R, C[0] + R, C[1] + R), fill=255)
    im.putalpha(Image.fromarray(np.minimum(np.asarray(im.getchannel("A")), np.asarray(m))))
    return im.crop((C[0] - R, C[1] - R, C[0] + R, C[1] + R))


def room(folder, key):
    """The room without the lab's leftovers: the SAVED tag and the kind sticker on the door (the ring stands in its place)."""
    im = Image.open(folder / (key + ".png")).convert("RGB")
    im.paste(im.crop((0, 660, 135, 720)).transpose(Image.FLIP_LEFT_RIGHT), (1145, 660))
    x, y, w = WALL[key]
    box = [int(x - 0.40 * w), int(y - 0.33 * w), int(x - 0.075 * w), int(y + 0.02 * w)]
    if key.startswith("C1") and box[1] > 0:
        im.paste(im.crop((2 * x - box[2], box[1], 2 * x - box[0], box[3])).transpose(Image.FLIP_LEFT_RIGHT), (box[0], box[1]))
    return im


def move(im, k, x, y, to=C):
    """`im` scaled by k so that its point (x, y) comes to `to`."""
    big = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    out = Image.new("RGB", (1280, 720), (8, 9, 14))
    out.paste(big, (round(to[0] - x * k), round(to[1] - y * k)))
    return out


def light(im, level, pool=0.0, at=C, r=330, drain=0.25):
    """The room's power down to `level`; `drain` of its colour goes too, and `pool` more light is taken right behind the ring."""
    a = np.asarray(im).astype(float)
    g = a.mean(axis=2, keepdims=True)
    a = (a * (1 - drain) + g * drain) * level
    yy, xx = np.mgrid[0:720, 0:1280]
    d = np.hypot(xx - at[0], yy - at[1])[..., None]
    a *= 1 - pool * np.clip(1.35 - d / r, 0, 1)
    return Image.fromarray(np.clip(a, 0, 255).astype("uint8"))


def put(base, wheel, x, y, k, bolts=True):
    """The ring on the wall: a shadow under it, a steel collar with bolts, then the ring; `k` = its share of full size."""
    out = base.convert("RGBA")
    r = R * k
    sh = Image.new("RGBA", out.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(sh)
    d.ellipse((x - r * 1.1, y - r * 1.06, x + r * 1.1, y + r * 1.16), fill=(0, 0, 0, 190))
    out.alpha_composite(sh.filter(ImageFilter.GaussianBlur(max(1, 14 * k))))
    if bolts:
        s = 3
        col = Image.new("RGBA", (int(r * 2.3) * s, int(r * 2.3) * s), (0, 0, 0, 0))
        d = ImageDraw.Draw(col)
        c, q = col.width / 2, r * s
        d.ellipse((c - q * 1.07, c - q * 1.07, c + q * 1.07, c + q * 1.07), fill=(26, 24, 36, 255), outline=(8, 8, 12, 255), width=max(1, int(4 * k * s)))
        for i in range(24):
            a = math.radians(7.5 + 15 * i)
            b = q * 0.018
            u, v = c + math.cos(a) * q * 1.028, c + math.sin(a) * q * 1.028
            d.ellipse((u - b, v - b, u + b, v + b), fill=(92, 94, 112, 255))
        col = col.resize((col.width // s, col.height // s), Image.LANCZOS)
        out.alpha_composite(col, (int(x - col.width / 2), int(y - col.height / 2)))
    w = wheel.resize((max(1, round(2 * r)),) * 2, Image.LANCZOS)
    out.alpha_composite(w, (round(x - r), round(y - r)))
    return out.convert("RGB")


def glass(base, name, share=1.0):
    """Everything of the plate that is not the ring: needles, tags, papers, hand, SEND IT; a soft shadow keeps the small print off the wall."""
    im = cut(name)
    m = im.getchannel("A")
    ImageDraw.Draw(m).ellipse((C[0] - 250, C[1] - 250, C[0] + 250, C[1] + 250), fill=0)
    im.putalpha(m)
    dark = m.filter(ImageFilter.GaussianBlur(7)).point(lambda v: min(200, int(v * 1.6)))
    out = base.convert("RGBA")
    sh = Image.new("RGBA", out.size, (4, 5, 9, 255))
    sh.putalpha(dark)
    out.alpha_composite(sh)
    out.alpha_composite(im)
    return Image.blend(base.convert("RGB"), out.convert("RGB"), share)


def sector(i, r0=0, r1=R):
    m = Image.new("L", (2 * R, 2 * R), 0)
    pts = [(R + r0 * math.cos(math.radians(-90 + 30 * i + a)), R + r0 * math.sin(math.radians(-90 + 30 * i + a))) for a in (-15, 15)]
    pts += [(R + r1 * math.cos(math.radians(-90 + 30 * i + a)), R + r1 * math.sin(math.radians(-90 + 30 * i + a))) for a in range(15, -16, -3)]
    ImageDraw.Draw(m).polygon(pts, fill=255)
    return m


def all_of(name, sources, left, right):
    """Board only: a ring of one side, made by turning wedges of the plate (place: from which place), and the score written into the hub."""
    src = ring(name)
    out = src.copy()
    for i in range(12):
        j = sources[i]
        turned = src.rotate(-30 * (i - j), Image.BICUBIC)
        out.paste(turned, (0, 0), sector(i, 100))
    d = ImageDraw.Draw(out)
    d.ellipse((R - 62, R - 40, R + 62, R + 28), fill=(3, 3, 6, 255))
    d.text((R - 6, R - 4), left, font=anton(34), fill=(255, 176, 32), anchor="rm")
    d.text((R, R - 5), ":", font=anton(26), fill=(120, 130, 140), anchor="mm")
    d.text((R + 7, R - 4), right, font=anton(34), fill=(92, 205, 255), anchor="lm")
    return out


def ours12():
    return all_of("fight_boss_start.jpg", [0, 0, 3, 3, 3, 6, 6, 6, 9, 9, 9, 0], "12", "0")


def theirs12():
    return all_of("fight_boss_midturn.jpg", [0, 0, 2, 4, 4, 5, 5, 7, 8, 10, 10, 11], "0", "12")


def card(i):
    """One of the three cards on the close-up plate (AMP, RANGE, VIRUS), without its grey ground."""
    im = Image.open(PLATES / "fight_wedges_cards_close.jpg").convert("RGB").crop([(25, 1700, 250, 1948), (270, 1700, 505, 1948), (545, 1700, 772, 1948)][i])
    a = np.asarray(im).astype(int)
    far = np.abs(a - np.array([74, 74, 74])).max(axis=2) > 22
    m = Image.fromarray((far * 255).astype("uint8")).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5))
    im.putalpha(m)
    return im
