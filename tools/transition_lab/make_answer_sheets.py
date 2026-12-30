"""Draws the boards of group "answer" over stills: make_answer_sheets.py <folder of stills> [sheet ...].
E1 and E2 stand on pictures of `answer_lab.tscn -- --run=<run> --stills=<seconds>` (named <run>_<seconds>.png) and on two frames of its film
(street1, street2). G1, G2 and G3 were drawn on stills of the first lab, which is gone: their sheets stay until those edges are built.
Panel = (still, crop or None, title, time, caption, marks). Marks are in px of the 1280x720 still:
("eye", x, y, r), ("arrow", x0, y0, x1, y1, colour), ("say", x, y, words), ("box", x0, y0, x1, y1), ("no", x, y, r). Between two stills a front is drawn here (`front`)."""
import math
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "docs/storyboards/transitions"
Y, C, R, W = (252, 226, 42), (110, 230, 240), (240, 60, 70), (240, 240, 245)
ANTON, PLEX = "Anton-Regular", "IBMPlexSansCondensed-Medium"
KEY = "white dashed ring = the eye    arrows = motion    cyan box = where the frame ends up    (drawn over stills of the lab)"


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


LIME = (190, 240, 60)


def front(src, before, after, name, seeds, reach, glow, shut=1.0):
    """`after` within `reach` px of the nearest of `seeds`, `before` beyond, a torn bright edge between: what the shader has to do."""
    a, b = (np.asarray(Image.open(src / f"{n}.png").convert("RGB"), float) for n in (before, after))
    yy, xx = np.mgrid[0:720, 0:1280]
    d = np.min([np.hypot(xx - x, (yy - y) * 1.5) for x, y in seeds], 0)  # the slant flattens a circle
    rough = np.random.default_rng(7).random((72, 128)) * 255
    d = d + np.asarray(Image.fromarray(rough.astype(np.uint8)).resize((1280, 720), Image.BILINEAR), float) / 255 * 26 - 13
    changed = np.asarray(Image.fromarray((np.abs(a - b).max(2) > 3).astype(np.uint8) * 255).filter(ImageFilter.MaxFilter(5)), float)[..., None] / 255
    a = a * (1 - changed * (1 - shut))  # shut ground as dark as it is meant to be
    out = np.where((d < reach)[..., None], b, a)
    edge = ((d < reach) & (d > reach - 16))[..., None] * changed
    out = out + edge * np.array(glow, float) * 0.55
    Image.fromarray(out.clip(0, 255).astype(np.uint8)).save(src / f"{name}.png")


def page(src):
    """The CREW page of group "panels" with an open talent and three choices: stand-ins, no names invented."""
    base = Image.open(OUT / "panels_crew_street.jpg").convert("RGB")
    face = base.crop((303, 566, 408, 692)).resize((190, 228), Image.LANCZOS)
    for done in (False, True):
        im = base.copy()
        d = ImageDraw.Draw(im)
        d.rectangle((50, 80, 1279, 540), fill=(4, 5, 14))
        d.rectangle((1085, 5, 1279, 60), fill=(4, 5, 14))
        d.rectangle((50, 545, 1279, 719), fill=(4, 5, 14))
        im.paste(face, (64, 96))
        d.rectangle((66, 276, 250, 322), fill=(240, 236, 224))
        d.text((74, 291), "ROOK", font=font(ANTON, 20), fill=(20, 20, 24))
        d.text((66, 338), "SAPPER", font=font(ANTON, 32), fill=W)
        d.text((180, 344), "LEVEL 2" if done else "LEVEL 1", font=font(ANTON, 24), fill=LIME if done else Y)
        d.text((936, 84), "TALENTS", font=font(ANTON, 24), fill=Y)
        d.rounded_rectangle((936, 124, 1200, 196), 8, outline=LIME, width=4 if done else 2, fill=(30, 46, 20) if done else None)
        chev = lambda x, y, k: [d.line([(x - 9 * k, y + e + 5 * k), (x, y + e - 4 * k), (x + 9 * k, y + e + 5 * k)], fill=LIME, width=int(4 * k)) for e in (-5 * k, 5 * k)]
        if not done:
            chev(1068, 160, 1.4)
        else:
            d.text((956, 142), "TALENT B", font=font(ANTON, 26), fill=W)
        if not done:
            for i, n in enumerate("ABC"):
                x = 330 + i * 190
                up = -16 if n == "B" else 0
                d.rounded_rectangle((x, 130 + up, x + 170, 390 + up), 10, fill=(24, 32, 40), outline=Y if up else (235, 235, 240), width=5 if up else 3)
                d.text((x + 18, 150 + up), "TALENT " + n, font=font(ANTON, 26), fill=W)
                for k in range(3):
                    d.line((x + 18, 230 + up + k * 24, x + 150 - k * 22, 230 + up + k * 24), fill=(120, 128, 140), width=5)
        im.save(src / ("page_done.png" if done else "page.png"))


def root(src):
    """The HQ page of group "panels" with a sticker that waits (their sheet, third picture), and what is done with it. Needs their
    `panels_built_3_hq.jpg` beside the stills or in the storyboards' folder."""
    own = src / "panels_built_3_hq.jpg"
    if not own.exists() and not (OUT / own.name).exists():
        print("G2 left out: no", own.name)
        SHEETS.pop("G2_root_sticker")
        return
    page = Image.open(own if own.exists() else OUT / own.name).convert("RGB").crop((1624, 34, 2424, 484)).resize((1280, 720), Image.LANCZOS)
    page.save(src / "g2_page.png")
    cx, cy, r, deep = 278, 316, 210, page.getpixel((800, 545))
    left, top, gone = (138, 362), (194, 195), (802, 244, 1006, 520)

    def disc(im, at, k):  # GHOST PROTOCOL's sign
        d = round(94 * k)
        sign = page.crop((859, 268, 953, 362)).resize((d, d), Image.LANCZOS)
        mask = Image.new("L", (d, d), 0)
        ImageDraw.Draw(mask).ellipse((2, 2, d - 3, d - 3), fill=255)
        im.paste((0, 0, 0), (at[0] - d // 2 + 5, at[1] - d // 2 + 9), mask.point(lambda v: v // 2))
        im.paste(sign, (at[0] - d // 2, at[1] - d // 2), mask)

    def dashed(im, at):
        for k in range(12):
            ImageDraw.Draw(im).arc((at[0] - 46, at[1] - 46, at[0] + 46, at[1] + 46), k * 30, k * 30 + 18, fill=LIME, width=4)

    def lit(im, reach):  # the wedge between 40 and 20, `reach` px round the sticker
        yy, xx = np.mgrid[0:720, 0:1280]
        ang = (np.degrees(np.arctan2(yy - cy, xx - cx)) + 90) % 360
        rad = np.hypot(xx - cx, yy - cy)
        on = (ang > 218) & (ang < 286) & (rad > 84) & (rad < r - 6) & (np.hypot(xx - left[0], yy - left[1]) < reach)
        a = np.asarray(im, float)
        a[on] = a[on] * 0.5 + np.array((255, 60, 150)) * 0.62
        return Image.fromarray(a.clip(0, 255).astype(np.uint8))

    held = page.copy()
    ImageDraw.Draw(held).rectangle(gone, fill=deep)
    for at in (left, top):
        dashed(held, at)
    disc(held, (610, 330), 1.35)
    held.save(src / "g2_held.png")

    hit = page.copy()
    d = ImageDraw.Draw(hit)
    d.ellipse((left[0] - 50, left[1] - 50, left[0] + 50, left[1] + 50), fill=(84, 24, 60))
    hit = lit(hit, 400)
    rest = [page.crop(b).rotate(a, expand=True, fillcolor=deep, resample=Image.BICUBIC) for b, a in (((600, 252, 794, 514), 9), ((1018, 252, 1214, 514), -11))]
    ImageDraw.Draw(hit).rectangle((590, 244, 1226, 524), fill=deep)
    for im, x in zip(rest, (590, 1010)):
        hit.paste(im.point(lambda v: int(v * 0.6)), (x, 420))
    disc(hit, left, 1.12)
    hit.save(src / "g2_hit.png")

    grow = Image.open(src / "g2_waits.png").convert("RGB").point(lambda v: int(v * 0.5))
    for k, w in ((0.3, 0.30), (0.62, 0.62)):  # the coin on its way
        big = page.crop((cx - r - 9, cy - r - 9, cx + r + 9, cy + r + 9))
        n = round((2 * r + 18) * w)
        mask = Image.new("L", (n, n), 0)
        ImageDraw.Draw(mask).ellipse((1, 1, n - 2, n - 2), fill=130 if w < 0.5 else 255)
        at = (round(577 + (cx - 577) * k), round(444 + (cy - 444) * k))
        grow.paste(big.resize((n, n), Image.LANCZOS), (at[0] - n // 2, at[1] - n // 2), mask)
    grow.save(src / "g2_grow.png")


SHEETS = {
    "E1_back_to_city": ("E1 BACK TO THE CITY, 1.6 s (as built)", 3, [
        ("street1", None, "1  THE VERB PEELS", "0.00-0.15 s", "Word and verb go, the camera moves from the first frame. The photo stays with us.", [("eye", 650, 420, 150)]),
        ("street2", None, "2  UP AND OUT", "0.15-0.60 s", "The dive backwards: over the roofs first, then away. The house slides to its place in the city.", [("eye", 700, 430, 130)]),
        ("won_0.05", None, "3  THE NIGHT: LOAD HERE", "0.60-0.75 s", "All that is left: our block and a face. A finished still, so a long load does no harm.", [("eye", 870, 420, 190)]),
        ("won_0.25", None, "4  THE CITY ROUND THE SAME LIGHT", "0.75-0.90 s", "1300 m across. One block is ours, every other window is theirs.", [("eye", 870, 420, 170)]),
        ("won_0.5", None, "5  RISE", "0.75-1.45 s", "The block keeps its pixel, the photo shrinks beside it, our own ground comes in.", [("eye", 830, 430, 110), ("arrow", 60, 120, 330, 280, C)]),
        ("won_1.0", None, "6  CLOSE: ONE BREATH", "1.45-1.60 s", "The picture we left with (B1). Ground still theirs, Heat still hatched. E2 starts here.", [("eye", 820, 435, 90)]),
        ("lost_0.95", None, "6b  NOBODY CAME BACK", "after a loss", "The frame went to the hand, the camera to REST. The lamp is on again: still to take.", [("eye", 90, 645, 75)]),
    ]),
    "E2_what_changed": ("E2 WHAT CHANGED: A usual win 1.9 s, B everything 3.2 s, C lost 0.3 s (as built)", 3, [
        ("won_1.25", None, "A1  WON: THE GROUND", "0.00-0.60 s", "Close. Our power runs out from our one block: streets white-hot, then in colour, houses behind.", [("eye", 803, 444, 200)]),
        ("won_1.55", None, "A1  IT ARRIVES", "0.60 s", "The largest thing that happens in this edge. Only now the camera starts back.", [("eye", 803, 444, 250)]),
        ("won_2.05", None, "A2  WON: WHO HOLDS IT", "0.68-1.08 s", "Padlock, then chevrons: a level waits (G1). The camera is on its way to REST.", [("eye", 935, 490, 80)]),
        ("won_2.4", None, "A6  PAID: THE HEAT", "1.16-1.46 s", "What was hatched since the pick is filled. Same line, same place, every time.", [("eye", 462, 34, 62)]),
        ("won_2.87", None, "A7  NEXT: A NEW LAMP", "1.54-1.89 s", "What can be taken now and could not before. The eye ends on the next decision.", [("eye", 865, 316, 100), ("arrow", 480, 70, 790, 270, C)]),
        ("raid_2.3", None, "B3  GOT: THE BOSS IS WEAKER", "1.16-1.56 s", "One bar of light on their tower breaks into bits and stays black. First win of a tier 3 site only.", [("eye", 366, 130, 75)]),
        ("raid_2.83", (420, 310, 900, 580), "B4  GOT: A CHOICE WAITS", "1.64-1.84 s", "The same chevrons on our HQ. One sign everywhere: here you may choose.", [("eye", 672, 430, 55)]),
        ("raid_3.15", (0, 450, 480, 720), "B5  GOT: SOMEBODY JOINED", "1.92-2.17 s", "Dealt into the hand. No word: a face is enough.", [("eye", 90, 645, 85)]),
        ("raid_3.85", None, "B7  NEXT: THE RAID", "2.63-3.23 s", "Heat crossed 75. Lamps out, the city falls to half for a beat; what they want stays lit.", [("eye", 735, 52, 85), ("eye", 518, 359, 70)]),
        ("lost_1.35", None, "C  A LOST RUN", "0.00-0.30 s", "Only the price. The site's lamp burns on, the empty place stays until the next pick.", [("eye", 462, 34, 62), ("eye", 930, 528, 70)]),
    ]),
    "G1_level": ("G1 A LEVEL IS GIVEN", 3, [
        ("g1_waits", (720, 340, 1200, 610), "1  IT WAITS", "in E2, 0.10 s", "Two chevrons on the winner's photo. No page, no word, nothing is blocked.", [("eye", 955, 475, 50)]),
        ("g1_hover", (720, 340, 1200, 610), "3  HOVER", "at once", "Sign and photo lift. One word: CHOOSE.", [("eye", 955, 475, 55), ("say", 1010, 440, "CHOOSE")]),
        ("g1_hover", None, "4  THE PHOTO FLIES TO ITS PAGE", "0.00-0.25 s", "From where they stand to the CREW page. The city steps back, as for every panel.", [("arrow", 940, 500, 250, 250, Y), ("box", 60, 95, 258, 325)]),
        ("page", None, "5  FACE TO FACE", "0.15-0.30 s", "The open slot has the sign; the choices lie where the deck lies. (stand-ins)", [("eye", 620, 260, 190), ("arrow", 690, 200, 930, 160, Y)]),
        ("page_done", None, "7-8  IT STICKS, LEVEL 2", "0.00-0.35 s", "The choice flies into the slot, the others drop, then the number ticks.", [("eye", 1068, 160, 90), ("arrow", 960, 220, 260, 350, C)]),
        ("g1_done", (720, 340, 1200, 610), "9  HOME AGAIN", "0.35-0.70 s", "Back to the same place on the map, with the new number for a moment.", [("eye", 955, 475, 50)]),
    ]),
    "G2_root_sticker": ("G2 A STICKER FOR /root: 0.35 there, 0.5 the slap, 0.35 home", 3, [
        ("g2_waits", (337, 270, 817, 540), "1  IT WAITS AT OUR HQ", "in E2, 0.20 s", "The same chevrons. Hover: the house lifts, one word, CHOOSE.", [("eye", 588, 436, 52)]),
        ("g2_grow", None, "2  THE HOUSE IS THE WHEEL", "0.00-0.35 s", "The coin on the map grows into /root: one thing, near or far. The city steps back.", [("eye", 392, 365, 150), ("arrow", 690, 520, 600, 462, C), ("arrow", 330, 330, 285, 316, C)]),
        ("g2_page", None, "3  ONE OF THREE", "as long as wanted", "The page of group panels. The wheel stays, the offers lie beside it.", [("eye", 906, 380, 150)]),
        ("g2_held", None, "4  IN THE HAND", "at once", "A press or a drag takes it off its card. Every free wedge calls; the numbers say when each cracks.", [("eye", 166, 285, 135), ("arrow", 560, 335, 225, 355, Y)]),
        ("g2_hit", None, "5  SLAP", "0.00-0.50 s", "Pressed flat, the wheel gives under it, the wedge lights from the sticker outwards. The others fall.", [("eye", 138, 362, 85), ("arrow", 700, 380, 690, 640, C), ("arrow", 1110, 380, 1120, 640, C)]),
        ("g2_done", None, "6  HOME, OR ON", "0.50-0.85 s", "The wheel is the house again. If the raid or a run was asked for, that comes instead.", [("eye", 577, 444, 60)]),
    ]),
    "G3_new_tier": ("G3 A NEW TIER 2.8 s, THEIR HQ OPENS 5.6 s", 3, [
        ("t0_before", None, "BEFORE", "", "Two sites of tier 1 are ours. All round us it is only dark.", []),
        ("t1_meant", None, "1  WE STEP BACK", "0.00-0.60 s", "To the REST of the larger ground. (1, 2: the dark as deep as it is meant)", [("box", 130, 100, 1090, 670)]),
        ("t_front", None, "2  THE DARK TURNS INTO CITY", "0.75-1.30 s", "Shut ground comes up from black, outwards from our border. Cold: theirs, not ours.", [("arrow", 830, 480, 1010, 590, C), ("arrow", 500, 330, 330, 250, C), ("arrow", 700, 640, 720, 700, C)]),
        ("t3_first", None, "3  LAMPS, ONE BY ONE", "1.45-1.95 s", "Nearest first, each with its name.", [("eye", 640, 640, 75)]),
        ("t4_all", None, "4  THE WORD", "2.10-2.80 s", "TIER 2 OPEN. It peels by itself; nothing waits for it.", [("eye", 840, 555, 110)]),
        ("h1_lamps", None, "6  TIER 3: THE SAME, QUICKER", "0.00-1.40 s", "Two more lamps, no word: something larger comes.", [("eye", 715, 190, 135)]),
        ("h2_lean", (290, 130, 770, 400), "7-8  WE LOOK AT THE TOWER", "1.60-2.95 s", "Lean. Its five bars blink from the top. All burn: each tier 3 site puts one out.", [("eye", 530, 245, 60)]),
        ("h3_open", (290, 130, 770, 400), "9-11  THE WAY IN", "3.10-4.90 s", "The foot splits, a cold light on the road; then our lamp, and the name turns yellow.", [("eye", 560, 250, 85), ("say", 470, 330, "4.20: THE WAY IN slaps on here")]),
        ("h4_rest", None, "12  ONE LAMP AMONG THE OTHERS", "4.90-5.60 s", "Back to REST: it can be picked like any site.", [("eye", 380, 160, 110)]),
    ]),
}

if __name__ == "__main__":
    src = Path(sys.argv[1])
    names = sys.argv[2:] or list(SHEETS)
    if "G1_level" in names:
        page(src)
    if "G2_root_sticker" in names:
        root(src)
    if "G3_new_tier" in names:
        front(src, "t1_wide", "t2_awake", "t_front", [(640, 420), (520, 380), (760, 440)], 330, (70, 90, 130), 0.3)
        front(src, "t1_wide", "t2_awake", "t1_meant", [(0, 0)], -99, (0, 0, 0), 0.3)
    for n in names:
        sheet(src, n, *SHEETS[n])
