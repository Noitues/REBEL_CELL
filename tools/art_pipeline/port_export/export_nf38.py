"""NF38: workshop weapon kit, port findings (WS1). Wraps export_nf36 (kit, compositor, connected rule); everything below is patched onto export_nf34 at import.
Run from art-pass:
    python tools/art_pipeline/port_export/export_nf38.py merge [--kit D:/rc_tmp/critic/nf38/kit]   copy the baked kit to refs/workshop/, compute the can't-afford strip anchors (kinds.json "strip"), rewrite golden/
    python tools/art_pipeline/port_export/export_nf38.py strips                                    recompute the strip anchors in refs/workshop/kinds.json only (no kit copy)
    python tools/art_pipeline/port_export/export_nf38.py compose --card ID [--state rest|hover|selected|poor] --out f.png
    python tools/art_pipeline/port_export/export_nf38.py check     goldens recomposed (+-1), NF36 layout + connected rules, NF38 rules (centred text, opaque diagram, strip clear, every weapon id has a card)
Fixes: (1) stext centres the INK of the text horizontally and the CAP HEIGHT vertically on the anchor (it drew ~0.31 em low and clipped the foot);
(2) every translucent diagram colour is composited properly and the tag stays 100 % opaque (PIL wrote the alpha straight into the paper); (3) the can't-afford strip has its own anchor
per kind (kinds.json kinds.<K>.strip = [x, y, angle_deg], card px, centre), clear of banner, number, glyph and the number picto on every member card.
Baked by fw1 tools/art_pipeline/workshop/nf38_bake.py (adds POD and STRIKE kinds, cards orbit and pod)."""
import json, os, sys, math, argparse
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageChops
import export_nf36 as X36
import export_nf34 as E

E.KIT_DEFAULT = "D:/rc_tmp/critic/nf38/kit"
E.GOLDEN8 = list(E.GOLDEN8) + [("orbit", "rest"), ("pod", "rest")]
PAPER_RGB = (241, 234, 210)
STRIP_H = 22
STRIP_FONT = 14
STRIP_ANGLES = (-6, 0, 6, -10, 10)
STRIP_PAD = 2            # px clearance to the hard rects
CONTENT_IDS = r"D:/rc_tmp/critic/nf38/content_ids.json"     # optional: the weapon ids of the port content (written by nf38_bake)

# ------------------------------------------------------------------ item 1: centred text
def _cap_ref(f):
    """(top, bottom) of the cap height 'H' in the font, anchor lt"""
    b = f.getbbox("H", anchor="lt"); return b[1], b[3]

def text_half_extent(t, f, rim, ink):
    """half width / half cap height (card px) of the stext ink around its anchor"""
    bb = ImageDraw.Draw(Image.new("L", (1, 1))).textbbox((0, 0), t, font=f, anchor="lt")
    ct, cb = _cap_ref(f)
    return ((bb[2] - bb[0]) / E.S) / 2 + rim + ink, ((cb - ct) / E.S) / 2 + rim + ink

def stext(lay, MG, x, y, t, f, fill, ang=0, rim=2.6, ink=1.4, rimcol=None):
    """rim + ink outline + fill text, rotated by ang about the anchor; (x, y) card px = middle of the text width, middle of the cap height"""
    S = E.S; pad = int((rim + ink + 3) * S); d0 = ImageDraw.Draw(Image.new("L", (1, 1)))
    bb = d0.textbbox((0, 0), t, font=f, anchor="lt", stroke_width=int((rim + ink) * S)); ct, cb = _cap_ref(f); ref = (ct + cb) / 2.0
    up = max(ref - bb[1], 0) + pad; dn = max(bb[3] - ref, 0) + pad; half = max(up, dn)
    w = bb[2] - bb[0] + 2 * pad; h = int(math.ceil(2 * half))
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im); rc = rimcol or E.PAPER
    pos = (pad - bb[0], half - ref)      # stroked ink starts at pad; the cap middle sits at the layer middle
    d.text(pos, t, font=f, fill=rc, anchor="lt", stroke_width=int((rim + ink) * S), stroke_fill=rc)
    d.text(pos, t, font=f, fill=E.INK, anchor="lt", stroke_width=int(ink * S), stroke_fill=E.INK); d.text(pos, t, font=f, fill=fill, anchor="lt")
    if ang: im = im.rotate(ang, resample=Image.BICUBIC, expand=True)
    lay.alpha_composite(im, (int(round((MG + x) * S - im.width / 2)), int(round((MG + y) * S - im.height / 2))))
    return im.size

# ------------------------------------------------------------------ item 2: opaque diagram
class OverCv(E.Cv):
    """Cv whose every draw call is composited (alpha_composite) instead of PIL writing RGBA straight into the image"""
    def _wrap(s, fn, *a, **k):
        ov = Image.new("RGBA", s.img.size, (0, 0, 0, 0)); keep = s.d; s.d = ImageDraw.Draw(ov, "RGBA")
        try: fn(*a, **k)
        finally: s.d = keep
        s.img.alpha_composite(ov)
    def rect(s, *a, **k): s._wrap(E.Cv.rect, s, *a, **k)
    def ell(s, *a, **k): s._wrap(E.Cv.ell, s, *a, **k)
    def line(s, *a, **k): s._wrap(E.Cv.line, s, *a, **k)
    def poly(s, *a, **k): s._wrap(E.Cv.poly, s, *a, **k)
    def text(s, *a, **k): s._wrap(E.Cv.text, s, *a, **k)

_diagram = E.diagram
def diagram(kit, c, spec, fam, gc):
    return _diagram(kit, OverCv(c.img, c.ox, c.oy), spec, fam, gc)

# ------------------------------------------------------------------ item 3: strip anchor per kind
_CUR = {"kit": None, "cid": None}

def strip_width(price):
    ff = E.font("anton", STRIP_FONT); return int(ff.getlength("NEED %d CREDITS" % price) / E.S + 18)

def strip_poly(x, y, ang, w):
    """corners (card px) of the strip w x STRIP_H centred (x, y), rotated ang degrees counter-clockwise (the way paste_rot rotates)"""
    a = math.radians(ang); c, s = math.cos(a), math.sin(a); pts = []
    for dx, dy in ((-w / 2, -STRIP_H / 2), (w / 2, -STRIP_H / 2), (w / 2, STRIP_H / 2), (-w / 2, STRIP_H / 2)): pts.append((x + dx * c + dy * s, y - dx * s + dy * c))
    return pts

def _poly_mask(pts, MG, shape):
    m = Image.new("L", (shape[1], shape[0]), 0); ImageDraw.Draw(m).polygon([(MG + px, MG + py) for px, py in pts], fill=255); return np.asarray(m) > 127

def _rect_mask(r, MG, shape, pad=0):
    m = np.zeros(shape, bool); x0, y0, x1, y1 = [int(math.floor(r[0] - pad)) + MG, int(math.floor(r[1] - pad)) + MG, int(math.ceil(r[2] + pad)) + MG, int(math.ceil(r[3] + pad)) + MG]
    m[max(y0, 0):max(y1, 0), max(x0, 0):max(x1, 0)] = True; return m

def _disc_mask(cx, cy, r, MG, shape, pad=0):
    yy, xx = np.mgrid[0:shape[0], 0:shape[1]]; return (xx - (cx + MG)) ** 2 + (yy - (cy + MG)) ** 2 <= (r + pad) ** 2

def card_rects(kit, cid):
    """the elements the strip must clear on one card, in card px: hard = banner, number text, glyph disc, number picto; soft = chip, ? disc"""
    C = kit.cards[cid]; KI = kit.kinds[C["kind"]]; _, rects = E.card_layer(kit, cid, "rest"); hard, soft = [], []
    nx, ny, ns = KI["num"]
    if C["numbers"]:
        hw, hh = text_half_extent(str(C["numbers"][0]["v"]), E.font("anton", ns), 2.2, 2.0); hard.append(("rect", (nx - hw, ny - hh, nx + hw, ny + hh)))
    hard.append(("rect", rects["banner"]))
    gx, gy, gr = KI["glyph"]; hard.append(("disc", (gx, gy, gr + 2.2 + 1.2)))
    if "bignum_pic" in rects: hard.append(("rect", rects["bignum_pic"]))
    soft.append(("rect", rects["chip"])); soft.append(("rect", rects["q"]))
    return hard, soft

def _masks(items, MG, shape, pad=0):
    m = np.zeros(shape, bool)
    for k, v in items: m |= _rect_mask(v, MG, shape, pad) if k == "rect" else _disc_mask(*v, MG, shape, pad)
    return m

def solve_strip(kit, kn):
    """-> [x, y, ang] centre + angle of the strip for kind kn: clear of every hard rect on every member card; least overlap with chip / ? disc, closest to the card middle"""
    MG = kit.MG; shape = ((228 + 2 * MG), (178 + 2 * MG)); members = sorted(c for c in kit.cards if kit.cards[c]["kind"] == kn)
    hard = np.zeros(shape, bool); soft = np.zeros(shape, bool); w = 0
    for cid in members:
        h, s_ = card_rects(kit, cid); hard |= _masks(h, MG, shape, STRIP_PAD); soft |= _masks(s_, MG, shape); w = max(w, strip_width(kit.cards[cid]["price"]))
    body = np.asarray(kit.img(f"kinds/png1x/{kn}_mask.png").split()[3]) > 127
    best = None
    for ang in STRIP_ANGLES:
        for y in range(8, 135, 1):
            for x in range(int(w / 2) + 2, 178 - int(w / 2) - 1, 2):
                m = _poly_mask(strip_poly(x, y, ang, w), MG, shape)
                if (m & hard).any(): continue
                score = 6.0 * (m & soft).sum() + 0.03 * math.hypot(x - 89, y - 100) + 0.002 * abs(ang) - 0.002 * (m & body).sum() * 0
                if best is None or score < best[0]: best = (score, [x, y, ang])
    return best[1] if best else None

def solve_all(kit):
    return {kn: solve_strip(kit, kn) for kn in kit.kinds}

_paste = E.paste_rot
def paste_rot(lay, im, MG, x, y, ang, shadow=True):
    """the can't-afford strip is the one call (89, 130, -6): move it to its kind's anchor"""
    if (x, y, ang) == (89, 130, -6) and _CUR["kit"] is not None:
        st = _CUR["kit"].kinds[_CUR["kit"].cards[_CUR["cid"]]["kind"]].get("strip")
        if st: x, y, ang = st
    return _paste(lay, im, MG, x, y, ang, shadow)

_card_layer = E.card_layer
def card_layer(kit, cid, state="rest", frame_info=None):
    _CUR["kit"], _CUR["cid"] = kit, cid
    try: return _card_layer(kit, cid, state, frame_info)
    finally: _CUR["kit"] = None

E.stext = stext; E.diagram = diagram; E.paste_rot = paste_rot; E.card_layer = card_layer
E.compose_card = lambda kit, cid, state="rest": card_layer(kit, cid, state)[0]

# ------------------------------------------------------------------ merge / strips
def write_strips(kit_root=None):
    kit = E.Kit(kit_root); res = solve_all(kit); j = json.load(open(kit.root + "/kinds.json"))
    for kn, v in res.items(): j["kinds"][kn]["strip"] = v
    j["strip_note"] = ("NF38: kinds.<K>.strip = [x, y, angle_deg]: centre (card px) and rotation (counter-clockwise, as the golden) of the can't-afford hazard strip, one anchor per kind, clear of the banner, "
                       "the big number, the glyph disc and the number picto of every card of that kind; the strip is the hazard tile, 'NEED n CREDITS' Anton 14 ink, height 22, width = text + 18")
    json.dump(j, open(kit.root + "/kinds.json", "w"), indent=1); return res

def merge(kitdir):
    import shutil
    os.makedirs(E.WS, exist_ok=True)
    for d in os.listdir(kitdir):
        src = kitdir + "/" + d; dst = E.WS + "/" + d
        if os.path.isdir(src):
            if os.path.exists(dst): shutil.rmtree(dst)
            shutil.copytree(src, dst)
        else: shutil.copy(src, dst)
    res = write_strips(); print("strips:", res)
    kit = E.Kit(); print("goldens:", E.golden_files(kit, E.WS + "/golden"))
    errs, rep = X36.run_check(kit); json.dump(rep, open(E.WS + "/golden/check.json", "w"), indent=1); print("check:", "OK" if not errs else errs)

# ------------------------------------------------------------------ check
def nf38_errors(kit):
    errs = []; MG = kit.MG; shape = ((228 + 2 * MG), (178 + 2 * MG))
    for cid in sorted(kit.cards):
        C = kit.cards[cid]; KI = kit.kinds[C["kind"]]
        # (1) text centred: the cap-middle of the number sits on its anchor (+- 1.5 px), nothing clipped (the glyph foot is inside the layer)
        if C["numbers"]:
            lay = Image.new("RGBA", ((178 + 2 * MG) * E.S, (228 + 2 * MG) * E.S), (0, 0, 0, 0)); nx, ny, ns = KI["num"]
            E.stext(lay, MG, nx, ny, str(C["numbers"][0]["v"]), E.font("anton", ns), E.WHITE, 0, 2.2, 2.0)
            a = np.asarray(lay)[..., 3] > 0; ys = np.nonzero(a.any(1))[0]; xs = np.nonzero(a.any(0))[0]
            cy = (ys.min() + ys.max() + 1) / 2 / E.S - MG; cx = (xs.min() + xs.max() + 1) / 2 / E.S - MG
            if abs(cy - ny) > 1.5 or abs(cx - nx) > 1.5: errs.append(f"{cid}: number ink centre ({cx:.1f}, {cy:.1f}) is not on its anchor ({nx}, {ny})")
        # (3) strip clear of banner, number, glyph, number picto
        st = KI.get("strip")
        if not st: errs.append(f"{cid}: kind {C['kind']} has no strip anchor"); continue
        hard, _ = card_rects(kit, cid); w = strip_width(C["price"]); m = _poly_mask(strip_poly(*st[:2], st[2], w), MG, shape)
        names = (["number"] if C["numbers"] else []) + ["banner", "glyph"] + (["bignum_pic"] if C["numbers"] else [])
        for nm, (k, v) in zip(names, hard):
            hm = _rect_mask(v, MG, shape) if k == "rect" else _disc_mask(*v, MG, shape)
            if (m & hm).any(): errs.append(f"{cid}: can't-afford strip overlaps the {nm}")
        x0, y0, x1, y1 = np.nonzero(m)[1].min() - MG, np.nonzero(m)[0].min() - MG, np.nonzero(m)[1].max() - MG, np.nonzero(m)[0].max() - MG
        if x0 < -1 or x1 > 179 or y1 > 142: errs.append(f"{cid}: strip leaves the body zone ({x0}, {y0}, {x1}, {y1})")
        # (2) diagram tag opaque
        lay, rects = E.card_layer(kit, cid, "rest"); tx0, ty0, tx1, ty1 = [int(round(v)) for v in rects["tag"]]
        paper = kit.img("tag/png2x/paper.png").copy(); E.diagram(kit, E.Cv(paper, 0, 0), C["diagram"], C["family"], kit.layout["cell"])
        if np.asarray(paper)[..., 3].min() < 255: errs.append(f"{cid}: diagram tag has translucent pixels")
    # every weapon id of the port content has a card
    if os.path.exists(CONTENT_IDS):
        miss = sorted(set(json.load(open(CONTENT_IDS))) - set(kit.cards))
        if miss: errs.append(f"weapon ids without a card: {miss}")
    return errs

def check():
    kit = E.Kit(); errs, rep = X36.run_check(kit); e2 = nf38_errors(kit); bad = []
    for fn, f in [(f"card_{c}_{s}.png", lambda c=c, s=s: E.to1x(E.compose_card(kit, c, s))) for c, s in E.GOLDEN8] + [("frame_workshop.png", lambda: E.compose_frame(kit, E.FRAME).convert("RGB"))]:
        g = np.asarray(Image.open(E.WS + "/golden/" + fn).convert("RGB")).astype(int); n = np.asarray(f().convert("RGB")).astype(int)
        if g.shape != n.shape or np.abs(g - n).max() > 1: bad.append(fn)
    errs = errs + e2
    print("golden mismatches:", bad or "none"); print("layout errors: %d" % len(errs)); [print("  ", e) for e in errs]
    print("cards: %d, kinds: %d" % (len(kit.cards), len(kit.kinds))); print("NF38 CHECK", "OK" if not (errs or bad) else "FAIL")
    sys.exit(1 if (errs or bad) else 0)

if __name__ == "__main__":
    ap = argparse.ArgumentParser(); ap.add_argument("cmd", choices=["merge", "strips", "compose", "check"]); ap.add_argument("--kit", default=E.KIT_DEFAULT); ap.add_argument("--card"); ap.add_argument("--state", default="rest"); ap.add_argument("--out")
    a = ap.parse_args()
    if a.cmd == "merge": merge(a.kit)
    elif a.cmd == "strips": print(write_strips())
    elif a.cmd == "compose": E.to1x(E.compose_card(E.Kit(), a.card, a.state)).save(a.out); print("wrote", a.out)
    else: check()
