"""Makes the sheets of the fight's boards (docs/storyboards/transitions/fight_*.jpg) from the grey-box stills of fight_stand.tscn.

    python3 tools/fight_lab/make_fight_sheets.py <folder with the stills>

Plain layout only: zones, sizes and order. It decides no look.
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "docs/storyboards/transitions"
FONTS = ROOT / "assets/fonts"
PALE, YELLOW, CYAN, RED, GREY = (232, 234, 238), (255, 220, 60), (120, 215, 235), (255, 90, 80), (150, 158, 170)
CX, CY, PX = 640, 332, 144.6  # the ring's middle on the still and pixels per metre (camera of staging a)


def font(size, bold=False):
    return ImageFont.truetype(str(FONTS / ("Anton-Regular.ttf" if bold else "IBMPlexSansCondensed-Medium.ttf")), size)


def words(d, x, y, text, f, fill, width):
    line = ""
    for w in text.split():
        if d.textlength((line + " " + w).strip(), font=f) > width:
            d.text((x, y), line, font=f, fill=fill)
            y += int(f.size * 1.22)
            line = w
        else:
            line = (line + " " + w).strip()
    d.text((x, y), line, font=f, fill=fill)
    return y + int(f.size * 1.22)


def zone(d, box, title, lines=(), edge=CYAN):
    d.rectangle(box, fill=(12, 17, 25, 215), outline=edge, width=2)
    d.text((box[0] + 10, box[1] + 5), title, font=font(17, True), fill=edge)
    y = box[1] + 30
    for t in lines:
        y = words(d, box[0] + 10, y, t, font(16), PALE, box[2] - box[0] - 18)


def at(r, clock):
    a = math.radians(-90 + 30 * clock)
    return CX + r * math.cos(a), CY + r * math.sin(a)


def rest(src, notes=True):
    """The fight at rest with every zone of the screen in its place (1280 x 720)."""
    im = Image.open(src / "start_3.png").convert("RGB")
    d = ImageDraw.Draw(im, "RGBA")
    zone(d, (18, 16, 330, 84), "WE: DRIFT, 15 of 15", ["health as 15 pips; what this turn costs is struck"])
    zone(d, (18, 94, 330, 158), "CREW, once each", ["HEX: jam 3     ROOK: charge 9"])
    for i in range(5):
        x, y = 18 + 160 * (i % 2), 170 + 148 * (i // 2)
        zone(d, (x, y, x + 150, y + 138), "CARD %d" % (i + 1), ["name, what it adds for each of the four kinds"] if i == 0 else [])
    zone(d, (178, 466, 328, 520), "DRAW 5  USED 0")
    zone(d, (178, 530, 328, 604), "UNDO", ["Z"])
    zone(d, (952, 66, 1262, 250), "THEY: NIGHT SHIFT", ["Its one sentence, always up: it attacks only every second turn, but twice as hard.",
        "NOW: rests. NEXT: attacks."], (150, 225, 160))
    zone(d, (952, 262, 1262, 356), "AFTER SEND IT", ["ours 6 to 6,  health 15 to 15", "point at a wedge: who does what to it"])
    zone(d, (1010, 590, 1262, 690), "SEND IT", ["Space. The one loud thing at rest."], (255, 120, 190))
    d.rectangle((926, 0, 1078, 52), outline=YELLOW, width=2)
    d.text((936, 14), "PAUSE  HQ  CREW", font=font(16), fill=YELLOW)
    return im


def anatomy():
    """One wedge, five times its size: where each fact sits and how big it is on the screen at 1280 x 720."""
    im = Image.new("RGB", (1280, 720), (16, 20, 28))
    d = ImageDraw.Draw(im, "RGBA")
    for cx, us in ((330, True), (930, False)):
        r0, r1, oy = 560, 1010, 1080
        for a in range(-140, 141):
            t = math.radians(a / 10 - 90)
            d.line([(cx + r0 * math.cos(t), oy + r0 * math.sin(t)), (cx + r1 * math.cos(t), oy + r1 * math.sin(t))], fill=(220, 217, 208) if us else (68, 78, 92), width=5)
        ink = (20, 20, 26) if us else PALE
        f = font(92, True)
        d.polygon([(cx, 128), (cx + 52, 218), (cx - 52, 218)], fill=ink)
        d.text((cx + 100, 178), "1" if us else "1 x2", font=font(58, True), fill=ink, anchor="lm" if us else "lm")
        d.text((cx - (0 if us else 70), 320), "8" if us else "12", font=f, fill=ink, anchor="mm")
        if not us:
            d.text((cx + 58, 322), "10", font=font(78, True), fill=(120, 235, 120), anchor="mm")
            d.line([(cx - 122, 352), (cx - 22, 292)], fill=RED, width=7)
        d.rectangle((cx - 60, 398, cx + 60, 452), fill=(60, 120, 215) if us else (90, 60, 150))
        d.text((cx, 425), "BLOCK 2" if us else "JAM 1", font=font(28, True), fill=PALE, anchor="mm")
        d.text((cx, 26), "OURS: light, ink on it" if us else "THEIRS: dark, light on it", font=font(26, True), fill=PALE, anchor="mm")
    y = 560
    for k, (t, s) in enumerate((("1  KIND", "sign at the rim, 28 px. What it does stands beside it: how much, and x2 if it acts twice."),
                               ("2  HEALTH", "largest thing on the wedge, 30 px. What SEND IT makes of it: struck through, the new number beside it."),
                               ("3  BLOCK, STATUS", "at the hub end, 18 px, only when there. Never more than two; the rest when pointed at."),
                               ("4  WHO", "light or dark, and which side the ink is on: holds in grey and from afar."))):
        x = 24 + 312 * k
        d.text((x, y), t, font=font(24, True), fill=YELLOW)
        words(d, x, y + 34, s, font(18), PALE, 290)
    return im


def sheet(name, title, sub, panels, cols=4):
    w, h, cap = 1600 // cols, 0, 78
    h = int((w - 8) * 9 / 16)
    rows = -(-len(panels) // cols)
    s = Image.new("RGB", (1600, 36 + rows * (h + cap)), (10, 13, 20))
    d = ImageDraw.Draw(s)
    d.text((8, 1), title, font=font(24, True), fill=YELLOW)
    d.text((24 + d.textlength(title, font=font(24, True)), 9), sub, font=font(16), fill=PALE)
    for i, (im, head, time, text) in enumerate(panels):
        x, y = i % cols * w + 4, 36 + i // cols * (h + cap)
        im = Image.open(im).convert("RGB") if isinstance(im, (str, Path)) else im
        s.paste(im.resize((w - 8, h), Image.LANCZOS), (x, y))
        d.text((x + 2, y + h + 1), head, font=font(19, True), fill=(255, 255, 255))
        d.text((x + w - 12, y + h + 4), time, font=font(16), fill=YELLOW, anchor="ra")
        words(d, x + 2, y + h + 28, text, font(15), GREY, w - 14)
    s.save(OUT / name, quality=88)
    print(name, s.size)


def main():
    src = Path(sys.argv[1])
    at_rest = rest(src)
    at_rest.save(src / "rest_layout.png")
    anatomy().save(src / "anatomy.png")
    p = lambda n: src / (n + ".png")
    sheet("fight_rest.jpg", "THE FIGHT AT REST: HOW IT STANDS", "grey-box and plain signs: this decides place, sizes and order, not the look", [
        (p("stand_a_0"), "A  THE DOOR (recommended)", "from the window", "The ring is the lock in the back wall. We walk straight at it."),
        (p("stand_a_55"), "A", "half way", "One straight path. The ring is seen all the way and only grows."),
        (p("stand_a_100"), "A  AT REST", "560 px high", "Square to us, wall round it, floor and cables under it."),
        (p("stand_b_0"), "B  THE TABLE", "from the window", "A machine on the floor. From here it is a flat dish."),
        (p("stand_b_55"), "B", "half way", "We rise over it and look down."),
        (p("stand_b_100"), "B  AT REST", "640 px high", "Largest ring, but the room is a floor. Nothing left to open."),
        (p("stand_c_0"), "C  THE WAY OUT", "from the window", "It stands between us and our window. First we see its back."),
        (p("stand_c_55"), "C", "half way", "We go round it and turn: 1 s more in every fight."),
        (p("stand_c_100"), "C  AT REST", "560 px high", "The street behind it: a second picture that wants the eye."),
        (at_rest, "THE SCREEN IN A", "1280 x 720", "Ours left, theirs right, the ring between. Yellow: the three panels' place."),
        (src / "anatomy.png", "ONE WEDGE", "sizes at 1280 x 720", "Four things, always in the same order from the rim inwards."),
    ], 3)
    sheet("fight_start_won_lost.jpg", "START, WON, LOST", "grey-box; the door edge C1 is kept as approved, the ring stands behind its leaves", [
        (p("start_1"), "S1  THE LEAVES", "0.40-0.60", "C1 as approved: in at the window, the back wall is a door."),
        (p("start_2"), "S2  IT PARTS", "0.60-0.80", "Behind the leaves stands the lock: the ring."),
        (p("start_3"), "S3  THE LOCK", "0.80-0.95", "Camera stops. Needles drop, their sentence, then the hand."),
        (p("won_1"), "W1  ALL TWELVE", "0.00-0.90", "The last one turns. Half a second of nothing. Word."),
        (p("won_2"), "W2  IT OPENS", "0.90-1.50", "It is a lock, and it is ours: it swings."),
        (p("won_3"), "W3  LOOT", "1.50-1.90", "What there is to take stands in the room behind it."),
        (p("won_4"), "W4  OUT", "D2, 0.9 s", "Backwards, by the window. Ring open, its light stays on."),
        (p("lost_1"), "L1  THEIRS", "0.00-0.50", "Everything dark and shut. The photo comes out of the hub: D3."),
    ])


if __name__ == "__main__":
    main()
