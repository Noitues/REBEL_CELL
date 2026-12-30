"""Makes the sheets of the fight's boards (docs/storyboards/transitions/fight_*.jpg).

    python3 tools/fight_lab/make_fight_sheets.py <room frames, see room_plates.py> <stills of fight_stand.tscn -- --out=...>
"""
import sys

from room_plates import *

OUT = ROOT / "docs/storyboards/transitions"
PALE, YELLOW, RED, GREY, CYAN = (232, 234, 238), (255, 220, 60), (255, 90, 80), (158, 166, 178), (92, 205, 255)
DOOR = (343, 22, 937, 660)  # the door's opening at rest
SHARE = 0.625  # the ring's width by the back wall's


def plain(size):
    return ImageFont.truetype(str(ROOT / "assets/fonts/IBMPlexSansCondensed-Medium.ttf"), size)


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


def tint(im, rgb, k):
    a = np.asarray(im).astype(float)
    g = a.mean(axis=2, keepdims=True) * np.array(rgb) / 255.0 * 1.6
    return Image.fromarray(np.clip(a * (1 - k) + g * k, 0, 255).astype("uint8"))


LIME = (190, 230, 90)


class Rooms:
    def __init__(self, folder):
        self.f = folder
        self.whole = {k: room(folder, k) for k in WALL}

    def rest(self, kind="C1", level=0.42, pool=0.5):
        return light(move(self.whole[kind + "_m180"], 1.16, 640, 360), level, pool)

    def way(self, key, wheel, level=1.0):
        x, y, w = WALL[key]
        return put(light(self.whole[key], level, 0.0, drain=0.0), wheel, x, y, SHARE * w / (2 * R))

    def won(self, share):
        """The two leaves with half a ring each, `share` of the way into the wall, and the store behind them."""
        base = tint(self.rest(level=0.62, pool=0.0), LIME, 0.55)
        shut = put(base, ours12(), *C, 1.0)
        out = shut.copy()
        x0, y0, x1, y1 = DOOR
        w, h = x1 - x0, y1 - y0
        store = tint(self.whole["C1_m180"], LIME, 0.75).resize((int(h * 16 / 9), h), Image.LANCZOS)
        store = store.crop(((store.width - w) // 2, 0, (store.width + w) // 2, h))
        store.paste(Image.new("RGB", (w, 110), (52, 60, 34)), (0, h - 110))
        for i in range(3):
            c = card(i)
            c = c.resize((int(c.width * 0.62), int(c.height * 0.62)), Image.LANCZOS)
            ImageDraw.Draw(store).rectangle((w // 2 - 205 + 150 * i, h - 190, w // 2 - 95 + 150 * i, h - 60), fill=(24, 26, 24))
            store.paste(c, (w // 2 - 150 + 150 * i - c.width // 2, h - 190 - c.height + 8), c)
        out.paste(store, (x0, y0))
        s = int(w / 2 * share)
        out.paste(shut.crop((x0 + s, y0, 640, y1)), (x0, y0))
        out.paste(shut.crop((640, y0, x1 - s, y1)), (640 + s, y0))
        d = ImageDraw.Draw(out)
        for x in (640 - s, 640 + s):
            d.line((x, y0, x, y1), fill=(8, 8, 12), width=5)
        return out

    def leaving(self, share):
        key = "C1_u62"
        x, y, w = WALL[key]
        out = tint(self.whole[key], LIME, 0.35)
        k = w / 825.0
        door = self.won(share).crop(DOOR)
        out.paste(door.resize((int(door.width * k), int(door.height * k)), Image.LANCZOS), (int(x + (DOOR[0] - C[0]) * k), int(y + (DOOR[1] - C[1]) * k)))
        return out


def panel(s, im, x, y, w, head, time, text, size=15):
    h = int(w * 9 / 16)
    im = Image.open(im).convert("RGB") if isinstance(im, (str, Path)) else im
    s.paste(im.resize((w, h), Image.LANCZOS), (x, y))
    d = ImageDraw.Draw(s)
    d.text((x + 2, y + h + 1), head, font=anton(19), fill=(255, 255, 255))
    d.text((x + w - 2, y + h + 4), time, font=plain(16), fill=YELLOW, anchor="ra")
    words(d, x + 2, y + h + 28, text, plain(size), GREY, w - 6)


def paper(h, title, sub):
    s = Image.new("RGB", (1600, h), (10, 13, 20))
    d = ImageDraw.Draw(s)
    d.text((8, 1), title, font=anton(24), fill=YELLOW)
    d.text((24 + d.textlength(title, font=anton(24)), 9), sub, font=plain(16), fill=PALE)
    return s


def save(s, name):
    s.save(OUT / name, quality=88)
    print(name, s.size)


def board_rest(r):
    normal = glass(put(r.rest(), ring("fight_forecast.jpg"), *C, 1.0), "fight_forecast.jpg")
    boss = glass(put(r.rest("C1e"), ring("fight_boss_midturn.jpg"), *C, 1.0), "fight_boss_midturn.jpg")
    close = glass(put(light(r.whole["C1_u100"], 0.42, 0.5), ring("fight_forecast.jpg"), *C, 1.0), "fight_forecast.jpg")
    far = glass(put(light(r.whole["C1e_u62"], 0.42, 0.3), ring("fight_boss_midturn.jpg"), *C, 1.0, False), "fight_boss_midturn.jpg")
    grey = normal.convert("L").filter(ImageFilter.GaussianBlur(5)).convert("RGB")
    d = ImageDraw.Draw(normal)
    d.rectangle((926, 0, 1078, 50), outline=YELLOW, width=2)
    d.text((1002, 25), "PAUSE  HQ  CREW", font=plain(15), fill=YELLOW, anchor="mm")
    s = paper(1404, "THE FIGHT AT REST: THE RING IS THE LOCK ON THE ROOM'S DOOR", "real frames of the run's room, the approved plates laid in")
    panel(s, normal, 4, 38, 1060, "A  THE LOCK (recommended)", "router room, 1280 x 720", "Camera stands back: door, frame and both walls are seen. Room at 0.42 of its light, a quarter less colour, half of that behind the ring.")
    panel(s, boss, 1072, 38, 524, "A  IN AN ELITE'S ROOM", "same place", "Another room, other light: the ring stands the same, so the hand learns one screen.")
    panel(s, grey, 1072, 400, 524, "A  AT A SQUINT, IN GREY", "blur 5 px", "Ours light, theirs dark; the room is the third, quiet value.")
    panel(s, close, 4, 764, 792, "B  AS THE CAMERA STOPS TODAY", "wall fills the picture", "Two plates and rivets: nobody can tell that this is a room.")
    panel(s, far, 804, 764, 792, "C  THE WHOLE ROOM", "camera in the window", "Most room, but the ring hangs in the air and hides the thing it should be: nothing opens when it is won.")
    d = ImageDraw.Draw(s)
    d.text((8, 1296), "WHAT IS NOT OURS HERE", font=anton(20), fill=YELLOW)
    words(d, 8, 1328, "Wedges, tags, papers, cards, SEND IT: the art session's screen, unchanged. New: the room, the steel collar with bolts and its shadow, the dark under the small print, the free place for PAUSE HQ CREW "
          "(the plates' word list at the top right runs into it at x 1035: it should start 10 px lower than y 52, or fold away after the first fights).", plain(18), PALE, 1570)
    save(s.crop((0, 0, 1600, 1400)), "fight_rest.jpg")


def board_takes(r):
    f = "fight_forecast.jpg"
    wheel = ring(f)
    start = ring("fight_boss_start.jpg")
    red = tint(light(move(r.whole["C1e_m180"], 1.16, 640, 360), 0.16, 0.0), (255, 60, 50), 0.8)
    down = Image.blend(put(r.rest(level=0.3), theirs12(), *C, 1.0), Image.new("RGB", (1280, 720), (20, 4, 10)), 0.35)
    photo = down.copy()
    d = ImageDraw.Draw(photo)
    d.polygon([(560, 214), (708, 202), (722, 402), (574, 414)], fill=(236, 230, 214))
    d.polygon([(574, 228), (697, 218), (707, 360), (584, 370)], fill=(70, 74, 86))
    d.text((645, 296), "D3", font=anton(54), fill=(236, 230, 214), anchor="mm")
    panels = [(r.way("C1_u30", wheel), "S1  IT IS SEEN FROM OUTSIDE", "0.00-0.20", "The ring hangs on that door already in the street. No press starts it; it was there."),
              (r.way("C1_u62", wheel), "S2  IN AT THE WINDOW", "0.20-0.55", "C1's flight. The ring is the middle of every frame and only grows."),
              (put(r.rest(level=0.7, pool=0.2), wheel, *C, 1.0), "S3  STAND", "0.55-0.75", "Camera stops where the fight is played. The room's light falls in two steps."),
              (glass(put(r.rest(), wheel, *C, 1.0), f), "S4  NEEDLES, PAPERS, HAND", "0.75-0.95", "Needles bite, then who it is, then our hand. From 0.75 on a press plays."),
              (put(red, start, *C, 1.25), "S5  ELITE, BOSS: ONE HEARTBEAT", "0.55-1.20", "Light out but for red. The ring alone, a quarter too large; it settles; the word lands."),
              (put(tint(r.rest(level=0.62, pool=0.0), LIME, 0.55), ours12(), *C, 1.0), "W1  ALL TWELVE", "0.00-0.50", "The last wedge turns. The papers drop. A quarter second of nothing."),
              (r.won(0.3), "W2  IT WAS A LOCK", "0.50-0.85", "The ring breaks in two along the door's seam; each leaf takes half of it away."),
              (r.won(0.74), "W3  LOOT", "0.85-1.10", "What there is to take stands in the store behind. Pick it there. Nothing covers the room."),
              (r.leaving(0.74), "W4  OUT", "D2, 0.8 s", "Backwards by the window. Door open, light on, for as long as the street is seen."),
              (down, "L1  ALL THEIRS", "0.00-0.50", "No wedge or no health left. What was still ours drains; the room goes dark; the door stays shut."),
              (photo, "L2  THE PHOTO COMES OUT OF THE HUB", "0.50, then D3", "One hub, in the middle: where D3 wants its photo. From here D3 as approved.")]
    s = paper(36 + 3 * 306, "START, WON, LOST: ONE DOOR, NO CUT", "real frames of the room, plates laid in; the rings of one side are turned copies, for the board only")
    for i, p in enumerate(panels):
        panel(s, p[0], i % 4 * 400 + 4, 38 + i // 4 * 306, 392, *p[1:])
    save(s, "fight_start_won_lost.jpg")


def board_turn(stills):
    texts = [("turn_01", "1  REST", "own time", "Every wedge says what it will be after SEND IT: old struck, new beside it."),
             ("turn_03", "2  A CARD HELD OVER", "answer in 0.08", "Third card on the same attacker. Who it reaches is drawn; the numbers follow and are exact."),
             ("turn_04", "3  LAID ON", "0.16", "The card shrinks into its wedge. The marks stay: two will be OURS."),
             ("turn_05", "4  SEND IT", "0.00-0.20", "Stamp. Hand drops, plan goes, the ring dims by a third."),
             ("act_02", "5  OURS: HEAL", "0.25-0.40", "Ours first, by kind. This heal is poisoned: its number drops, in red."),
             ("act_04", "6  OURS: DEFEND", "0.40-0.62", "One lit at a time. The last lines fade over the next: a wake shows who came before."),
             ("act_07", "7  A WEDGE FALLS", "0.82-1.25", "0 is seen, then our colour runs from the hub to the rim. The next one waits for it."),
             ("act_09", "8  ONCE MORE", "1.34-1.72", "Same wedge again: 0.10 instead of 0.16. The second fall is held as long as the first."),
             ("act_11", "9  NOW THEIRS", "1.81-2.11", "A breath of 0.16, then their side in the same order."),
             ("act_15", "10  THEIR THREATS", "to 2.60", "Under a needle they hit twice; the second hit is the shorter one."),
             ("after_2", "11  THE WHEEL TURNS", "2.82-3.18", "All lit again for 0.22, then the wedges pass under the standing needles."),
             ("after_4", "12  NEEDLES BITE, HAND DEALS", "3.18-3.44", "All three at once, one knock: THREAT red, ours x2. From 3.18 on a press plays.")]
    s = paper(1500, "A TURN: ORDER AND TIME", "PLACEHOLDER look; a real recorded turn (elite CONTRAINDICATION, turn 3, fixtures/solace_elite.json)")
    for i, t in enumerate(texts):
        panel(s, stills / (t[0] + ".png"), i % 4 * 400 + 4, 38 + i // 4 * 306, 392, *t[1:])
    d = ImageDraw.Draw(s)
    y, x0, k = 968, 40, 440.0
    d.text((8, y), "SEND IT, IN SECONDS", font=anton(20), fill=YELLOW)
    raw = next(l for l in (stills / "log.txt").read_text().splitlines() if l.startswith("BEATS ")).split(" ", 1)[1]
    tone = {"HEAL": (120, 224, 120), "DEFEND": CYAN, "STATUS": (180, 130, 245), "ATTACK": RED}
    beats = [("PRESS", 0.2, (120, 124, 140), "")]
    for b in raw.split(","):
        side, kind, _, sec = b.split(":")
        beats.append((kind[0], float(sec), tone.get(kind, GREY), side))
    beats += [("LOOK", 0.22, (120, 124, 140), ""), ("WHEEL", 0.36, (190, 170, 120), ""), ("NEEDLES", 0.26, YELLOW, "")]
    t = 0.0
    for name, dt, c, side in beats:
        d.rectangle((x0 + t * k, y + 34, x0 + (t + dt) * k - 2, y + 74), fill=c)
        d.text((x0 + (t + dt / 2) * k, y + 54), name, font=plain(15), fill=(10, 12, 18), anchor="mm")
        if side:
            d.rectangle((x0 + t * k, y + 76, x0 + (t + dt) * k - 2, y + 80), fill=(255, 176, 32) if side == "yours" else CYAN)
        t += dt
    for i in range(7):
        d.text((x0 + i * 0.5 * k, y + 94), "%.1f" % (i * 0.5), font=plain(15), fill=PALE, anchor="mm")
    words(d, 8, y + 108, "H D S A = kind; line below: orange ours, blue theirs. The two long A are the falls. Tried on all 19 recorded turns (10 to 18 actions): the actions take 1.5 to 2.4 s, press to next press 1.9 to 3.4 s. "
          "Over 2.4 s all beats shrink by one share.", plain(17), PALE, 1570)
    strip = Image.open(PLATES / "fight_turn_strip.jpg").convert("RGB")
    d.text((8, y + 162), "THE BUILT SCREEN, TO HOLD BESIDE IT", font=anton(20), fill=YELLOW)
    w = 262
    for i, tx in enumerate(["forecast", "one group acts, rest dimmed", "TAKEN stamped on", "theirs act", "the wheel on its way", "next forecast"]):
        q = strip.crop((i % 3 * 640, i // 3 * 360, i % 3 * 640 + 640, i // 3 * 360 + 360)).resize((w, int(w * 9 / 16)), Image.LANCZOS)
        s.paste(q, (4 + i * 266, y + 196))
        d.text((6 + i * 266, y + 346), tx, font=plain(16), fill=GREY)
    words(d, 8, y + 380, "Same: dim all but the acting, one group at a time, a word on the taken one. Ours adds: a fixed length for each kind of action, a hold on every fall, the last line left fading, needles biting together once the wheel stands.", plain(17), PALE, 1570)
    save(s.crop((0, 0, 1600, y + 440)), "fight_turn.jpg")


if __name__ == "__main__":
    r = Rooms(Path(sys.argv[1]))
    board_rest(r)
    board_takes(r)
    board_turn(Path(sys.argv[2]))
