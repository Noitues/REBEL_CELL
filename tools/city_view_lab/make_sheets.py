"""Draws the city group's board sheets from the lab's stills: make_sheets.py <folder of stills> [sheet ...].
Panel = (still, crop or None, title, time, caption, marks). Marks are in px of the 1280x720 still:
("eye", x, y, r), ("arrow", x0, y0, x1, y1, colour), ("say", x, y, words), ("box", x0, y0, x1, y1), ("no", x, y, r)."""
import math
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "docs/storyboards/transitions"
Y, C, R, W = (252, 226, 42), (110, 230, 240), (240, 60, 70), (240, 240, 245)
ANTON, PLEX = "Anton-Regular", "IBMPlexSansCondensed-Medium"
KEY = "white dashed ring = the eye    arrows = motion    cyan box = where the frame ends up    (drawn over stills of tools/city_view_lab)"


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


SHEETS = {
    "city_view": ("CITY VIEW: three directions alone, the mix, six states", 3, [
        ("a", None, "A  LIT GROUND, alone", "", "Ours, theirs and free are plain. Greyed photos and an early JACK IN muddle who and where.", []),
        ("b", None, "B  TWO LINES, alone", "", "Best at saying what the raid is. Two arrows shout on every pick; no name for the place.", []),
        ("c", None, "C  SEND SOMEBODY, alone", "", "Who and where are one move. Empty slots say nothing; without somebody held, nothing to compare.", []),
        ("mix", None, "THE MIX: at rest", "", "A is the ground. Locked crew stand at their sites with a padlock, not in the hand.", []),
        ("s1_start", None, "1  CAMPAIGN START", "", "One lit quarter, three lamps, three people. Room left by the dark is the campaign.", []),
        ("s2_picked", None, "2  SITE PICKED, SOMEBODY SENT", "", "C is the gesture. The Heat it costs is hatched on the same line. Only now JACK IN.", []),
        ("s3_crossing", None, "3  THE RUN CROSSES A RAID LINE", "", "B appears, red only. Camera stays: both places must be in the picture.", []),
        ("s4_one_left", None, "4  EVERYBODY LOCKED BUT ONE", "", "The hand is short, the map is full of faces: the price of holding ground.", []),
        ("s5_after_raid", None, "5  JUST AFTER A RAID, HQ HIT", "", "A dark hole with a struck sign, a crossed photo, three dead bars under the HQ.", []),
        ("s6_corp_open", None, "6  THEIR HQ OPEN, LATE, CROWDED", "", "Eleven sites ours, four to take. Their tower gets the lamp and the yellow name.", []),
    ]),
    "B1_pick_site": ("B1 PICK A SITE, 0.6 s", 3, [
        ("mix", None, "1  AT REST", "before", "Three lamps in the dark. Nothing moves but windows and rain.", [("eye", 935, 528, 70)]),
        ("b1_hover", None, "2  HOVER", "0.0 s, on the frame", "Ring on the coin, lamp a step brighter. No camera, no card.", [("eye", 935, 528, 60), ("box", 405, 235, 1250, 710)]),
        ("b1_half", None, "3  LEAN", "0.0-0.45 s", "Press: other names go at once, their lamps dim. Width x 0.66; the site drifts inwards.", [("arrow", 935, 500, 872, 480, C), ("eye", 869, 486, 60), ("say", 915, 560, "signs are not out yet")]),
        ("b1_end", None, "4  NAME, GIFTS, HEAT", "0.30-0.60 s", "Name slaps 0.30; hatching draws 0.35-0.50; the three signs land 0.45, 0.50, 0.55.", [("eye", 790, 400, 125), ("arrow", 700, 300, 480, 66, C), ("say", 500, 84, "Heat this run adds")]),
        ("b1_end", (0, 440, 498, 720), "5  THE HAND IS NEXT", "0.60 s", "The free photos lift 6 px, once. That is the whole prompt.", [("eye", 142, 640, 110), ("arrow", 90, 575, 90, 545, Y), ("arrow", 205, 575, 205, 545, Y)]),
        ("b1_cross", None, "4b  IT CROSSES A RAID LINE", "0.0-0.6 s", "No lean. City -25 %. Hatching runs over the line, the line goes red, then the red pencil.", [("eye", 480, 35, 60), ("arrow", 460, 72, 145, 370, C), ("say", 20, 440, "0.40-0.60: from where they start")]),
    ]),
    "B2_send_somebody": ("B2 SITE TO WHO GOES, 0.6 s", 3, [
        ("b1_end", None, "1  A SITE IS PICKED", "before", "Free photos in the hand; locked ones stand on the map.", [("eye", 142, 640, 110)]),
        ("b2_lift", None, "2  TAKE A PHOTO", "0.00-0.10 s", "It comes up with a yellow edge and leaves its outline. The site's lamp opens.", [("eye", 105, 610, 90), ("arrow", 150, 560, 560, 520, Y)]),
        ("b2_carry", None, "3a  DRAG", "as long as the hand takes", "The photo hangs from the pointer, leaning with the speed. City still.", [("eye", 570, 560, 90), ("arrow", 640, 540, 770, 480, Y)]),
        ("b2_carry", None, "3b  OR ONE CLICK, OR A NUMBER", "0.10-0.35 s", "Same picture, flown for you: a flat arc from the hand to the site.", [("arrow", 150, 600, 420, 520, Y), ("arrow", 420, 520, 840, 430, Y)]),
        ("s2_picked", None, "4  IT LANDS", "0.35-0.60 s", "Slap beside the coin, 4 degrees off. JACK IN slaps on where the hand is going next.", [("eye", 910, 445, 110), ("arrow", 980, 520, 1130, 650, C), ("say", 990, 480, "0.45: the verb")]),
        ("b2_carry", (440, 360, 1080, 720), "5  LET GO OVER NOTHING", "0.20 s", "Red slash while it hangs over ground that is not free; let go, it flies back to its outline.", [("no", 585, 572, 46), ("arrow", 520, 655, 448, 700, Y)]),
    ]),
    "G5_market": ("G5 MARKET, REPAIR, RECRUIT, 0.5 s", 3, [
        ("mix", None, "1  THE CREW IN HAND", "before", "Tab, or a click on MARKET.", [("eye", 142, 640, 110)]),
        ("g5_market", None, "2  THE HAND IS SWAPPED", "0.00-0.25 s", "Photos drop, goods come up in the same three places; money appears. City untouched.", [("eye", 200, 640, 150), ("arrow", 90, 570, 90, 700, C), ("arrow", 316, 700, 316, 570, Y)]),
        ("g5_use", None, "3  WHAT IT WOULD TOUCH", "hover", "The card lifts; the yellow pencil rings what it changes: here our HQ.", [("eye", 578, 448, 80), ("arrow", 150, 540, 520, 465, Y)]),
        ("g5_done", None, "4  BOUGHT", "0.00-0.50 s", "Card flies to the HQ, one bar lights, the money ticks down. Card is back if there is more.", [("eye", 578, 460, 70), ("arrow", 100, 580, 540, 470, Y), ("say", 170, 492, "$200 to $150")]),
        ("g5_recruit", None, "5  RECRUIT", "0.00-0.50 s", "The card turns over: a face. The hand goes back to SEND with the new photo last.", [("eye", 316, 640, 80), ("arrow", 420, 600, 360, 620, Y)]),
        ("g5_poor", (0, 440, 498, 720), "6  NOT ENOUGH MONEY", "at once", "Red slash over the price; the card does not lift. No words.", [("no", 90, 690, 20), ("no", 202, 690, 20), ("no", 314, 690, 20)]),
    ]),
}

def looks(src, raid):
    """The three looks of the city at rest, each whole, close and in grey, beside the raid board's own picture."""
    names = [("look0", "1  NIGHT MASS", "The raid map's slate roofs. Calm, but ours and theirs differ least."),
             ("look1", "2  LIGHT FROM BELOW   (my pick)", "Dark roofs; light climbs out of the streets, tubes keep to quarters. Closest to the raid's street shots."),
             ("look2", "3  QUARTERS", "Brick, ochre, slate, plum. Most variety, but by day paint, not by night light.")]
    out = Image.new("RGB", (1600, 1500), (13, 16, 24))
    d = ImageDraw.Draw(out)
    d.text((8, 2), "THE CITY AT REST: three looks", font=font(ANTON, 22), fill=Y)
    for i, (key, title, words) in enumerate(names):
        im, y = Image.open(src / f"{key}.png").convert("RGB"), 40 + i * 400
        out.paste(im.resize((640, 360), Image.LANCZOS), (8, y))
        out.paste(im.crop((560, 230, 880, 410)).resize((640, 360), Image.NEAREST), (656, y))
        out.paste(im.crop((240, 80, 1240, 642)).convert("L").resize((288, 162), Image.LANCZOS), (1304, y))
        d.text((10, y + 362), title, font=font(ANTON, 19), fill=W)
        d.text((330, y + 366), words, font=font(PLEX, 16), fill=(190, 196, 206))
        d.text((1304, y + 166), "in grey", font=font(PLEX, 15), fill=C)
    for x, (path, words) in zip((8, 656), ((raid / "wall_05a.png", "the raid board, far"), (raid / "wall_06a.png", "the raid board, close"))):
        im = Image.open(path).convert("RGB")
        out.paste(im.resize((448, 252), Image.LANCZOS), (x, 1240))
        d.text((x + 456, 1240), words, font=font(PLEX, 16), fill=C)
    out.save(OUT / "city_looks.jpg", quality=90)


if __name__ == "__main__" and len(sys.argv) > 2 and sys.argv[2] == "looks":
    looks(Path(sys.argv[1]), Path(sys.argv[3]))
elif __name__ == "__main__":
    for n in sys.argv[2:] or SHEETS:
        sheet(Path(sys.argv[1]), n, *SHEETS[n])
