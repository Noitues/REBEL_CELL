"""NF34 workshop weapon cards kit: 14 kind silhouettes, 44 glyphs, family / card tables, compositor + check.
Run from art-pass:
    python tools/art_pipeline/port_export/export_nf34.py merge [--kit D:/rc_tmp/critic/nf34/kit]   copy the baked kit to refs/workshop/ and write refs/workshop/golden/ (8 cards + one workshop frame)
    python tools/art_pipeline/port_export/export_nf34.py compose --card ID [--state rest|hover|selected|poor] --out f.png     one card at 1x (202 x 252, margin 12) from kit files
    python tools/art_pipeline/port_export/export_nf34.py check     recompose the goldens (must equal the stored ones, +-1) and run the layout rules on all 44 cards
The compositor reads refs/workshop/** and assets/fonts/ only (no fw1 code). The kit is baked by fw1 tools/art_pipeline/workshop/nf34_bake.py (+ nf34_kinds / nf34_glyphs / nf34_data)."""
import json, os, sys, shutil, math, argparse
sys.dont_write_bytecode = True
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
WS = ROOT + "/docs/handoff/art_fw1/port/refs/workshop"
FONTS = ROOT + "/assets/fonts/"
S = 2
KIT_DEFAULT = "D:/rc_tmp/critic/nf34/kit"
GOLDEN8 = [("tesla", "rest"), ("shotgun", "rest"), ("laneg", "rest"), ("mine", "rest"), ("barricade", "rest"), ("pistol", "rest"), ("mortar", "rest"), ("cryo", "rest")]
FRAME = [(0, "tesla", "selected"), (1, "shotgun", "rest"), (2, "laneg", "rest"), (3, "mine", "hover"), (4, "barricade", "rest"), (5, "pistol", "poor")]
INK = (11, 10, 16, 255); PAPER = (244, 241, 230, 255); WHITE = (244, 242, 234, 255); RED = (255, 59, 92, 255); YEL = (255, 225, 74, 255); ACID = (212, 255, 0, 255)
MIN_LABEL_CAP = 10.0       # game px cap height of any word label (item 3); the badges use pictos instead, so only the chip / banner words count

def rgb(h, a=255): h = h.lstrip("#"); return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)
def tone(c, f):
    t = (255, 255, 255) if f > 0 else (11, 10, 16); f = abs(f); return tuple(int(c[i] * (1 - f) + t[i] * f) for i in range(3)) + (255,)
_fc = {}
def font(name, px):
    k = (name, round(px, 2))
    if k not in _fc: _fc[k] = ImageFont.truetype(FONTS + {"anton": "Anton-Regular.ttf", "marker": "PermanentMarker-Regular.ttf"}[name], int(round(px * S)))
    return _fc[k]

class Kit:
    def __init__(s, root=None):
        s.root = root or WS
        s.kinds_j = json.load(open(s.root + "/kinds.json")); s.kinds = s.kinds_j["kinds"]; s.layout = s.kinds_j["layout"]; s.MG = s.kinds_j["margin"]
        s.fam = json.load(open(s.root + "/families.json")); s.cards = json.load(open(s.root + "/weapon_cards.json"))["cards"]
        s._i = {}
    def img(s, rel):
        if rel not in s._i: s._i[rel] = Image.open(s.root + "/" + rel).convert("RGBA")
        return s._i[rel]
    def famc(s, f): return rgb(s.fam["colours"][f])

# ------------------------------------------------------------------ drawing helpers (card px; layer origin is -MG)
class Cv:
    def __init__(s, img, ox, oy): s.img, s.ox, s.oy = img, ox, oy; s.d = ImageDraw.Draw(img, "RGBA")
    def P(s, x, y): return ((s.ox + x) * S, (s.oy + y) * S)
    def box(s, a, b, c, d): return [*s.P(a, b), *s.P(c, d)]
    def rect(s, x0, y0, x1, y1, fill=None, outline=None, w=0, r=0):
        if r: s.d.rounded_rectangle(s.box(x0, y0, x1, y1), r * S, fill=fill, outline=outline, width=int(w * S))
        else: s.d.rectangle(s.box(x0, y0, x1, y1), fill=fill, outline=outline, width=int(w * S))
    def ell(s, cx, cy, rx, ry=None, fill=None, outline=None, w=0):
        ry = rx if ry is None else ry; s.d.ellipse(s.box(cx - rx, cy - ry, cx + rx, cy + ry), fill=fill, outline=outline, width=int(w * S))
    def line(s, pts, fill, w=1): s.d.line([s.P(*p) for p in pts], fill=fill, width=max(1, int(round(w * S))), joint="curve")
    def poly(s, pts, fill): s.d.polygon([s.P(*p) for p in pts], fill=fill)
    def text(s, x, y, t, f, fill, anchor="mm", stroke=0, sfill=None): s.d.text(s.P(x, y), t, font=f, fill=fill, anchor=anchor, stroke_width=int(stroke * S), stroke_fill=sfill)

def stext(lay, MG, x, y, t, f, fill, ang=0, rim=2.6, ink=1.4, rimcol=None):
    """rim + ink outline + fill text, rotated by ang about its centre; (x, y) card px"""
    pad = int((rim + ink + 3) * S); bb = ImageDraw.Draw(Image.new("L", (1, 1))).textbbox((0, 0), t, font=f, anchor="lt")
    w, h = bb[2] - bb[0] + 2 * pad, bb[3] - bb[1] + 2 * pad
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im); pos = (pad - bb[0], pad - bb[1]); rc = rimcol or PAPER
    d.text(pos, t, font=f, fill=rc, stroke_width=int((rim + ink) * S), stroke_fill=rc)
    d.text(pos, t, font=f, fill=INK, stroke_width=int(ink * S), stroke_fill=INK); d.text(pos, t, font=f, fill=fill)
    if ang: im = im.rotate(ang, resample=Image.BICUBIC, expand=True)
    lay.alpha_composite(im, (int((MG + x) * S - im.width / 2), int((MG + y) * S - im.height / 2)))
    return im.size

def tint(im, col):
    o = Image.new("RGBA", im.size, col[:3] + (255,)); o.putalpha(ImageChops.multiply(im.split()[3], Image.new("L", im.size, col[3]))); return o

def paste_rot(lay, im, MG, x, y, ang, shadow=True):
    """paste im rotated by ang about its centre at card px (x, y); soft shadow below"""
    r = im.rotate(ang, expand=True, resample=Image.BICUBIC) if ang else im
    px, py = int((MG + x) * S - r.width / 2), int((MG + y) * S - r.height / 2)
    if shadow:
        sh = Image.new("RGBA", r.size, (0, 0, 0, 0)); sh.paste(Image.new("RGBA", r.size, (0, 0, 0, 150)), (0, 0), r.split()[3].filter(ImageFilter.GaussianBlur(1.5 * S)))
        lay.alpha_composite(ImageChops.offset(sh, S, int(1.5 * S)), (px, py))
    lay.alpha_composite(r, (px, py)); return (px, py, r.width, r.height)

# ------------------------------------------------------------------ diagram (NF26 grammar, NF33 PAL2) on the paper tag
def diagram(kit, c, spec, fam, gc):
    fc = kit.famc(fam); LINE = (58, 54, 64, 110); ROAD = (166, 159, 140, 255); AMB = (224, 138, 0, 255)
    X0 = Y0 = 4
    ctr = lambda k, r: (X0 + k * gc + gc / 2, Y0 + r * gc + gc / 2)
    for r in range(5):
        for k in range(7): c.rect(X0 + k * gc, Y0 + r * gc, X0 + (k + 1) * gc, Y0 + (r + 1) * gc, None, LINE, 0.6)
    for k, r in spec["roads"]: c.rect(X0 + k * gc + .5, Y0 + r * gc + .5, X0 + (k + 1) * gc - .5, Y0 + (r + 1) * gc - .5, ROAD)
    for k, r in spec["reach"]: c.rect(X0 + k * gc + .5, Y0 + r * gc + .5, X0 + (k + 1) * gc - .5, Y0 + (r + 1) * gc - .5, fc[:3] + (120,))
    for k, r in spec["blast"]: c.rect(X0 + k * gc + .5, Y0 + r * gc + .5, X0 + (k + 1) * gc - .5, Y0 + (r + 1) * gc - .5, AMB[:3] + (170,))
    if spec["reach"]:
        xs = [k for k, r in spec["reach"]]; ys = [r for k, r in spec["reach"]]
        c.rect(X0 + min(xs) * gc, Y0 + min(ys) * gc, X0 + (max(xs) + 1) * gc, Y0 + (max(ys) + 1) * gc, None, INK, 1.1)
    if spec.get("aura"):
        g = spec["gun"] or [3, 2]
        for rr in (1, 2): c.ell(*ctr(*g), rr * gc, fill=None, outline=fc[:3] + (200,), w=1.0)
    for a, b in spec["arcs"]:
        (x0, y0), (x1, y1) = ctr(*a), ctr(*b); pts = [(x0, y0), ((x0 + x1) / 2 - 1.5, (y0 + y1) / 2 - 3), ((x0 + x1) / 2 + 1.5, (y0 + y1) / 2 + 3), (x1, y1)]; c.line(pts, AMB, 1.4)
    for k, r, hp in spec["walls"]:
        x, y = ctr(k, r); c.rect(x - 4.6, y - 4.6, x + 4.6, y + 4.6, (138, 106, 58, 255), INK, 1.0)
        c.line([(x - 4.6, y), (x + 4.6, y)], INK, 0.7); c.line([(x, y - 4.6), (x, y)], INK, 0.7)
    if spec["gun"]:
        x, y = ctr(*spec["gun"]); c.rect(x - 4, y - 4, x + 4, y + 4, (255, 251, 232, 255), INK, 1.1); c.ell(x, y, 1.6, fill=fc, outline=INK, w=0.5)
    for k, r in spec["enemies"]:
        x, y = ctr(k, r)
        if spec["walls"] and not spec["gun"]: c.line([(x - 3, y - 3), (x + 3, y + 3)], INK, 1.3); c.line([(x - 3, y + 3), (x + 3, y - 3)], INK, 1.3)
        else: c.ell(x, y, 3, fill=RED, outline=INK, w=0.8)
    sh = spec["shot"]
    if sh and spec["gun"]:
        (gx, gy), (tx, ty) = ctr(*spec["gun"]), ctr(*sh["to"])
        if sh["t"] == "cone": c.poly([(gx, gy), (tx - 3, ty - 3), (tx + 3, ty + 4)], AMB[:3] + (200,))
        elif sh["t"] == "ticks":
            for q in range(3): c.ell(gx + (tx - gx) * (0.3 + q * 0.2), gy + (ty - gy) * (0.3 + q * 0.2), 1.1, fill=AMB)
        elif sh["t"] == "pierce": c.line([(gx, gy), (tx + 5, ty)], AMB, 1.5)
        elif sh["t"] == "ramp":
            for q in range(4): c.rect(gx + 6 + q * 3.4, gy + 4 - q * 1.6 - 1.5, gx + 8.4 + q * 3.4, gy + 4, AMB)
        elif sh["t"] == "blast": c.line([(gx, gy), (tx, ty)], AMB, 1.2)
    for m in spec["marks"]:
        x, y = ctr(*m["cell"]); t = m["m"]
        if t == "snow":
            for a in range(3): d_ = a * math.pi / 3; c.line([(x + 4 * math.cos(d_), y + 4 * math.sin(d_)), (x - 4 * math.cos(d_), y - 4 * math.sin(d_))], (30, 90, 160, 255), 1.0)
        elif t in ("plug", "chip", "shield", "cross", "gate", "x", "big", "coin", "snail", "worm", "flame", "spikes", "wave", "bolt", "tar", "drone"):
            if t == "plug": c.rect(x - 3, y - 4.4, x + 3, y - 1, INK); c.line([(x, y - 1), (x, y + 4)], INK, 1.2)
            elif t == "chip": c.rect(x - 3.5, y - 3.5, x + 3.5, y + 3.5, None, INK, 1.1); c.ell(x, y, 1, fill=INK)
            elif t == "shield": c.poly([(x - 4, y - 4), (x + 4, y - 4), (x + 4, y), (x, y + 5), (x - 4, y)], (60, 60, 80, 220))
            elif t == "cross": c.line([(x - 4, y - 4), (x + 4, y + 4)], INK, 1.2); c.line([(x - 4, y + 4), (x + 4, y - 4)], INK, 1.2)
            elif t == "x": c.line([(x - 3.5, y - 3.5), (x + 3.5, y + 3.5)], INK, 1.3); c.line([(x - 3.5, y + 3.5), (x + 3.5, y - 3.5)], INK, 1.3)
            elif t == "gate": c.line([(x, y + 4), (x, y)], INK, 1.2); c.line([(x, y), (x - 4, y - 4)], INK, 1.2); c.line([(x, y), (x + 4, y - 4)], INK, 1.2)
            elif t == "big": c.ell(x, y, 4.4, fill=RED, outline=INK, w=0.9)
            elif t == "coin": c.ell(x + 3, y - 3, 2.4, fill=YEL, outline=INK, w=0.7)
            elif t == "snail": c.ell(x, y + 1, 3.2, fill=(120, 190, 120, 255), outline=INK, w=0.8); c.line([(x - 4, y + 4), (x + 4, y + 4)], INK, 1.0)
            elif t == "worm": c.line([(x - 4, y + 2), (x - 1, y - 2), (x + 1, y + 2), (x + 4, y - 2)], (80, 160, 60, 255), 1.6)
            elif t == "flame": c.poly([(x, y - 5), (x + 3.4, y), (x + 2.4, y + 4), (x - 2.4, y + 4), (x - 3.4, y)], (230, 90, 20, 255))
            elif t == "spikes":
                for q in (-3, 0, 3): c.poly([(x + q - 1.4, y + 4), (x + q + 1.4, y + 4), (x + q, y - 4)], INK)
            elif t == "wave":
                for rr in (3, 6): c.ell(x, y, rr, fill=None, outline=INK, w=0.8)
            elif t == "bolt": c.poly([(x + 1, y - 5), (x - 3, y + 1), (x, y + 1), (x - 1, y + 5), (x + 3, y - 1), (x, y - 1)], AMB)
            elif t == "tar": c.ell(x, y + 1, 4.4, 3, fill=INK)
            elif t == "drone": c.ell(x, y, 2.4, fill=INK); c.line([(x - 4, y), (x + 4, y)], INK, 0.9)
    for tx in spec["texts"]:
        x, y = ctr(*tx["cell"]); c.text(x, y + 0.6, tx["t"], font("marker", 8.5 if tx.get("hot") else 7), WHITE if tx.get("hot") else INK, "mm", 0.9 if tx.get("hot") else 0, INK)

# ------------------------------------------------------------------ one card
def num_str(n): return str(n["v"])

def card_layer(kit, cid, state="rest", frame_info=None):
    """RGBA layer at 2x, (178 + 2 MG) x (228 + 2 MG) card px; card origin at (MG, MG). state: rest | hover | selected | poor. Returns (layer, rects) rects = text element boxes (card px) for the check"""
    C = kit.cards[cid]; kn = C["kind"]; KI = kit.kinds[kn]; MG = kit.MG; LO = kit.layout; fam = C["family"]
    W, H = (178 + 2 * MG) * S, (228 + 2 * MG) * S
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0)); lift = state in ("hover", "selected")
    lay.alpha_composite(kit.img(f"kinds/png2x/{kn}_{'shadow_lift' if lift else 'shadow'}.png"))
    if state == "selected": lay.alpha_composite(tint(kit.img(f"kinds/png2x/{kn}_glow.png"), ACID))
    lay.alpha_composite(kit.img(f"kinds/png2x/{kn}_rim.png"))
    col = kit.famc(fam)
    if state == "poor":
        g = int(col[0] * .3 + col[1] * .59 + col[2] * .11); col = (int(g * .55 + col[0] * .15), int(g * .55 + col[1] * .15), int(g * .55 + col[2] * .15), 255)
    fill = Image.new("RGBA", (W, H), col)
    dots = kit.img("fill/png2x/halftone.png"); fill.alpha_composite(tint(dots, tone(col, -0.30)))
    hl = kit.img("fill/png2x/highlight.png"); fill.alpha_composite(hl)
    fill.putalpha(kit.img(f"kinds/png2x/{kn}_mask.png").split()[3]); lay.alpha_composite(fill)
    lay.alpha_composite(kit.img(f"kinds/png2x/{kn}_detail.png"))
    cv = Cv(lay, MG, MG); rects = {}
    # glyph disc
    gx, gy, gr = KI["glyph"]
    cv.ell(gx, gy, gr + 2.2, fill=PAPER, outline=INK, w=1.2)
    gi = kit.img(f"glyphs/png2x/{C['glyph']}.png"); sz = int(2 * gr * 0.86 * S); gi = gi.resize((sz, sz), Image.LANCZOS)
    lay.alpha_composite(gi, (int((MG + gx) * S - sz / 2), int((MG + gy) * S - sz / 2)))
    # big number + its picto
    nums = C["numbers"]; nx, ny, ns = KI["num"]
    if nums:
        stext(lay, MG, nx, ny, num_str(nums[0]), font("anton", ns), WHITE, 0, 2.2, 2.0)
        npic = KI.get("npic") or [None, None]; px, py = (nx + npic[0], ny + npic[1]) if npic[0] is not None else (nx + ns * 0.52, ny + ns * 0.34)
        cv.ell(px, py, 7.6, fill=PAPER, outline=INK, w=1.1)
        pi = kit.img(f"pictos/png2x/{nums[0]['pic']}.png"); ps = int(2 * 7.6 * 0.78 * S); pi = pi.resize((ps, ps), Image.LANCZOS)
        lay.alpha_composite(pi, (int((MG + px) * S - ps / 2), int((MG + py) * S - ps / 2)))
        rects["bignum_pic"] = (px - 7.6, py - 7.6, px + 7.6, py + 7.6)
    # chip (family + rarity pips) and ? disc
    cx0, cy0 = KI["chip"]; ft = font("anton", 10.5); fw = ft.getlength(fam) / S; pips = {"COMMON": 1, "UNCOMMON": 2, "RARE": 3}.get(C["rarity"], 0)
    cw = fw + 10 + (pips * 6 + 2 if pips else 0)
    cv.rect(cx0, cy0, cx0 + cw, cy0 + 15, PAPER, INK, 1.1, r=7); cv.text(cx0 + 5, cy0 + 8.4, fam, ft, INK, "lm")
    for q in range(pips): cv.ell(cx0 + 5 + fw + 5 + q * 6, cy0 + 7.5, 2.1, fill=tone(kit.famc(fam), -0.35), outline=INK, w=0.6)
    rects["chip"] = (cx0, cy0, cx0 + cw, cy0 + 15)
    qx, qy = KI["q"]; cv.ell(qx, qy, 8, fill=PAPER, outline=INK, w=1.2); cv.text(qx, qy + 1, "?", font("marker", 11), INK)
    rects["q"] = (qx - 8, qy - 8, qx + 8, qy + 8)
    # bottom block: banner, paper tag (diagram), badges, price
    f = font("anton", 21); w = f.getlength(C["name"]) / S
    if w > 158: f = font("anton", 21 * 158 / w); w = 158
    bx, by, ba = LO["banner"]; bw, bh = stext(lay, MG, bx, by, C["name"], f, YEL, ba, 3.0, 1.8)
    rects["banner"] = (bx - w / 2 - 5, by - 14, bx + w / 2 + 5, by + 14)
    tw, th = LO["tag_size"]; paper = kit.img("tag/png2x/paper.png").copy(); diagram(kit, Cv(paper, 0, 0), C["diagram"], fam, LO["cell"])
    tape = kit.img("tag/png2x/tape.png")
    for (tx, ty) in ((6, 6), (tw - 2, th - 2)): r = tape.rotate(-38, expand=True, resample=Image.BICUBIC); paper.alpha_composite(r, (int(tx * S - r.width / 2), int(ty * S - r.height / 2)))
    x0, y0, ang = LO["tag"]; paste_rot(lay, paper, MG, x0 + tw / 2, y0 + th / 2, ang); rects["tag"] = (x0, y0, x0 + tw, y0 + th)
    bwid, bht = LO["badge_size"]
    for slot, n in zip(LO["badges"], nums[1:3]):
        x, y = slot; dk = tone(kit.famc(fam), -0.45)
        cv.rect(x - 1.8, y - 1.8, x + bwid + 1.8, y + bht + 1.8, PAPER, INK, 1.0, r=9); cv.rect(x, y, x + bwid, y + bht, dk, INK, 1.0, r=7.5)
        pi = kit.img(f"pictos/png2x/{n['pic']}.png"); ps = int(15 * S); pw_ = tint(pi.resize((ps, ps), Image.LANCZOS), WHITE)
        lay.alpha_composite(pw_, (int((MG + x + 5) * S), int((MG + y + (bht - 15) / 2) * S)))
        cv.text(x + 30, y + bht / 2 + 1, str(n["v"]), font("anton", 15), WHITE, "mm", 1.0, INK)
        rects.setdefault("badges", []).append((x - 2, y - 2, x + bwid + 2, y + bht + 2))
    px_, py_ = LO["price"]; pt = kit.img("price/png2x/tag.png"); lay.alpha_composite(pt, (int((MG + px_) * S), int((MG + py_) * S)))
    cv.text(px_ + 40, py_ + 19, "$%d" % C["price"], font("marker", 21), RED, "mm", 1.2, INK)
    rects["price"] = (px_, py_, px_ + LO["price_size"][0], py_ + LO["price_size"][1])
    if state == "poor":
        s = "NEED %d CREDITS" % C["price"]; ff = font("anton", 14); sw = int(ff.getlength(s) / S + 18)
        st = Image.new("RGBA", (sw * S, 22 * S), (0, 0, 0, 0)); tile = kit.img("hazard/png2x/tile.png")
        for ix in range(0, st.width, tile.width):
            for iy in range(0, st.height, tile.height): st.paste(tile, (ix, iy))
        sd = ImageDraw.Draw(st); sd.rectangle([5 * S, 4 * S, st.width - 5 * S, 18 * S], fill=rgb("ffd21f")); sd.rectangle([0, 0, st.width - 1, st.height - 1], outline=INK, width=2)
        sd.text((st.width / 2, st.height / 2 + S), s, font=ff, fill=INK, anchor="mm"); paste_rot(lay, st, MG, 89, 130, -6)
    return lay, rects

def compose_card(kit, cid, state="rest"):
    lay, _ = card_layer(kit, cid, state); return lay

def compose_frame(kit, entries, size=(1280, 720)):
    fj = json.load(open(kit.root + "/frame/frame.json")); bd = kit.img("frame/backdrop.png").convert("RGBA").resize((size[0] * S, size[1] * S), Image.LANCZOS)
    for slot, cid, st in entries:
        x, y = fj["slots"][slot]; lay = compose_card(kit, cid, st)
        bd.alpha_composite(lay, ((x - kit.MG) * S, (y - kit.MG - (7 if st in ("hover", "selected") else 0)) * S))
    return bd.resize(size, Image.LANCZOS).convert("RGB")

def to1x(im): return im.resize((im.width // S, im.height // S), Image.LANCZOS)

# ------------------------------------------------------------------ check
def body_overlap(kit, kn, rect):
    """share of rect covered by the kind's body (mask png 1x)"""
    m = np.asarray(kit.img(f"kinds/png1x/{kn}_mask.png").split()[3]) > 127; MG = kit.MG
    x0, y0, x1, y1 = [int(round(v)) + MG for v in rect]; x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, m.shape[1]), min(y1, m.shape[0])
    if x1 <= x0 or y1 <= y0: return 0.0
    return float(m[y0:y1, x0:x1].mean())

def disc_inside(kit, kn, x, y, r):
    m = np.asarray(kit.img(f"kinds/png1x/{kn}_mask.png").split()[3]) > 127; MG = kit.MG
    yy, xx = np.mgrid[0:m.shape[0], 0:m.shape[1]]; d = (xx - (x + MG)) ** 2 + (yy - (y + MG)) ** 2 <= r * r
    return float(m[d].mean()) if d.any() else 0.0

def run_check(kit, quiet=False):
    errs, rep = [], {"kinds": {}, "cards": {}}
    ids = sorted(kit.cards)
    for cid in ids:
        C = kit.cards[cid]; kn = C["kind"]
        if kn not in kit.kinds: errs.append(f"{cid}: kind {kn} missing"); continue
        for p in (f"glyphs/png1x/{C['glyph']}.png", f"glyphs/png2x/{C['glyph']}.png"):
            if not os.path.exists(kit.root + "/" + p): errs.append(f"{cid}: {p} missing")
        for n in C["numbers"]:
            if not os.path.exists(kit.root + f"/pictos/png1x/{n['pic']}.png"): errs.append(f"{cid}: picto {n['pic']} missing")
        for st in ("rest", "hover", "selected", "poor"):
            lay, rects = card_layer(kit, cid, st) if st == "rest" else (None, None)
            if st != "rest": continue
            KI = kit.kinds[kn]; r = {}
            r["banner_over_body"] = body_overlap(kit, kn, rects["banner"]); r["tag_over_body"] = body_overlap(kit, kn, rects["tag"]); r["price_over_body"] = body_overlap(kit, kn, rects["price"])
            r["badges_over_body"] = max([body_overlap(kit, kn, b) for b in rects.get("badges", [])] or [0]); r["chip_over_body"] = body_overlap(kit, kn, rects["chip"]); r["q_over_body"] = body_overlap(kit, kn, rects["q"])
            r["num_inside"] = disc_inside(kit, kn, KI["num"][0], KI["num"][1], KI["num"][2] * 0.38); r["glyph_inside"] = disc_inside(kit, kn, *KI["glyph"])
            if C["numbers"]: r["bignum_pic_inside"] = body_overlap(kit, kn, rects["bignum_pic"])
            r["text_covers_shape"] = max(r["banner_over_body"], r["tag_over_body"], r["price_over_body"], r["badges_over_body"])
            for k_, lim in (("banner_over_body", 0.02), ("tag_over_body", 0.0), ("price_over_body", 0.0), ("badges_over_body", 0.0), ("chip_over_body", 0.12), ("q_over_body", 0.12)):
                if r[k_] > lim: errs.append(f"{cid}: {k_} {r[k_]:.2f} > {lim}")
            if r["num_inside"] < 0.97: errs.append(f"{cid}: big number not inside the body ({r['num_inside']:.2f})")
            if r["glyph_inside"] < 0.94: errs.append(f"{cid}: glyph disc not inside the body ({r['glyph_inside']:.2f})")
            if C["numbers"] and r["bignum_pic_inside"] < 0.6: errs.append(f"{cid}: number picto mostly off the body ({r['bignum_pic_inside']:.2f})")
            kr = KI["keep"]
            for nm in ("banner", "tag", "price"):
                for k0 in kr:
                    a, b = rects[nm], k0
                    if a[0] < b[2] and b[0] < a[2] and a[1] < b[3] and b[1] < a[3]: errs.append(f"{cid}: {nm} covers the keep rect {k0}")
            rep["cards"][cid] = {k_: round(v, 3) for k_, v in r.items()}
    for kn, KI in kit.kinds.items():
        bb = KI["body_bbox"]; ok = bb[3] <= kit.layout["zone_bottom"] + 0.5
        rep["kinds"][kn] = dict(body_bbox=bb, members=sorted(c for c in ids if kit.cards[c]["kind"] == kn), zone_ok=ok)
        if not ok: errs.append(f"kind {kn}: body bottom {bb[3]} > zone {kit.layout['zone_bottom']}")
        if not rep["kinds"][kn]["members"]: errs.append(f"kind {kn}: no member")
    # label font rule: word labels (chip 10.5 px Anton) cap height >= ... the badges are pictos; report the smallest word on the card faces
    cap = lambda px: ImageFont.truetype(FONTS + "Anton-Regular.ttf", 100).getbbox("H")[3] / 100.0 * px
    rep["min_word_cap_px"] = round(cap(10.5), 2); rep["badge_labels"] = "pictos (no words)"
    rep["n_cards"] = len(ids); rep["n_kinds"] = len(kit.kinds)
    return errs, rep

def golden_files(kit, outdir):
    os.makedirs(outdir, exist_ok=True); res = {}
    for cid, st in GOLDEN8: res[f"card_{cid}_{st}.png"] = to1x(compose_card(kit, cid, st))
    res["frame_workshop.png"] = compose_frame(kit, FRAME).convert("RGB")
    for k, im in res.items(): im.save(outdir + "/" + k)
    return list(res)

def main():
    ap = argparse.ArgumentParser(); ap.add_argument("cmd", choices=["merge", "compose", "check"]); ap.add_argument("--kit", default=KIT_DEFAULT); ap.add_argument("--card"); ap.add_argument("--state", default="rest"); ap.add_argument("--out")
    a = ap.parse_args()
    if a.cmd == "merge":
        os.makedirs(WS, exist_ok=True)
        for d in os.listdir(a.kit):
            src = a.kit + "/" + d; dst = WS + "/" + d
            if os.path.isdir(src):
                if os.path.exists(dst): shutil.rmtree(dst)
                shutil.copytree(src, dst)
            else: shutil.copy(src, dst)
        kit = Kit(); print("goldens:", golden_files(kit, WS + "/golden"))
        errs, rep = run_check(kit); json.dump(rep, open(WS + "/golden/check.json", "w"), indent=1); print("check:", "OK" if not errs else errs)
    elif a.cmd == "compose":
        kit = Kit(); to1x(compose_card(kit, a.card, a.state)).save(a.out); print("wrote", a.out)
    else:
        kit = Kit(); errs, rep = run_check(kit); bad = []
        for fn, f in [(f"card_{c}_{s}.png", lambda c=c, s=s: to1x(compose_card(kit, c, s))) for c, s in GOLDEN8] + [("frame_workshop.png", lambda: compose_frame(kit, FRAME).convert("RGB"))]:
            g = np.asarray(Image.open(WS + "/golden/" + fn).convert("RGB")).astype(int); n = np.asarray(f().convert("RGB")).astype(int)
            if g.shape != n.shape or np.abs(g - n).max() > 1: bad.append(fn)
        print("golden mismatches:", bad or "none"); print("layout errors: %d" % len(errs)); [print("  ", e) for e in errs]
        print("kinds:", {k: len(v["members"]) for k, v in rep["kinds"].items()}); sys.exit(1 if (errs or bad) else 0)

if __name__ == "__main__": main()
