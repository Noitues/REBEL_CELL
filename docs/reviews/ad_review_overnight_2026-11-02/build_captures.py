"""Build annotated review captures. Data-driven: each capture = source, optional crop/scale, callouts, legend."""
import math, textwrap
from PIL import Image, ImageDraw, ImageFont, ImageOps
A = 'D:/rc_art/art-pass/docs/concepts/combat_redesign/locked/'
OUT = 'D:/Godot/rebel_cell/docs/reviews/ad_review_overnight_2026-11-02/captures/'
FB = 'C:/Windows/Fonts/arialbd.ttf'; FR = 'C:/Windows/Fonts/arial.ttf'
ACID = (212, 255, 0); RED = (255, 45, 85); INK = (0, 0, 0); WHITE = (255, 255, 255); PANEL = (16, 16, 20)


def font(sz, bold=True):
    return ImageFont.truetype(FB if bold else FR, sz)


def load(path, crop=None, scale=1.0):
    im = Image.open(path).convert('RGB')
    if crop:
        im = im.crop(crop)
    if scale != 1.0:
        im = im.resize((int(im.width * scale), int(im.height * scale)), Image.LANCZOS)
    return im


def hstack(ims, gap=16, bg=PANEL):
    h = max(i.height for i in ims); w = sum(i.width for i in ims) + gap * (len(ims) - 1)
    out = Image.new('RGB', (w, h), bg); x = 0
    for i in ims:
        out.paste(i, (x, 0)); x += i.width + gap
    return out


def vstack(ims, gap=16, bg=PANEL):
    w = max(i.width for i in ims); h = sum(i.height for i in ims) + gap * (len(ims) - 1)
    out = Image.new('RGB', (w, h), bg); y = 0
    for i in ims:
        out.paste(i, (0, y)); y += i.height + gap
    return out


def marker(d, xy, n, r=19):
    x, y = xy
    d.ellipse((x - r - 2, y - r - 2, x + r + 2, y + r + 2), fill=INK)
    d.ellipse((x - r, y - r, x + r, y + r), fill=ACID)
    f = font(24); tw = d.textlength(str(n), font=f)
    d.text((x - tw / 2, y - 15), str(n), font=f, fill=INK)


def box(d, b, col=RED, w=3):
    x0, y0, x1, y1 = b
    d.rectangle((x0 - 1, y0 - 1, x1 + 1, y1 + 1), outline=INK, width=w + 2)
    d.rectangle(b, outline=col, width=w)


def legend(im, title, items, cols=1):
    width = im.width
    f = font(22, False); ft = font(30)
    colw = (width - 60) // cols
    maxchars = max(40, int(colw / 11.5))
    lines = [(n, textwrap.wrap(txt, maxchars)) for n, txt in items]
    rows_per_col = (len(lines) + cols - 1) // cols
    hcol = [0] * cols
    for i, (n, wr) in enumerate(lines):
        hcol[i // rows_per_col] += 30 * len(wr) + 10
    H = 70 + max(hcol) + 20
    panel = Image.new('RGB', (width, H), PANEL); d = ImageDraw.Draw(panel)
    d.text((30, 18), title, font=ft, fill=ACID)
    ys = [70] * cols
    for i, (n, wr) in enumerate(lines):
        c = i // rows_per_col; x = 30 + c * colw; y = ys[c]
        marker(d, (x + 18, y + 14), n, r=15)
        for j, l in enumerate(wr):
            d.text((x + 48, y + j * 30), l, font=f, fill=WHITE)
        ys[c] += 30 * len(wr) + 10
    return vstack([im, panel], gap=0)


def build(name, title, source, callouts, items, crop=None, scale=1.0, cols=1):
    im = load(A + source, crop, scale) if isinstance(source, str) else source
    d = ImageDraw.Draw(im)
    for c in callouts:
        if c[0] == 'box':
            box(d, c[1]); marker(d, c[2], c[3])
        elif c[0] == 'pt':
            marker(d, c[1], c[2])
    out = legend(im, title, items, cols=cols)
    out.save(OUT + name, quality=92); print(name, out.size)


# ---------- A01: p1_decide hierarchy ----------
build('A01_p1_decide_hierarchy.jpg',
      'A01  p1_decide (neutral): what the eye lands on first, and what it cannot find',
      'final/p1_decide.png',
      [('box', (858, 175, 985, 725), (1000, 200), 1),
       ('box', (100, 560, 335, 730), (80, 540), 2),
       ('box', (148, 468, 335, 560), (345, 520), 3),
       ('box', (440, 85, 625, 125), (640, 100), 4),
       ('box', (60, 315, 195, 425), (45, 300), 4),
       ('pt', (415, 325), 5), ('pt', (415, 745), 5),
       ('box', (190, 675, 275, 775), (175, 790), 6),
       ('box', (545, 118, 760, 190), (780, 150), 7), ('box', (392, 912, 682, 962), (372, 935), 7),
       ('box', (1075, 150, 1895, 275), (1060, 290), 8),
       ('box', (915, 790, 1640, 1079), (895, 775), 9),
       ('box', (1185, 400, 1915, 790), (1900, 400), 10),
       ('box', (0, 120, 62, 900), (80, 900), 11),
       ('box', (678, 540, 880, 800), (905, 820), 12),
       ('box', (18, 18, 382, 96), (400, 40), 13),
       ('box', (1818, 342, 1888, 378), (1800, 395), 14)],
      [(1, 'CLOCK sweep (+2 THIS TURN arrowed outline) is the brightest mass on the board: L* p95 93 vs HOT red chevrons 75. The rulebook value order (SEND IT, HOT marks, lifted card, tower, hand, E cells) never lists it. It reads as a decorative swoosh.'),
       (2, 'Enemy rings read as empty dark glass: a cell with a unit (L* 30 mean) is indistinguishable from an empty cell (L* 30). The "frosted glass wash in kind slate" is not visible at 1x.'),
       (3, 'Units are 55 px white glyph discs and nothing else. No programme screen, no corp material, no width read; kinds differ by glyph only (dE 2.5, self-reported). The Worm carries a green X: green = GAIN (your life) on an enemy kill mark.'),
       (4, 'FAR threat trim on the outer rim: zigzags, diamonds and squares with no key on screen. Reads as tribal decoration, not "two turns away".'),
       (5, 'Gun tracers (2 px pink) end in starbursts on cells that look empty. The player cannot see what the guns hit.'),
       (6, 'COLD chevrons (#D9877C) read as rust stains, not as a cooler version of HOT. The time grammar fails the squint.'),
       (7, 'One clock family, three materials: white tape (+2 THIS TURN), black plates (HOLD THEN / HOLD NEXT) and the cream sweep. The live step is not SCHEDULE orange as the rulebook says.'),
       (8, 'Bill is eight rows of 5x11 px tally pips and icon strings; labels are 11 px cap height (bible rail minimum 16 px; plan says Mono 18/22). NEXT row sits at about L* 35.'),
       (9, 'Hand: four cards, four illustration techniques (linocut, Ben-Day, Jinx scribble, mural skyline). Card bottoms are clipped by the screen edge (keyline and chamfer cut at y=1080).'),
       (10, 'Room backdrop graded to L* 21 mean: a near-black texture cut by HUD, hand and board. The SOLACE sign hides behind the Trigger card.'),
       (11, 'A second backdrop (blurred purple city strip) meets the room behind the board with no transition.'),
       (12, 'Adjuster cell: gold wedge with single-direction hatch and a row of gold beads along its edge. Hatch is reserved for "lost at END TURN"; the bead row reads as a dotted line (dashes are banned).'),
       (13, 'Wave tickets: 24 px glyphs at 50-70 percent value in the corner, feed arrow a hollow outline. Unreadable at arm\'s length.'),
       (14, 'Heat shown as emoji-style flame glyphs; the only glyphs on screen outside the atlas language.')],
      cols=2)

# ---------- A02: value order in luma ----------
g = ImageOps.grayscale(load(A + 'final/p1_decide.png')).convert('RGB')
build('A02_value_order_luma.jpg',
      'A02  Luma only: measured L* (p95 of region). Order should be SEND IT > HOT threat > lifted card > tower > hand > enemy cells.',
      g,
      [('box', (880, 300, 960, 700), (1000, 300), 1), ('box', (560, 120, 750, 180), (780, 150), 2), ('box', (150, 480, 210, 540), (130, 560), 3),
       ('box', (470, 380, 600, 470), (455, 360), 4), ('box', (500, 215, 560, 300), (590, 230), 5), ('box', (640, 200, 760, 260), (790, 230), 6),
       ('box', (120, 600, 250, 700), (100, 720), 7), ('box', (1670, 920, 1880, 1000), (1650, 900), 8), ('box', (1200, 450, 1800, 800), (1180, 430), 9)],
      [(1, 'Schedule sweep: L* 93 (clock; should be mid-value engraving)'),
       (2, '+2 THIS TURN tape: L* 82'),
       (3, 'Unit token discs: L* 100, the whitest thing on the board, for a glyph that carries no threat number'),
       (4, 'Tower slices: L* 96 (pink) / 95 (yellow): two of six slices near white in luma'),
       (5, 'HOT red chevrons (this END TURN, the thing that hurts you): L* 75, dimmer than the clock and the tokens'),
       (6, 'Enemy cell with a unit: L* 61 p95, 30 mean'),
       (7, 'Empty cell: L* 50 p95, 30 mean. Occupied and empty cells share a mean value'),
       (8, 'SEND IT: L* 98 (correct, top of the order)'),
       (9, 'Room: L* 30 p95, 21 mean')],
      cols=2)

# ---------- A03: cards ----------
cs = load(A + 'final/card_sheet.jpg', crop=(0, 130, 4571, 620), scale=0.42)
xs = [(130, 265), (300, 435), (470, 605), (640, 775), (810, 945), (985, 1115), (1155, 1290), (1325, 1460), (1495, 1630), (1670, 1800), (1840, 1975)]
styles = ['Ben-Day sky', 'Ben-Day mint', 'Ben-Day yellow', 'linocut cobalt', 'collage torn paper', 'mural skyline', 'linocut green', 'collage strips', 'mural sunset skyline', 'xerox toner', 'Jinx neon scribble']
d = ImageDraw.Draw(cs); f = font(17)
k = 2.29 * 0.42
for (x0, x1), s in zip(xs, styles):
    cx = int((x0 + x1) / 2 * k)
    tw = d.textlength(s, font=f)
    d.rectangle((cx - tw / 2 - 6, cs.height - 34, cx + tw / 2 + 6, cs.height - 6), fill=INK)
    d.text((cx - tw / 2, cs.height - 30), s, font=f, fill=ACID)
played = load(A + 'final/card_sheet.jpg', crop=(0, 1230, 4571, 1700), scale=0.42)
unaff = load(A + 'final/card_sheet.jpg', crop=(0, 1760, 4571, 2250), scale=0.42)
comp = vstack([cs, played, unaff], gap=10)
W = comp.width
build('A03_cards_family.jpg',
      'A03  The 11 WPAP cards: eleven band techniques, one deck. Rows: normal, played slot, unaffordable.',
      comp,
      [('box', (0, 0, W - 1, cs.height), (30, 30), 1),
       ('box', (int(1670 * k) - 4, 10, int(1800 * k) + 4, cs.height - 40), (int(1735 * k), 20), 2),
       ('box', (int(985 * k) - 4, 10, int(1115 * k) + 4, cs.height - 40), (int(1050 * k), 20), 3), ('box', (int(1495 * k) - 4, 10, int(1630 * k) + 4, cs.height - 40), (int(1562 * k), 20), 3),
       ('box', (int(640 * k), int(cs.height * 0.58), int(1115 * k), int(cs.height * 0.75)), (int(640 * k) - 20, int(cs.height * 0.66)), 4),
       ('box', (int(470 * k) - 4, 10, int(605 * k) + 4, cs.height - 40), (int(537 * k), 20), 5),
       ('box', (0, cs.height + 10, W - 1, cs.height + 10 + played.height), (30, cs.height + 40), 6),
       ('box', (0, cs.height + played.height + 20, W - 1, comp.height - 1), (30, cs.height + played.height + 50), 7),
       ('box', (int(1840 * k) - 4, 10, int(1975 * k) + 4, cs.height - 40), (int(1907 * k), 20), 8)],
      [(1, 'Each band is a different printmaking technique (labels under the cards). The WPAP facet planes at 25-35 percent do not unify them at hand scale: the eye reads eleven illustrators, not one deck. ART CALL 53 asked for art "drawing on" the other styles, not one technique per card.'),
       (2, 'HOLD: black toner band with a two-bar pause glyph. Reads as a media-player pause button, the one icon on the board that quotes a consumer UI.'),
       (3, 'FIREWALL and TWIST both carry a city-skyline silhouette; the same picture for "burn a sector" and "turn one ring".'),
       (4, 'Type plates: TOWER cobalt #2F5BFF sits within a hue step of SOAK #3A7EF3 and the SHIELD slice ink; WAVE orange #FF8A1F is SCHEDULE orange #FF8C1A to the eye. Two card-type colours now share meanings with "your soak choice" and "the rings move".'),
       (5, 'SPIN 3 band moved to sun yellow #FFD21F as a knock-on: it now sits beside BOSS_GOLD #FFC428 and the TURRET slice yellow. Three yellows, three meanings.'),
       (6, 'Played slot: a vector wireframe cage with a 70 percent name. The rulebook says a torn-paper outline (P family, no dash). On p3 the cages skew into perspective and read as a render bug (see A04).'),
       (7, 'Unaffordable: value x0.5, chroma x0.4 turns the paper and the WAVE plate to brown. "Unaffordable" and "a brown card" are now the same thing; no glyph or word carries the state.'),
       (8, 'TRIGGER: neon scribble band in cyan, pink and lime fights the crosshair glyph; cyan is reserved for the terminal and RAM.')],
      cols=2)

# ---------- A04: p3 resolve ----------
build('A04_p3_resolve.jpg',
      'A04  p3_resolve: the committed plan and the played slots',
      'final/p3_resolve.png',
      [('box', (1120, 780, 1600, 1079), (1100, 760), 1),
       ('box', (205, 540, 640, 850), (190, 520), 2),
       ('box', (395, 790, 490, 825), (380, 840), 3),
       ('box', (1078, 282, 1895, 420), (1060, 300), 4),
       ('box', (1610, 240, 1895, 268), (1600, 220), 5),
       ('box', (575, 765, 600, 790), (560, 740), 6), ('box', (300, 512, 325, 538), (285, 490), 6),
       ('box', (915, 790, 1140, 1079), (900, 775), 7),
       ('box', (1760, 82, 1880, 108), (1745, 60), 8)],
      [(1, 'Three played slots drawn as skewed wireframe cages over the room, names at 70 percent grey. They look like an unfinished 3D widget. Spec: torn-paper outline in the player family.'),
       (2, 'The committed plan: pink arcs run round the full ring gutter, over the ring NOW cells, with a cyan RAM coin, a REFUND tag, a pink crosshair and a green X. Five marks in four colours for one Trigger kill. Pink here means "ours" while pink on the tower means BURST.'),
       (3, 'REFUND tag: terminal plate in cyan floating on the board, the one HUD-material object inside the wheel.'),
       (4, 'Resolve log: six rows of 14 px mono on a navy plate. The only place the turn order is explained, and it is the smallest text on screen.'),
       (5, '"WITHOUT TWIST 00 -> |": a double-zero tally and a one-pip bar. Reads as a typo.'),
       (6, 'Kill marks: green circled X on enemy tokens. Green is GAIN (your HP). A dead enemy should carry the player\'s pink (we did it) or ink, never the life colour.'),
       (7, 'SPIN 3 remains in hand at full value beside three ghost slots; the hand no longer reads as a fan.'),
       (8, 'BEST LINE chip appears in the bill only on p2/p3, in a yellow outline that is the PLAN pencil colour on a terminal plate.')],
      cols=2)

# ---------- A05: p2 preview ----------
build('A05_p2_preview_hand.jpg',
      'A05  p2_preview: the lifted card and the option rows',
      'final/p2_preview.png',
      [('box', (1245, 712, 1478, 1032), (1230, 695), 1),
       ('box', (1095, 925, 1250, 1005), (1080, 1010), 2),
       ('box', (1478, 795, 1535, 850), (1555, 775), 3),
       ('box', (1075, 280, 1895, 402), (1060, 300), 4),
       ('box', (205, 540, 640, 900), (190, 520), 5),
       ('box', (1640, 243, 1880, 268), (1620, 225), 6)],
      [(1, 'Lifted TRIGGER at 1.10x with a hard pink drop sits on top of its neighbours instead of the fan opening.'),
       (2, 'SPIN 3: the title\'s right edge is under the lifted card and the rules line "Turn the tower 3" is covered. The rulebook says everything the card touches stays readable.'),
       (3, 'TWIST: cost hex and Trace tab hidden under the Trigger shadow. The player cannot read the cost of the next card while hovering this one.'),
       (4, 'Three option rows (TRIGGER ONLY / BRACE + SOAK ONLY / BEST: ALL THREE) stack between the bill and WIN, so the right column holds seven plates with uneven gaps. The bill grows 120 px on hover and the WIN and RAM rows jump down.'),
       (5, 'Yellow pencil plan: 3 px lines, X marks and a circled plus around the lower ring. Spec is 7 px wax with a 3 px ink edge and grain; this is a thin vector stroke.'),
       (6, '"WITHOUT TWIST" in the NEXT row uses yellow for a what-if, while the rows below use yellow for the best line. Same colour, two meanings on one plate.')],
      cols=2)

# ---------- A06: h03 trigger hover ----------
build('A06_h03_trigger_hover.jpg',
      'A06  h03_trigger: hover grammar',
      'hover/h03_trigger.png',
      [('box', (1100, 398, 1628, 622), (1085, 380), 1),
       ('box', (440, 222, 632, 282), (425, 200), 2), ('box', (165, 598, 245, 642), (150, 660), 2),
       ('box', (1412, 98, 1562, 152), (1395, 75), 3),
       ('box', (1270, 104, 1350, 142), (1255, 165), 4),
       ('box', (618, 732, 652, 762), (600, 710), 5),
       ('box', (455, 768, 505, 862), (440, 880), 6),
       ('box', (1220, 338, 1270, 380), (1205, 400), 7)],
      [(1, 'A second, full bill ("TWIST + TRIGGER") at 60 percent scale floats below the HUD: the entire HUD cloned, down to the WIN and RAM rows. The bible asks for one extra NEXT row per option, not a duplicate HUD.'),
       (2, 'FOCUS brackets render lime-green (#D4FF00 on dark glass). On the Solace skin the ring is lime too; on every skin they sit next to GAIN green HP.'),
       (3, 'Pencil "brackets" ( 6 ) -> ( 3 ) on the hero number: thin yellow parentheses that read as a typographic glitch, not as grease pencil.'),
       (4, 'A yellow ellipse drawn over the YOU HP strip covers the segments it is meant to point at.'),
       (5, 'Kill ghost: green circled X (GAIN) on the enemy Packet.'),
       (6, 'The pencil arrowed outline starts on the bezel outside ring +2 and points inward to a cell. The hovered unit is at sector 3 ring NOW; the path is drawn where nothing is.'),
       (7, 'RAM coin gets a green ring (refund ghost) while the cost hex on the card is cyan and the coins are cyan: three treatments for RAM in one frame.')],
      cols=2)

# ---------- A07: corp skins ----------
so = load(A + 'final/p1_decide_solace.png', crop=(40, 70, 1010, 1000), scale=0.62)
me = load(A + 'final/p1_decide_meridian.png', crop=(40, 70, 1010, 1000), scale=0.62)
sign = load(A + 'final/p1_decide_meridian.png', crop=(1180, 690, 1660, 850), scale=1.0)
tick = load(A + 'final/p1_decide_meridian.png', crop=(0, 0, 400, 130), scale=1.2)
top = hstack([so, me]); bot = hstack([sign, tick])
comp = vstack([top, bot])
w1 = so.width; s = 0.62
build('A07_corp_skins.jpg',
      'A07  Corp skins (left Solace, right Meridian) on p1_decide',
      comp,
      [('box', (0, 0, w1 - 1, so.height - 1), (30, 30), 1),
       ('box', (int(s * (380 - 40)), int(s * (380 - 70)), int(s * (500 - 40)), int(s * (520 - 70))), (int(s * 330), int(s * 300)), 2),
       ('box', (w1 + 16, 0, w1 + 16 + me.width - 1, me.height - 1), (w1 + 46, 30), 3),
       ('box', (w1 + 16 + int(s * 150), int(s * 600), w1 + 16 + int(s * 260), int(s * 720)), (w1 + 16 + int(s * 130), int(s * 740)), 4),
       ('box', (w1 + 16 + int(s * 640), int(s * 470), w1 + 16 + int(s * 840), int(s * 740)), (w1 + 16 + int(s * 860), int(s * 760)), 5),
       ('box', (0, top.height + 16, sign.width - 1, top.height + 16 + sign.height - 1), (30, top.height + 46), 6),
       ('box', (sign.width + 16, top.height + 16, sign.width + 16 + tick.width - 1, top.height + 16 + tick.height - 1), (sign.width + 46, top.height + 46), 7)],
      [(1, 'Solace: the whole ring board washed in Solace green hex-mesh. ART_BIBLE 2.4 (LOCKED): "A corp hue MUST NOT be used for any UI role" and "Solace never appears on a link or ring". It also surrounds the GAIN-green REPAIR slice and HP segments.'),
       (2, 'REPAIR slice (GAIN green) against the Solace wash: your life colour and the enemy corp colour touch at the tower rim.'),
       (3, 'Meridian: brown corrugated rings. The COLD chevrons (#D9877C, lifted salmon) vanish into the brown; the time grammar loses its +1 state on this skin.'),
       (4, 'COLD and FAR marks at sector 4 on Meridian: near-invisible.'),
       (5, 'Hazard rim and bezel lip in Meridian orange, 25 percent desaturated. It is still SCHEDULE orange (#FF8C1A is the corp primary) beside the BOSS gold Adjuster cell: clock, boss and corp within one hue step.'),
       (6, 'Meridian plate, room backdrop: the Solace lab with the SOLACE sign. The skin changes the rings and the tickets but not the place.'),
       (7, 'Meridian tickets: brown shipping tags with 24 px glyphs at 50-70 percent value.')],
      cols=2)

# ---------- A08: HUD bill ----------
hud = load(A + 'final/p1_decide.png', crop=(1070, 70, 1900, 390), scale=2.0)
X = lambda x: 2 * (x - 1070); Y = lambda y: 2 * (y - 70)
build('A08_hud_bill.jpg',
      'A08  The bill at 2x (crop of p1_decide, 1070-1900 x 70-390)',
      hud,
      [('box', (X(1180), Y(150), X(1420), Y(190)), (X(1170), Y(140)), 1),
       ('box', (X(1090), Y(205), X(1650), Y(240)), (X(1080), Y(250)), 2),
       ('box', (X(1090), Y(243), X(1650), Y(268)), (X(1080), Y(285)), 3),
       ('box', (X(1083), Y(100), X(1410), Y(145)), (X(1075), Y(90)), 4),
       ('box', (X(1818), Y(342), X(1890), Y(378)), (X(1810), Y(330)), 5),
       ('box', (X(1420), Y(80), X(1620), Y(150)), (X(1640), Y(95)), 6)],
      [(1, 'Labels RAW / SHOT / BRACE / RIDER / LANDS: Share Tech Mono at 11 px cap height; the values are 5 x 11 px tally pips in groups of five. Sixteen red pips must be counted to read RAW 16. Bible rail minimum is 16 px; the plan specifies Mono 18/22.'),
       (2, 'SPLIT row: ABSORBED pips -> circle-plus icon -> SOAK funnel icon -> YOU pips -> bracket icon. An equation written in icons with no operators the player has learned.'),
       (3, 'NEXT row at about 35 percent value with hollow pips: below legibility on a dark room.'),
       (4, 'YOU strip: taped paper with 15 segments, correct and the best read on the HUD. The red hatched segments are 11 px tall: the cross-hatch collapses to a solid at 1x.'),
       (5, 'Heat: emoji-style flames, amber text "ENDS = HEAT". Off this crop: WAVES 6 LEFT plate plus six pips plus the three tickets top-left give the same count three times.'),
       (6, 'LANDS 12 -> THROUGH 6: Anton hero digits. Correct. These two numbers are the only readable values on the bill.')],
      cols=2)

# ---------- A09: hover h02 hand collision ----------
build('A09_h02_brace_hand.jpg',
      'A09  h02_brace: hand and HUD on hover',
      'hover/h02_brace.png',
      [('box', (1590, 775, 1700, 1000), (1575, 755), 1),
       ('box', (1185, 990, 1335, 1045), (1170, 1060), 2),
       ('box', (1412, 98, 1562, 152), (1395, 75), 3),
       ('box', (1270, 104, 1350, 142), (1255, 165), 4),
       ('box', (1222, 338, 1268, 380), (1205, 400), 5),
       ('box', (340, 350, 740, 740), (325, 330), 6),
       ('box', (960, 752, 1190, 1079), (945, 735), 7)],
      [(1, 'The pushed hand slides the TWIST card under SEND IT and UNDO. The commit button now overlaps a card. hover/checks.json measures the hand against the wheel (r455) but not against the buttons.'),
       (2, 'SPIN 3 rules line "Turn the tower 3" covered by the lifted BRACE (self-reported, left in).'),
       (3, 'Pencil parentheses ( 9 ) -> ( 4 ) on the hero numbers.'),
       (4, 'Yellow ellipse over the HP strip.'),
       (5, 'RAM coin ringed in yellow: the plan colour on a terminal coin.'),
       (6, 'The tower stays at full value while the rings dim (value x0.40). The plan is about one slice, but the eye is held by six saturated slices; the aimed slice (TURRET, yellow) is told apart only by a slightly thicker lime bracket.'),
       (7, 'Lifted card at 1.10x: 0.6 px outside r455 and touching the rim landing marks (self-reported).')],
      cols=2)

# ---------- A10: effects ----------
grow = load(A + 'effects/fx_C_corp.png', crop=(640, 300, 1010, 470), scale=2.0)
ward = load(A + 'effects/fx_C_corp.png', crop=(960, 1000, 1300, 1520), scale=0.75)
blk = load(A + 'effects/fx_block_vs_break.png', crop=(25, 130, 470, 610), scale=0.8)
beat = load(A + 'effects/resolve_beat_strip.jpg', crop=(0, 0, 2620, 330), scale=0.72)
row = hstack([grow, ward, blk])
comp = vstack([row, beat])
build('A10_effects.jpg',
      'A10  Effects: loudness order, materials, beat length',
      comp,
      [('box', (0, 0, grow.width - 1, grow.height - 1), (30, 30), 1),
       ('box', (grow.width + 16, 0, grow.width + 16 + ward.width - 1, ward.height - 1), (grow.width + 46, 30), 2),
       ('box', (grow.width + ward.width + 32, 0, row.width - 1, blk.height - 1), (grow.width + ward.width + 62, 30), 3),
       ('box', (0, row.height + 16, comp.width - 1, comp.height - 1), (30, row.height + 46), 4)],
      [(1, 'fx_grow (a unit grows one hit, the least important enemy event) is a whole-cell flat white flash on all three skins: the brightest single event in the set. fx_gun_hit (we hurt them) is a 40 px starburst. The loudness order is inverted: state bookkeeping outshouts damage.'),
       (2, 'fx_ward_on: gold wash over the whole Adjuster arc plus the warded cell plus a token halo, 750 ms. Gold is "the boss"; here it floods a third of the ring.'),
       (3, 'FX-P block plate: bone #F1EAD6 card stock with rivets. Bone is also the card paper, the schedule tape and the sector digit discs; the plate reads as a card fragment stuck to the wheel. The block/break pair itself is the strongest work in the set.'),
       (4, 'The full resolve beat is 12.7 s per END TURN (14 effects at 100 ms spacing, 400 ms holds). 24 of 32 effects exceed the 0.6 s VfxTier T2 cap (self-reported). A roguelite turn that takes 13 s to resolve is a pacing risk before it is a flash risk.')],
      cols=2)

# ---------- A11: backdrop + transitions ----------
bd = load(A + 'backdrop/before_after.jpg', crop=(1060, 10, 2312, 470), scale=0.9)
t5 = load(A + 'transitions/strip_t5.jpg', crop=(0, 0, 1566, 484), scale=0.72)
comp = vstack([bd, t5])
build('A11_backdrop_transitions.jpg',
      'A11  Backdrop grade (bio room before / after) and T5 room-to-combat',
      comp,
      [('box', (0, 0, int(bd.width / 2), bd.height - 1), (30, 30), 1), ('box', (int(bd.width / 2), 0, bd.width - 1, bd.height - 1), (int(bd.width / 2) + 30, 30), 2),
       ('box', (0, bd.height + 16, int(t5.width / 4), bd.height + 16 + int(t5.height / 2)), (30, bd.height + 46), 3),
       ('box', (int(t5.width / 4), bd.height + 16, int(t5.width / 2), bd.height + 16 + int(t5.height / 2)), (int(t5.width / 4) + 30, bd.height + 46), 4),
       ('box', (int(t5.width / 2), bd.height + 16 + int(t5.height / 2), t5.width - 1, comp.height - 1), (int(t5.width / 2) + 30, bd.height + 16 + int(t5.height / 2) + 30), 5)],
      [(1, 'Before: the isometric lab cutaway, already a flat orthographic view. ART_BIBLE 3.14 (LOCKED): combat backdrop is "a perspective close-up for every fight, never the map iso" (designer 2026-10-06). HQ-run nodes use the dressed room, but the room is still an iso cutaway.'),
       (2, 'After the step-6 grade: room mean 0.135 (L* about 21), chroma 0.8, "pink 0 percent". The board/room ratio target was met by switching the room off. Nothing in the room is readable as a place at 1x.'),
       (3, 'T5 K1: the room alone at the graded level. For 0.38 s the player looks at a black screen with a faint green blur.'),
       (4, 'T5 K2: the spinner flies in at 1.35x, fully coloured, on black, before any ring exists: the only moment the tower is seen alone, and it is the moment that shows it is a party spinner.'),
       (5, 'T5 K3-K5 and T6 K2-K3 are stamped CONCEPT (recoloured option A composites, not renders). The step is reported DONE. The bits are white digit rain; the bible says bits take the colour of their source (the pink spinner).')],
      cols=2)
print('done')
