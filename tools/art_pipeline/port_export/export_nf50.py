"""NF50: the locked rarity ring (designer 2026-12-12). Builds on export_nf47 (bodies, ink, tier colours) and export_nf48 (P-A pattern functions).
Run from art-pass:
    python tools/art_pipeline/port_export/export_nf50.py kit     write refs/rarity_ring/nf50/ (tile masks 1x/2x per tier, outline tiles, recipe, goldens)
    python tools/art_pipeline/port_export/export_nf50.py check   goldens reproduce (+-1, composed from kit files only), outline carries every body (>= 3:1),
                                                                  tiers distinct as masks, tile sizes / coverage match the recipe
Look: a W1 band (1.5 x NF48's 6.48 k px) on the sticker's own inset border, no ground (body colour shows), the NF48 P-A pattern per tier in the tier colour scaled
1.5x, every shape outlined 1.0 k px black, no inner-edge line. k = sticker box width / 180 (reward box 148 -> k 0.8222). Units "base px" = px of the 180 px card.
The goldens are the sticker's die-cut layers + the ring only (no icon, name, plate, shadow); the real silhouettes are ported from DefaceDraw.silhouette.
Needs numpy, PIL, scipy, shapely (export tool only; the game bakes the same rule with Geometry2D, see README).
"""
import itertools
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter
from scipy import ndimage
from shapely.geometry import Polygon, box
from shapely.ops import unary_union

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import export_nf47 as E
import export_nf48 as N

REF = E.REF
D50 = REF + "/nf50"
SCALE = 1.5                      # pattern scale vs NF48 (tile 32 -> 48 base px)
TILE = int(N.TILE * SCALE)       # 48
BAND_MUL = 1.5                   # W1
OUTLINE_BASE = 1.0               # black outline width, base px (x k)
BOX = (148.0, 108.0)             # reward STICKER_SIZE
BODY_SHARE = 0.8
SS = 4
PAPER_BG = (218, 210, 190)
DIE_CUT = (251, 248, 242)
KEYLINE = (11, 11, 16)
SHAPES = {"burst": {"spikes": 11, "inner": 0.72}, "shield": {"shoulder": 0.45}, "bomb": {"fuse": [0.35, 0.3], "round_points": 28},
          "wriggle": {"waves": 3.0, "depth": 0.12, "points": 56, "squash_pow": 0.6}, "spin": {"round_points": 28}, "tag": {"cut": 0.3}}
# golden stickers: id, shape, body colour (deface_look kind_colors)
GOLD = [("ACIDRAIN", "burst", "ATTACK"), ("FIRESTORM", "burst", "ATTACK"), ("BULWARK", "shield", "BLOCK"), ("TIMEBOMB", "bomb", "DELAY"),
        ("TOXIN", "wriggle", "CHAIN"), ("ANCHOR", "spin", "POS"), ("AEGIS", "tag", "POWER"), ("PROBE", "tag", "DRAW")]
PATTERN_DOC = {
    "uncommon": {"kind": "single_diagonal", "angle_deg": 45, "period_x_base": 24.0, "stripe_x_base": 6.0, "doc": "NF48 sparse diag, 4 of 16 px at 1.5x; perpendicular width 4.24, period 16.97"},
    "rare": {"kind": "dense_diagonal", "angle_deg": 45, "period_x_base": 12.0, "stripe_x_base": 6.0, "doc": "NF48 dense diag, 4 of 8 px at 1.5x; perpendicular width 4.24, period 8.49"},
    "epic": {"kind": "chevron", "angle_deg": 45, "period_x_base": 12.0, "period_y_base": 12.0, "stripe_x_base": 4.8, "doc": "NF48 herringbone V, 1.5x"},
    "unique": {"kind": "checker", "cell_base": 6.0, "doc": "NF48 4 px checker at 1.5x"},
}


def tile_mask(tier, scale):
    """White-alpha tile, 48 base px at 1x (96 at 2x): the NF48 P-A function sampled at x / 1.5, 4x4 supersampled."""
    fn = N.PATTERNS["PA"][tier][1]
    n = TILE * scale
    ys, xs = np.mgrid[0:n, 0:n].astype(np.float64)
    a = np.zeros((n, n))
    for sy in range(4):
        for sx in range(4):
            a += fn((xs + (sx + .5) / 4) / scale / SCALE, (ys + (sy + .5) / 4) / scale / SCALE)
    return a / 16.0


def outline_tile(m, scale):
    """Ring of OUTLINE_BASE base px round every shape of the tile (cyclic), alpha only. For shader-only ports; the bake rule is the exact one."""
    r = OUTLINE_BASE * scale
    n = int(math.ceil(r)) + 1
    yy, xx = np.mgrid[-n:n + 1, -n:n + 1]
    foot = (xx ** 2 + yy ** 2) <= r * r + 0.25
    p = np.pad(m, n, mode="wrap")
    d = ndimage.grey_dilation(p, footprint=foot)[n:-n, n:-n]
    return np.clip(d - m, 0, 1)


def rgba(a):
    out = np.zeros(a.shape + (4,), np.uint8)
    out[..., :3] = 255
    out[..., 3] = (a * 255 + .5).astype(np.uint8)
    return out


def load_alpha(name):
    return np.asarray(Image.open(D50 + "/" + name).convert("RGBA"))[..., 3].astype(np.float64) / 255.0


# ---- compositor (kit files + recipe only) ----
def silhouette(shape, size):
    hx, hy = size[0] / 2, size[1] / 2
    if shape == "burst":
        n = SHAPES["burst"]["spikes"] * 2
        return Polygon([(math.cos(math.tau * k / n - math.pi / 2) * hx * (1.0 if k % 2 == 0 else SHAPES["burst"]["inner"]),
                         math.sin(math.tau * k / n - math.pi / 2) * hy * (1.0 if k % 2 == 0 else SHAPES["burst"]["inner"])) for k in range(n)])
    if shape == "shield":
        sh = SHAPES["shield"]["shoulder"]
        return Polygon([(-hx, -hy), (hx, -hy), (hx, -hy + size[1] * sh), (0, hy), (-hx, -hy + size[1] * sh)])
    if shape == "bomb":
        n = SHAPES["bomb"]["round_points"]
        body = Polygon([(math.cos(math.tau * k / n) * hx, math.sin(math.tau * k / n) * hy) for k in range(n)])
        rb = min(hx, hy)
        f = SHAPES["bomb"]["fuse"]
        return unary_union([body, box(hx * 0.5, -hy - rb * f[1], hx * 0.5 + rb * f[0], -hy + rb * f[1]).buffer(2.0, join_style=1)])
    if shape == "wriggle":
        w = SHAPES["wriggle"]
        pts = []
        for k in range(w["points"]):
            a = math.tau * k / w["points"]
            wob = 1.0 + w["depth"] * math.sin(a * w["waves"] * 2.0)
            vx, vy = math.cos(a), math.sin(a)
            pts.append((math.copysign(abs(vx) ** w["squash_pow"], vx) * hx * wob, math.copysign(abs(vy) ** w["squash_pow"], vy) * hy * wob))
        return Polygon(pts)
    if shape == "spin":
        n = SHAPES["spin"]["round_points"]
        return Polygon([(math.cos(math.tau * k / n) * hx, math.sin(math.tau * k / n) * hy) for k in range(n)])
    c = size[1] * SHAPES["tag"]["cut"]
    return Polygon([(-hx + c, -hy), (hx, -hy), (hx, hy), (-hx + c, hy), (-hx, 0)])


def _polys(g):
    return [g] if g.geom_type == "Polygon" else [x for x in getattr(g, "geoms", []) if x.geom_type == "Polygon"]


def _mask(g, ox, oy, s, size):
    m = Image.new("L", size, 0)
    d = ImageDraw.Draw(m)
    for p in _polys(g):
        if p.is_empty:
            continue
        d.polygon([((x + ox) * s, (y + oy) * s) for x, y in p.exterior.coords], fill=255)
        for h in p.interiors:
            d.polygon([((x + ox) * s, (y + oy) * s) for x, y in h.coords], fill=0)
    return m


def _line(g, ox, oy, s, size, w):
    m = Image.new("L", size, 0)
    d = ImageDraw.Draw(m)
    for p in _polys(g):
        d.line([((x + ox) * s, (y + oy) * s) for x, y in p.exterior.coords], fill=255, width=max(1, int(round(w * s))), joint="curve")
    return m


def _col(m, rgb):
    im = Image.new("RGBA", m.size, tuple(rgb) + (255,))
    im.putalpha(m)
    return im


def band_geom(poly, k, rec):
    inset = rec["inset_base"] * k
    return poly.buffer(-inset, join_style=1).difference(poly.buffer(-inset - rec["band_base"] * k, join_style=1))


def sample_tile(tier, size, s, k):
    """The 2x tile sampled bilinearly (wrap) on an SS canvas; canvas px per base px = s * k."""
    t = load_alpha("tex_%s_2x.png" % tier)
    W, H = size
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float64)
    u = ((xs + .5) / (s * k)) * 2.0 - .5
    v = ((ys + .5) / (s * k)) * 2.0 - .5
    return ndimage.map_coordinates(t, [v, u], order=1, mode="grid-wrap")


def sticker(shape, body_rgb, tier, rec=None, px=1):
    """Die-cut layers + ring. Layer order: die-cut white + keyline, body fill, gloss, [ring: black outline halo, tier-colour pattern]."""
    rec = rec or json.load(open(D50 + "/nf50.json", encoding="utf8"))
    k = BOX[0] / 180.0
    s = float(px * SS)
    body = (BOX[0] * BODY_SHARE, BOX[1] * BODY_SHARE)
    cw, ch = BOX[0] + 56, BOX[1] + 56
    ox, oy = cw / 2, ch / 2
    size = (int(round(cw * s)), int(round(ch * s)))
    poly = silhouette(shape, body)
    border = min(22 * 0.14, 12.0) * 1.7 * k
    outline = poly.buffer(border, join_style=1)
    im = Image.new("RGBA", size, PAPER_BG + (255,))
    im.alpha_composite(_col(_mask(outline, ox, oy, s, size), DIE_CUT))
    im.alpha_composite(_col(_line(outline, ox, oy, s, size, 2.0), KEYLINE))
    im.alpha_composite(_col(_mask(poly, ox, oy, s, size), body_rgb))
    gl = poly.intersection(box(-body[0], -body[1] / 2, body[0], -body[1] / 2 + body[1] * 0.38))
    g = _col(_mask(gl, ox, oy, s, size), (255, 255, 255))
    g.putalpha(g.getchannel("A").point(lambda v: int(v * 0.22)))
    im.alpha_composite(g)
    gb = band_geom(poly, k, rec)
    pm = np.clip(sample_tile(tier, size, s, k) * np.asarray(_mask(gb, ox, oy, s, size)) / 255.0, 0, 1)
    pmL = Image.fromarray((pm * 255 + .5).astype(np.uint8))
    r = max(1, int(round(rec["outline_base"] * k * s)))
    halo = ImageChops.multiply(pmL.point(lambda v: 255 if v > 127 else 0).filter(ImageFilter.MaxFilter(2 * r + 1)), _mask(gb.buffer(rec["outline_base"] * k), ox, oy, s, size))
    im.alpha_composite(_col(halo, tuple(rec["outline_rgb"])))
    im.alpha_composite(_col(pmL, tuple(rec["tier_rgb"][tier])))
    out = im.resize((int(round(cw * px)), int(round(ch * px))), Image.LANCZOS)
    return np.asarray(out.convert("RGB"))


def body_rgb(rec, card, kind):
    return rec["bodies"][kind]


def kit():
    os.makedirs(D50 + "/golden", exist_ok=True)
    R = E.recipe()
    rec = {"doc": "NF50 locked rarity ring (designer 2026-12-12). Units 'base px' = px of the 180 px card; multiply by k = sticker box width / 180 (reward 148 -> 0.8222). "
                  "Band on the sticker's own inset border, no ground (body colour shows), tier-colour pattern with a black outline, no inner-edge line.",
           "k_rule": "k = box.x / 180", "reward_box": list(BOX), "body_share": BODY_SHARE,
           "inset_base": R["inset_px"], "band_base": round(R["band_share"] * R["body_px"] * BAND_MUL, 3),
           "band_vs_nf48": BAND_MUL, "band_share_of_min_side_reward": round(R["band_share"] * R["body_px"] * BAND_MUL * (BOX[0] / 180.0) / (BOX[1] * BODY_SHARE), 4),
           "ground": "body", "inner_edge_line": False, "outline_base": OUTLINE_BASE, "outline_rgb": R["ink"], "tile_base": TILE, "pattern_scale_vs_nf48": SCALE,
           "tier_rgb": R["tier_colour_on_ink"], "tiers": R["tiers"], "patterns": PATTERN_DOC, "bodies": R["bodies"], "shapes": SHAPES,
           "contour_rule": ("band = silhouette.offset(-inset*k) MINUS silhouette.offset(-(inset+band)*k), round joins, silhouette = the kind's die-cut BODY polygon (not the white rim). "
                            "Spikes / points narrower than 2*(inset+band)*k close up: the band fills the tip solid. stripes = tile(tier) tiled in screen space, anchored at the sticker origin, "
                            "scaled by k, clipped to the band. outline = dilate(stripes, outline*k px) clipped to band.offset(+outline*k), painted black UNDER the stripes. "
                            "No ground, no edge line."),
           "layers": ["shadow", "side", "die_cut white + keyline", "body fill", "gloss", "ring: outline halo (black)", "ring: tier-colour stripes", "bevel", "corner tag", "icon", "name", "plate"],
           "tiles": {t: {"mask_1x": "tex_%s_1x.png" % t, "mask_2x": "tex_%s_2x.png" % t, "outline_1x": "out_%s_1x.png" % t, "outline_2x": "out_%s_2x.png" % t} for t in R["tiers"]}}
    for t in R["tiers"]:
        cov = None
        for sc in (1, 2):
            m = tile_mask(t, sc)
            Image.fromarray(rgba(m)).save("%s/tex_%s_%dx.png" % (D50, t, sc))
            Image.fromarray(rgba(outline_tile(m, sc))).convert("RGBA").save("%s/out_%s_%dx.png" % (D50, t, sc))
            cov = float(m.mean())
        rec["tiles"][t]["coverage"] = round(cov, 3)
    rec["golden"] = [[c, sh, kd] for c, sh, kd in GOLD]
    json.dump(rec, open(D50 + "/nf50.json", "w", encoding="utf8"), indent=1)
    for c, sh, kd in GOLD:
        for t in R["tiers"]:
            Image.fromarray(sticker(sh, body_rgb(rec, c, kd), t, rec)).save("%s/golden/%s_%s.png" % (D50, c, t))
    print("kit written")


def mask_diff(m1, m2):
    corr = np.real(np.fft.ifft2(np.fft.fft2(m1) * np.conj(np.fft.fft2(m2))))
    return float(np.sqrt(((m1 ** 2).sum() + (m2 ** 2).sum() - 2 * corr).min() / m1.size))


def check():
    rec = json.load(open(D50 + "/nf50.json", encoding="utf8"))
    ok = True
    ms = {}
    for t in rec["tiers"]:
        for sc in (1, 2):
            for pre in ("tex", "out"):
                a = load_alpha("%s_%s_%dx.png" % (pre, t, sc))
                if a.shape != (TILE * sc, TILE * sc):
                    print("FAIL size", pre, t, sc)
                    ok = False
        ms[t] = load_alpha("tex_%s_1x.png" % t)
        if abs(float(ms[t].mean()) - rec["tiles"][t]["coverage"]) > 0.02:
            print("FAIL coverage", t)
            ok = False
    worst = min(mask_diff(ms[a], ms[b]) for a, b in itertools.combinations(rec["tiers"], 2))
    print("tiers distinct as masks: min diff %.2f" % worst)
    if worst < 0.10:
        print("FAIL tiers not distinct")
        ok = False
    worst_c = 99
    for bn, body in rec["bodies"].items():
        if bn == "DARK_TEST":
            continue   # synthetic; no shipped body is dark (a dark body would need a paper outline, not part of the lock)
        c = E.contrast(rec["outline_rgb"], body)
        worst_c = min(worst_c, c)
        if c < 3.0:
            print("FAIL outline vs body", bn, round(c, 2))
            ok = False
    print("outline (black) vs body: min %.2f:1 over %d shipped bodies" % (worst_c, len(rec["bodies"]) - 1))
    for c, sh, kd in rec["golden"]:
        for t in rec["tiers"]:
            g = np.asarray(Image.open("%s/golden/%s_%s.png" % (D50, c, t)).convert("RGB")).astype(int)
            n = sticker(sh, body_rgb(rec, c, kd), t, rec).astype(int)
            if np.abs(g - n).max() > 1:
                print("FAIL golden", c, t)
                ok = False
    print("CHECK", "PASS" if ok else "FAIL")
    return ok


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "check"
    if cmd == "kit":
        kit()
        sys.exit(0)
    sys.exit(0 if check() else 1)
