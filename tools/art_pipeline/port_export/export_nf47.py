"""NF47: reward sticker rarity ring (caution hash / contrast band / tier marks): kit compositor + check.
Run from art-pass:
    python tools/art_pipeline/port_export/export_nf47.py kit      write refs/rarity_ring/ (hash textures, baked examples, goldens)
    python tools/art_pipeline/port_export/export_nf47.py check    textures tile, goldens recompose (+-1), contrast >= 3:1 on every body colour x tier x treatment
The compositor reads ONLY rarity_ring.json (and hash_*.png). Sticker body = rounded rect here; any silhouette works the same way:
band = body shrunk by inset_px minus body shrunk by inset_px + band, i.e. an inward offset of the die-cut shape.
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
REF = ROOT + "/docs/handoff/art_fw1/port/refs/rarity_ring"
SS = 4
_R = {}


def recipe():
    if not _R:
        _R.update(json.load(open(REF + "/rarity_ring.json", encoding="utf8")))
    return _R


def lum(c):
    def ch(v):
        v = v / 255.0
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    return 0.2126 * ch(c[0]) + 0.7152 * ch(c[1]) + 0.0722 * ch(c[2])


def contrast(a, b):
    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def is_dark_body(body):
    return lum(body) < recipe()["dark_body_luminance"]


def hash_tex(scale):
    """The tileable stripe mask (white + alpha). 16 px at 1x, 32 at 2x."""
    h = recipe()["hash"]
    n = 16 * scale
    pitch, duty = h["pitch_px"] * scale, h["duty"]
    ys, xs = np.mgrid[0:n, 0:n]
    # 4x4 sub-samples per pixel for an antialiased stripe edge
    a = np.zeros((n, n), np.float32)
    for sy in range(4):
        for sx in range(4):
            a += (((xs + (sx + .5) / 4 + ys + (sy + .5) / 4) % pitch) < duty * pitch)
    a /= 16.0
    out = np.zeros((n, n, 4), np.uint8)
    out[..., :3] = 255
    out[..., 3] = (a * 255 + .5).astype(np.uint8)
    return Image.fromarray(out)


def _rr(size, box, r, fill=255):
    """Antialiased rounded-rect mask (float 0..1) for a box in output px, drawn at SS x."""
    w, h = size
    im = Image.new("L", (w * SS, h * SS), 0)
    x0, y0, x1, y1 = [v * SS for v in box]
    if x1 > x0 and y1 > y0:
        ImageDraw.Draw(im).rounded_rectangle((x0, y0, x1 - 1, y1 - 1), radius=max(r, 0) * SS, fill=fill)
    return np.asarray(im.resize((w, h), Image.BOX), np.float32) / 255.0


def _poly(size, pts, fill=255):
    w, h = size
    im = Image.new("L", (w * SS, h * SS), 0)
    ImageDraw.Draw(im).polygon([(x * SS, y * SS) for x, y in pts], fill=fill)
    return np.asarray(im.resize((w, h), Image.BOX), np.float32) / 255.0


def _line(size, pts, width):
    w, h = size
    im = Image.new("L", (w * SS, h * SS), 0)
    d = ImageDraw.Draw(im)
    d.line([(x * SS, y * SS) for x, y in pts], fill=255, width=int(width * SS), joint="curve")
    for x, y in (pts[0], pts[-1]):
        r = width * SS / 2
        d.ellipse((x * SS - r, y * SS - r, x * SS + r, y * SS + r), fill=255)
    return np.asarray(im.resize((w, h), Image.BOX), np.float32) / 255.0


def _over(dst, mask, col):
    dst[...] = dst * (1 - mask[..., None]) + np.array(col, np.float32) * mask[..., None]


def _tile(size, scale):
    tex = Image.open("%s/hash_%dx.png" % (REF, scale)).convert("RGBA")
    a = np.asarray(tex)[..., 3].astype(np.float32) / 255.0
    w, h = size
    return np.tile(a, (h // a.shape[0] + 1, w // a.shape[1] + 1))[:h, :w]


def tier_marks(mask_size, scale, centre_x, top_y, tier):
    """Mask of the tier marks (chevrons / stars) centred on (centre_x) in a tab starting at top_y."""
    m = recipe()["marks"]
    kind, n = m[tier]
    pitch = m["pitch_px"] * scale
    cy = top_y + m["tab_h_px"] * scale * 0.5
    acc = np.zeros((mask_size[1], mask_size[0]), np.float32)
    for i in range(n):
        cx = centre_x + (i - (n - 1) / 2.0) * pitch
        if kind == "chevron":
            hw, hh = m["chevron_w_px"] * scale / 2, m["chevron_h_px"] * scale / 2
            pts = [(cx - hw, cy + hh), (cx, cy - hh), (cx + hw, cy + hh)]
            acc = np.maximum(acc, _line(mask_size, pts, m["chevron_stroke_px"] * scale))
        else:
            r = m["star_r_px"] * scale
            pts = []
            for k in range(10):
                ang = -np.pi / 2 + k * np.pi / 5
                rr = r if k % 2 == 0 else r * 0.42
                pts.append((cx + rr * np.cos(ang), cy + rr * np.sin(ang)))
            acc = np.maximum(acc, _poly(mask_size, pts))
    return acc


def sticker(body_rgb, tier, treatment, scale=1, margin=14, bg=None):
    """RGBA(+bg) float composite of one reward sticker body with its ring. treatment: today | R1 | R2 | R3 | none."""
    R = recipe()
    s = float(scale)
    bw = R["body_px"] * s
    m = margin * s
    W = H = int(round(bw + 2 * m))
    size = (W, H)
    img = np.zeros((H, W, 3), np.float32)
    img[...] = np.array(bg if bg is not None else (40, 42, 54), np.float32)
    box = (m, m, m + bw, m + bw)
    rad = R["corner_share"] * bw
    rim = R["rim_px"] * s
    # soft shadow, rim, body
    sh = _rr(size, (box[0] + 2 * s, box[1] + 3 * s, box[2] + 2 * s, box[3] + 3 * s), rad)
    sh = np.asarray(Image.fromarray((sh * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3 * s)), np.float32) / 255.0
    _over(img, sh * 0.5, (0, 0, 0))
    _over(img, _rr(size, (box[0] - rim, box[1] - rim, box[2] + rim, box[3] + rim), rad + rim), R["paper"])
    _over(img, _rr(size, box, rad), body_rgb)
    ink, paper = R["ink"], R["paper"]
    inset = R["inset_px"] * s
    if treatment == "today":
        wpx = R["today_ring_px"] * s
        outer = _rr(size, (box[0] + inset, box[1] + inset, box[2] - inset, box[3] - inset), rad - inset)
        inner = _rr(size, (box[0] + inset + wpx, box[1] + inset + wpx, box[2] - inset - wpx, box[3] - inset - wpx), rad - inset - wpx)
        _over(img, np.clip(outer - inner, 0, 1), R["today_ink"][tier])
    elif treatment in ("R1", "R2", "R3"):
        bpx = R["band_share"] * bw
        o = _rr(size, (box[0] + inset, box[1] + inset, box[2] - inset, box[3] - inset), rad - inset)
        i = _rr(size, (box[0] + inset + bpx, box[1] + inset + bpx, box[2] - inset - bpx, box[3] - inset - bpx), rad - inset - bpx)
        band = np.clip(o - i, 0, 1)
        dark = is_dark_body(body_rgb)
        base = paper if dark else ink
        tcol = R["tier_colour_on_paper"][tier] if dark else R["tier_colour_on_ink"][tier]
        _over(img, band, base)
        if treatment == "R1":
            e = R["hash"]["edge_px"] * s
            o2 = _rr(size, (box[0] + inset + e, box[1] + inset + e, box[2] - inset - e, box[3] - inset - e), rad - inset - e)
            i2 = _rr(size, (box[0] + inset + bpx - e, box[1] + inset + bpx - e, box[2] - inset - bpx + e, box[3] - inset - bpx + e), rad - inset - bpx + e)
            core = np.clip(o2 - i2, 0, 1)
            stripes = _tile(size, 2 if scale >= 2 else 1)
            _over(img, np.clip(core, 0, 1) * np.minimum(stripes, 1.0), tcol)
        else:
            lw = R["line_share"] * bpx
            c0 = inset + (bpx - lw) / 2
            o2 = _rr(size, (box[0] + c0, box[1] + c0, box[2] - c0, box[3] - c0), rad - c0)
            i2 = _rr(size, (box[0] + c0 + lw, box[1] + c0 + lw, box[2] - c0 - lw, box[3] - c0 - lw), rad - c0 - lw)
            _over(img, np.clip(o2 - i2, 0, 1), tcol)
            if treatment == "R3":
                mk = R["marks"]
                tw, th = mk["tab_w_px"] * s, mk["tab_h_px"] * s
                cx = (box[0] + box[2]) / 2
                ty = box[1] + inset
                tab = _rr(size, (cx - tw / 2, ty, cx + tw / 2, ty + th), 2.5 * s)
                _over(img, tab, base)
                _over(img, tier_marks(size, s, cx, ty, tier), tcol)
    return np.clip(img + .5, 0, 255).astype(np.uint8)


def probe_contrast(body_rgb, tier, treatment):
    """Rendered check: the band's outer pixel (left edge, mid height) against the body pixel just outside it."""
    R = recipe()
    scale = 2
    a = sticker(body_rgb, tier, treatment, scale)
    s = float(scale)
    m = 14 * s
    y = a.shape[0] // 2
    x_body = int(m + (R["inset_px"] * 0.5) * s)
    x_band = int(m + R["inset_px"] * s + R["band_share"] * R["body_px"] * s * 0.12 + 1)
    return contrast(a[y, x_band], a[y, x_body]), tuple(int(v) for v in a[y, x_band])


GOLD = REF + "/golden"


def kit():
    os.makedirs(GOLD, exist_ok=True)
    os.makedirs(REF + "/examples", exist_ok=True)
    for sc in (1, 2):
        hash_tex(sc).save("%s/hash_%dx.png" % (REF, sc))
    R = recipe()
    pink = R["bodies"]["ATTACK"]
    for t in ("R1", "R2", "R3"):
        for tier in R["tiers"]:
            for sc in (1, 2):
                Image.fromarray(sticker(pink, tier, t, sc)).save("%s/examples/%s_%s_ATTACK%s.png" % (REF, t, tier, "" if sc == 1 else "@2x"))
    for b, tier in R["golden"]:
        Image.fromarray(sticker(R["bodies"][b], tier, R["default"], 1)).save("%s/%s_%s.png" % (GOLD, b, tier))
    print("kit written")


def check():
    R = recipe()
    ok = True
    for sc in (1, 2):
        a = np.asarray(Image.open("%s/hash_%dx.png" % (REF, sc)))[..., 3].astype(int)
        # tiles: the texture's own period; wrap neighbours must continue the stripe
        if np.abs(a - np.roll(a, R["hash"]["pitch_px"] * sc, axis=0)).max() > 1 or np.abs(a - np.roll(a, R["hash"]["pitch_px"] * sc, axis=1)).max() > 1:
            print("FAIL hash texture %dx not periodic" % sc)
            ok = False
    for b, tier in R["golden"]:
        g = np.asarray(Image.open("%s/%s_%s.png" % (GOLD, b, tier)).convert("RGB")).astype(int)
        n = sticker(R["bodies"][b], tier, R["default"], 1).astype(int)
        d = np.abs(g - n).max()
        if d > 1:
            print("FAIL golden %s %s diff %d" % (b, tier, d))
            ok = False
    worst = {}
    for bn, body in R["bodies"].items():
        for tier in R["tiers"]:
            dark = is_dark_body(body)
            base = R["paper"] if dark else R["ink"]
            tcol = R["tier_colour_on_paper"][tier] if dark else R["tier_colour_on_ink"][tier]
            c_band = contrast(base, body)
            c_tier = contrast(tcol, base)
            for t in ("R1", "R2", "R3"):
                px, _ = probe_contrast(body, tier, t)
                for k, v in (("band/body", c_band), ("tier/band", c_tier), ("pixel band/body", px)):
                    worst[(t, k)] = min(worst.get((t, k), 99), v)
                    if v < R["min_contrast"]:
                        print("FAIL %s %s %s %s %.2f" % (t, bn, tier, k, v))
                        ok = False
            c_today = contrast(R["today_ink"][tier], body)
            worst[("today", "ring/body")] = min(worst.get(("today", "ring/body"), 99), c_today)
    for k in sorted(worst):
        print("min %s %s %.2f" % (k[0], k[1], worst[k]))
    # today per body, for the record
    for bn, body in R["bodies"].items():
        print("today %s: " % bn + " ".join("%s %.2f" % (t, contrast(R["today_ink"][t], body)) for t in R["tiers"]))
    print("CHECK", "PASS" if ok else "FAIL")
    return ok


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "check"
    if cmd == "kit":
        kit()
    sys.exit(0 if check() else 1) if cmd == "check" else None
