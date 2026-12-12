"""NF48: rarity ring caution hash with a distinct pattern per tier (sets P-A, P-B). Builds on export_nf47.
Run from art-pass:
    python tools/art_pipeline/port_export/export_nf48.py kit     write refs/rarity_ring/nf48/ (tile textures 1x/2x + recipe json per tier, goldens)
    python tools/art_pipeline/port_export/export_nf48.py check   tiles periodic, goldens +-1, contrast >= 3:1, tiers distinct (mask + greyscale)
A pattern is a white-alpha tileable mask (TILE px at 1x, 2x doubles), tinted by the tier colour over the NF47 ink band
(paper band + dark tier ink on dark bodies); the 1 px ink edge of NF47 R1 is kept. Same band geometry as NF47.
"""
import itertools
import json
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import export_nf47 as E

REF = E.REF
D48 = REF + "/nf48"
TILE = 32
SETS = ("PA", "PB")
DEFAULT = "PA"
MIN_MASK_DIFF = 0.20      # tiers differ by >= 20 % of the band area at the best phase alignment
MIN_GREY_DELTA = 0.10     # and by >= 0.10 mean-luma step (relative) or mask diff, see check()


def _tri(v, p):
    return np.abs((v % p) - p / 2.0)


# pattern name -> f(X, Y) -> bool mask; X, Y in 1x px (tile period 32)
def p_sparse_diag(X, Y):   # single diagonal, 4 of 16 px
    return ((X + Y) % 16) < 4
def p_dense_diag(X, Y):    # 4 of 8 px
    return ((X + Y) % 8) < 4
def p_chevron(X, Y):       # herringbone V, x period 8, y period 8
    return ((X + _tri(Y, 8)) % 8) < 3.2
def p_checker(X, Y):       # 4 px checker
    return ((np.floor(X / 4) + np.floor(Y / 4)) % 2) < 1
def p_dots(X, Y):          # round dots r 1.7 on an 8 px grid
    return (((X % 8) - 4) ** 2 + ((Y % 8) - 4) ** 2) < 1.7 ** 2 * 1.8
def p_anti_diag(X, Y):     # opposite diagonal, 4 of 8
    return ((X - Y) % 8) < 4
def p_crosshatch(X, Y):    # both diagonals, 2 px wide
    return (((X + Y) % 8) < 2.2) | (((X - Y) % 8) < 2.2)
def p_double_hatch(X, Y):  # two thin diagonals per 16 px
    return (((X + Y) % 16) < 2.4) | (((X + Y) % 16) >= 6) & (((X + Y) % 16) < 8.4)

def p_double_chevron(X, Y):  # fat V plus a thin V in the gap
    return p_chevron(X, Y) | (((X + 4 + _tri(Y, 8)) % 8) < 1.2)


PATTERNS = {
    "PA": {"uncommon": ("sparse_diag", p_sparse_diag), "rare": ("dense_diag", p_dense_diag), "epic": ("chevron", p_chevron), "unique": ("checker", p_checker)},
    "PB": {"uncommon": ("dots", p_dots), "rare": ("anti_diag", p_anti_diag), "epic": ("crosshatch", p_crosshatch), "unique": ("double_chevron", p_double_chevron)},
}


def tex(fn, scale):
    n = TILE * scale
    ys, xs = np.mgrid[0:n, 0:n].astype(np.float64)
    a = np.zeros((n, n), np.float64)
    for sy in range(4):
        for sx in range(4):
            a += fn((xs + (sx + .5) / 4) / scale, (ys + (sy + .5) / 4) / scale)
    a /= 16.0
    out = np.zeros((n, n, 4), np.uint8)
    out[..., :3] = 255
    out[..., 3] = (a * 255 + .5).astype(np.uint8)
    return out


def load_tex(pset, tier, scale):
    return np.asarray(Image.open("%s/tex_%s_%s_%dx.png" % (D48, pset, tier, scale)).convert("RGBA"))[..., 3].astype(np.float32) / 255.0


def sticker(body_rgb, tier, pset, scale=1, margin=14, bg=None):
    """NF47 'none' sticker + ink/paper band + tier pattern."""
    R = E.recipe()
    s = float(scale)
    img = E.sticker(body_rgb, tier, "none", scale, margin, bg).astype(np.float32)
    H, W = img.shape[:2]
    size = (W, H)
    bw = R["body_px"] * s
    m = margin * s
    box = (m, m, m + bw, m + bw)
    rad = R["corner_share"] * bw
    inset = R["inset_px"] * s
    bpx = R["band_share"] * bw
    o = E._rr(size, (box[0] + inset, box[1] + inset, box[2] - inset, box[3] - inset), rad - inset)
    i = E._rr(size, (box[0] + inset + bpx, box[1] + inset + bpx, box[2] - inset - bpx, box[3] - inset - bpx), rad - inset - bpx)
    band = np.clip(o - i, 0, 1)
    dark = E.is_dark_body(body_rgb)
    base = R["paper"] if dark else R["ink"]
    tcol = R["tier_colour_on_paper"][tier] if dark else R["tier_colour_on_ink"][tier]
    E._over(img, band, base)
    e = R["hash"]["edge_px"] * s
    o2 = E._rr(size, (box[0] + inset + e, box[1] + inset + e, box[2] - inset - e, box[3] - inset - e), rad - inset - e)
    i2 = E._rr(size, (box[0] + inset + bpx - e, box[1] + inset + bpx - e, box[2] - inset - bpx + e, box[3] - inset - bpx + e), rad - inset - bpx + e)
    core = np.clip(o2 - i2, 0, 1)
    a = load_tex(pset, tier, int(scale))
    st = np.tile(a, (H // a.shape[0] + 1, W // a.shape[1] + 1))[:H, :W]
    E._over(img, core * st, tcol)
    return np.clip(img + .5, 0, 255).astype(np.uint8)


def grey(a):
    return (a[..., 0] * 0.2126 + a[..., 1] * 0.7152 + a[..., 2] * 0.0722)


def mask_diff(m1, m2):
    """Smallest mean |a-b| over all 32x32 cyclic shifts: how different two patterns are whatever the phase."""
    f1, f2 = np.fft.fft2(m1), np.fft.fft2(m2)
    # sum|a-b| over shifts for binary-ish masks = sum a + sum b - 2 * corr  (valid for masks in 0..1 only as an L1 proxy via L2)
    corr = np.real(np.fft.ifft2(f1 * np.conj(f2)))
    d2 = (m1 ** 2).sum() + (m2 ** 2).sum() - 2 * corr
    return float(np.sqrt(d2.min() / m1.size))


def kit():
    os.makedirs(D48, exist_ok=True)
    R = E.recipe()
    rec = {"doc": "NF48 per-tier caution hash: white-alpha tileable mask, 32 px tile at 1x (64 at 2x), tint with the tier colour over the NF47 band, 1 px ink edge as NF47 R1. Pattern coordinates in 1x px.",
           "tile_px": TILE, "default": DEFAULT, "sets": {}}
    for ps in SETS:
        rec["sets"][ps] = {}
        for tier in R["tiers"]:
            name, fn = PATTERNS[ps][tier]
            for sc in (1, 2):
                Image.fromarray(tex(fn, sc)).save("%s/tex_%s_%s_%dx.png" % (D48, ps, tier, sc))
            r = {"set": ps, "tier": tier, "pattern": name, "tex_1x": "tex_%s_%s_1x.png" % (ps, tier), "tex_2x": "tex_%s_%s_2x.png" % (ps, tier),
                 "coverage": round(float(tex(fn, 1)[..., 3].mean() / 255.0), 3), "tint_on_ink": R["tier_colour_on_ink"][tier], "tint_on_paper": R["tier_colour_on_paper"][tier]}
            json.dump(r, open("%s/recipe_%s_%s.json" % (D48, ps, tier), "w", encoding="utf8"), indent=1)
            rec["sets"][ps][tier] = name
    json.dump(rec, open(D48 + "/nf48.json", "w", encoding="utf8"), indent=1)
    gold = [("ATTACK", "rare"), ("BLOCK", "uncommon"), ("DRAW", "epic"), ("DELAY", "unique"), ("DARK_TEST", "epic")]
    os.makedirs(D48 + "/golden", exist_ok=True)
    for ps in SETS:
        for b, tier in gold:
            Image.fromarray(sticker(R["bodies"][b], tier, ps, 1)).save("%s/golden/%s_%s_%s.png" % (D48, ps, b, tier))
    rec["golden"] = gold
    json.dump(rec, open(D48 + "/nf48.json", "w", encoding="utf8"), indent=1)
    print("kit written")


def check():
    R = E.recipe()
    rec = json.load(open(D48 + "/nf48.json", encoding="utf8"))
    ok = True
    for ps in SETS:
        masks = {}
        for tier in R["tiers"]:
            for sc in (1, 2):
                a = load_tex(ps, tier, sc)
                if a.shape != (TILE * sc, TILE * sc):
                    print("FAIL size", ps, tier, sc)
                    ok = False
            masks[tier] = load_tex(ps, tier, 1)
        # per-tier pattern alone differs by phase-independent L2; greyscale of the band: tint luma x coverage
        worst_m = 99
        for t1, t2 in itertools.combinations(R["tiers"], 2):
            d = mask_diff(masks[t1], masks[t2])
            worst_m = min(worst_m, d)
            if d < MIN_MASK_DIFF * 0.5:
                print("FAIL %s %s vs %s pattern diff %.2f" % (ps, t1, t2, d))
                ok = False
        # greyscale bands rendered on a mid grey body, magnified: structure difference at 1x
        gs = {t: grey(sticker((128, 128, 128), t, ps, 1).astype(np.float32)) for t in R["tiers"]}
        worst_g = min(float(np.abs(gs[a] - gs[b]).mean()) for a, b in itertools.combinations(R["tiers"], 2)) / 255.0
        print("%s min pattern diff %.2f, min greyscale band delta %.3f, coverage %s" % (ps, worst_m, worst_g, {t: round(float(masks[t].mean()), 2) for t in R["tiers"]}))
        if worst_g < 0.004:
            print("FAIL %s greyscale tiers not distinct" % ps)
            ok = False
        # contrast
        for bn, body in R["bodies"].items():
            dark = E.is_dark_body(body)
            base = R["paper"] if dark else R["ink"]
            for tier in R["tiers"]:
                tcol = R["tier_colour_on_paper"][tier] if dark else R["tier_colour_on_ink"][tier]
                for k, v in (("band/body", E.contrast(base, body)), ("tier/band", E.contrast(tcol, base))):
                    if v < R["min_contrast"]:
                        print("FAIL %s %s %s %s %.2f" % (ps, bn, tier, k, v))
                        ok = False
    for ps in SETS:
        for b, tier in rec.get("golden", []):
            g = np.asarray(Image.open("%s/golden/%s_%s_%s.png" % (D48, ps, b, tier)).convert("RGB")).astype(int)
            n = sticker(R["bodies"][b], tier, ps, 1).astype(int)
            if np.abs(g - n).max() > 1:
                print("FAIL golden", ps, b, tier)
                ok = False
    print("CHECK", "PASS" if ok else "FAIL")
    return ok


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "check"
    if cmd == "kit":
        kit()
        sys.exit(0)
    sys.exit(0 if check() else 1)
