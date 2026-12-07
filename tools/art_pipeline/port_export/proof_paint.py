"""PK3 item 2: rebuild the wedges of a wheel still from polygon parameters + the texture assets in refs/textures with operations a Godot canvas shader has
(texture sample, multiply, alpha mask, UV offset, analytic sector test), composite them with the generator's own vector layers for everything else, and run
parity_v2.py against the reference still.  Variants:
  world : the displacement / grain / blot noise rendered in world coordinates with the generator's exact seeds (recipe check; the edges should match the reference)
  tile  : the shipped tileable textures (refs/textures), per-wedge UV offsets  (what Godot does with its own seeds: bands apply)
  real  : the generator's own wedge_paper + wedge_paint layers rendered in Edge (noise floor of this composite)
Run from art-pass: python tools/art_pipeline/port_export/proof_paint.py [--still idle_clean] [--only layers,world,compose]
Outputs: refs/proof/<still>_<variant>.png (wheel box crop), refs/proof/proof_<still>.json (+ parity_proof.md numbers), work/ scratch."""
import argparse, json, math, os, re, sys
import xml.etree.ElementTree as ET
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates
import pk_common as pc
sys.path.insert(0, pc.FW_DIR)
import parity_v2 as pv
import export_textures as et

PORT = pc.OUT
WORK = os.path.join(PORT, "work")
VEC = os.path.join(PORT, "refs", "vector", "wheel")
REFS = os.path.join(PORT, "refs", "wheel")
TEX = os.path.join(PORT, "refs", "textures")
PROOF = os.path.join(PORT, "refs", "proof")
W, H = 1920, 1080
BOX = (530, 40, 860, 860)
NS = "http://www.w3.org/2000/svg"


def fonts_js():
    fams, load = pc.fw_fonts()
    fl = "".join("&family=" + f for f in fams)[1:]
    loads = ",".join("document.fonts.load('900 40px \"%s\"')" % f for f in load)
    return fl, loads


def render_stack(name, svg_texts, transparent):
    fl, loads = fonts_js()
    html = ("<!doctype html><meta charset=utf-8><link rel=stylesheet href=\"https://fonts.googleapis.com/css2?%s&display=swap\">"
            "<style>html,body{margin:0;background:%s}.l{position:absolute;left:0;top:0;width:1920px;height:1080px}svg{display:block}</style><body>" % (fl, "transparent" if transparent else "#000"))
    for s in svg_texts:
        html += "<div class=l>%s</div>" % s
    html += "<script>Promise.all([%s]).finally(()=>{document.title='ok'});</script>" % loads
    hp = os.path.join(WORK, "pk3_proof_%s.html" % name)
    open(hp, "w", encoding="utf-8").write(html)
    png = os.path.join(WORK, "pk3_proof_%s.png" % name)
    pc.shot(hp, png, W, H + 100, transparent=transparent, budget=30000)
    return np.asarray(Image.open(png).convert("RGBA").crop((0, 0, W, H))).astype(np.float32) / 255.0


def strip_filter(path, prefix):
    ET.register_namespace("", NS)
    tree = ET.parse(path)
    root = tree.getroot()
    def rec(el):
        for ch in list(el):
            if (ch.get("filter") or "").startswith("url(#" + prefix):
                el.remove(ch)
            else:
                rec(ch)
    rec(root)
    return ET.tostring(root, encoding="unicode")


def layers(still):
    """Edge renders of the vector layers, cached as npy (premultiplied-free RGBA 0..1)"""
    d = os.path.join(VEC, still)
    meta = json.load(open(os.path.join(d, "layers.json")))
    st = json.load(open(os.path.join(REFS, still + "_state.json")))
    roles = meta["roles_in_paint_order"]
    rd = lambda r: open(os.path.join(d, r + ".svg"), encoding="utf-8").read()
    below = [rd(r) for r in ("backdrop", "wheel_base", "wedge_under") if r in roles]
    above = [rd(r) for r in roles if r in ("drips", "wedge_ink", "wedge_inkPen", "hub", "drips_hub_clip", "wedge_st", "needles")]
    corp = [open(os.path.join(d, "wedge_paper_%02d.svg" % w["index"]), encoding="utf-8").read() for w in st["wedges"] if w["side"] != "ours"]
    ours_i = [w["index"] for w in st["wedges"] if w["side"] == "ours"]
    mist = [strip_filter(os.path.join(d, "wedge_paint_%02d.svg" % i), "wvTornP") for i in ours_i]
    ourpaper = [open(os.path.join(d, "wedge_paper_%02d.svg" % i), encoding="utf-8").read() for i in ours_i]
    ourpaint = [rd("wedge_paint")]
    out = {}
    for nm, lst, tr in (("below", below, False), ("corp", corp, True), ("mist", mist, True), ("above", above, True), ("ourpaper", ourpaper, True), ("ourpaint", ourpaint, True)):
        out[nm] = render_stack("%s_%s" % (still, nm), lst, tr)
        np.save(os.path.join(WORK, "pk3_%s_%s.npy" % (still, nm)), out[nm])
    return out


def world_noise():
    """exact-seed noise in frame coordinates (no stitch): torn / tornP displacement (RG), grain / blot masks (grey = final alpha)"""
    P = et.src_params()
    jobs = []
    DISP = "1 0 0 0 0  0 1 0 0 0  0 0 0 0 .5  0 0 0 0 1"
    for key, nm in (("torn", "torn"), ("tornP", "tornp")):
        p = P[key]
        for k in range(4):
            jobs.append(("%s%d" % (nm, k), p["freq"], p["oct"], p["seed0"] + k * p["seed_step"], DISP))
    g, b = P["grain"], P["blot"]
    jobs.append(("grain", g["freq"], g["oct"], g["seed"], et.grey_from_a(*g["matrix"].split()[18:20])))
    jobs.append(("blot", b["freq"], b["oct"], b["seed"], et.grey_from_a(*b["matrix"].split()[18:20])))
    for nm, fr, o, seed, m in jobs:
        out = os.path.join(WORK, "pk3_world_%s.npy" % nm)
        if os.path.exists(out):
            continue
        html = ('<!doctype html><meta charset=utf-8><style>html,body{margin:0;background:#000}svg{display:block}</style><body><svg width="1920" height="1080"><defs>'
                '<filter id="f" x="0" y="0" width="1920" height="1080" filterUnits="userSpaceOnUse" color-interpolation-filters="sRGB"><feTurbulence type="fractalNoise" baseFrequency="%s" numOctaves="%d" seed="%d"/>'
                '<feColorMatrix type="matrix" values="%s"/></filter></defs><rect width="1920" height="1080" filter="url(#f)"/></svg>' % (fr, o, seed, m))
        hp = os.path.join(WORK, "pk3_world_%s.html" % nm)
        open(hp, "w").write(html)
        png = os.path.join(WORK, "pk3_world_%s.png" % nm)
        pc.shot(hp, png, W, H + 100, budget=8000)
        a = np.asarray(Image.open(png).convert("RGB").crop((0, 0, W, H))).astype(np.float32) / 255.0
        np.save(out, a)


# ---------------------------------------------------------------- the shader-equivalent rebuild
def hexrgb(h):
    h = h.lstrip("#")
    if len(h) == 3:
        h = "".join(c * 2 for c in h)
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255.0


def sector_cov(X, Y, c, a_deg, half, rin, rout):
    """analytic sector coverage at (X, Y) with 1 px antialiasing: what the wedge shader evaluates from its uniforms"""
    dx, dy = X - c[0], Y - c[1]
    r = np.hypot(dx, dy)
    ang = np.degrees(np.arctan2(dy, dx))
    dl = (ang - a_deg + 180.0) % 360.0 - 180.0
    sd = np.minimum(np.minimum(r - rin, rout - r), (half - np.abs(dl)) * np.pi / 180.0 * r)
    return np.clip(sd + 0.5, 0, 1)


class Noise:
    def __init__(self, variant, still):
        self.variant = variant
        self.cache = {}
        self.P = et.src_params()

    def tex(self, name):
        if name not in self.cache:
            self.cache[name] = np.asarray(Image.open(os.path.join(TEX, name + ".png"))).astype(np.float32) / 255.0
        return self.cache[name]

    def sample(self, name_world, name_tile, X, Y, off):
        """grid sample of a noise (X, Y in frame px). world: the exact frame-space image. tile: the shipped texture, tiled, shifted by `off` (px) per wedge"""
        if self.variant == "world":
            if name_world not in self.cache:
                self.cache[name_world] = np.load(os.path.join(WORK, "pk3_world_%s.npy" % name_world))
            a = self.cache[name_world]
            xi = np.clip(np.round(X).astype(int), 0, W - 1)
            yi = np.clip(np.round(Y).astype(int), 0, H - 1)
            return a[yi, xi]
        t = self.tex(name_tile)
        S = t.shape[0]
        u = (X + off[0]) % S
        v = (Y + off[1]) % S
        u0, v0 = np.floor(u).astype(int), np.floor(v).astype(int)
        fu, fv = u - u0, v - v0
        u0, v0, u1, v1 = u0 % S, v0 % S, (u0 + 1) % S, (v0 + 1) % S
        def g(vv, uu):
            return t[vv, uu]
        if t.ndim == 3:
            fu, fv = fu[..., None], fv[..., None]
        return (g(v0, u0) * (1 - fu) * (1 - fv) + g(v0, u1) * fu * (1 - fv) + g(v1, u0) * (1 - fu) * fv + g(v1, u1) * fu * fv)


def lut_blob(lut, d, r):
    """blurred disc alpha at distance d (px) for radius r: bilinear LUT fetch (refs/textures/blob_lut.png: x = d, y = r - 8)"""
    N = lut.shape[1]
    y = np.clip(r - 8, 0, lut.shape[0] - 1)
    y0 = int(math.floor(y)); y1 = min(y0 + 1, lut.shape[0] - 1); fy = y - y0
    x = np.clip(d, 0, N - 1.001)
    x0 = np.floor(x).astype(int); fx = x - x0
    a0 = lut[y0, x0] * (1 - fx) + lut[y0, x0 + 1] * fx
    a1 = lut[y1, x0] * (1 - fx) + lut[y1, x0 + 1] * fx
    return a0 * (1 - fy) + a1 * fy


def over(dst_rgb, dst_a, src_rgb, src_a):
    """straight-alpha 'over' on premultiplied accumulators: returns new (rgb, a) with rgb not premultiplied"""
    a = src_a + dst_a * (1 - src_a)
    rgb = (src_rgb * src_a[..., None] + dst_rgb * (dst_a * (1 - src_a))[..., None]) / np.maximum(a, 1e-6)[..., None]
    return rgb, a


def rebuild_ours(rec, geo, noise, lut, grain_rgb, mist_img=None):
    """returns (paper_rgba, paint_rgba) full-frame float arrays for one ours wedge"""
    i = rec["wedge"]
    k = rec["k"]
    c = (geo["cx"], geo["cy"])
    off = (i * 137 % 512, i * 71 % 512)
    pad = 60
    sp, sc = rec["sector_paper"], rec["sector_clip"]
    x0 = int(max(0, c[0] - sp["r_out"] - pad)); x1 = int(min(W, c[0] + sp["r_out"] + pad))
    y0 = int(max(0, c[1] - sp["r_out"] - pad)); y1 = int(min(H, c[1] + sp["r_out"] + pad))
    Y, X = np.mgrid[y0:y1, x0:x1].astype(np.float32)
    # ---- paper: displaced sector, flat colour
    P = noise.P
    nt = noise.sample("torn%d" % k, "torn_disp_%d" % k, X, Y, off)
    qx = X + P["torn"]["scale"] * (nt[..., 0] - 0.5)
    qy = Y + P["torn"]["scale"] * (nt[..., 1] - 0.5)
    cov = sector_cov(qx, qy, c, rec["angle_deg"], sp["half_angle_deg"], sp["r_in"], sp["r_out"])
    paper = np.zeros((H, W, 4), np.float32)
    paper[y0:y1, x0:x1, :3] = hexrgb(rec["paper"]["fill"])
    paper[y0:y1, x0:x1, 3] = cov
    # ---- paint group G (evaluated on the grid, then warped by the paint displacement)
    pt = rec["paint"]
    base = hexrgb(pt["base"]["fill"])
    rgb = np.broadcast_to(base, X.shape + (3,)).copy()
    a = np.ones(X.shape, np.float32)
    for b in pt["blobs"]:
        al = lut_blob(lut, np.hypot(X - b["x"], Y - b["y"]), b["r"]) * b["opacity"]
        rgb, a = over(rgb, a, np.broadcast_to(hexrgb(b["fill"]), rgb.shape), al)
    bm = noise.sample("blot", "blot", X, Y, off)
    bm = bm if bm.ndim == 2 else bm[..., 0]
    rgb, a = over(rgb, a, np.ones_like(rgb), bm * pt["blot"]["opacity"])
    gm = noise.sample("grain", "grain", X, Y, (off[1], off[0]))
    gm = gm if gm.ndim == 2 else gm[..., 0]
    rgb, a = over(rgb, a, np.broadcast_to(grain_rgb, rgb.shape), gm * pt["grain"]["opacity"])
    for s in pt["specks"]:
        if abs(s["x"] - (x0 + x1) / 2) > (x1 - x0) / 2 or abs(s["y"] - (y0 + y1) / 2) > (y1 - y0) / 2:
            continue
        d = np.hypot(X - s["x"], Y - s["y"])
        cv = np.clip(s["r"] - d + 0.5, 0, 1) * s["opacity"]
        rgb, a = over(rgb, a, np.broadcast_to(hexrgb(s["fill"]), rgb.shape), cv)
        if s.get("stroke"):
            cs = np.clip(s["stroke_width"] / 2 - np.abs(d - s["r"]) + 0.5, 0, 1) * s["stroke_opacity"] * s["opacity"]
            rgb, a = over(rgb, a, np.broadcast_to(hexrgb(s["stroke"]), rgb.shape), cs)
    npd = noise.sample("tornp%d" % k, "tornp_disp_%d" % k, X, Y, off)
    qx = X + P["tornP"]["scale"] * (npd[..., 0] - 0.5)
    qy = Y + P["tornP"]["scale"] * (npd[..., 1] - 0.5)
    cl = sector_cov(qx, qy, c, rec["angle_deg"], sc["half_angle_deg"], sc["r_in"], sc["r_out"])
    co = np.stack([qy - y0, qx - x0])
    wrgb = np.stack([map_coordinates(rgb[..., ch], co, order=1, mode="nearest") for ch in range(3)], -1)
    paint = np.zeros((H, W, 4), np.float32)
    paint[y0:y1, x0:x1, :3] = wrgb
    paint[y0:y1, x0:x1, 3] = cl
    return paper, paint


def comp(dst, src):
    """over, both RGBA straight 0..1"""
    sa = src[..., 3:4]
    da = dst[..., 3:4]
    a = sa + da * (1 - sa)
    rgb = (src[..., :3] * sa + dst[..., :3] * da * (1 - sa)) / np.maximum(a, 1e-6)
    return np.concatenate([rgb, a], -1)


def grain_colour():
    """wvGrain colour = (.05, .04, .1) in linearRGB -> sRGB display values (the filter runs in linearRGB): converted here, checked against Edge in grain_check"""
    lin = np.array([.05, .04, .1], np.float32)
    return np.where(lin <= 0.0031308, 12.92 * lin, 1.055 * np.power(lin, 1 / 2.4) - 0.055)


def stats(ref, test, mask, bset):
    names = {k: v["id"] for k, v in bset["regions"].items() if k != "all"}
    st = pv.evaluate(ref, test, mask, names)
    res, ok = pv.verdict(st, bset["regions"])
    return res, ok


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--still", default="idle_clean")
    ap.add_argument("--only", default="layers,world,compose")
    a = ap.parse_args()
    still = a.still
    only = a.only.split(",")
    os.makedirs(PROOF, exist_ok=True)
    if "layers" in only:
        layers(still)
    if "world" in only:
        world_noise()
    if "compose" not in only:
        return
    L = {n: np.load(os.path.join(WORK, "pk3_%s_%s.npy" % (still, n))) for n in ("below", "corp", "mist", "above", "ourpaper", "ourpaint")}
    st = json.load(open(os.path.join(REFS, still + "_state.json")))
    rec = json.load(open(os.path.join(REFS, still + "_paint.json")))["wedges"]
    ref = np.asarray(Image.open(os.path.join(REFS, still + ".png")).convert("RGB")).astype(np.float32)
    mask = np.asarray(Image.open(os.path.join(REFS, still + "_id.png")).convert("L"))
    bands = json.load(open(os.path.join(PORT, "refs", "bands.json")))["sets"]["wheel/" + still]
    lut = np.asarray(Image.open(os.path.join(TEX, "blob_lut.png"))).astype(np.float32) / 255.0
    gr = grain_colour()
    base = np.concatenate([L["below"][..., :3], np.ones((H, W, 1), np.float32)], -1)
    out = {}
    variants = {}
    sheet = [ref[BOX[1]:BOX[1] + BOX[3], BOX[0]:BOX[0] + BOX[2]]]
    # real: the generator's own layers
    t = comp(comp(comp(comp(comp(base, L["ourpaper"]), L["corp"]), L["ourpaint"]), np.zeros((H, W, 4), np.float32)), L["above"])
    variants["real"] = t
    for var in ("world", "tile"):
        noise = Noise(var, still)
        pap = np.zeros((H, W, 4), np.float32)
        pnt = np.zeros((H, W, 4), np.float32)
        for r in rec:
            if r["side"] != "ours":
                continue
            p, q = rebuild_ours(r, st["geometry"], noise, lut, gr)
            pap = comp(pap, p)
            pnt = comp(pnt, q)
        t = comp(comp(comp(comp(base, pap), L["corp"]), pnt), L["mist"])
        t = comp(t, L["above"])
        variants[var] = t
    real_img = np.clip(np.round(variants["real"][..., :3] * 255), 0, 255).astype(np.float32)
    for var, t in variants.items():
        img = np.clip(np.round(t[..., :3] * 255), 0, 255).astype(np.float32)
        x0, y0, w, h = BOX
        Image.fromarray(img[y0:y0 + h, x0:x0 + w].astype(np.uint8)).save(os.path.join(PROOF, "%s_%s_wheelbox.png" % (still, var)))
        res, ok = stats(ref, img, mask, bands)
        out[var] = {"in_band": ok, "total": len([1 for v in res.values() if v.get("in_band") is not None]), "regions": res}
        if var != "real":
            res2, ok2 = stats(real_img, img, mask, bands)
            out[var]["vs_real_edge_render"] = {"in_band": ok2, "regions": res2, "note": "same bands, reference = the generator's own layers rendered in this Edge (removes the GPU-frame-driver raster difference)"}
        sheet.append(img[BOX[1]:BOX[1] + BOX[3], BOX[0]:BOX[0] + BOX[2]])
        print(var, "in band", ok, "of", out[var]["total"])
        for nm in ("wedge_01", "wedge_02", "wedge_04", "drips"):
            r = res[nm]
            print("  ", nm, r["blur_mean"], r["blur_p99"], r["edge_ssim"], "band", r["band"]["blur_mean"], r["band"]["blur_p99"], r["band"]["edge_ssim_min"], r["in_band"])
    json.dump(out, open(os.path.join(PROOF, "proof_%s.json" % still), "w"), indent=1)
    sh = np.concatenate(sheet, 1).astype(np.uint8)
    Image.fromarray(sh).resize((sh.shape[1] // 2, sh.shape[0] // 2), Image.LANCZOS).save(os.path.join(PROOF, "%s_sheet_ref_real_world_tile.png" % still))


if __name__ == "__main__":
    main()
