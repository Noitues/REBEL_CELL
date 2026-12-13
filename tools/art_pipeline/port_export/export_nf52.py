"""NF52: the rarity spray halo (designer 2026-12-12: "C3 for sure", "I dont think it needs to grow in size, just be a color").
Replaces the NF50 ring band in b_reward_sticker and the loot face path (see README "NF52 rarity halo"). Builds on export_nf47 (bodies) and export_nf50 (die-cut silhouettes).
Run from art-pass:
    python tools/art_pipeline/port_export/export_nf52.py kit     write refs/rarity_halo/ (halo masks + per-tier textures 1x/2x, nf52.json recipe, 32 goldens)
    python tools/art_pipeline/port_export/export_nf52.py check   goldens reproduce (+-1, composed from kit files only), one halo size (tier masks identical), tier colours distinct from
                                                                  each other, from every body and from the paper (CIELAB dE), slot cap keeps a halo inside its 112 px slot
Look: ONE halo for every tier: a speckled, wobbling ellipse K x the sticker box (reference box 148 x 108 base px), 2 drips, 8 stray dots, painted on the page behind the sticker.
The tier is the COLOUR only. Variants (3, x optional mirror) are picked by crc32(card id), never by tier. Units "base px" = px of the 148 x 108 reward sticker box at 1x.
Needs numpy, PIL, scipy (export tool only; the game draws the same recipe or uses the baked textures).
"""
import itertools
import json
import math
import os
import random
import sys
import zlib

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import export_nf47 as E
import export_nf50 as N50

REF = E.ROOT + "/docs/handoff/art_fw1/port/refs/rarity_halo"
BOX = (148.0, 108.0)
MARGIN = 64                      # base px of canvas round the box
CANVAS = (int(BOX[0] + 2 * MARGIN), int(BOX[1] + 2 * MARGIN))   # 276 x 236
K = 1.28                         # halo radius = K x half the box, every tier
ALPHA = 0.96
VARIANTS = 3
SLOT = 112.0                     # reward screen slot spacing, base px
RAMP = 16.0                      # slot cap: halo alpha falls 1 -> 0 over this many base px ending at the slot midline
TIERS = ("uncommon", "rare", "epic", "unique")
# tier colours P2 (dark genre ladder, designer 2026-12-12): blue < ochre < maroon < black; chosen clear of every sticker body hue (pink, blue, green, grey, lavender, yellow, orange-red, orange) and of the cream page; ladder light -> dark
TIER_RGB = {"uncommon": (45, 60, 150), "rare": (135, 95, 10), "epic": (140, 25, 50), "unique": (22, 20, 30)}
# P1 (teal / indigo / maroon / black), the earlier set, kept as an alternate
TIER_RGB_P1 = {"uncommon": (0, 168, 160), "rare": (45, 60, 150), "epic": (140, 25, 50), "unique": (22, 20, 30)}
TIER_NAME = {"uncommon": "dark blue", "rare": "dark ochre", "epic": "maroon", "unique": "ink black"}
# only for a dark panel (none ships today): same four hues lifted so they still read on ink (11, 11, 16)
TIER_RGB_ON_INK = {"uncommon": (30, 215, 200), "rare": (120, 130, 240), "epic": (235, 70, 100), "unique": (236, 232, 220)}
PAPERS = [(218, 210, 190), (251, 248, 242)]
GOLD = N50.GOLD
SEEDS = [5201, 5202, 5203]
WOB = [[5, 0.11, 1], [9, 0.07, 2], [14, 0.05, 3]]     # [harmonics, amplitude, phase multiplier]
DRIPS = {"count": 2, "x_share": [-0.35, 0.28], "jitter": 3.0, "top_share": 0.8, "len": [9, 15], "width": 2.4, "bulb": [2.2, 2.0, 2.6]}
DOTS = {"count": 8, "radius_share": [1.03, 1.18], "r": [0.7, 1.6]}


def lab(c):
    r = [v / 255.0 for v in c]
    r = [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in r]
    X = .4124 * r[0] + .3576 * r[1] + .1805 * r[2]
    Y = .2126 * r[0] + .7152 * r[1] + .0722 * r[2]
    Z = .0193 * r[0] + .1192 * r[1] + .9505 * r[2]
    f = lambda t: t ** (1 / 3) if t > .008856 else 7.787 * t + 16 / 116
    x, y, z = f(X / .9505), f(Y), f(Z / 1.089)
    return (116 * y - 16, 500 * (x - y), 200 * (y - z))


def de(a, b):
    return math.dist(lab(a), lab(b))


def variant_of(card_id):
    """-> (variant 0..2, mirror 0/1) from the card id only."""
    h = zlib.crc32(card_id.encode("utf8"))
    return h % VARIANTS, (h >> 8) & 1


def halo_mask(variant, s):
    """Float alpha 0..1 of the one halo, canvas CANVAS base px at s px per base px (s 1 or 2)."""
    seed = SEEDS[variant]
    rng = np.random.default_rng(seed)
    py = random.Random(seed)
    Wb, Hb = CANVAS
    W, H = Wb * s, Hb * s
    cx, cy = Wb / 2.0, Hb / 2.0
    hx, hy = BOX[0] / 2, BOX[1] / 2
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float64)
    xs, ys = (xs + .5) / s, (ys + .5) / s
    dx, dy = (xs - cx) / (hx * K), (ys - cy) / (hy * K)
    ang = np.arctan2(dy, dx)
    ph = py.uniform(0, 6)
    wob = 1 + sum(a * np.sin(ang * h + ph * m) for h, a, m in WOB)
    d = np.sqrt(dx * dx + dy * dy) / wob
    prob = np.clip((1.12 - d) / 0.3, 0, 1)
    grain = np.kron(rng.random((Hb + 2, Wb + 2)), np.ones((s, s)))[:H, :W]       # 1 base px blobs
    a = np.where(prob > 0.999, 1.0, (grain < prob).astype(np.float64))
    a = ndimage.gaussian_filter(a, 0.5 * s)
    im = Image.new("L", (W, H), 0)
    dd = ImageDraw.Draw(im)
    for i in range(DRIPS["count"]):
        fx = cx + DRIPS["x_share"][i] * hx + py.uniform(-1, 1) * DRIPS["jitter"]
        top = cy + hy * K * DRIPS["top_share"]
        ln = py.uniform(*DRIPS["len"])
        w = DRIPS["width"]
        dd.line([(fx * s, top * s), (fx * s, (top + ln) * s)], fill=255, width=max(1, int(round(w * s))))
        b = DRIPS["bulb"]
        dd.ellipse([(fx - b[0]) * s, (top + ln - b[1]) * s, (fx + b[0]) * s, (top + ln + b[2]) * s], fill=255)
    for i in range(DOTS["count"]):
        t = py.uniform(0, math.tau)
        rr = py.uniform(*DOTS["radius_share"]) * K
        # dots follow the wobbling edge: radius = share * K * ellipse, scaled by the same wobble
        wb = 1 + sum(am * math.sin(t * h + ph * m) for h, am, m in WOB)
        x, y = cx + math.cos(t) * hx * rr * wb * 0.96, cy + math.sin(t) * hy * rr * wb * 0.96
        r = py.uniform(*DOTS["r"])
        dd.ellipse([(x - r) * s, (y - r) * s, (x + r) * s, (y + r) * s], fill=255)
    a = np.maximum(a, np.asarray(im).astype(np.float64) / 255.0)
    return np.clip(a * ALPHA, 0, 1)


def tex_path(tier, v, s):
    return "%s/halo_%s_v%d_%dx.png" % (REF, tier, v, s)


def mask_path(v, s):
    return "%s/halo_mask_v%d_%dx.png" % (REF, v, s)


def load_tex(tier, v, s):
    return Image.open(tex_path(tier, v, s)).convert("RGBA")


def slot_cap(im, cx_px, px_per_base, left_edge, right_edge):
    """Multiply the alpha of a placed halo image (page px, centre cx_px in the image) so it fades to 0 at the slot midline on a side that has a neighbour.
    left_edge / right_edge = distance in page px from the centre to the midline, or None (free side)."""
    a = np.asarray(im).copy().astype(np.float64)
    xs = np.arange(a.shape[1]) + .5 - cx_px
    ramp = RAMP * px_per_base
    f = np.ones(a.shape[1])
    if right_edge is not None:
        f = np.minimum(f, np.clip((right_edge - xs) / ramp, 0, 1))
    if left_edge is not None:
        f = np.minimum(f, np.clip((xs + left_edge) / ramp, 0, 1))
    a[..., 3] *= f[None, :]
    return Image.fromarray(np.clip(a + .5, 0, 255).astype(np.uint8))


def place(page, centre, bbox, tier, card_id, px=1.0, cap=None, scale=None):
    """Composite the tier halo of `card_id` onto `page` (RGBA, modified): centred on `centre` (page px), sized by bbox (w, h page px) / BOX.
    cap = (left_edge, right_edge) page px to the slot midlines (None = free); the halo is cut with a soft ramp there (option A).
    Picks the 1x or 2x texture (scale None -> 2x when the target is larger than 1.5x) and resizes it; bbox == BOX at px 1 uses the 1x file untouched."""
    v, mir = variant_of(card_id)
    fx, fy = bbox[0] / BOX[0], bbox[1] / BOX[1]
    sc = scale or (2 if max(fx, fy) > 1.5 else 1)
    t = load_tex(tier, v, sc)
    if mir:
        t = t.transpose(Image.FLIP_LEFT_RIGHT)
    tw, th = int(round(CANVAS[0] * fx)), int(round(CANVAS[1] * fy))
    if t.size != (tw, th):
        t = t.resize((tw, th), Image.LANCZOS)
    if cap is not None:
        t = slot_cap(t, tw / 2.0, fx, cap[0], cap[1])
    page.alpha_composite(t, (int(round(centre[0] - tw / 2.0)), int(round(centre[1] - th / 2.0))))


# ---- ring-less die-cut sticker (the NF50 layers without the ring) ----
def sticker_plain(shape, body_rgb, px=1):
    k = BOX[0] / 180.0
    s = float(px * N50.SS)
    body = (BOX[0] * N50.BODY_SHARE, BOX[1] * N50.BODY_SHARE)
    cw, ch = CANVAS
    ox, oy = cw / 2.0, ch / 2.0
    size = (int(round(cw * s)), int(round(ch * s)))
    poly = N50.silhouette(shape, body)
    border = min(22 * 0.14, 12.0) * 1.7 * k
    outline = poly.buffer(border, join_style=1)
    im = Image.new("RGBA", size, (0, 0, 0, 0))
    im.alpha_composite(N50._col(N50._mask(outline, ox, oy, s, size), N50.DIE_CUT))
    im.alpha_composite(N50._col(N50._line(outline, ox, oy, s, size, 2.0), N50.KEYLINE))
    im.alpha_composite(N50._col(N50._mask(poly, ox, oy, s, size), body_rgb))
    gl = poly.intersection(N50.box(-body[0], -body[1] / 2, body[0], -body[1] / 2 + body[1] * 0.38))
    g = N50._col(N50._mask(gl, ox, oy, s, size), (255, 255, 255))
    g.putalpha(g.getchannel("A").point(lambda v: int(v * 0.22)))
    im.alpha_composite(g)
    return im.resize((int(round(cw * px)), int(round(ch * px))), Image.LANCZOS)


def golden(card_id, shape, body, tier):
    page = Image.new("RGBA", CANVAS, N50.PAPER_BG + (255,))
    place(page, (CANVAS[0] / 2.0, CANVAS[1] / 2.0), BOX, tier, card_id, 1.0, scale=1)
    page.alpha_composite(sticker_plain(shape, tuple(body), 1))
    return np.asarray(page.convert("RGB"))


def kit():
    os.makedirs(REF + "/golden", exist_ok=True)
    R = E.recipe()
    for v in range(VARIANTS):
        for s in (1, 2):
            m = halo_mask(v, s)
            a = (m * 255 + .5).astype(np.uint8)
            Image.fromarray(a).save(mask_path(v, s))
            for t in TIERS:
                out = np.zeros(m.shape + (4,), np.uint8)
                out[..., :3] = TIER_RGB[t]
                out[..., 3] = a
                Image.fromarray(out).save(tex_path(t, v, s))
    cov = float(np.mean([halo_mask(v, 1).mean() for v in range(VARIANTS)]))
    rec = {"doc": "NF52 rarity spray halo (designer 2026-12-12: C3, one size, the tier is the colour only). Page paint behind the sticker. Units 'base px' = px of the 148 x 108 reward sticker box at 1x.",
           "box": list(BOX), "canvas_base": list(CANVAS), "margin_base": MARGIN, "size_k": K,
           "size_rule": "ellipse radii = size_k x half the sticker box (w/2, h/2), centred on the sticker; the same for every tier; scale the texture by box / reference box; loot faces: box = silhouette bbox",
           "tier_rgb": {t: list(TIER_RGB[t]) for t in TIERS}, "tier_names": TIER_NAME, "tier_rgb_alt_p1": {t: list(TIER_RGB_P1[t]) for t in TIERS}, "tier_rgb_on_ink": {t: list(TIER_RGB_ON_INK[t]) for t in TIERS},
           "alpha": ALPHA, "variants": VARIANTS, "variant_rule": "variant = crc32(card id utf8) % 3; mirror x when (crc32 >> 8) & 1; never by tier",
           "seeds": SEEDS, "character": {"edge": "prob = clip((1.12 - d/wobble) / 0.3), d = radius / (size_k * half box); solid inside, speckled outer 0.3; grain = 1 base px random cells; blur 0.5 base px",
                                         "wobble": WOB, "drips": DRIPS, "dots": DOTS},
           "coverage_mean": round(cov, 4),
           "textures": {"mask": "halo_mask_v{v}_{s}x.png (L, white = paint)", "tier": "halo_{tier}_v{v}_{s}x.png (RGBA, colour = tier_rgb, alpha = mask)", "scales": [1, 2]},
           "overlap": {"choice": "A slot cap", "slot_base": SLOT, "ramp_base": RAMP,
                       "rule_A": "when a slot has a neighbour, multiply the halo alpha by clip((midline - |x|) / ramp, 0, 1) on that side, midline = half the slot spacing; the halo bleeds freely up / down and on a side without a neighbour",
                       "rule_B": "no cap, halos overlap and the higher tier paints on top (shown on the sheet, not chosen)"},
           "paper_rgb": [list(p) for p in PAPERS], "bodies": R["bodies"], "golden": [[c, sh, kd] for c, sh, kd in GOLD],
           "states": {"rest": "halo on the page behind the sticker", "peel_lift": "page paint: the halo stays put, the sticker lifts off its splat (sticker scale 1.06, up 8 px, tilt 4 deg, bigger shadow)",
                      "slam": "halo puffs: scale 1.08 over 3 frames, alpha 1 -> 0.7, back to 1 when the sticker lands",
                      "dissolve": "halo alpha fades with the sticker (x0.4 at the half-way frame), no scale change"}}
    json.dump(rec, open(REF + "/nf52.json", "w", encoding="utf8"), indent=1)
    for c, sh, kd in GOLD:
        for t in TIERS:
            Image.fromarray(golden(c, sh, R["bodies"][kd], t)).save("%s/golden/%s_%s.png" % (REF, c, t))
    print("kit written", REF)


def check():
    rec = json.load(open(REF + "/nf52.json", encoding="utf8"))
    ok = True
    # one size: every tier texture of a variant has the same alpha, and the same canvas
    for v in range(VARIANTS):
        for s in (1, 2):
            base = np.asarray(Image.open(mask_path(v, s)))
            if base.shape != (CANVAS[1] * s, CANVAS[0] * s):
                print("FAIL canvas", v, s)
                ok = False
            for t in TIERS:
                a = np.asarray(load_tex(t, v, s))
                if not np.array_equal(a[..., 3], base) or not (a[..., :3] == np.array(TIER_RGB[t])).all():
                    print("FAIL tier texture", t, v, s)
                    ok = False
    # halo reach inside the canvas (no clipping)
    for v in range(VARIANTS):
        m = np.asarray(Image.open(mask_path(v, 1)))
        edge = max(m[0].max(), m[-1].max(), m[:, 0].max(), m[:, -1].max())
        if edge > 0:
            print("FAIL halo touches the canvas edge", v)
            ok = False
    # colours
    bodies = {k: v for k, v in rec["bodies"].items() if k != "DARK_TEST"}
    tc = {t: tuple(rec["tier_rgb"][t]) for t in TIERS}
    pair = min(de(tc[a], tc[b]) for a, b in itertools.combinations(TIERS, 2))
    body_min = min(de(c, b) for c in tc.values() for b in bodies.values())
    paper_min = min(min(de(c, p) for p in PAPERS) for c in tc.values())
    print("tier colours %s" % ", ".join("%s %s" % (t, tc[t]) for t in TIERS))
    print("dE76 tier vs tier min %.0f, vs 9 bodies min %.0f, vs paper min %.0f" % (pair, body_min, paper_min))
    if pair < 25 or body_min < 25 or paper_min < 40:
        print("FAIL palette distance (need pair >= 25, body >= 25, paper >= 40)")
        ok = False
    # slot cap: a capped halo is empty past the midline
    page = Image.new("RGBA", (400, 220), (0, 0, 0, 0))
    place(page, (200, 110), BOX, "rare", "AEGIS", 1.0, cap=(SLOT / 2, SLOT / 2), scale=1)
    al = np.asarray(page)[..., 3]
    xs = np.where(al.max(0) > 0)[0]
    reach = max(200 - xs.min(), xs.max() + 1 - 200)
    print("capped halo reach %.0f px each side (slot half %.0f)" % (reach, SLOT / 2))
    if reach > SLOT / 2 + 1:
        print("FAIL cap")
        ok = False
    for c, sh, kd in rec["golden"]:
        for t in TIERS:
            g = np.asarray(Image.open("%s/golden/%s_%s.png" % (REF, c, t)).convert("RGB")).astype(int)
            n = golden(c, sh, rec["bodies"][kd], t).astype(int)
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
