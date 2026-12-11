"""NF28: fight header C + wordless legend as a kit for the port (PIL only, ~10 s, no Godot).

    python tools/art_pipeline/port_export/export_nf28.py [--capture D:/rc_tmp/fwb40/null_wedge.png] [--out DIR]

Writes docs/handoff/art_fw1/port/refs/fight_header/: tab / ring / hazard-tape pngs (1x and 2x), legend pictos (svg + png 1x / 2x from
ONE primitive list), arrow samples, fight_header.json (every number the port needs), golden/ (base + 3 composites built by
`compose()` below from the kit files and the fonts only). The look is NF27 direction C (fw1 nf27_lib.py header_C / legend_C).
Fonts only from assets/fonts. `compose(kit_dir, state, base)` is the reference compositor: the port reproduces it with nodes.
"""
import argparse
import json
import math
import os
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
KIT = os.path.join(ROOT, "docs", "handoff", "art_fw1", "port", "refs", "fight_header")
FONT_DIR = os.path.join(ROOT, "assets", "fonts")
ANTON = "Anton-Regular.ttf"
PLEX = "IBMPlexSansCondensed-Medium.ttf"
S = 4  # supersample; 1x = /4, 2x = /2

ORANGE = (255, 176, 32)
CYAN = (34, 211, 238)
WHITE = (244, 239, 226)
INK = (12, 14, 20)
RED = (255, 42, 85)
NAME_COL = (232, 232, 236, 235)

HEADER_BOX = (14, 8, 372, 190)
LEGEND_BOX = (1020, 36, 1270, 176)

NAME_X, NAME_BASE_FROM_TOP = 28, 20      # ink left x and cap top y of the 44 px name (NF27 C)
NAME_PX, NAME_TRACK, NAME_MAX_W, NAME_MIN_PX = 44, 3.0, 340, 34
TAB_C, TAB_ROT = (58, 116), -3.0
RING_C = (136, 118)
TAPE_C, TAPE_ROT = (115, 172), -2.0
LEGEND_ROW_Y = (54, 84, 114, 144)
LEGEND_TAIL_X, LEGEND_HEAD_X = 1044, 1148


def fpath(name):
    return os.path.join(FONT_DIR, name)


def font(name, px):
    return ImageFont.truetype(fpath(name), px * S)


def layer(w, h):
    return Image.new("RGBA", (int(round(w * S)), int(round(h * S))), (0, 0, 0, 0))


def down(im, scale):
    """4x canvas -> 1x or 2x."""
    k = S // scale
    return im.resize((im.width // k, im.height // k), Image.LANCZOS)


def adv_width(txt, name, px, track):
    f = font(name, px)
    return (sum(f.getlength(c) for c in txt) + track * S * (len(txt) - 1)) / S


def draw_text(im, txt, name, px, x, base, fill, track=0.0):
    """Per-glyph advance + track, left x and baseline in 1x px on a 4x canvas."""
    d = ImageDraw.Draw(im)
    f = font(name, px)
    cx = x * S
    for c in txt:
        d.text((cx, base * S), c, font=f, fill=fill, anchor="ls")
        cx += f.getlength(c) + track * S


def ink_bbox(txt, name, px, track=0.0):
    """Ink box (l, t, r, b) in 1x px relative to (x=0, baseline=0)."""
    tmp = Image.new("L", (int((adv_width(txt, name, px, track) + 40) * S), int(px * 3 * S)), 0)
    d = ImageDraw.Draw(tmp)
    f = font(name, px)
    cx, base = 20 * S, px * 2 * S
    for c in txt:
        d.text((cx, base), c, font=f, fill=255, anchor="ls")
        cx += f.getlength(c) + track * S
    bb = tmp.getbbox()
    return ((bb[0] - 20 * S) / S, (bb[1] - base) / S, (bb[2] - 20 * S) / S, (bb[3] - base) / S)


def dilate(mask, r):
    k = int(r * S) * 2 + 1
    return mask.filter(ImageFilter.MaxFilter(k))


def die_cut(img, border, paper, shadow, pad):
    """img: 4x layer; returns a layer padded by `pad` 1x px (integer) with a die-cut rim and optional drop shadow."""
    p = pad * S
    base = Image.new("RGBA", (img.width + 2 * p, img.height + 2 * p), (0, 0, 0, 0))
    base.alpha_composite(img, (p, p))
    cut = dilate(base.getchannel("A"), border).filter(ImageFilter.GaussianBlur(0.6 * S))
    out = Image.new("RGBA", base.size, (0, 0, 0, 0))
    if shadow:
        sh = Image.new("RGBA", base.size, (0, 0, 0, 0))
        sh.putalpha(cut.point(lambda v: int(v * 0.55)))
        sh = ImageChops.offset(sh, int(1.5 * S), int(2.5 * S)).filter(ImageFilter.GaussianBlur(2 * S))
        out.alpha_composite(sh)
    pap = Image.new("RGBA", base.size, paper + (255,))
    pap.putalpha(cut)
    out.alpha_composite(pap)
    out.alpha_composite(base)
    return out


# ---------------------------------------------------------------- pictos: one primitive list -> svg + png
def arc_pts(cx, cy, r, a0, a1, n=14):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def _slice(col):
    c = (13, 15)
    return [("poly", [c] + arc_pts(13, 15, 12, -120, -60), col)]


def _plus(cx, cy, r, w, col):
    return [("line", (cx - r, cy), (cx + r, cy), w, col), ("line", (cx, cy - r), (cx, cy + r), w, col)]


def _tower(col):
    cx, cy, r = 13, 12, 9
    out = []
    for dx, h in ((-.7, .9), (-.1, 1.4), (.55, .7)):
        x0, x1 = cx + dx * r - r * .28, cx + dx * r + r * .28
        out.append(("poly", [(x0, cy + r - h * r * 1.5), (x1, cy + r - h * r * 1.5), (x1, cy + r), (x0, cy + r)], col))
    return out


def _burst(col):
    out = []
    for k in range(8):
        a = k * math.pi / 4
        r1 = 11 if k % 2 == 0 else 5.5
        out.append(("line", (15, 15), (15 + math.cos(a) * r1, 15 + math.sin(a) * r1), 1.8, col))
    return out


def _shield(col):
    cx, cy, r = 11, 14, 8
    return [("poly", [(cx - r * .8, cy - r * .8), (cx + r * .8, cy - r * .8), (cx + r * .8, cy), (cx, cy + r), (cx - r * .8, cy)], col)]


def _clock(col):
    return [("circle", 15, 15, 5, 1.6, col), ("line", (15, 15), (15, 15 - 5 * .65), 1.6, col), ("line", (15, 15), (15 + 2.5, 15 + 1.0), 1.6, col)]


HEX = lambda c: "#%02x%02x%02x" % c
PICS = {
    # name: (box w, h, prims, halo)
    "slice_orange": (26, 26, _slice(ORANGE), True),
    "slice_cyan": (26, 26, _slice(CYAN), True),
    "tower_cyan": (26, 26, _tower(CYAN), True),
    "plus_orange": (30, 30, _plus(15, 15, 8, 3, ORANGE), False),
    "plus_cyan": (30, 30, _plus(15, 15, 8, 3, CYAN), False),
    "burst_white": (30, 30, _burst(WHITE), False),
    "shield_plus_orange": (30, 30, _shield(ORANGE) + _plus(22, 14, 5, 2.2, ORANGE), False),
    "clock_ink": (30, 30, _clock(INK), False),
}
PAD = 3  # png / svg margin around the box, 1x px (room for the halo)


def render_pic(name, scale):
    w, h, prims, halo = PICS[name]
    im = layer(w + 2 * PAD, h + 2 * PAD)
    d = ImageDraw.Draw(im)
    o = PAD * S

    def pt(p):
        return (p[0] * S + o, p[1] * S + o)

    for pr in prims:
        if pr[0] == "poly":
            d.polygon([pt(p) for p in pr[1]], fill=pr[2] + (255,))
        elif pr[0] == "line":
            d.line([pt(pr[1]), pt(pr[2])], fill=pr[4] + (255,), width=int(pr[3] * S))
        elif pr[0] == "circle":
            _, cx, cy, r, lw, col = pr
            x, y = pt((cx, cy))
            d.ellipse((x - r * S, y - r * S, x + r * S, y + r * S), outline=col + (255,), width=int(lw * S))
    if halo:
        a = im.getchannel("A")
        ring = dilate(a, 1.4).filter(ImageFilter.GaussianBlur(0.6 * S))
        out = Image.new("RGBA", im.size, INK + (255,))
        out.putalpha(ring)
        out.alpha_composite(im)
        im = out
    return down(im, scale)


def svg_pic(name):
    w, h, prims, halo = PICS[name]

    def shape(pr, hal):
        if pr[0] == "poly":
            pts = " ".join("%.2f,%.2f" % p for p in pr[1])
            return '<polygon points="%s" fill="%s"%s/>' % (pts, HEX(INK) if hal else HEX(pr[2]), ' stroke="%s" stroke-width="2.8" stroke-linejoin="round"' % HEX(INK) if hal else "")
        if pr[0] == "line":
            return '<line x1="%.2f" y1="%.2f" x2="%.2f" y2="%.2f" stroke="%s" stroke-width="%s"%s/>' % (
                pr[1][0], pr[1][1], pr[2][0], pr[2][1], HEX(INK) if hal else HEX(pr[4]), pr[3] + (2.8 if hal else 0), ' stroke-linecap="round"' if hal else "")
        _, cx, cy, r, lw, col = pr
        return '<circle cx="%s" cy="%s" r="%.2f" fill="none" stroke="%s" stroke-width="%s"/>' % (cx, cy, r - lw / 2 + (0 if not hal else 0), HEX(INK) if hal else HEX(col), lw + (2.8 if hal else 0))

    body = []
    if halo:
        body += [shape(p, True) for p in prims]
    body += [shape(p, False) for p in prims]
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="%d %d %d %d" width="%d" height="%d">\n  %s\n</svg>\n' % (
        -PAD, -PAD, w + 2 * PAD, h + 2 * PAD, w + 2 * PAD, h + 2 * PAD, "\n  ".join(body)))


# ---------------------------------------------------------------- arrows (the wheel's grease-pen arrow, NF27 look)
def _bez(p0, p1, p2, t):
    return ((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0], (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1])


def arrow_png(col, seed, scale):
    w, h = 76, 28
    im = layer(w, h)
    d = ImageDraw.Draw(im)
    p0, p1, p2 = (6, 17), (22, 8), (64, 15)
    rnd = random.Random(seed)
    pts = [_bez(p0, p1, p2, i / 40) for i in range(41)]
    pts = [(x * S + rnd.uniform(-.3, .3) * S, y * S + rnd.uniform(-.3, .3) * S) for x, y in pts]
    ang = math.atan2(p2[1] - p1[1], p2[0] - p1[0])
    heads = [((p2[0] + math.cos(ang + da) * 7) * S, (p2[1] + math.sin(ang + da) * 7) * S) for da in (2.6, -2.6)]
    ep = (p2[0] * S, p2[1] * S)
    wd = 2.8
    uc = (0, 0, 0, 170)
    d.line(pts, fill=uc, width=int((wd + 3) * S), joint="curve")
    for hp in heads:
        d.line([hp, ep], fill=uc, width=int((wd + 3) * S))
    d.line(pts, fill=col + (255,), width=int(wd * S), joint="curve")
    for hp in heads:
        d.line([hp, ep], fill=col + (255,), width=int(wd * S))
    r = wd * S / 2
    for x, y in pts[::2] + [ep] + heads:
        d.ellipse((x - r, y - r, x + r, y + r), fill=col + (255,))
    return down(im, scale)


ARROW_ORIGIN = (40, -14)  # arrow png top-left relative to (tail x offset .. row y): abs x = LEGEND_BOX[0] + 40, y = row_y - 14
LEGEND_ROWS = [  # tail pic, arrow colour name, arrow rgb, seed, head pic
    ("slice_orange", "orange", ORANGE, 30, "plus_orange"),
    ("slice_cyan", "cyan", CYAN, 31, "plus_cyan"),
    ("tower_cyan", "white", WHITE, 32, "burst_white"),
    ("slice_orange", "orange", ORANGE, 33, "shield_plus_orange"),
]


# ---------------------------------------------------------------- tab / ring / tape
TAB_BODY = (58, 62)
TAB_PAD = 8
TAB_MARGINS = (14, 25, 14, 14)  # l t r b of tab.png at 1x (pad 8 + 6; top = pad + orange strip 17)


def tab_png(scale):
    w, h = TAB_BODY
    t = layer(w, h)
    d = ImageDraw.Draw(t)
    d.rectangle((0, 0, w * S - 1, h * S - 1), fill=WHITE + (255,))
    d.rectangle((0, 0, w * S - 1, 17 * S), fill=ORANGE + (255,))
    return down(die_cut(t, 1.4, WHITE, True, TAB_PAD), scale)


def ring_png(filled, scale, n=6):
    box = 66
    im = layer(box, box)
    d = ImageDraw.Draw(im)
    r, w = 28, 6
    for i in range(n):
        a0 = 360 / n * i - 90 + 6
        c = CYAN if i < filled else tuple(int(v * .35) for v in CYAN)
        d.arc(((33 - r) * S, (33 - r) * S, (33 + r) * S, (33 + r) * S), a0, a0 + 360 / n - 12, fill=c, width=int(w * S))
    return down(im, scale)


TAPE_CAP = 26
TAPE_PERIOD = 18
TAPE_H = 30


def tape_png(scale):
    """70 x 30: left cap 26 | one 18 px stripe period (tile) | right cap 26. Ragged ends, stripes orange / ink. The ink window is NOT in
    the png: the port draws it (tape.window in the json) so the tile stays periodic."""
    w = 2 * TAPE_CAP + TAPE_PERIOD
    im = layer(w, TAPE_H)
    d = ImageDraw.Draw(im)
    st = 9 * S
    x = -TAPE_H * S
    k = 0
    while x < w * S + TAPE_H * S:
        d.polygon([(x, TAPE_H * S), (x + st, TAPE_H * S), (x + st + TAPE_H * S, 0), (x + TAPE_H * S, 0)], fill=(ORANGE if k % 2 == 0 else INK) + (255,))
        x += st
        k += 1
    rnd = random.Random(6)
    m = layer(w, TAPE_H)
    pts = []
    n = max(3, int(TAPE_H / 5))
    for i in range(n + 1):
        pts.append((rnd.uniform(0, 1.2) * S, i * TAPE_H * S / n))
    for i in range(n, -1, -1):
        pts.append(((w - rnd.uniform(0, 1.2)) * S, i * TAPE_H * S / n))
    ImageDraw.Draw(m).polygon(pts, fill=(255, 255, 255, 255))
    im.putalpha(ImageChops.multiply(im.getchannel("A"), m.getchannel("A")))
    return down(im, scale)


# ---------------------------------------------------------------- shrink rule + compositor (kit layers + fonts only)
def name_fit(txt):
    """Shrink rule: 44 px, track 3; if the advance width exceeds 340 px, size = floor(44 * 340 / width44), track = 3 * size / 44, floor 34 px."""
    w44 = adv_width(txt, ANTON, NAME_PX, NAME_TRACK)
    if w44 <= NAME_MAX_W:
        return NAME_PX, NAME_TRACK, w44
    px = max(NAME_MIN_PX, int(math.floor(NAME_PX * NAME_MAX_W / w44)))
    tr = NAME_TRACK * px / NAME_PX
    return px, tr, adv_width(txt, ANTON, px, tr)


def clean(base, box, dark=(11, 16, 22)):
    im = base.copy()
    x0, y0, x1, y1 = box
    patch = Image.new("RGB", (x1 - x0, y1 - y0), dark)
    m = Image.new("L", patch.size, 0)
    ImageDraw.Draw(m).rectangle((6, 6, patch.width - 7, patch.height - 7), fill=255)
    im.paste(patch, (x0, y0), m.filter(ImageFilter.GaussianBlur(5)))
    return im


def nine_h(img, margins, w, tile=False, period=None):
    """Horizontal 9-slice (left / right fixed), centre stretched or tiled (whole tiles) to total width w."""
    l, _, r, _ = margins
    cw = w - l - r
    L, C, R = img.crop((0, 0, l, img.height)), img.crop((l, 0, img.width - r, img.height)), img.crop((img.width - r, 0, img.width, img.height))
    out = Image.new("RGBA", (w, img.height), (0, 0, 0, 0))
    out.alpha_composite(L, (0, 0))
    if tile:
        for i in range(cw // C.width):
            out.alpha_composite(C, (l + i * C.width, 0))
    else:
        out.alpha_composite(C.resize((cw, img.height), Image.BICUBIC), (l, 0))
    out.alpha_composite(R, (w - r, 0))
    return out


def _paste_c(dst, im, cx, cy, deg=0.0):
    if deg:
        im = im.rotate(deg, resample=Image.BICUBIC, expand=True)
    dst.alpha_composite(im, (int(round(cx - im.width / 2)), int(round(cy - im.height / 2))))


def _text_layer(w, h):
    return layer(w, h)


def compose(kit, state, base):
    """state = {rack, turn, corp, sig}; kit = kit dir; base = 1280x720 RGB with the header / legend text already painted out."""
    im = base.convert("RGBA")
    ld = lambda n: Image.open(os.path.join(kit, n)).convert("RGBA")
    # --- name: Anton, no plate, cyan glow
    px, tr, wid = name_fit(state["rack"])
    cap44 = -ink_bbox("H", ANTON, NAME_PX)[1]
    base_y = NAME_BASE_FROM_TOP + cap44
    left = ink_bbox(state["rack"][0], ANTON, px)[0]
    cv = layer(1280, 720)
    draw_text(cv, state["rack"], ANTON, px, NAME_X - left, base_y, NAME_COL, tr)
    glow = ImageChops.multiply(cv, Image.new("RGBA", cv.size, CYAN + (255,))).filter(ImageFilter.GaussianBlur(3 * S))
    for lay in (glow, cv):
        im.alpha_composite(down(lay, 1))
    # --- turn tab (calendar), rotated as a unit
    t = str(state["turn"])
    nb = ink_bbox(t, ANTON, 38)
    body_w = max(TAB_BODY[0], int(math.ceil(nb[2] - nb[0])) + 18)
    tab_img = nine_h(ld("tab.png"), TAB_MARGINS, body_w + 2 * TAB_PAD)
    tl = Image.new("RGBA", tab_img.size, (0, 0, 0, 0))
    tl.alpha_composite(tab_img)
    clk = ld("pic_clock_ink.png")
    tl.alpha_composite(clk, (int(round(TAB_PAD + body_w / 2 - clk.width / 2)), int(round(TAB_PAD + 9 - clk.height / 2))))
    n4 = layer(tl.width, tl.height)
    draw_text(n4, t, ANTON, 38, TAB_PAD + body_w / 2 - (nb[0] + nb[2]) / 2, TAB_PAD + 22 - nb[1], INK + (255,))
    tl.alpha_composite(down(n4, 1))
    _paste_c(im, tl, TAB_C[0], TAB_C[1], TAB_ROT)
    # --- corp ring + number
    rg = ld("ring_f%d.png" % state["corp"])
    c = str(state["corp"])
    cb = ink_bbox(c, ANTON, 38)
    r4 = layer(66, 66)
    draw_text(r4, c, ANTON, 38, 33 - (cb[0] + cb[2]) / 2, 33 - (cb[1] + cb[3]) / 2, CYAN + (255,))
    rg.alpha_composite(down(r4, 1))
    _paste_c(im, rg, RING_C[0], RING_C[1])
    # --- signature on hazard tape (window = INK rect, word Plex 16 red)
    sig = state["sig"]
    sw = adv_width(sig, PLEX, 16, 1.2)
    n = max(4, int(math.ceil((sw + 16) / TAPE_PERIOD)))
    W = 2 * TAPE_CAP + TAPE_PERIOD * n
    tp = nine_h(ld("tape.png"), (TAPE_CAP, 0, TAPE_CAP, 0), W, tile=True)
    ImageDraw.Draw(tp).rectangle((TAPE_CAP, 4, W - TAPE_CAP - 1, 26), fill=INK + (255,))
    sb = ink_bbox(sig, PLEX, 16, 1.2)
    s4 = layer(W, TAPE_H)
    draw_text(s4, sig, PLEX, 16, W / 2 - (sb[0] + sb[2]) / 2, 15 - (sb[1] + sb[3]) / 2, RED + (255,), 1.2)
    tp.alpha_composite(down(s4, 1))
    _paste_c(im, tp, TAPE_C[0], TAPE_C[1], TAPE_ROT)
    # --- legend
    for i, (tail, cname, _, _, head) in enumerate(LEGEND_ROWS):
        y = LEGEND_ROW_Y[i]
        a = ld("arrow_%d_%s.png" % (i, cname))
        im.alpha_composite(a, (LEGEND_BOX[0] + ARROW_ORIGIN[0], y + ARROW_ORIGIN[1]))
        for nm, x in (("pic_" + tail + ".png", LEGEND_TAIL_X), ("pic_" + head + ".png", LEGEND_HEAD_X)):
            p = ld(nm)
            cy = y - (0 if "slice" in nm or "tower" in nm else 0)
            im.alpha_composite(p, (int(round(x - p.width / 2)), int(round(cy - p.height / 2))))
    return im.convert("RGB")


STATES = {
    "golden_1_sterile_field": dict(rack="STERILE FIELD", turn=3, corp=6, sig="CORRODE"),
    "golden_2_quarantine_warden": dict(rack="QUARANTINE WARDEN", turn=12, corp=3, sig="JAM"),
    "golden_3_preventative_care": dict(rack="PREVENTATIVE CARE", turn=9, corp=4, sig="MARK"),
}


def build(out, capture):
    os.makedirs(os.path.join(out, "golden"), exist_ok=True)
    files = []

    def save(im, rel):
        im.save(os.path.join(out, rel))
        files.append(rel)

    for sc, sfx in ((1, ""), (2, "@2x")):
        save(tab_png(sc), "tab%s.png" % sfx)
        save(tape_png(sc), "tape%s.png" % sfx)
        for f in range(1, 7):
            save(ring_png(f, sc), "ring_f%d%s.png" % (f, sfx))
        for nm in PICS:
            save(render_pic(nm, sc), "pic_%s%s.png" % (nm, sfx))
        for i, (_, cname, col, seed, _) in enumerate(LEGEND_ROWS):
            save(arrow_png(col, seed, sc), "arrow_%d_%s%s.png" % (i, cname, sfx))
    os.makedirs(os.path.join(out, "svg"), exist_ok=True)
    for nm in PICS:
        with open(os.path.join(out, "svg", "pic_%s.svg" % nm), "w", newline="\n") as f:
            f.write(svg_pic(nm))
    # json
    cap = Image.open(capture).convert("RGB")
    basei = clean(clean(cap, HEADER_BOX), LEGEND_BOX)
    save(basei, "golden/base_cleaned.png")
    gold = {}
    for k, st in STATES.items():
        save(compose(out, st, basei), "golden/%s.png" % k)
        px, tr, wid = name_fit(st["rack"])
        gold[k] = dict(state=st, name_px=px, name_track=round(tr, 2), name_advance_w=round(wid, 1))
    data = fight_json(gold)
    with open(os.path.join(out, "fight_header.json"), "w", newline="\n") as f:
        json.dump(data, f, indent=1)
    return files


def fight_json(gold):
    cap44 = -ink_bbox("H", ANTON, NAME_PX)[1]
    wid = lambda t: round(adv_width(t, ANTON, NAME_PX, NAME_TRACK), 1)
    racks = ["AUTOCLAVE", "TRAINING WHEEL", "INTAKE DAEMON", "SEPSIS CLUSTER", "QUARANTINE WARDEN", "PURGE WARD", "PREVENTATIVE CARE", "FIREBREAK",
             "CONTRAINDICATION", "SCAR TISSUE", "CRASH CART", "SEDATION WARD", "LIFE SUPPORT", "ISOLATION UNIT", "SURGICAL SUITE", "DIALYSIS LOOP", "DEFIB BANK",
             "STERILE FIELD"]
    return {
        "version": "nf28",
        "look": "NF27 direction C (designer 2026-12-11 '1C'): no plate; big rack name; calendar tab with the turn; ring with the corp wedge count; signature on hazard tape; wordless always-on legend top right.",
        "canvas": [1280, 720],
        "units": "game px at 1x in a 1280x720 frame, origin top left; png @2x = same layout, double pixels; Godot owns layout, these are the reference positions (+-2 px, +-4 % size, +-2 deg).",
        "fonts": {"anton": "assets/fonts/" + ANTON, "plex": "assets/fonts/" + PLEX},
        "colours": {"orange": list(ORANGE), "cyan": list(CYAN), "white": list(WHITE), "ink": list(INK), "red": list(RED), "name": list(NAME_COL)},
        "name": {"font": "anton", "size_px": NAME_PX, "track_px": NAME_TRACK, "colour": "name", "ink_left_x": NAME_X, "cap_top_y": NAME_BASE_FROM_TOP,
                 "baseline_y": NAME_BASE_FROM_TOP + cap44, "cap_height_px": cap44,
                 "glow": {"colour": "cyan", "blur_px": 3, "offset": [0, 0], "note": "glyph shape * cyan, gaussian 3 px, drawn under the name at the same alpha (LabelSettings shadow, size 3, colour cyan)"},
                 "shrink": {"max_advance_w": NAME_MAX_W, "min_size_px": NAME_MIN_PX, "rule": "advance = sum glyph advances + track * (n - 1) at 44 px. If > 340: size = floor(44 * 340 / advance44), track = 3 * size / 44, baseline unchanged (the cap top drops). One line always; the floor 34 px is never reached (QUARANTINE WARDEN needs 38).",
                            "advance_w_at_44": {n: wid(n) for n in racks}}},
        "tab": {"png": "tab.png", "png2x": "tab@2x.png", "centre": list(TAB_C), "rot_deg": TAB_ROT, "body_px": list(TAB_BODY), "png_pad_px": TAB_PAD,
                "nine_slice_margins_ltrb": list(TAB_MARGINS), "stretch": "horizontal only, body width = max(58, number ink width + 18)",
                "strip_h_px": 17, "clock": {"png": "pic_clock_ink.png", "centre_in_body": [29, 9]},
                "number": {"font": "anton", "size_px": 38, "colour": "ink", "centred_x": True, "ink_top_in_body_y": 22},
                "note": "tab.png is the white body + orange strip + die-cut rim + shadow, no clock, no number; rotation is the node's"},
        "ring": {"png": "ring_f{n}.png", "n_values": [1, 2, 3, 4, 5, 6], "box_px": 66, "centre": list(RING_C), "arc_r": 28, "arc_w": 6,
                 "note": "6 arcs, n bright (cyan), the rest cyan * 0.35; n = corp wedges alive", "number": {"font": "anton", "size_px": 38, "colour": "cyan", "ink_centred_in_ring": True}},
        "tape": {"png": "tape.png", "png2x": "tape@2x.png", "size_px": [2 * TAPE_CAP + TAPE_PERIOD, TAPE_H], "nine_slice_margins_ltrb": [TAPE_CAP, 0, TAPE_CAP, 0],
                 "centre_mode": "tile (whole tiles, period 18)", "width_rule": "W = 52 + 18 * n, n = max(4, ceil((word advance + 16) / 18))", "centre": list(TAPE_C), "rot_deg": TAPE_ROT,
                 "window": {"inset_x": TAPE_CAP, "y0": 4, "y1": 26, "colour": "ink", "note": "draw as a ColorRect on top of the tape (NOT baked)"},
                 "word": {"font": "plex", "size_px": 16, "track_px": 1.2, "colour": "red", "centred_in_window": True,
                          "advance_w_16": {s: round(adv_width(s, PLEX, 16, 1.2), 1) for s in ["CORRODE", "JAM", "MARK", "TOXIN", "VIRUS", "WEAKENED"]},
                          "note": "one colour for every signature (red = threat); never needs a shrink: longest WEAKENED 90 px fits n = 7 (W 178)"}},
        "legend": {"box": list(LEGEND_BOX), "always_on": True, "words": False,
                   "pictos": {n: {"png": "pic_%s.png" % n, "png2x": "pic_%s@2x.png" % n, "svg": "svg/pic_%s.svg" % n, "box_px": [PICS[n][0], PICS[n][1]], "png_pad_px": PAD, "halo_ink": PICS[n][3]} for n in PICS},
                   "rows": [{"i": i, "y": LEGEND_ROW_Y[i], "tail": {"picto": r[0], "cx": LEGEND_TAIL_X}, "head": {"picto": r[4], "cx": LEGEND_HEAD_X},
                             "arrow": {"colour": r[1], "rgb": list(r[2]), "png": "arrow_%d_%s.png" % (i, r[1]), "png_topleft": [LEGEND_BOX[0] + ARROW_ORIGIN[0], LEGEND_ROW_Y[i] + ARROW_ORIGIN[1]],
                                       "bezier_from_png_topleft": [[6, 17], [22, 8], [64, 15]], "width_px": 2.8, "head_len_px": 7, "under_stroke": "black 170/255, +3 px",
                                       "note": "the Godot port draws this with the wheel's forecast-arrow stroke (PencilSet); the png is the reference and the golden layer"}}
                            for i, r in enumerate(LEGEND_ROWS)],
                   "meaning": ["your slice -> plus (you gain)", "corp slice -> plus (corp gains)", "corp tower -> burst (hits)", "your slice -> shield + plus (helps: block / heal it gets)"]},
        "signatures": ["CORRODE", "JAM", "MARK", "TOXIN", "VIRUS", "WEAKENED"],
        "racks_checked": racks,
        "golden": {"base": "golden/base_cleaned.png", "built_by": "export_nf28.py compose() from the kit files and the fonts only", "states": gold,
                   "regions": {"header": list(HEADER_BOX), "legend": list(LEGEND_BOX)},
                   "diff_vs_nf27_c": "see README 'NF28 fight header'"},
    }


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--capture", default="D:/rc_tmp/fwb40/null_wedge.png")
    ap.add_argument("--out", default=KIT)
    a = ap.parse_args()
    fs = build(a.out, a.capture)
    print("ok", len(fs), "files ->", a.out)
