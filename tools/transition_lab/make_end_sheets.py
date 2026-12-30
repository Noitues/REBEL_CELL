"""Draws the boards of group "end" (H1, H3, H6) over stills of the city with their tower in it: make_end_sheets.py <folder of stills> <folder with
won_file.png, lost_file.png: today's case files>. Photos, words and papers are laid on here. Layout: tools/city_view_lab/make_sheets.py."""
import random
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "city_view_lab"))
import make_sheets as ms
from make_sheets import C, W, Y, ANTON, PLEX, ROOT, font

PINK, RED, PAPER = (255, 70, 150), (235, 40, 50), (236, 230, 214)
FACE = {"ROOK": "wrecker", "HEX": "ghost", "DRIFT": "breaker", "FLINT": "rigger", "ONYX": "hivemind", "MOTH": "phantom"}
SRC = Path(".")


def still(name, dark=1.0):
    return Image.open(SRC / f"{name}.png").convert("RGB").point(lambda v: int(v * dark))


def lay(im, thing, mid, tilt):
    t = thing.rotate(tilt, Image.BICUBIC, expand=True)
    im.paste(t, (round(mid[0] - t.width / 2), round(mid[1] - t.height / 2)), t)


def photo(im, who, mid, h, tilt=3, lost=False, name=True, face=1.0):
    """A polaroid; of somebody lost only the frame, so that what is behind shows through (`face`: how much of the face is left)."""
    k = 4
    w = round(h * 0.8)
    p = Image.new("RGBA", (w * k, h * k), (*PAPER, 255))
    d = ImageDraw.Draw(p)
    box = (round(w * k * 0.07), round(h * k * 0.06), round(w * k * 0.93), round(h * k * 0.76))
    if lost:
        d.rectangle(box, fill=(0, 0, 0, 0))
    else:
        f = Image.open(ROOT / f"assets/portraits/prints_{FACE[who]}.jpg").convert("RGB").crop((0, 0, 240, 226)).point(lambda v: min(255, int(v * 1.35)))
        p.paste(f.resize((box[2] - box[0], box[3] - box[1]), Image.LANCZOS), box[:2])
    if name:
        f = font("PermanentMarker-Regular", round(h * k * 0.135))
        d.text((w * k / 2 - d.textlength(who, font=f) / 2, h * k * 0.79), who, font=f, fill=(20, 20, 26))
    p = p.resize((w, h), Image.LANCZOS)
    shade = Image.new("RGBA", p.size, (0, 0, 0, 0))
    shade.paste((0, 0, 0, 150), (0, 0), p.getchannel("A"))
    lay(im, shade, (mid[0] + h * 0.03, mid[1] + h * 0.04), tilt)
    lay(im, p, mid, tilt)


def sticker(im, words, mid, px, col, tilt=-4):
    f = font(ANTON, px)
    w = round(f.getlength(words)) + 60
    p = Image.new("RGBA", (w, px * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(p)
    at = (30, round(px * 0.2))
    d.text(at, words, font=f, fill=(245, 243, 235), stroke_width=max(5, px // 6), stroke_fill=(245, 243, 235))
    d.text(at, words, font=f, fill=(14, 12, 20), stroke_width=max(3, px // 11), stroke_fill=(14, 12, 20))
    d.text(at, words, font=f, fill=col)
    lay(im, p, mid, tilt)


def pencil(im, pts, col=Y, w=9):
    d = ImageDraw.Draw(im)
    r = random.Random(3)
    for a, b in zip(pts, pts[1:]):
        for i in range(60):
            x, y = a[0] + (b[0] - a[0]) * i / 59 + r.uniform(-1, 1), a[1] + (b[1] - a[1]) * i / 59 + r.uniform(-1, 1)
            s = w / 2 * r.uniform(0.75, 1.1)
            d.ellipse((x - s, y - s, x + s, y + s), fill=col)


def heat(im, now=88):
    d = ImageDraw.Draw(im)
    d.text((236, 14), "HEAT", font=font(ANTON, 20), fill=(200, 205, 215))
    d.text((284, 6), str(now), font=font(ANTON, 30), fill=(255, 122, 26))
    d.rectangle((340, 22, 900, 42), fill=(40, 18, 22))
    d.rectangle((340, 22, 340 + 5.6 * now, 42), fill=(255, 122, 26))
    for x in (480, 620, 760, 899):
        d.line((x, 16, x, 48), fill=(235, 235, 240), width=2)


def struck(im, box, place, who, side=1):
    """A light of theirs that we put out: our pencil over it, whose work and where."""
    x0, y0, x1, y1 = box
    pencil(im, [(x0, y0), (x1, y1)]); pencil(im, [(x1, y0), (x0, y1)])
    x = x1 + 62 if side > 0 else x0 - 62
    photo(im, who, (x + 70 * side, (y0 + y1) / 2), 130, 4 * side)
    f = font(ANTON, 30)
    d = ImageDraw.Draw(im)
    tx = x + 134 if side > 0 else x - 134 - f.getlength(place)
    d.text((tx, (y0 + y1) / 2 - 14), place, font=f, fill=Y, stroke_width=3, stroke_fill=(10, 10, 16))


def verb(im, words):
    sticker(im, words, (1130, 648), 34, PINK, -2)


def fall_of_bits(im, seed=4, n=420, low=720, cols=((255, 60, 70), (255, 220, 210), (120, 20, 40))):
    d = ImageDraw.Draw(im)
    r = random.Random(seed)
    for _ in range(n):
        x, y = r.gauss(900, 150), r.triangular(60, low, 330)
        d.text((x, y), r.choice("01"), font=font("ShareTechMono-Regular", r.choice((13, 16, 21))), fill=r.choice(cols))


def sheet_of(name, box):
    return Image.open(SRC / "today" / name).convert("RGBA").crop(box)


def papers(im, n, seed, big=1.0, src=(522, 270), spread=(560, 300)):
    r = random.Random(seed)
    for i in range(n):
        t = r.random() ** 1.5
        x, y = src[0] + r.gauss(0, 1) * spread[0] * (0.08 + t), src[1] - 40 + t * spread[1] + r.uniform(-90, 60)
        s = (2 + 16 * t * t) * big
        dim = r.uniform(0.5, 1)
        p = Image.new("RGBA", (max(2, round(s * r.uniform(0.35, 1))), max(2, round(s * 1.3))), (*[round(c * dim) for c in PAPER], 255))
        lay(im, p, (x, y), r.uniform(0, 180))


def torn(p, seed=5):
    """The sheet without its lower corner: it left the building in a hurry."""
    m = Image.new("L", p.size, 255)
    d = ImageDraw.Draw(m)
    r = random.Random(seed)
    w, h = p.size
    line = [(w * i / 14, h - 14 - (0 if i < 7 else (i - 7) * 15) - r.uniform(0, 16)) for i in range(15)]
    d.polygon(line + [(w, h), (0, h)], fill=0)
    p.putalpha(m)
    return p


def pictures():
    out = {}
    crew = ["ROOK", "HEX", "DRIFT", "FLINT", "ONYX", "MOTH"]
    gone = {"HEX", "ONYX"}

    im = still("rest1", 0.5)
    im.paste(still("rest1").crop((215, 45, 365, 225)), (215, 45))
    heat(im); photo(im, "ROOK", (372, 168), 104)
    ImageDraw.Draw(im).text((44, 672), "> jack --to SOLACE_HQ", font=font("ShareTechMono-Regular", 24), fill=C)
    out["h1_press"] = im
    for k in ("dive1", "dive2"):
        im = still(k); heat(im); photo(im, "ROOK", (90, 640), 104); out["h1_" + k] = im
    im = still("face"); photo(im, "ROOK", (90, 640), 104); out["h1_land"] = im
    im = still("tele")
    struck(im, (536, 326, 736, 457), "COIL STATION", "HEX")
    struck(im, (544, 98, 730, 211), "SMOKE YARD", "DRIFT")
    out["h1_up"] = im
    im = still("face")
    for box in ((657, 304, 719, 344), (657, 232, 715, 267)):
        pencil(im, [box[:2], box[2:]], w=5); pencil(im, [(box[2], box[1]), (box[0], box[3])], w=5)
    out["h1_count"] = im
    im = still("foot"); photo(im, "ROOK", (776, 456), 92, 4); out["h1_gate"] = im
    im = still("foot")
    photo(im, "ROOK", (476, 456), 92, -5, lost=True); photo(im, "MOTH", (392, 462), 92, 6, lost=True)
    photo(im, "FLINT", (776, 452), 100, 3)
    out["h1_again"] = im

    im = still("face", 0.5)
    fall_of_bits(im); photo(im, "ROOK", (300, 380), 230, -3); out["h3_bits"] = im
    im = still("half_off"); photo(im, "ROOK", (300, 380), 230, -3); out["h3_off"] = im
    im = still("dead"); 
    d = ImageDraw.Draw(im); d.rectangle((655, 572, 740, 622), fill=(6, 7, 14))
    photo(im, "ROOK", (300, 380), 230, -3); out["h3_dead"] = im
    im = still("climb"); photo(im, "ROOK", (300, 380), 230, -3); out["h3_climb"] = im
    im = still("won"); photo(im, "ROOK", (520, 400), 210, -3); sticker(im, "TAKEN", (526, 548), 54, Y); out["h3_taken"] = im
    im = still("rise"); photo(im, "ROOK", (566, 440), 84, -3); out["h3_rise"] = im
    out["h3_red"], out["h3_front"], out["h3_all"] = still("f_red"), still("f0"), still("f1")
    im = still("f3")
    small = im.copy()
    for i, who in enumerate(crew[1:]):
        photo(im, who, (100 + i * 128, 610), 138, (-3, 4, -2, 3, -4)[i], lost=who in gone)
    out["h3_row"] = im.copy()
    photo(im, "ROOK", (762, 588), 184, 2)
    sticker(im, "OVERTHROWN", (1010, 470), 78, Y, -4)
    out["h3_word"] = im.copy()
    verb(im, "THEIR FILE")
    out["h3_end"] = im

    won = torn(sheet_of("won_file.png", (664, 140, 1092, 690)))
    im = still("f3"); papers(im, 260, 2); out["h6_out"] = im
    im = still("f3"); papers(im, 900, 6, 2.6, spread=(760, 560)); out["h6_snow"] = im
    im = still("f3", 0.85); papers(im, 500, 9, 2.6, spread=(760, 620)); lay(im, won, (690, 372), -7); out["h6_lands"] = im
    im = im.copy(); sticker(im, "CASE CLOSED", (770, 420), 74, Y, 7); out["h6_ours"] = im
    im = im.copy()
    left = sheet_of("won_file.png", (20, 322, 556, 440)); lay(im, left.resize((456, 100)), (232, 560), 5)
    for i, who in enumerate(crew):
        photo(im, who, (70 + i * 66, 470), 84, (-4, 3)[i % 2], lost=who in gone, name=False)
    sticker(im, "MAIN MENU", (1130, 600), 30, Y, -2); sticker(im, "NEW CAMPAIGN", (1110, 662), 30, PINK, -2)
    out["h6_rest"] = im
    dark = still("f_lost", 0.8)
    out["h6_dark"] = dark
    file = Image.open(SRC / "today" / "lost_file.png").convert("RGBA").crop((30, 100, 1262, 712))
    shut = Image.new("RGBA", (1060, 540), (199, 170, 118, 255))
    ImageDraw.Draw(shut).rectangle((0, 0, 1059, 539), outline=(120, 96, 60), width=4)
    d = ImageDraw.Draw(shut)
    d.rectangle((560, 90, 960, 190), fill=PAPER)
    d.text((580, 104), "AUDIT\nSUBJECT: REBEL_CELL", font=font("CourierPrime-Bold", 26), fill=(30, 30, 34))
    im = dark.copy(); lay(im, shut, (640, 60), 2); out["h6_drop"] = im
    im = dark.copy(); lay(im, file.resize((1100, 546), Image.LANCZOS), (640, 390), 0); out["h6_file"] = im
    for k, v in out.items():
        v.save(SRC / f"{k}.png")


SHEETS = {
    "H1_their_hq": ("H1 THEIR HQ: first time 8.8 s, again 3.9 s", 3, [
        ("h1_press", None, "1  EVERYTHING ELSE GOES OUT", "0.00-0.50 s", "JACK IN. Lamps, names, hand go. One line is typed; no terminal window.", [("eye", 284, 120, 85)]),
        ("h1_dive1", None, "2  WE DO NOT GO DOWN, WE GO AT IT", "0.50-1.40 s", "The slant levels out. Along our own lit avenue first, then into their dark.", [("eye", 640, 300, 110), ("arrow", 640, 700, 640, 470, C)]),
        ("h1_dive2", None, "2b  THE HORIZON COMES UP", "1.40-2.60 s", "Everything sinks, only the tower grows: 100 px high at the start, taller than the screen soon.", [("eye", 640, 300, 160), ("arrow", 420, 330, 420, 250, C), ("arrow", 860, 330, 860, 250, C)]),
        ("h1_land", None, "3  THE STREET. WE STOP", "2.60-3.10 s", "Eye level, for the first time in front of it. The photo is as small as we are.", [("eye", 700, 590, 60)]),
        ("h1_up", None, "4  WE LOOK UP: OUR WORK", "3.25-5.35 s", "Board by board. Two are out: pencil strikes them, with the place that did it and who won it.", [("arrow", 300, 690, 300, 60, C)]),
        ("h1_count", None, "5  WHAT IS LEFT", "5.35-6.25 s", "Three red ones. That is the fight to come. Still picture: the load is hidden here.", [("eye", 680, 240, 200)]),
        ("h1_gate", None, "6  DOWN TO THE GATE", "6.25-6.95 s", "Fast. The photo slaps on the wall beside the only white light in their city.", [("arrow", 960, 80, 960, 440, C), ("eye", 720, 455, 110)]),
        ("h1_again", None, "AGAIN: SOMEBODY WAS HERE", "1.50-2.60 of 3.9 s", "No look up. The frames of those who fell here hang by the gate; the new photo goes on the other side.", [("eye", 434, 460, 120), ("eye", 776, 455, 75)]),
        ("up", None, "LEFT OUT: THE CLOSE LOOK UP", "", "Tried: steeper is mightier, but the boards fold together and cannot be counted.", [("no", 640, 330, 130)]),
    ]),
    "H3_won": ("H3 WON, 15 s", 3, [
        ("h3_bits", None, "1-2  THE WHEEL FALLS", "0.00-1.50 s", "Last hit, one still breath, then boss and cards run down as bits. Behind them: the tower.", [("eye", 900, 330, 150)]),
        ("h3_off", None, "3  THEIR LIGHTS GO OUT", "1.70-3.30 s", "From the top, board by board, windows with them. The gate last.", [("arrow", 860, 120, 860, 560, C)]),
        ("h3_dead", None, "4  NOTHING", "3.30-4.30 s", "The darkest picture of the campaign. Only rain, and who did it.", [("eye", 690, 370, 220)]),
        ("h3_climb", None, "5  OURS CLIMB", "4.30-6.30 s", "Gate, then storey by storey, every board in another of our colours; it runs down the street to us.", [("arrow", 860, 560, 860, 120, Y)]),
        ("h3_taken", None, "6  ROOK STAYS HERE", "6.30-7.10 s", "The words and the wall of every house we took. This is the last one.", [("eye", 520, 430, 150)]),
        ("h3_rise", None, "7  BACK THE WAY WE CAME IN", "7.10-9.10 s", "H1's path in reverse, up and out. The tower keeps its place in the picture.", [("eye", 640, 310, 160), ("arrow", 640, 500, 640, 690, C)]),
        ("h3_front", None, "8  AND THE CITY?", "9.10-9.30 s", "Our ground lies lit in front, their dark round the tower.", [("eye", 522, 330, 120)]),
        ("h3_all", None, "8b  IT RUNS", "9.30-11.70 s", "One front from the tower, street by street, until nothing of theirs is left.", [("arrow", 640, 330, 980, 380, Y), ("arrow", 420, 330, 180, 390, Y)]),
        ("h3_row", None, "9  WHO WE ARE, WHO IS MISSING", "11.90-13.70 s", "All who were ever with us. Where a face is gone, the lit city shows through the frame.", [("eye", 100, 600, 80), ("eye", 484, 600, 80)]),
        ("h3_word", None, "10  THE WORD OF THE TITLE SCREEN", "13.90-14.30 s", "Who did it comes last and largest. OVERTHROW was the first button; this is its answer.", [("eye", 1010, 470, 190)]),
        ("h3_end", None, "AT REST, AS LONG AS YOU LIKE", "from 14.80 s", "Nothing goes on by itself. THEIR FILE leads to H6.", []),
        ("h3_red", None, "FOR COMPARISON: BEFORE", "", "The same picture an hour earlier. H7 and the title can use both.", []),
    ]),
    "H6_case_file": ("H6 THE CASE FILE: won 3.2 s, lost 2.4 s", 3, [
        ("h6_out", None, "WON 1  THEIR WINDOWS OPEN", "0.00-0.60 s", "Nobody files anything there any more: the tower empties itself into the street.", [("eye", 522, 280, 130)]),
        ("h6_snow", None, "WON 2  IT SNOWS PAPER", "0.60-1.60 s", "Their files over our lights, the nearest as large as a hand.", [("arrow", 700, 200, 860, 480, C)]),
        ("h6_lands", None, "WON 3  ONE IS ABOUT US", "1.60-2.10 s", "It lands before our eyes: no folder, torn off, without a signature.", [("eye", 690, 330, 210)]),
        ("h6_ours", None, "WON 4  WE CLOSE THE CASE", "2.25-2.60 s", "The words they stamp on a beaten cell, as OUR sticker, on THEIR paper.", [("eye", 770, 420, 200)]),
        ("h6_rest", None, "WON 5  AT REST", "2.70-3.20 s", "Crew and story land beside it. The city stays in sight. Same facts as today.", []),
        ("h6_dark", None, "LOST 1  THE LOCK GOES OUT", "0.00-0.40 s", "After H4 (or H5): our ground is dark, their tower burns.", [("eye", 522, 280, 120)]),
        ("h6_drop", None, "LOST 2  IT COMES FROM ABOVE", "0.40-0.90 s", "Closed, flat, heavy. It lands on the city with one knock.", [("arrow", 640, 180, 640, 560, C)]),
        ("h6_file", None, "LOST 3-4  OPENED AND STAMPED", "0.90-2.40 s", "Today's file and moves, a little quicker: cover, stamp, notes. City instead of a desk.", [("eye", 1010, 290, 120)]),
        ("won_today", None, "TODAY, WON", "0.9 s", "The same neat file as for a lost campaign, over a photo in which nothing happened.", []),
    ]),
}


if __name__ == "__main__":
    SRC = Path(sys.argv[1])
    ms.KEY = "white dashed ring = the eye    arrows = motion    (stills of a trial tower in the city view; photos, words, paper laid on)"
    Image.open(SRC / "today" / "won_file.png").convert("RGB").save(SRC / "won_today.png")
    pictures()
    for name in sys.argv[2:] or SHEETS:
        ms.sheet(SRC, name, *SHEETS[name])
