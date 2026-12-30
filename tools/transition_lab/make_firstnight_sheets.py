"""Draws the boards of group "firstnight" over the stills of firstnight_stills.tscn: make_firstnight_sheets.py <folder of stills> [sheet ...].
Layout and marks: tools/city_view_lab/make_sheets.py. The folder also holds four frames of today's game (firstnight_today.tscn):
title_today, fight_today, page_today, event_today. Marked "montage" on the sheet = put together here from such frames."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageChops, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "city_view_lab"))
import make_answer_sheets as answer
import make_sheets as ms
from make_sheets import ANTON, C, OUT, PLEX, R, ROOT, Y, font

HQ, TOWER, HOUSE = (657, 591), (107, 200), (215, 400)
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
    sign = Image.open(ROOT / "assets/netrun/route/node_terminal.png").convert("RGBA").resize((46, 46), Image.LANCZOS)
    waits = load(src, "b4_rest")
    waits.paste(sign, (596, 396), sign)
    waits.save(src / "v_waits.png")
    for name, box, chosen in (("v_out", (240, 300, 560, 484), False), ("v_page", (500, 150, 1262, 590), False), ("v_chosen", (500, 150, 1262, 590), True)):
        im = load(src, "b4_lean")
        im.paste(terminal(src, chosen).resize((box[2] - box[0], box[3] - box[1]), Image.LANCZOS), box[:2])
        if name != "v_out":
            ImageDraw.Draw(im).line([(HOUSE[0] + 24, HOUSE[1] - 8), (500, 300)], fill=(150, 230, 90), width=3)
        im.save(src / f"{name}.png")


SHEETS = {
    "A3_first_night": ("A3 THE FIRST NIGHT, 8 s once", 3, [
        ("page_today", None, "TODAY", "0.22 s", "A page slides in. No target, no reason, nothing says what is ours.", []),
        ("a3_dim", None, "1  START: THE GLASS FALLS AWAY", "0.0-0.5 s", "Behind the start page stood the city all along. It is dark.", [("eye", 107, 190, 120)]),
        ("theirs_front", None, "2a  FIVE BARS, THEN THEIR LAMPS", "0.5-1.2 s", "The tower lights bar by bar; red lamps run out from it, over roof after roof.", [("eye", 107, 190, 120), ("arrow", 230, 260, 560, 330, R), ("arrow", 190, 330, 330, 560, R)]),
        ("a3_theirs", None, "2b  THE WORD", "1.2-2.0 s", "Every lamp to the edge of the picture is theirs. Then one breath, darker.", [("eye", 440, 165, 130)]),
        ("a3_us", None, "3  ONE LIGHT: US", "2.0-2.9 s", "One house flickers on, pink, near us. The only warm thing in the city.", [("eye", 930, 530, 170)]),
        ("a3_down2", None, "4  UP, OVER OUR CITY", "2.9-4.3 s", "Words wiped, one camera move. Tower and light never leave the picture.", [("eye", 700, 580, 100), ("arrow", 960, 470, 760, 545, C)]),
        ("a3_choose", None, "5  THE FIRST THING WE DO", "4.3-4.9 s, then the player's time", "Chevrons on our house: here you may choose. Three upgrades come out of it.", [("eye", 657, 583, 60), ("arrow", 655, 510, 645, 440, Y)]),
        ("a3_stuck", (320, 360, 960, 720), "6a  IT GOES ON THE HOUSE", "0.00-0.35 s after the pick", "The sticker flies home and slaps on. The other two drop.", [("eye", 657, 580, 60), ("arrow", 640, 400, 655, 520, Y)]),
        ("power_front", (320, 360, 960, 720), "6b  AND THE POWER RUNS OUT", "0.35-1.05 s", "Our own quarter comes up round it, street by street. The player did that.", [("arrow", 700, 560, 780, 520, Y), ("arrow", 610, 600, 540, 580, Y)]),
        ("a3_lamps", None, "7  START HERE", "1.20-1.70 s", "Three lamps fall beside our ground. One line over all three: no advice.", [("eye", 720, 325, 110)]),
        ("a3_end", None, "8  END THERE", "1.85-2.50 s", "Red pencil round the same tower. It has been in sight since the first second.", [("eye", 315, 210, 120)]),
        ("a3_done", None, "9  THE HAND", "2.50-3.10 s", "Three people are dealt, the Heat line comes in at 0. B1 begins. The words stay until the first pick.", [("eye", 200, 640, 180)]),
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
        ("v_waits", None, "1  SOMETHING WAITS", "last of the news, 0.15 s", "The sign of a terminal event lands on our house. Nothing is blocked.", [("eye", 600, 430, 65)]),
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
    answer.front(folder, "a3_dim", "title", "theirs_front", [TOWER], 620, (170, 30, 40), 1.0)
    answer.front(folder, "a3_stuck", "a3_ground", "power_front", [HQ], 90, (255, 235, 150))
    practice(folder)
    event(folder)
    ms.KEY = "white dashed ring = the eye    arrows = motion    cyan box = kept free for PAUSE, HQ, CREW    (stills of tools/transition_lab/firstnight_stills)"
    for n in sys.argv[2:] or SHEETS:
        ms.sheet(folder, n, *SHEETS[n])
