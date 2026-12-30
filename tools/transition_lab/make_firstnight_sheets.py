"""Draws the boards of group "firstnight" over the stills of firstnight_stills.tscn: make_firstnight_sheets.py <folder of stills> [sheet ...].
Panel = (still, crop or None, title, time, caption, marks). Marks are in px of the 1280x720 still:
("eye", x, y, r), ("arrow", x0, y0, x1, y1, colour), ("say", x, y, words), ("box", x0, y0, x1, y1), ("no", x, y, r). The folder also holds four frames of today's game (firstnight_today.tscn):
title_today, fight_today, page_today, event_today. Marked "montage" on the sheet = put together here from such frames."""
import math
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "docs/storyboards/transitions"
Y, C, R, W = (252, 226, 42), (110, 230, 240), (240, 60, 70), (240, 240, 245)
ANTON, PLEX = "Anton-Regular", "IBMPlexSansCondensed-Medium"
KEY = "white dashed ring = the eye    arrows = motion    cyan box = kept free for PAUSE, HQ, CREW    (stills of tools/transition_lab/firstnight_stills)"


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


TOWER, HOUSE = (100, 230), (215, 400)
TAG = (18, 6)


def load(src, name):
    return Image.open(src / f"{name}.png").convert("RGB")


def bits(a, b, share, seed=3):
    """`b` stands in cells of 0 and 1 already, the rest is still `a`: `share` of the cells have turned."""
    rng, cell = np.random.default_rng(seed), 20
    out, small = a.copy(), b.resize((1280 // cell, 720 // cell), Image.BILINEAR)
    d, f = ImageDraw.Draw(out), font("ShareTechMono-Regular", 20)
    for y in range(720 // cell):
        for x in range(1280 // cell):
            r = rng.random() * 0.8 + abs(x - 32) / 32 * 0.35  # from the middle outwards
            box = (x * cell, y * cell, (x + 1) * cell, (y + 1) * cell)
            if r < share - 0.25:
                out.paste(b.crop(box), box[:2])
            elif r < share:
                p = small.getpixel((x, y))
                d.rectangle(box, fill=(4, 6, 12))
                d.text((box[0] + 5, box[1] - 1), "01"[int(rng.integers(2))], font=f, fill=tuple(min(255, int(v * 1.6) + 40) for v in p))
    return out


def tag(im, sticker, at=TAG, width=132):
    s = sticker.resize((width, sticker.height * width // sticker.width), Image.LANCZOS)
    im.paste(s, at)
    return im


def practice(src):
    menu, city = load(src, "title_today"), load(src, "title_ours")
    title = ImageChops.lighter(city, menu.point(lambda v: max(0, v - 26) * 255 // 229))
    sticker = menu.crop((114, 296, 304, 378))
    title.save(src / "p_title.png")
    still = city.point(lambda v: v * 45 // 100)
    tag(still.copy(), sticker, (300, 170), 170).save(src / "p_fly.png")
    begin, street = (Image.open(OUT / f"{n}.jpg").convert("RGB").crop(box).resize((1280, 720), Image.LANCZOS)
                     for n, box in (("A5_continue_run", (537, 405, 1062, 700)), ("D4_taken_out", (537, 401, 1061, 693))))  # from approved boards
    for im in (begin, street):
        ImageDraw.Draw(im).rectangle((0, 0, 1280, 60), fill=(8, 9, 18))
    tag(bits(still, begin, 0.8), sticker).save(src / "p_bits.png")
    tag(begin.copy(), sticker).save(src / "p_street.png")
    tag(street.copy(), sticker).save(src / "p_end.png")
    tag(load(src, "fight_today"), sticker).save(src / "p_fight.png")
    home = bits(street, title, 0.75, 5)
    tag(home, sticker, (120, 180), 160).save(src / "p_home.png")


def terminal(src, chosen=False):
    page = load(src, "event_today").crop((24, 132, 1012, 702))
    cam = load(src, "b4_close").resize((316, 178), Image.LANCZOS).convert("L")
    cam = Image.merge("RGB", [cam.point(lambda v, k=k: int(v * k)) for k in (0.75, 1.15, 0.6)])
    d = ImageDraw.Draw(page)
    for box in ((722, 212, 984, 420), (700, 404, 984, 446), (686, 446, 984, 490)):  # the advice pencil
        d.rectangle(box, fill=(4, 8, 24))
    d.rectangle((14, 44, 334, 272), fill=(8, 18, 10))
    page.paste(cam, (16, 70))
    for y in range(70, 248, 4):
        d.line((16, y, 331, y), fill=(6, 20, 8))
    d.text((24, 50), "CAM  OUR DOOR", font=font(PLEX, 16), fill=(150, 230, 90))
    d.rectangle((28, 6, 400, 30), fill=(16, 40, 24))
    d.text((34, 6), "> TERMINAL // THE CELL", font=font(PLEX, 18), fill=(150, 230, 90))
    if chosen:
        d.rectangle((10, 355, 900, 562), fill=(4, 8, 24))
        stamp = Image.new("RGBA", (190, 60), (0, 0, 0, 0))
        ImageDraw.Draw(stamp).text((8, 0), "CHOSEN", font=font(ANTON, 44), fill=(190, 240, 60))
        stamp = stamp.rotate(7, expand=True)
        page.paste(stamp, (400, 288), stamp)
    return page


def event(src):
    for name, box, chosen in (("v_out", (240, 300, 560, 484), False), ("v_page", (500, 150, 1262, 590), False), ("v_chosen", (500, 150, 1262, 590), True)):
        im = load(src, "b4_lean")
        im.paste(terminal(src, chosen).resize((box[2] - box[0], box[3] - box[1]), Image.LANCZOS), box[:2])
        if name != "v_out":
            ImageDraw.Draw(im).line([(HOUSE[0] + 24, HOUSE[1] - 8), (500, 300)], fill=(150, 230, 90), width=3)
        im.save(src / f"{name}.png")


SHEETS = {
    "A3_first_night": ("A3 THE FIRST NIGHT, 8 s once", 3, [
        ("page_today", None, "TODAY", "0.22 s", "A page slides in. No target, no reason, nothing says what is ours.", []),
        ("a3_dim", None, "1  START: THE GLASS FALLS AWAY", "0.0-0.5 s", "Behind the start page stood the city all along. It is dark.", [("eye", 700, 420, 200)]),
        ("a3_us", None, "2  ONE LIGHT: US", "0.5-1.3 s", "One house flickers on, pink, near us: the only warm thing in the city.", [("eye", 930, 560, 170)]),
        ("a3_three", None, "3  OUR THREE SWITCH ON", "1.3-1.9 s", "Harbor, market, mast: district after district from the house outwards.", [("arrow", 900, 480, 560, 400, Y), ("arrow", 980, 470, 1080, 330, Y), ("arrow", 1010, 600, 1180, 660, Y)]),
        ("theirs_front", None, "4a  FIVE BARS, THEN THEIR LAMPS", "2.1-2.6 s", "The tower lights bar by bar; red lamps run out from it and stop at our border.", [("eye", 100, 190, 120), ("arrow", 230, 260, 560, 300, R), ("arrow", 190, 330, 330, 560, R)]),
        ("a3_theirs", None, "4b  ALL THE REST: THEIRS", "2.6-3.2 s", "Two words, two colours of light. Nothing in the picture is anybody else's.", [("eye", 440, 205, 130)]),
        ("a3_down", None, "5  UP, OVER OUR CITY", "3.2-4.5 s", "Words wiped, one camera move. Tower and house never leave the picture.", [("eye", 800, 560, 100), ("arrow", 330, 120, 290, 200, C)]),
        ("a3_choose", None, "6  THE FIRST THING WE DO", "4.5-4.9 s, then the player's time", "Chevrons on our house, and the choice opens. (stand-in for the page of group panels)", [("eye", 657, 540, 60), ("arrow", 655, 480, 645, 400, Y)]),
        ("a3_stuck", None, "7  IT GOES ON THE HOUSE", "0.00-0.35 s after the pick", "The sticker flies home and slaps on: a ring runs out to our border.", [("eye", 657, 530, 60), ("arrow", 640, 300, 660, 470, Y)]),
        ("a3_lamps", None, "8  START HERE", "0.50-1.20 s", "Where the ring crosses the border, lamps fall. One line to each: no advice.", [("eye", 657, 530, 70)]),
        ("a3_end", None, "9  END THERE", "1.35-1.95 s", "Red pencil round the same tower that has stood there all the time.", [("eye", 330, 150, 130)]),
        ("a3_done", None, "10  THE HAND", "1.95-2.55 s", "Three people are dealt, Heat comes in at 0. B1 begins. The words stay until the first pick.", [("eye", 200, 640, 180)]),
    ]),
    "A6_tutorial": ("A6 PRACTICE AND BACK: 1.3 s in, 1.2 s home", 3, [
        ("fight_today", None, "TODAY", "0.25 s", "One grey frame, then a fight with a page of text over it. Its place comes later.", []),
        ("p_title", None, "1  THE TITLE", "before", "SIMULATE is a sticker on a row. (montage: today's menu on the coming city)", [("eye", 205, 337, 110)]),
        ("p_fly", None, "2  THE STICKER COMES OFF", "0.00-0.35 s", "All else goes, the city sinks to a still. The camera does not move. LOAD HERE.", [("eye", 385, 205, 110), ("arrow", 290, 175, 160, 55, Y)]),
        ("p_bits", None, "3  A STREET MADE OF BITS", "0.35-1.10 s", "Not down into the city: 0 and 1 stand up in front of it. (montage)", [("eye", 640, 380, 200), ("arrow", 760, 380, 1050, 380, C), ("arrow", 520, 380, 230, 380, C)]),
        ("p_street", None, "4  A STREET LIKE ANY OTHER", "1.10-1.30 s", "The tag stays top left for the whole run, where Heat is in a real one.", [("eye", 84, 34, 85)]),
        ("p_fight", None, "5  DOORS, ROOMS, FIGHT", "C1, D1, C6 unchanged", "Same doors, same times. Only the tag is new. (12 pages of text: open question)", [("eye", 84, 34, 85), ("box", 926, 0, 1078, 52)]),
        ("p_end", None, "6  THE END OF THE RUN", "D3 / D4, 1.0 s", "Their end picture, no Heat, no lock. The photo always stays: nobody dies here.", [("eye", 700, 330, 170)]),
        ("p_home", None, "7  IT FALLS APART", "0.00-0.85 s", "The tag peels off first, the street drops as bits, the title stood behind it. (montage)", [("eye", 200, 215, 110), ("arrow", 100, 60, 190, 180, Y)]),
        ("p_title", (60, 200, 700, 560), "8  THE NEXT STICKER", "0.85-1.20 s", "SIMULATE is back on its row; the focus goes to OVERTHROW: now for real.", [("eye", 220, 410, 95), ("arrow", 330, 340, 330, 405, C)]),
    ]),
    "B4_hub_event": ("B4 SOMEBODY AT OUR DOOR: 0.8 s in, 0.7 s out", 3, [
        ("event_today", None, "TODAY", "0.25 s and a dive back", "A page on black, a blind camera, SOLACE in its head, and a pencil that gives advice.", [("no", 1135, 240, 60)]),
        ("b4_waits", None, "1  SOMETHING WAITS", "last of the news, 0.15 s", "The sign of a terminal event lands on our house. Nothing is blocked.", [("eye", 575, 440, 65)]),
        ("b4_lean", None, "2  LEAN", "0.00-0.45 s", "Press: a lean towards our house, not a dive. The house ends left, page room right.", [("eye", 215, 400, 80), ("arrow", 578, 442, 270, 405, C)]),
        ("v_out", None, "3  THE PAGE COMES OUT OF THE DOOR", "0.30-0.60 s", "Terminal, as in C4, but it is hung on our own house by a wire. (montage)", [("arrow", 250, 400, 620, 330, C)]),
        ("v_page", None, "4  READ, CHOOSE", "0.80 s, then the player's time", "The camera shows OUR door. Heat, hand and city stay in sight. (montage)", [("eye", 1000, 200, 60), ("box", 926, 0, 1078, 52)]),
        ("v_chosen", None, "5  CHOSEN", "0.00-0.35 s", "Stamp; the other rows go. What came of it is one line in the same page.", [("eye", 850, 390, 120)]),
        ("b4_paid", None, "6  IT GOES WHERE IT BELONGS", "0.35-0.70 s", "Page into the door, camera to REST, and what was gained or paid flies to its place.", [("arrow", 600, 420, 480, 60, C), ("eye", 480, 35, 65)]),
        ("b4_after", None, "7  REST", "0.90 s", "Hatched turns filled. The sign is gone from the house.", [("eye", 480, 35, 65)]),
    ]),
}

if __name__ == "__main__":
    folder = Path(sys.argv[1])
    front(folder, "a3_three", "a3_red", "theirs_front", [TOWER], 620, (170, 30, 40), 1.0)
    practice(folder)
    event(folder)
    for n in sys.argv[2:] or SHEETS:
        sheet(folder, n, *SHEETS[n])
