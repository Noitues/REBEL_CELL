"""The solid signs of the raid's four classes and its upgrades, drawn from shapes: one ink, one silhouette each (ART_BIBLE 5.2).

    python tools/art_pipeline/raid/raid_signs.py      # writes assets/raid/signs/<id>.png, white on clear
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "assets" / "raid" / "signs"
SIZE = 128
S = 8


class Sign:
    """A square from -1 to 1, y down. Every shape adds ink, or takes it away with cut=True."""

    def __init__(self):
        self.im = Image.new("L", (SIZE * S, SIZE * S), 0)
        self.d = ImageDraw.Draw(self.im)
        self.turn, self.about, self.shift = 0.0, (0.0, 0.0), (0.0, 0.0)

    def at(self, p):
        a, (cx, cy) = math.radians(self.turn), self.about
        x, y = p[0] - cx, p[1] - cy
        x, y = cx + x * math.cos(a) - y * math.sin(a) + self.shift[0], cy + x * math.sin(a) + y * math.cos(a) + self.shift[1]
        return ((x * 0.94 + 1) * SIZE * S / 2, (y * 0.94 + 1) * SIZE * S / 2)

    def poly(self, pts, cut=False):
        self.d.polygon([self.at(p) for p in pts], fill=0 if cut else 255)
        return self

    def disc(self, c, r, cut=False, ry=None):
        return self.poly([(c[0] + r * math.cos(math.tau * i / 60), c[1] + (ry or r) * math.sin(math.tau * i / 60)) for i in range(60)], cut)

    def line(self, pts, w, cut=False):
        for a, b in zip(pts, pts[1:]):
            n = math.hypot(b[0] - a[0], b[1] - a[1]) or 1
            x, y = -(b[1] - a[1]) / n * w / 2, (b[0] - a[0]) / n * w / 2
            self.poly([(a[0] + x, a[1] + y), (b[0] + x, b[1] + y), (b[0] - x, b[1] - y), (a[0] - x, a[1] - y)], cut)
        for p in pts:
            self.disc(p, w / 2, cut)
        return self

    def arc(self, c, r, a0, a1, w, cut=False):
        n = 40
        return self.line([(c[0] + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), c[1] + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)], w, cut)

    def box(self, x0, y0, x1, y1, r=0.0, cut=False):
        if r <= 0:
            return self.poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], cut)
        pts = []
        for cx, cy, a in ((x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180), (x1 - r, y0 + r, 270)):
            pts += [(cx + r * math.cos(math.radians(a + 9 * i)), cy + r * math.sin(math.radians(a + 9 * i))) for i in range(11)]
        return self.poly(pts, cut)

    def star(self, c, r, points=8, inner=0.42, turn=0.0, cut=False):
        return self.poly([(c[0] + r * (1 if i % 2 == 0 else inner) * math.cos(math.pi * i / points + turn), c[1] + r * (1 if i % 2 == 0 else inner) * math.sin(math.pi * i / points + turn)) for i in range(points * 2)], cut)

    def word(self, text, c, high, cut=False):
        f = ImageFont.truetype(str(ROOT / "assets" / "fonts" / "Anton-Regular.ttf"), int(high * SIZE * S * 0.55))
        self.d.text(self.at(c), text, font=f, fill=0 if cut else 255, anchor="mm")
        return self

    def mask(self, size=SIZE):
        return self.im.resize((size, size), Image.LANCZOS)


def trooper(s, c, r):
    return s.poly([(c[0] - r, c[1] - r * 0.8), (c[0] + r, c[1] - r * 0.8), (c[0] + r * 0.5, c[1] + r * 0.8), (c[0] - r * 0.5, c[1] + r * 0.8)])


def flame(s, c, r, cut=False):
    return s.poly([(c[0] + x * r, c[1] + y * r) for x, y in ((0.05, -1.25), (0.5, -0.55), (0.66, -0.75), (0.86, 0.2), (0.6, 0.82), (0, 1.0), (-0.6, 0.82), (-0.84, 0.2), (-0.56, -0.35), (-0.3, -0.1))], cut)


# ---- the classes. t: 0 to 1 through the beacon's idle loop.
def gunner(t=0.0):
    """A heavy pistol; once a loop it kicks and throws a case."""
    s = Sign()
    kick = max(0.0, 1 - abs(t - 0.5) / 0.22) if 0.44 <= t else 0.0
    s.turn, s.about, s.shift = -24 * kick, (-0.5, 0.6), (-0.1 * kick, 0.0)
    s.box(-0.8, -0.52, 0.86, -0.06, 0.06)                              # slide
    s.poly([(-0.8, -0.1), (0.62, -0.1), (0.56, 0.14), (-0.76, 0.14)])   # frame
    s.poly([(-0.72, 0.1), (-0.2, 0.1), (-0.36, 0.92), (-0.94, 0.92)])   # grip
    s.arc((0.0, 0.16), 0.27, 0, 180, 0.1)                               # trigger guard
    s.line([(-0.02, 0.12), (0.03, 0.3)], 0.09)
    s.poly([(0.6, -0.52), (0.74, -0.7), (0.8, -0.52)])                  # sights
    s.box(-0.78, -0.66, -0.6, -0.5)
    for i in range(3):
        s.line([(-0.66 + i * 0.13, -0.42), (-0.66 + i * 0.13, -0.2)], 0.05, True)
    s.box(-0.1, -0.44, 0.3, -0.26, 0.03, True)                          # ejection port
    s.line([(0.42, -0.02), (0.62, -0.02)], 0.05, True)
    s.turn, s.shift = 0.0, (0.0, 0.0)
    if 0.47 <= t < 0.6:
        s.star((0.86, -0.72), 0.3 if t < 0.54 else 0.18, 6, 0.4, 0.3)
    if 0.5 <= t < 0.9:
        k = (t - 0.5) / 0.4
        s.turn, s.about = 400 * k, (-0.1 - 0.7 * k, -0.7 - 0.9 * k * (1 - k) + 0.3 * k)
        s.box(s.about[0] - 0.12, s.about[1] - 0.055, s.about[0] + 0.12, s.about[1] + 0.055)
    return s


def sapper(t=0.0):
    """A round charge with a lit fuse."""
    s = Sign()
    s.disc((-0.16, 0.3), 0.64)
    s.turn, s.about = 38, (-0.14, 0.3)
    s.box(-0.36, -0.5, 0.08, -0.28, 0.03)
    s.turn = 0.0
    s.arc((-0.14, 0.3), 0.46, 175, 255, 0.11, True)                     # its shine
    s.line([(0.36, -0.34), (0.44, -0.52), (0.6, -0.6), (0.72, -0.58)], 0.09)
    tw = 0.5 + 0.5 * math.sin(math.tau * t * 4)
    s.star((0.7, -0.6), 0.22 + 0.1 * tw, 6, 0.36, t * math.tau)
    return s


def hacker(t=0.0):
    """A hood with a prompt for a face; the cursor blinks."""
    s = Sign()
    s.poly([(0, -1.0), (0.3, -0.86), (0.56, -0.56), (0.68, -0.1), (0.66, 0.3), (0.96, 0.6), (1.0, 0.96), (-1.0, 0.96), (-0.96, 0.6), (-0.66, 0.3), (-0.68, -0.1), (-0.56, -0.56), (-0.3, -0.86)])
    s.poly([(0, -0.66), (0.34, -0.46), (0.5, -0.06), (0.44, 0.32), (0.2, 0.56), (-0.2, 0.56), (-0.44, 0.32), (-0.5, -0.06), (-0.34, -0.46)], True)
    s.line([(-0.26, -0.2), (-0.02, 0.03), (-0.26, 0.26)], 0.13)
    if t % 0.5 < 0.3:
        s.line([(0.08, 0.27), (0.28, 0.27)], 0.13)
    s.line([(-0.18, 0.7), (-0.24, 0.98)], 0.05, True)                   # the cords
    s.line([(0.18, 0.7), (0.24, 0.98)], 0.05, True)
    return s


def fixer(t=0.0):
    """A spanner on a nut: it turns the nut, and goes back for the next bite."""
    s = Sign()
    a = 34 * (t / 0.6) if t < 0.6 else 34 * (1 - (t - 0.6) / 0.4)
    c = (0.36, -0.44)
    s.turn, s.about = -17 + a, c
    s.disc(c, 0.5)
    s.turn = 45 - 17 + a
    s.box(c[0] - 0.17, c[1] + 0.3, c[0] + 0.17, c[1] + 1.45, 0.12)
    s.disc((c[0], c[1] + 1.36), 0.25)
    s.disc((c[0], c[1] + 1.36), 0.1, True)
    s.box(c[0] - 0.27, c[1] - 0.8, c[0] + 0.27, c[1] + 0.12, 0.0, True)  # the jaw
    s.disc((c[0], c[1] + 0.06), 0.27, True)
    s.turn = 45 + (a if t < 0.6 else 34) - 17
    s.poly([(c[0] + 0.2 * math.cos(math.radians(60 * i + 30)), c[1] - 0.04 + 0.2 * math.sin(math.radians(60 * i + 30))) for i in range(6)])
    s.disc((c[0], c[1] - 0.04), 0.075, True)
    return s


# ---- what else can be in hand
def box():
    """A container, dropped."""
    s = Sign()
    s.box(-0.95, -0.3, 0.95, 0.62, 0.05)
    for i in range(5):
        s.line([(-0.64 + i * 0.32, -0.12), (-0.64 + i * 0.32, 0.44)], 0.08, True)
    for x in (-0.55, 0.55):
        s.line([(x, -0.9), (x, -0.5)], 0.11)
    s.line([(-0.95, 0.88), (0.95, 0.88)], 0.12)
    return s


def reroute():
    """A square picked up here and put down there."""
    s = Sign()
    s.box(-0.95, 0.2, -0.25, 0.9, 0.08)
    s.box(-0.82, 0.33, -0.38, 0.77, 0.04, True)
    s.box(0.25, 0.2, 0.95, 0.9, 0.08)
    s.arc((0.0, 0.0), 0.6, 185, 330, 0.17)
    s.poly([(0.22, -0.28), (0.86, -0.42), (0.62, 0.14)])
    return s


def spike():
    """Caltrops."""
    s = Sign()
    for c, r, a in (((-0.46, 0.4), 0.62, 0), ((0.52, 0.46), 0.54, 24), ((0.04, -0.4), 0.62, -14)):
        for k in range(3):
            t = math.radians(-90 + 120 * k + a)
            n = (-math.sin(t) * 0.19, math.cos(t) * 0.19)
            s.poly([(c[0] + n[0], c[1] + n[1]), (c[0] + r * math.cos(t), c[1] + r * math.sin(t)), (c[0] - n[0], c[1] - n[1])])
        s.disc(c, 0.2)
    return s


def ghost():
    """A bell that rings for nothing."""
    s = Sign()
    s.disc((0, -0.72), 0.13)
    s.disc((0, -0.18), 0.5)
    s.poly([(-0.5, -0.18), (0.5, -0.18), (0.56, 0.3), (0.76, 0.54), (-0.76, 0.54), (-0.56, 0.3)])
    s.disc((0, 0.68), 0.17)
    for side in (0, 180):
        s.arc((0, -0.1), 0.86, side - 34, side + 34, 0.11)
    return s


def overclock():
    """A can, and what it does to a fire."""
    s = Sign()
    s.box(-0.84, -0.42, 0.24, 0.92, 0.1)
    s.box(-0.66, -0.74, -0.16, -0.36, 0.08)
    s.box(-0.54, -0.62, -0.28, -0.36, 0.04, True)
    s.line([(0.1, -0.4), (0.3, -0.66)], 0.18)
    s.line([(-0.6, -0.16), (0.0, 0.66)], 0.09, True)
    s.line([(0.0, -0.16), (-0.6, 0.66)], 0.09, True)
    flame(s, (0.6, -0.36), 0.42)
    return s


def kill():
    """The big switch: off."""
    s = Sign()
    s.arc((0, 0.08), 0.68, -50, 230, 0.24)
    s.line([(0, -0.84), (0, 0.02)], 0.24)
    return s


# ---- the upgrades
def sticky():
    s = Sign()
    trooper(s, (-0.58, 0.0), 0.42)
    trooper(s, (0.58, 0.0), 0.42)
    for y0, y1, w in ((-0.2, -0.14, 0.12), (0.0, 0.1, 0.08), (0.16, 0.34, 0.1)):
        s.line([(i * 0.05 - 0.5, y1 - (y1 - y0) * abs(i * 0.1 - 1) ** 2) for i in range(21)], w)
    s.disc((-0.05, 0.62), 0.1)                                          # what drips
    s.poly([(-0.14, 0.6), (0.04, 0.6), (-0.05, 0.4)])
    return s


def bonfire():
    s = Sign()
    flame(s, (-0.62, 0.22), 0.38)
    flame(s, (0.62, 0.22), 0.38)
    flame(s, (0, -0.08), 0.68)
    flame(s, (0.02, 0.26), 0.28, True)
    s.line([(-0.85, 0.82), (0.85, 0.82)], 0.17)
    return s


def barrier(s, y, x0=-0.8, x1=0.8, high=0.36):
    s.box(x0, y - high / 2, x1, y + high / 2, 0.04)
    for i in range(4):
        x = x0 + (x1 - x0) * (i + 0.35) / 4
        s.poly([(x, y + high / 2 - 0.05), (x + 0.13, y + high / 2 - 0.05), (x + 0.27, y - high / 2 + 0.05), (x + 0.14, y - high / 2 + 0.05)], True)
    return s


def loose():
    s = Sign()
    barrier(s, -0.18, -0.55, 0.95, 0.46)
    for x in (-0.25, 0.65):
        s.line([(x, 0.0), (x, 0.42)], 0.12)
        s.disc((x, 0.58), 0.2)
        s.disc((x, 0.58), 0.07, True)
    for y, x in ((-0.3, -0.78), (-0.05, -0.7), (0.5, -0.6)):
        s.line([(x - 0.18, y), (x, y)], 0.1)
    return s


def door():
    s = Sign()
    for a0 in (200, 20):
        s.arc((0, 0), 0.78, a0, a0 + 118, 0.17)
        e = math.radians(a0 + 124)
        c = (0.78 * math.cos(e), 0.78 * math.sin(e))
        s.poly([(c[0] + 0.32 * math.cos(e + k), c[1] + 0.32 * math.sin(e + k)) for k in (0.0, math.pi * 0.52, math.pi)])
    for i in range(4):
        a = math.radians(90 * i + 25)
        s.line([(0, 0), (0.5 * math.cos(a), 0.5 * math.sin(a))], 0.13)
    return s


def pass_on():
    s = Sign()
    for x in (-0.62, 0.0, 0.62):
        trooper(s, (x, 0.52), 0.28)
    s.arc((0.14, 0.02), 0.58, 180, 360, 0.18)
    s.poly([(-0.78, -0.06), (-0.1, -0.06), (-0.44, 0.24)])
    return s


def night():
    s = Sign()
    s.disc((-0.12, 0.08), 0.78)
    s.disc((0.28, -0.12), 0.66, True)
    s.star((0.42, -0.42), 0.32, 4, 0.36)
    s.star((0.74, 0.24), 0.2, 4, 0.36)
    s.star((0.2, 0.18), 0.17, 4, 0.36)
    return s


def double():
    s = Sign()
    s.turn = -7
    s.box(-0.86, -0.86, 0.4, 0.4, 0.18)
    s.box(-0.5, -0.5, 0.98, 0.98, 0.26, True)
    s.box(-0.38, -0.38, 0.86, 0.86, 0.18)
    s.turn = 0
    s.word("x2", (0.26, 0.2), 0.86, True)
    return s


def minute():
    s = Sign()
    s.disc((0, 0.1), 0.78)
    s.disc((0, 0.1), 0.6, True)
    s.line([(0, 0.1), (0, -0.34)], 0.14)
    s.line([(0, 0.1), (-0.16, -0.22)], 0.1)
    s.poly([(0, 0.1), (0, -0.46), (-0.3, -0.4)])
    s.disc((0, 0.1), 0.12)
    s.box(-0.14, -0.96, 0.14, -0.7)
    s.box(-0.28, -1.0, 0.28, -0.86, 0.04)
    s.line([(0.56, -0.62), (0.7, -0.76)], 0.16)
    return s


def wires():
    s = Sign()
    for x in (-0.76, 0.76):
        s.poly([(x - 0.13, -0.42), (x + 0.13, -0.42), (x + 0.07, 0.9), (x, 1.0), (x - 0.07, 0.9)])
        s.box(x - 0.2, -0.54, x + 0.2, -0.36, 0.04)
    s.line([(-0.76, 0.1), (0, 0.24), (0.76, 0.1)], 0.08)
    s.poly([(-0.2, 0.62), (-0.24, 0.72), (0.24, 0.72), (0.2, 0.62), (0.15, 0.36), (0, 0.26), (-0.15, 0.36)])
    s.disc((0, 0.76), 0.08)
    for x, y, a in ((-0.36, -0.1, 200), (0, -0.28, 270), (0.36, -0.1, 340)):
        a = math.radians(a)
        s.line([(x, y), (x + 0.3 * math.cos(a), y + 0.3 * math.sin(a))], 0.1)
    return s


def lift():
    s = Sign()
    s.line([(0, -1.0), (0, -0.74)], 0.13)
    s.box(-0.2, -0.8, 0.2, -0.56, 0.05)
    s.arc((0, -0.36), 0.2, -90, 140, 0.13)
    s.line([(-0.72, 0.16), (0, -0.16), (0.72, 0.16)], 0.08)
    s.box(-0.92, 0.14, 0.92, 0.94, 0.03)
    for i in range(5):
        s.box(-0.74 + i * 0.32, 0.28, -0.6 + i * 0.32, 0.8, 0.0, True)
    return s


def talk():
    s = Sign()
    s.poly([(-0.78, -0.24), (-0.4, -0.24), (0.32, -0.7), (0.32, 0.52), (-0.4, 0.14), (-0.78, 0.14)])
    s.box(0.28, -0.78, 0.44, 0.6, 0.05)
    s.poly([(-0.6, 0.1), (-0.3, 0.1), (-0.16, 0.78), (-0.44, 0.78)])
    s.line([(-0.34, -0.3), (-0.34, 0.2)], 0.06, True)
    s.arc((0.4, -0.08), 0.32, -42, 42, 0.11)
    s.arc((0.4, -0.08), 0.56, -42, 42, 0.11)
    return s


def glue():
    s = Sign()
    s.turn, s.about = 24, (0, 0)
    s.box(-0.36, -0.3, 0.36, 0.94, 0.14)
    s.poly([(-0.3, -0.28), (0.3, -0.28), (0.12, -0.56), (-0.12, -0.56)])
    s.poly([(-0.1, -0.52), (0.1, -0.52), (0.04, -0.98), (-0.04, -0.98)])
    s.box(-0.36, 0.06, 0.36, 0.62, 0.0, True)
    trooper(s, (0, 0.33), 0.2)
    s.turn = 0
    s.poly([(0.66, -0.94), (0.8, -0.62), (0.76, -0.46), (0.62, -0.4), (0.5, -0.48), (0.48, -0.64)])
    return s


def gas():
    s = Sign()
    s.poly([(-0.68, -0.42), (0.2, -0.42), (0.5, -0.14), (0.68, 0.02), (0.68, 0.92), (-0.68, 0.92)])
    s.poly([(0.34, -0.42), (0.62, -0.14), (0.94, -0.48), (0.7, -0.74)])
    s.arc((-0.22, -0.44), 0.3, 180, 360, 0.14)
    s.line([(-0.42, 0.02), (0.4, 0.72)], 0.12, True)
    s.line([(0.4, 0.02), (-0.42, 0.72)], 0.12, True)
    return s


def lights():
    s = Sign()
    s.disc((0, -0.24), 0.62)
    s.poly([(-0.42, 0.18), (0.42, 0.18), (0.27, 0.5), (-0.27, 0.5)])
    s.box(-0.27, 0.56, 0.27, 0.68, 0.03)
    s.box(-0.22, 0.74, 0.22, 0.86, 0.03)
    s.line([(-0.2, 0.3), (-0.12, -0.16), (0.0, 0.0), (0.12, -0.16), (0.2, 0.3)], 0.07, True)
    s.line([(-0.86, 0.62), (0.86, -0.84)], 0.34, True)
    s.line([(-0.86, 0.62), (0.86, -0.84)], 0.14)
    return s


def roads():
    s = Sign()
    s.poly([(-0.13, -0.94), (0.13, -0.94), (0.56, 0.72), (-0.56, 0.72)])
    s.box(-0.86, 0.7, 0.86, 0.92, 0.05)
    for y0, y1 in ((-0.5, -0.24), (0.1, 0.36)):
        s.box(-0.8, y0, 0.8, y1, 0.0, True)
    return s


PIECES = {"box": box, "reroute": reroute, "spike": spike, "ghost": ghost, "overclock": overclock, "kill": kill}
CLASSES = {"gunner": gunner, "sapper": sapper, "hacker": hacker, "fixer": fixer}
UPGRADES = {"STICKY": sticky, "BONFIRE": bonfire, "LOOSE": loose, "DOOR": door, "PASS": pass_on, "NIGHT": night, "DOUBLE": double, "MINUTE": minute, "WIRES": wires, "LIFT": lift, "TALK": talk, "GLUE": glue, "GAS": gas, "LIGHTS": lights, "ROADS": roads}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, draw in {**CLASSES, **PIECES, **UPGRADES}.items():
        im = Image.new("RGBA", (SIZE, SIZE), (255, 255, 255, 0))
        im.putalpha(draw().mask())
        im.save(OUT / (name.lower() + ".png"), optimize=True)
    print(len(CLASSES) + len(PIECES) + len(UPGRADES), "signs in", OUT)


if __name__ == "__main__":
    main()
