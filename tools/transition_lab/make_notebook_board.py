"""Board for the panels as the cell's composition notebook (docs/storyboards/transitions/PN_notebook.md): four spreads and how the
notebook opens, turns and shuts. Flat stand-in art; the marble and the look come from docs/storyboards/plates/notebook_*.jpg.

    python3 tools/transition_lab/make_notebook_board.py <still of a fight> <still of CREW> <out folder>
"""
import math
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

FIGHT, CREW, OUT = sys.argv[1:4]
P = "docs/storyboards/plates/"
F = "assets/fonts/"
ANTON, HAND, BODY, MONO = F + "Anton-Regular.ttf", F + "PermanentMarker-Regular.ttf", F + "IBMPlexSansCondensed-Medium.ttf", F + "ShareTechMono-Regular.ttf"
PAPER, LINE, RED, PEN, INK = (240, 235, 220), (168, 192, 214), (222, 120, 120), (30, 70, 168), (16, 14, 20)
HILITE, YEL, PINK, LIME, CYAN, TAPE = (222, 255, 60), (243, 220, 122), (255, 166, 214), (224, 255, 110), (172, 238, 255), (236, 226, 190)
BOOK = (76, 60, 1204, 704)
MID = 640


def font(f, s):
    return ImageFont.truetype(f, s)


def marble(size):
    """Black with white veins, drawn: the real cover comes with the kit."""
    n = Image.effect_noise((size[0] // 2, size[1] // 2), 90).filter(ImageFilter.GaussianBlur(3.2))
    lo, hi = n.getextrema()
    mid = sorted(n.resize((40, 40)).tobytes())[800]
    v = n.point(lambda q: 235 if abs(q - mid) < (hi - lo) * 0.045 else 22)
    return v.resize(size, Image.BICUBIC).convert("RGB")


def text(d, at, s, f, size, fill, anchor="ls", stroke=0, edge=INK):
    d.text(at, s, font=font(f, size), fill=fill, anchor=anchor, stroke_width=stroke, stroke_fill=edge)


def wrap(d, at, s, f, size, fill, wide, step=None):
    x, y = at
    row = ""
    for w in s.split():
        if d.textlength((row + " " + w).strip(), font=font(f, size)) > wide:
            text(d, (x, y), row, f, size, fill)
            row, y = w, y + (step or int(size * 1.25))
        else:
            row = (row + " " + w).strip()
    text(d, (x, y), row, f, size, fill)


def lay(im, piece, at, tilt=0.0, shade=True):
    p = piece.convert("RGBA").rotate(tilt, expand=True, resample=Image.BICUBIC)
    x, y = int(at[0] - p.width / 2), int(at[1] - p.height / 2)
    if shade:
        s = Image.new("RGBA", p.size, (0, 0, 0, 0))
        s.putalpha(p.getchannel("A").point(lambda a: a * 0.4))
        im.paste(s, (x + 4, y + 6), s)
    im.paste(p, (x, y), p)


def world(dark=0.3):
    b = Image.open(FIGHT).convert("RGB").resize((1280, 720)).filter(ImageFilter.GaussianBlur(5))
    return b.point(lambda v: int(v * dark))


def tabs(im, on):
    d = ImageDraw.Draw(im)
    for i, (k, n) in enumerate((("ESC", "II"), ("H", "HQ"), ("C", "CREW"))):
        x, up = 926 + i * 52, 0 if i == on else -6
        d.rounded_rectangle((x, -12, x + 48, 50 + up), 8, YEL if i == on else (16, 14, 20), (245, 240, 230), 2)
        c = INK if i == on else (245, 240, 230)
        text(d, (x + 24, 22 + up), n, ANTON, 15, c, "ms")
        text(d, (x + 24, 42 + up), k, ANTON, 14, c, "ms")


def looking(im):
    d = ImageDraw.Draw(im)
    d.ellipse((1092, 20, 1118, 36), outline=(250, 232, 60), width=2)
    d.ellipse((1102, 25, 1108, 31), fill=(250, 232, 60))
    text(d, (1126, 35), "ONLY LOOKING", HAND, 16, (250, 232, 60))


def book(im, cover_left=False):
    d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = BOOK
    sh = Image.new("L", im.size, 0)
    ImageDraw.Draw(sh).rounded_rectangle((x0 + 6, y0 + 14, x1 + 14, y1 + 12), 14, fill=190)
    im.paste((0, 0, 0), (0, 0), sh.filter(ImageFilter.GaussianBlur(12)))
    im.paste(marble((x1 - x0, y1 - y0)), (x0, y0))
    for a, b in ((x0 + 10, MID - 7), (MID + 7, x1 - 10)):
        if a < MID and cover_left:
            continue
        d.rectangle((a, y0 + 9, b, y1 - 9), fill=PAPER)
        for y in range(y0 + 54, y1 - 14, 27):
            d.line((a, y, b, y), fill=LINE, width=1)
        r = b - 34 if a < MID else a + 34
        d.line((r, y0 + 9, r, y1 - 9), fill=RED, width=1)
    for k in range(34):
        c = Image.new("L", (1, y1 - y0 - 18), int(120 * (1 - k / 34.0) ** 2))
        if not cover_left:
            im.paste((40, 30, 20), (MID - 8 - k, y0 + 9), c)
        im.paste((40, 30, 20), (MID + 7 + k, y0 + 9), c)
    d.rectangle((MID - 7, y0, MID + 6, y1), fill=(18, 17, 22))


def title(im, s, at, size=34):
    d = ImageDraw.Draw(im)
    w = d.textlength(s, font=font(HAND, size))
    d.polygon([(at[0] - 10, at[1] - size + 6), (at[0] + w + 12, at[1] - size + 1), (at[0] + w + 10, at[1] + 8), (at[0] - 8, at[1] + 6)], fill=HILITE)
    text(d, at, s, HAND, size, PEN)


def note(im, at, size, c, head, words, tilt, px=14, pad=(10, 24)):
    p = Image.new("RGBA", size, c + (255,))
    d = ImageDraw.Draw(p)
    text(d, pad, head, HAND, px + 3, PEN)
    wrap(d, (pad[0], pad[1] + px + 6), words, BODY, px, (28, 40, 90), size[0] - pad[0] - 8)
    lay(im, p, at, tilt)
    lay(im, Image.new("RGBA", (54, 17), TAPE + (225,)), (at[0] - size[0] * 0.24, at[1] - size[1] / 2), 22 + tilt, False)


def coin(im, at, r, c, sign, ink=INK):
    d = ImageDraw.Draw(im)
    d.ellipse((at[0] - r + 3, at[1] - r + 5, at[0] + r + 3, at[1] + r + 5), fill=(90, 84, 72))
    d.ellipse((at[0] - r, at[1] - r, at[0] + r, at[1] + r), fill=(252, 250, 244))
    d.ellipse((at[0] - r + 4, at[1] - r + 4, at[0] + r - 4, at[1] + r - 4), fill=c)
    text(d, (at[0], at[1]), sign, ANTON, int(r * 0.72), ink, "mm")


def photo(im, box, at, size, name, tilt, large=False):
    src = Image.open(CREW).convert("RGB").resize((1280, 720)).crop(box)
    p = Image.new("RGBA", size, (244, 240, 228, 255))
    m = 6 if not large else 11
    p.paste(src.resize((size[0] - m * 2, int(size[1] * 0.78))), (m, m))
    text(ImageDraw.Draw(p), (m + 2, size[1] - (7 if not large else 14)), name, HAND, 14 if not large else 24, PEN)
    lay(im, p, at, tilt)
    lay(im, Image.new("RGBA", (56, 18), TAPE + (225,)), (at[0], at[1] - size[1] / 2), tilt - 6, False)


BIG = (82, 104, 232, 268)
SMALL = {"FLINT": (308, 572, 382, 654), "DRIFT": (614, 572, 688, 654), "LATCH": (920, 572, 994, 654)}


def sector(c, r0, r1, a0, a1, n=24):
    p = [(c[0] + r1 * math.sin(a0 + (a1 - a0) * i / n), c[1] - r1 * math.cos(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]
    return p + [(c[0] + r0 * math.sin(a1 - (a1 - a0) * i / n), c[1] - r0 * math.cos(a1 - (a1 - a0) * i / n)) for i in range(n + 1)]


def sprayed(im, poly, c, white=5):
    d = ImageDraw.Draw(im)
    m = Image.new("L", im.size, 0)
    ImageDraw.Draw(m).polygon(poly, fill=255)
    n = Image.effect_noise(im.size, 60).point(lambda v: max(0, min(255, int((v - 128) * 0.5 + 128))))
    t = Image.merge("RGB", [n.point(lambda v, k=k: max(0, min(255, int(k + (v - 128) * 0.9)))) for k in c])
    im.paste(t, (0, 0), m)
    if white:
        d.line(poly + [poly[0]], fill=(246, 242, 232), width=white, joint="curve")


def root(im, c, r, health=76, free=(3, 4), open_=False):
    d = ImageDraw.Draw(im)
    d.ellipse((c[0] - r - 9, c[1] - r - 9, c[0] + r + 9, c[1] + r + 9), outline=(28, 28, 34), width=11)
    stuck = {0: ((92, 214, 255), "</>"), 1: ((255, 122, 26), "!"), 2: ((255, 64, 170), "5")}
    for i in range(5):
        a0, a1 = math.tau * i / 5 + 0.045, math.tau * (i + 1) / 5 - 0.045
        q = sector(c, r * 0.36, r - 6, a0, a1)
        mid = (a0 + a1) / 2
        at = (c[0] + r * 0.7 * math.sin(mid), c[1] - r * 0.7 * math.cos(mid))
        out = health <= 80 - i * 20
        if i in stuck:
            sprayed(im, q, (96, 98, 106) if out else stuck[i][0])
            text(d, at, stuck[i][1], ANTON, 58, INK, "mm")
        else:
            d.line(q + [q[0]], fill=(206, 204, 200), width=3)
            if open_:
                for k in range(12):
                    d.arc((at[0] - 40, at[1] - 40, at[0] + 40, at[1] + 40), k * 30, k * 30 + 18, fill=(204, 255, 0), width=4)
                text(d, at, "^", ANTON, 40, (204, 255, 0), "mm", 3)
        if out:
            for z in ([0.4, 0.5, 0.42, 0.55], [0.5, 0.72, 0.7, 0.9], [0.42, 0.24, 0.2, 0.05]):
                pts = [(c[0] + r * f * math.sin(a0 + (a1 - a0) * t), c[1] - r * f * math.cos(a0 + (a1 - a0) * t)) for t, f in zip(z, (0.97, 0.76, 0.58, 0.38))]
                d.line(pts, fill=INK, width=8)
                d.line(pts, fill=(250, 248, 240), width=3)
        e = math.tau * (i + 1) / 5
        text(d, (c[0] + (r + 34) * math.sin(e), c[1] - (r + 30) * math.cos(e)), str(80 - i * 20), HAND, 22, (120, 120, 126) if out else (250, 248, 240), "mm", 4)
    for k in range(26):
        a, f = k * 2.4, 0.36 + (k * 37 % 11) / 120
        d.ellipse((c[0] + r * f * math.sin(a) - 5, c[1] + r * f * math.cos(a) - 5, c[0] + r * f * math.sin(a) + 5, c[1] + r * f * math.cos(a) + 5), fill=(12, 12, 16))
    d.ellipse((c[0] - r * 0.36, c[1] - r * 0.36, c[0] + r * 0.36, c[1] + r * 0.36), fill=(12, 12, 16))
    text(d, (c[0], c[1] - 6), "%d%%" % health, ANTON, 50, (124, 226, 120), "mm")
    text(d, (c[0], c[1] + 36), "/ROOT", HAND, 24, (250, 248, 240), "mm")


def words_out(im, names, on):
    """The leaves of a panel: small sticker words that stick out of the book's top edge."""
    d = ImageDraw.Draw(im)
    x = 100
    for i, n in enumerate(names):
        w = d.textlength(n, font=font(ANTON, 19)) + 22
        d.rounded_rectangle((x, 34 - (4 if i == on else 0), x + w, 70), 6, YEL if i == on else (24, 22, 30), (248, 244, 232), 3)
        text(d, (x + 11, 57 - (4 if i == on else 0)), n, ANTON, 19, INK if i == on else (245, 240, 230))
        x += w + 8


def hq(open_=False):
    im = world()
    words_out(im, ("OURS", "FOR THE RAID"), 0)
    book(im, True)
    root(im, (356, 292), 184, open_=open_)
    d = ImageDraw.Draw(im)
    # their paper: clean print, taped in by us
    p = Image.new("RGBA", (500, 128), (244, 246, 246, 255))
    q = ImageDraw.Draw(p)
    q.line((14, 34, 486, 34), fill=INK, width=2)
    text(q, (14, 26), "SOLACE / AUTOCLAVE", MONO, 18, INK)
    text(q, (486, 26), "2 of 5 gone", MONO, 16, INK, "rs")
    for i, n in enumerate(("SECOND BARRIER", "LONG SEALS", "REGROWTH", "FAST MENDING", "DEFUSING BARRIER")):
        at = (16 + (i % 2) * 240, 60 + i // 2 * 27)
        text(q, at, n, MONO, 18, (120, 126, 130) if i < 2 else INK)
        if i < 2:
            q.line((at[0] - 5, at[1] + 3, at[0] + 9 * len(n) + 8, at[1] - 15), fill=(230, 40, 50), width=5)
    lay(im, p, (352, 618), 0.8)
    lay(im, Image.new("RGBA", (66, 19), TAPE + (225,)), (180, 556), 24, False)
    lay(im, Image.new("RGBA", (66, 19), TAPE + (225,)), (536, 554), -20, False)
    if open_:
        title(im, "PICK ONE", (694, 116))
        for i, (n, w, c, s) in enumerate((("LEAK", "The map shows which enemies wait in each netrun.", CYAN, "o"), ("GHOST PROTOCOL", "The first netrun after a raid adds no Heat, up to Heat 100.", PINK, "?"),
                ("DEEP BENCH", "Recruits arrive with a level to spend.", LIME, "+"))):
            at = (924 + (i % 2 * 2 - 1) * 14, 222 + i * 172)
            note(im, (at[0] + 60, at[1] + 6), (300, 112), c, n, w, (-1.5, 1.2, -0.8)[i], 17, (52, 30))
            coin(im, (at[0] - 126, at[1]), 52, ((92, 214, 255), (236, 236, 240), (204, 255, 0))[i], s)
    else:
        title(im, "OUR PLACES", (694, 116))
        text(d, (944, 112), "HEAT 34", HAND, 22, (214, 86, 20))
        d.line((1050, 105, 1180, 105), fill=PEN, width=2)
        d.line((1050, 105, 1094, 105), fill=(240, 120, 30), width=9)
        for i in range(4):
            d.line((1050 + 32 * (i + 1), 94, 1050 + 32 * (i + 1), 116), fill=PEN, width=3)
        text(d, (1115, 88), "raid 50", HAND, 14, PEN, "ms")
        for i, (n, w, k, s) in enumerate((("FREIGHT YARD", "Once a raid, drop a container on any street.", 2, "F"), ("HARBOR", "A boat takes 2 evidence away each time.", 1, "H"), ("MARKET", "A free roadblock each round.", 1, "M"),
                ("POWER STATION", "Every trap lasts 1 step longer.", 2, "P"), ("GARAGE", "1 more roadblock each round.", 2, "G"), ("RADIO MAST", "2 more traps each round for the DMZ.", 1, "R"))):
            x, y = 694 + (i % 2) * 254, 146 + i // 2 * 184
            note(im, (x + 126, y + 104), (222, 96), (YEL, PINK, LIME, CYAN, YEL, PINK)[i], n, w, (-1.4, 1.6, 1.0, -1.2, -0.8, 1.2)[i], 15, (12, 42))
            coin(im, (x + 54, y + 30), 36, (204, 255, 0), s)
            if k > 1:
                text(d, (x + 100, y + 40), "x%d" % k, HAND, 24, PEN)
    tabs(im, 1)
    return im


def talents(im, c, r, have, slot=None):
    """LOOK B: ballpoint wheel. The middle is the class's own card (level 2), then three large ones, then six small ones."""
    d = ImageDraw.Draw(im)
    fam = {"A": (240, 54, 92), "D": (40, 196, 236), "H": (54, 216, 140), "S": (160, 92, 246)}
    rings = [[(0, 0.27, 0, math.tau)], [(0.29, 0.66, math.tau * i / 3 + 0.03, math.tau * (i + 1) / 3 - 0.03) for i in range(3)], [(0.69, 1.0, math.tau * i / 6 + 0.02, math.tau * (i + 1) / 6 - 0.02) for i in range(6)]]
    k = 0
    for ring in rings:
        for r0, r1, a0, a1 in ring:
            q = sector(c, r * r0, r * r1, a0, a1)
            mid = (a0 + a1) / 2
            at = (c[0] + r * (r0 + r1) / 2 * math.sin(mid), c[1] - r * (r0 + r1) / 2 * math.cos(mid)) if r0 else c
            if k in have:
                sprayed(im, q, fam[have[k][0]], 0)
                if k > 3:
                    t = Image.new("RGBA", (120, 26), (0, 0, 0, 0))
                    text(ImageDraw.Draw(t), (60, 13), have[k][1], HAND, 15, (252, 250, 244), "mm", 2)
                    lay(im, t, at, -math.degrees(mid) + (180 if math.pi / 2 < mid < math.pi * 1.5 else 0), False)
                else:
                    text(d, at, have[k][1], ANTON, 32, INK, "mm")
            d.line(q + [q[0]], fill=PEN, width=2)
            if slot and k in slot:
                d.line(q + [q[0]], fill=(150, 220, 0), width=6)
                text(d, at, "^", ANTON, 44 if k < 4 else 26, (120, 190, 0), "mm", 2, PAPER)
            k += 1


def buff(im, at, n, cost, c, s, tilt):
    p = Image.new("RGBA", (int(112 * s), int(112 * s)), (0, 0, 0, 0))
    d = ImageDraw.Draw(p)
    d.rounded_rectangle((8 * s, 14 * s, 104 * s, 84 * s), 12 * s, c, (250, 248, 240), max(2, int(5 * s)))
    f = 25 * s
    while d.textlength(n, font=font(ANTON, int(f))) > 104 * s:
        f -= 1
    text(d, (56 * s, 94 * s), n, ANTON, int(f), (255, 226, 90), "ms", max(2, int(5 * s)))
    text(d, (4 * s, 32 * s), str(cost), HAND, int(30 * s), (90, 150, 255), "ls", max(1, int(3 * s)), (250, 248, 240))
    lay(im, p, at, tilt)


RED_, LIM_, YEL_, ORA_, VIO_ = (240, 84, 52), (176, 230, 20), (240, 196, 40), (250, 140, 30), (150, 96, 236)


def crew(choose=False):
    im = world()
    words_out(im, ("US", "LOST"), 0)
    book(im)
    d = ImageDraw.Draw(im)
    photo(im, BIG, (208, 214), (196, 232), "CINDER", 2.5, True)
    title(im, "GUNNER", (336, 128), 40)
    text(d, (338, 172), "level 3", HAND, 24, PEN)
    text(d, (338, 214), "health 11 / 15", HAND, 24, (200, 30, 60))
    text(d, (338, 250), "out now", HAND, 20, PEN)
    text(d, (338, 304), "6 runs, 19 fights,", HAND, 17, PEN)
    text(d, (338, 328), "4 elites", HAND, 17, PEN)
    talents(im, (346, 514), 164, {0: ("A", "x2"), 1: ("A", "AP"), 4: ("A", "EXTRA MAG"), 5: ("S", "ACID")}, (2, 6, 7) if choose else None)
    if choose:
        title(im, "PICK ONE", (694, 116))
        for i, (n, w, c, small) in enumerate((("EXECUTIONER", "A hit of yours that leaves a corp wedge at 2 health or less takes it.", YEL, (("A", "EDGE"), ("D", "PATCH"))),
                ("OVERPENETRATION", "Each ATTACK hit of yours also deals 1 to the next corp wedge past the target.", PINK, (("S", "TRACER"), ("A", "SKEET"))),
                ("QUICK DRAW", "Each turn your first wedge under a needle does one plain action at once.", CYAN, (("A", "RED LINE"), ("H", "DEEP CUT"))))):
            y = 206 + i * 178
            note(im, (980, y), (330, 104), c, n, w, (-1.5, 1.2, -0.8)[i], 17, (62, 30))
            sprayed(im, sector((786, y + 80), 40, 120, -0.55, 0.55), (240, 54, 92), 5)
            for j, (f, t) in enumerate(small):
                x = 846 + j * 162
                sprayed(im, sector((x + 14, y + 96), 12, 40, -0.6, 0.6), {"A": (240, 54, 92), "D": (40, 196, 236), "H": (54, 216, 140), "S": (160, 92, 246)}[f], 3)
                text(d, (x + 42, y + 82), t, HAND, 18, PEN)
    else:
        title(im, "IN HAND", (694, 116))
        for i, (n, c, k) in enumerate((("RANGE", LIM_, 1), ("OVERCLOCK", ORA_, 2), ("SPIKE", YEL_, 1), ("SPIKE", YEL_, 1), ("FOLLOW-UP", RED_, 1))):
            buff(im, (736 + i * 101, 192), n, k, c, 0.95, (-4, 3, -2, 4, -3)[i])
        text(d, (694, 286), "to come, shuffled", HAND, 20, PEN)
        for i, (n, c, k) in enumerate((("AMP", RED_, "x3"), ("RANGE", LIM_, "x2"))):
            buff(im, (740 + i * 120, 334), n, 1, c, 0.68, (3, -3)[i])
            text(d, (780 + i * 120, 350), k, HAND, 20, PEN)
        title(im, "IMPLANTS", (694, 420), 24)
        for i, (n, w, c, s) in enumerate((("ACID TIP", "The first VIRUS each turn also gives 1 MARK.", YEL, "V"), ("ANTIBODY", "The first JAM on you each turn does not land.", PINK, "Y"))):
            x = 694 + i * 252
            note(im, (x + 142, 480), (196, 80), c, n, w, (-1.2, 1.4)[i], 14, (22, 22))
            d.rectangle((x + 4, 446, x + 56, 498), fill=INK)
            d.rounded_rectangle((x + 8, 450, x + 52, 494), 6, (32, 212, 160), INK, 3)
            text(d, (x + 30, 472), s, ANTON, 26, (252, 250, 244), "mm")
        title(im, "THE OTHERS", (694, 566), 24)
        for i, (n, j, w) in enumerate((("FLINT", "SAPPER 2", "CHARGE 20"), ("DRIFT", "HACKER 2", "JAM 5"), ("LATCH", "FIXER 1", "BLOCK 6"))):
            x = 694 + i * 168
            photo(im, SMALL[n], (x + 34, 634), (68, 92), n, (-3, 2, -2)[i])
            text(d, (x + 74, 612), j, ANTON, 17, PEN)
            text(d, (x + 74, 638), "helps once:", HAND, 13, PEN)
            text(d, (x + 74, 660), w, HAND, 16, (214, 60, 20))
    tabs(im, 2)
    if not choose:
        looking(im)
    return im


def raid():
    im = world()
    words_out(im, ("US", "LOST"), 0)
    book(im)
    d = ImageDraw.Draw(im)
    title(im, "AT THEIR POSTS", (104, 116))
    for i, (n, box, j, at, says, c) in enumerate((("CINDER", BIG, "GUNNER 3", "TAR HARBOR", "JAM, JAM. Moves one more roadblock a round.", YEL), ("FLINT", SMALL["FLINT"], "SAPPER 2", "COPPER YARD", "FOAM, CAR FIRE. One more roadblock.", PINK),
            ("DRIFT", SMALL["DRIFT"], "HACKER 2", "FURNACE STATION", "FALSE ORDERS, BLACKOUT.", LIME), ("LATCH", SMALL["LATCH"], "FIXER 1", "HILLTOP MAST", "One sprung trap is ready again.", CYAN))):
        x = (226, 480, 806, 1060)[i]
        photo(im, box, (x, 300), (188, 226), n, (2, -1.5, 1.4, -2)[i], True)
        text(d, (x - 92, 162), at, HAND, 20, (200, 20, 40) if i == 1 else PEN)
        if i == 1:
            d.arc((x - 106, 134, x + 96, 178), 10, 350, fill=(230, 40, 50), width=4)
            text(d, (x + 96, 128), "RAID HERE", HAND, 18, (214, 30, 40), "rs")
        text(d, (x - 90, 452), j, ANTON, 26, PEN)
        note(im, (x, 552), (208, 126), c, "BRINGS", says, (-1.2, 1.0, -0.8, 1.4)[i], 17)
    tabs(im, 2)
    looking(im)
    return im


def half(im, left, turn, back):
    """One half of the open book of `im`, standing up by `turn` (1 = flat, 0 = on edge) about the gutter, over `back`."""
    x0, y0, x1, y1 = BOOK
    part = im.crop((x0, y0, MID, y1) if left else (MID, y0, x1, y1))
    w = max(2, int(part.width * abs(turn)))
    lift = int(46 * (1 - abs(turn)))
    out = back.copy()
    box = part.resize((w, y1 - y0 + lift * 2)).point(lambda v: int(v * (0.55 + 0.45 * abs(turn))))
    out.paste(box, (MID - w if left else MID, y0 - lift))
    return out


def frames(a, b):
    cover = world()
    book(cover)
    cover.paste(marble((MID - BOOK[0], BOOK[3] - BOOK[1])), (MID, BOOK[1]))
    d = ImageDraw.Draw(cover)
    d.rounded_rectangle((780, 190, 1064, 300), 6, PAPER, INK, 4)
    text(d, (922, 262), "REBEL_CELL", HAND, 36, PEN, "ms")
    shut = cover.crop((MID, BOOK[1], BOOK[2], BOOK[3]))
    fight = Image.open(FIGHT).convert("RGB").resize((1280, 720))
    half_dark = fight.point(lambda v: int(v * 0.6)).filter(ImageFilter.GaussianBlur(3))
    dark = world()

    def thrown(back, at, s, tilt):
        p = shut.resize((int(shut.width * s), int(shut.height * s)))
        im = back.copy()
        lay(im, p, at, tilt)
        tabs(im, 1)
        return im
    f1 = thrown(half_dark, (900, 700), 1.24, 16)
    f2 = thrown(dark, (900, 400), 1.03, 3)
    right = dark.copy()
    book_only = a.crop((MID, BOOK[1], BOOK[2], BOOK[3]))
    right.paste(book_only, (MID, BOOK[1]))
    f3 = half(a, True, 0.45, right)
    under = b.copy()
    under.paste(a.crop((BOOK[0], BOOK[1], MID, BOOK[3])), (BOOK[0], BOOK[1]))
    t1 = half(a, False, 0.5, under)
    t2 = b.copy()
    t2 = half(b, True, 0.45, Image.composite(a, b, Image.new("L", b.size, 0)))
    old = b.copy()
    old.paste(a.crop((BOOK[0], BOOK[1], MID, BOOK[3])), (BOOK[0], BOOK[1]))
    t2 = half(b, True, 0.45, old)
    for im, on in ((f3, 1), (t1, 2), (t2, 2)):
        tabs(im, on)
    c1 = half(b, True, 0.45, Image.composite(b, dark, Image.new("L", b.size, 0).point(lambda v: v)))
    r = dark.copy()
    r.paste(b.crop((MID, BOOK[1], BOOK[2], BOOK[3])), (MID, BOOK[1]))
    c1 = half(b, True, 0.45, r)
    tabs(c1, -1)
    c2 = thrown(half_dark, (900, 620), 1.12, 12)
    return [("PA 0.05  thrown on, first dark step", f1), ("PA 0.09  it lands: 3 px knock, one slap", f2), ("PA 0.14  falls open at the page", f3), ("PA 0.22  lies still", a),
            ("PB 0.05  H to C: the page lifts", t1), ("PB 0.11  and comes down", t2), ("PB 0.16  CREW", b), ("PC 0.04  shuts", c1), ("PC 0.10  lifted off, light back", c2), ("PC 0.16  the same frame goes on", fight)]


def sheet(cells, across, w, path):
    h = w * 9 // 16
    rows = (len(cells) + across - 1) // across
    s = Image.new("RGB", (across * (w + 12) + 12, rows * (h + 34) + 12), (24, 24, 30))
    d = ImageDraw.Draw(s)
    for i, (n, im) in enumerate(cells):
        x, y = 12 + i % across * (w + 12), 34 + i // across * (h + 34)
        text(d, (x, y - 8), n, BODY, 18, (236, 236, 236))
        s.paste(im.resize((w, h), Image.LANCZOS), (x, y))
    s.save(path, quality=86)


if __name__ == "__main__":
    A, B, C, D, E = hq(), crew(), crew(True), hq(True), raid()
    for n, im in (("hq", A), ("crew", B), ("crew_pick", C), ("hq_pick", D), ("raid", E)):
        im.save("%s/PN_%s.png" % (OUT, n))
    sheet([("HQ, ours", A), ("CREW, in a fight", B), ("HQ, a /root sticker waits", D), ("CREW, a level is given", C), ("CREW, in a raid", E)], 2, 940, OUT + "/PN_notebook.jpg")
    sheet(frames(A, B), 4, 470, OUT + "/PN_notebook_moves.jpg")
