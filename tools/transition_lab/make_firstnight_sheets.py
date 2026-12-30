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


def ring(im, mid, r):
    """PLACEHOLDER for the four-wedge fight: 12 wedges, ours and theirs in turn, three needles; no look, only what is where."""
    d = ImageDraw.Draw(im)
    x, y = mid
    for i in range(12):
        ours = i % 2 == 0
        edge, fill = ((255, 180, 50), (58, 40, 12)) if ours else ((90, 200, 215), (14, 44, 52))
        d.pieslice((x - r, y - r, x + r, y + r), i * 30 - 104, i * 30 - 76, fill=fill, outline=edge, width=3)
        a = math.radians(i * 30 - 90)
        d.text((x + math.cos(a) * r * 0.74, y + math.sin(a) * r * 0.74), "8" if ours else "12", font=font(ANTON, r // 7), fill=(240, 240, 245), anchor="mm")
    d.ellipse((x - r * 0.45, y - r * 0.45, x + r * 0.45, y + r * 0.45), fill=(8, 9, 16), outline=(70, 74, 90), width=2)
    for k in range(3):
        a = math.radians(k * 120 - 90)
        p, q = (x + math.cos(a) * r * 1.03, y + math.sin(a) * r * 1.03), (math.cos(a), math.sin(a))
        d.polygon([p, (p[0] + q[0] * 20 - q[1] * 12, p[1] + q[1] * 20 + q[0] * 12), (p[0] + q[0] * 20 + q[1] * 12, p[1] + q[1] * 20 - q[0] * 12)], fill=W)
    d.text((x, y), "PLACEHOLDER", font=font(ANTON, max(12, r // 8)), fill=R, anchor="mm")


def room(src, fight=True):
    """A room in our house (stand-in): its far window looks out on the same city and the same helix."""
    im = Image.new("RGB", (1280, 720), (17, 13, 22))
    d = ImageDraw.Draw(im)
    far = (250, 110, 1030, 470)
    for quad, col in (([(0, 0), far[:2], (far[0], far[3]), (0, 720)], (38, 20, 36)), ([(1280, 0), (far[2], far[1]), far[2:], (1280, 720)], (27, 16, 30)),
                      ([(0, 720), (far[0], far[3]), far[2:], (1280, 720)], (24, 16, 22)), ([(0, 0), far[:2], (far[2], far[1]), (1280, 0)], (12, 10, 17))):
        d.polygon(quad, fill=col)
    out = load(src, "a6_out").resize((far[2] - far[0], (far[2] - far[0]) * 9 // 16), Image.LANCZOS).crop((0, 0, far[2] - far[0], far[3] - far[1]))
    im.paste(out, far[:2])
    for x in range(far[0], far[2] + 1, 195):
        d.line((x, far[1], x, far[3]), fill=(8, 8, 12), width=9)
    d.rectangle(far, outline=(8, 8, 12), width=11)
    d.line([(0, 60), (250, 134)], fill=(255, 90, 170), width=6)  # our tube of light
    if fight:
        im = im.point(lambda v: v * 62 // 100)
        ring(im, (640, 285), 215)
        d = ImageDraw.Draw(im)
        for i in range(5):
            d.rounded_rectangle((300 + i * 138, 560, 428 + i * 138, 715), 8, fill=(22, 24, 34), outline=(255, 180, 50), width=3)
    return im


def through(src):
    """The room seen in a real window of our house."""
    wall, inside = load(src, "a6_wall"), room(src, False)
    quad = [(541, 195), (805, 322), (788, 707), (547, 504)]
    rows = []
    for (x, y), (u, v) in zip(quad, [(0, 0), (1280, 0), (1280, 720), (0, 720)]):
        rows += [[x, y, 1, 0, 0, 0, -u * x, -u * y], [0, 0, 0, x, y, 1, -v * x, -v * y]]
    k = np.linalg.solve(np.array(rows, float), np.array([0, 0, 1280, 0, 1280, 720, 0, 720], float))
    mask = Image.new("L", wall.size, 0)
    ImageDraw.Draw(mask).polygon(quad, fill=255)
    wall.paste(inside.transform(wall.size, Image.PERSPECTIVE, tuple(k), Image.BICUBIC), (0, 0), mask)
    ImageDraw.Draw(wall).polygon(quad, outline=(255, 120, 190), width=6)
    return wall


def tag(im, sticker, at=TAG, width=132):
    s = sticker.resize((width, sticker.height * width // sticker.width), Image.LANCZOS)
    im.paste(s, at)
    return im


def practice(src):
    menu, city = load(src, "title_today"), load(src, "title_ours")
    title = ImageChops.lighter(city, menu.point(lambda v: max(0, v - 26) * 255 // 229))
    sticker = menu.crop((114, 296, 304, 378))
    title.save(src / "p_title.png")
    for name, still in (("p_near", load(src, "a6_near")), ("p_house", load(src, "a6_house")), ("p_window", through(src)), ("p_room", room(src)), ("p_teach", room(src)), ("p_won", room(src, False))):
        tag(still, sticker).save(src / f"{name}.png")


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
    "A3_first_night": ("A3 THE FIRST NIGHT, 8 s once, one take", 3, [
        ("page_today", None, "TODAY", "0.22 s", "A page slides in. No target, no reason, nothing says what is ours.", []),
        ("a3_dim", None, "1  START: THE GLASS FALLS AWAY", "0.0-0.5 s", "The city we have seen since the title, its lights still out as A2 left it.", [("eye", 700, 420, 200)]),
        ("a3_us", None, "2  ONE LIGHT: US", "0.5-1.3 s", "One house flickers on, pink, near us: the only warm thing in the city.", [("eye", 930, 560, 170)]),
        ("a3_three", None, "3  OUR THREE SWITCH ON", "1.3-1.9 s", "Harbor, market, mast: district after district from the house outwards.", [("arrow", 900, 480, 560, 400, Y), ("arrow", 980, 470, 1080, 330, Y), ("arrow", 1010, 600, 1180, 660, Y)]),
        ("theirs_front", None, "4a  FIVE RUNGS, THEN THEIR LAMPS", "2.1-2.6 s", "Solace's helix lights rung by rung; red lamps run out from it to our border.", [("eye", 100, 190, 120), ("arrow", 230, 260, 560, 300, R), ("arrow", 190, 330, 330, 560, R)]),
        ("a3_theirs", None, "4b  ALL THE REST: THEIRS", "2.6-3.2 s", "Two words, two colours of light. Nothing in the picture is anybody else's.", [("eye", 440, 205, 130)]),
        ("a3_down", None, "5  UP, OVER OUR CITY", "3.2-4.5 s", "The same take goes on, out of the title's height. House and helix stay in sight.", [("eye", 800, 560, 100), ("arrow", 330, 120, 290, 200, C)]),
        ("a3_choose", None, "6  THE FIRST THING WE DO", "4.5-4.9 s, then the player's time", "Chevrons on our house, and the choice opens. (stand-in for the page of group panels)", [("eye", 657, 540, 60), ("arrow", 655, 480, 645, 400, Y)]),
        ("a3_stuck", None, "7  IT GOES ON THE HOUSE", "0.00-0.35 s after the pick", "The sticker flies home and slaps on: a ring runs out to our border.", [("eye", 657, 530, 60), ("arrow", 640, 300, 660, 470, Y)]),
        ("a3_lamps", None, "8  START HERE", "0.50-1.20 s", "Where the ring crosses the border, lamps fall. One line to each: no advice.", [("eye", 657, 530, 70)]),
        ("a3_end", None, "9  END THERE", "1.35-1.95 s", "Red pencil round the same helix that has stood there all the time.", [("eye", 330, 150, 130)]),
        ("a3_done", None, "10  THE HAND", "1.95-2.55 s", "Three people are dealt, Heat comes in at 0. B1 begins. The words stay until the first pick.", [("eye", 200, 640, 180)]),
    ]),
    "A6_tutorial": ("A6 PRACTICE AT HOME: 1.9 s in, 1.5 s back, one take", 3, [
        ("fight_today", None, "TODAY", "0.25 s", "One grey frame, then a fight with a page of text over it. Its place comes later.", []),
        ("p_title", None, "1  THE TITLE", "before", "The real city seen low; our house is the pink light. (montage: today's menu)", [("eye", 205, 337, 110)]),
        ("p_near", None, "2  WE FLY HOME", "0.15-0.90 s", "Not into their ground: to our own house. SIMULATE comes along as a tag.", [("eye", 740, 420, 120), ("arrow", 1120, 640, 860, 480, C), ("arrow", 300, 640, 600, 480, C)]),
        ("p_house", None, "3  ONE WINDOW IS LIT PINK", "0.90-1.35 s", "The same house all the way; it grows till it fills the picture.", [("eye", 740, 330, 90)]),
        ("p_window", None, "4  IN BY THE WINDOW", "1.35-1.70 s", "The room stands behind the glass before we are there. (room: stand-in)", [("eye", 670, 430, 150)]),
        ("p_room", None, "5  A ROOM OF OURS", "1.70-1.90 s", "Out of its far window: the same city, the same helix. (ring: PLACEHOLDER)", [("eye", 640, 285, 240), ("box", 926, 0, 1078, 52)]),
        ("p_teach", (300, 40, 980, 422), "6  ONE FACT AT A TIME", "the player's time", "Pencil at the wedge it is about, never a page over the ring. (words: proposal)", [("arrow", 420, 95, 490, 178, Y), ("say", 312, 62, "HITS BOTH NEIGHBOURS")]),
        ("p_won", None, "7  WON: OUT THE SAME WAY", "0.00-1.10 s", "The ring is put away, the camera goes back by the window and up. Nothing is kept.", [("arrow", 640, 380, 640, 640, C)]),
        ("p_title", (60, 200, 700, 560), "8  THE NEXT STICKER", "1.10-1.50 s", "SIMULATE is back on its row; the focus goes to OVERTHROW: now for real.", [("eye", 220, 410, 95), ("arrow", 330, 340, 330, 405, C)]),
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
