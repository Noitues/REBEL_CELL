"""NF5 end stamp (VICTORY / DEFEAT): kit layers + motion recipe + storyboard + animated preview.
Run: python tools/art_pipeline/port_export/export_endstamp.py [kit|preview]   (kit = layers + end_stamp_motion.json, preview = sheet.png + GIFs)
The word is drawn by headless Edge from wv1 tools/art_pipeline/wheel/endstamp_mask.html (Big Shoulders Stencil Display 900, the wheel stencil face), traced to vector
(marching squares, simplified 0.15 unit). Paint look = PAINT_RECIPE.md section 4 tiles (spray_patch / rough, grain). Nothing here needs godot.
Units: 1 unit = 1 frame px of the 1920x1080 wheel capture; wheel centre (960,468), R1 372. Layer canvases are centred on the stamp centre."""
import json, math, os, sys
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage as ndi
import contourpy
from shapely.geometry import Polygon
import pk_common as pc

PORT = pc.OUT
TEX = os.path.join(PORT, "refs", "textures")
OUTD = os.path.join(PORT, "refs", "end_stamp")
MOTION = os.path.join(PORT, "end_stamp_motion.json")
MASKHTML = os.path.join(pc.WV_DIR, "endstamp_mask.html").replace("\\", "/")
WORK = os.path.join(PORT, "work")
CRIT = "D:/rc_tmp/critic/nf5"
WHEEL_C, R1 = (960, 468), 372
WIDTH_R = 2.5                      # VICTORY spans 2.5 R1 (930 units); DEFEAT uses the same font size
STAMP_W = WIDTH_R * R1
ANGLE = -7.0                       # degrees, screen-space (negative = counter-clockwise), whole stamp incl. sheet
MARGIN = 44                        # sheet margin around the glyph box
PAD = 14                           # extra canvas around the sheet (shadow, flap overshoot)
TR = 4                             # trace resolution px / unit
WORDS = {
    "VICTORY": dict(side="ours", paints=["#ff7a1a", "#ffb21f", "#ffd21f"], src="WV.you #ffb21f + ATTACK hues #ff7a1a / #ffd21f (port_params.json wheel colours)"),
    "DEFEAT": dict(side="corp", paints=["#3a6bff", "#2fd6ff", "#bff3ff"], src="WV.corp #2fd6ff + DEFEND hues #3a6bff / plate text #bff3ff (alt: WV.bad #ff2a4a)"),
}
SHEET, SHEET_EDGE = "#cfc2a2", "#8d7f61"    # wv3.js drawTake3 stencil sheet
LAYERS = ["sheet", "overspray", "paint_1", "paint_2", "paint_3", "word"]


def hexrgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float)


# ------------------------------------------------------------------ mask + trace
def render_mask(word):
    png = os.path.join(WORK, "nf5_mask_%s.png" % word)
    os.makedirs(WORK, exist_ok=True)
    pc.edge(["--screenshot=" + png, "--window-size=4000,1600", "--force-device-scale-factor=1"], MASKHTML + "?w=" + word, 12000)
    return np.asarray(Image.open(png).convert("L"), float) / 255.0


def load_masks():
    M = {w: render_mask(w) for w in WORDS}
    bx = {}
    for w, m in M.items():
        ys, xs = np.where(m > 0.5)
        bx[w] = (xs.min(), xs.max() + 1, ys.min(), ys.max() + 1)
    y0 = min(b[2] for b in bx.values()); y1 = max(b[3] for b in bx.values())
    s = STAMP_W / (bx["VICTORY"][1] - bx["VICTORY"][0])      # units per source px
    out = {}
    for w, m in M.items():
        x0, x1 = bx[w][0], bx[w][1]
        out[w] = dict(m=m[y0 - 4:y1 + 4, x0 - 4:x1 + 4], wu=(x1 - x0) * s, hu=(y1 - y0) * s, s=s, pad=4 * s)
    return out


def hires(g, ppu):
    """glyph mask resampled to ppu px per unit; returns array, size in units incl. the 4 px source pad"""
    m = g["m"]; f = g["s"] * ppu
    im = Image.fromarray((m * 255).astype(np.uint8)).resize((max(1, round(m.shape[1] * f)), max(1, round(m.shape[0] * f))), Image.LANCZOS)
    return np.asarray(im, float) / 255.0


def trace(g):
    a = ndi.gaussian_filter(hires(g, TR), 0.7)
    h, w = a.shape
    cg = contourpy.contour_generator(z=a, line_type=contourpy.LineType.Separate)
    rings = []
    for ln in cg.lines(0.5):
        pts = np.column_stack([(ln[:, 0] + 0.5) / TR - w / TR / 2, (ln[:, 1] + 0.5) / TR - h / TR / 2])
        if len(pts) > 8:
            rings.append(pts)
    geom = None
    for r in rings:
        p = Polygon(r).buffer(0)
        geom = p if geom is None else geom.symmetric_difference(p)
    return geom.simplify(0.15), a


def geom_path(geom, dx=0.0, dy=0.0):
    polys = list(geom.geoms) if geom.geom_type == "MultiPolygon" else [geom]
    d = []
    for p in polys:
        for ring in [p.exterior] + list(p.interiors):
            c = list(ring.coords)[:-1]
            d.append("M" + " L".join("%.2f,%.2f" % (x + dx, y + dy) for x, y in c) + "Z")
    return "".join(d)


# ------------------------------------------------------------------ canvas helpers
def canvas_units(gs):
    hu = max(g["hu"] for g in gs.values()); wu = max(g["wu"] for g in gs.values())
    cw = int(math.ceil((wu + 2 * (MARGIN + PAD)) / 8) * 8)
    ch = int(math.ceil((hu + 2 * (MARGIN + PAD)) / 8) * 8)
    return cw, ch


def paste_mask(g, ppu, cw, ch):
    """glyph alpha on the layer canvas at ppu px/unit, glyph centred"""
    a = hires(g, ppu)
    c = np.zeros((int(ch * ppu), int(cw * ppu)))
    y0 = (c.shape[0] - a.shape[0]) // 2; x0 = (c.shape[1] - a.shape[1]) // 2
    c[y0:y0 + a.shape[0], x0:x0 + a.shape[1]] = a
    return c


def tile(name, ppu, shape, off):
    f = os.path.join(TEX, name + ("@2x" if ppu == 2 else "") + ".png")
    t = np.asarray(Image.open(f).convert("L"), float) / 255.0
    t = np.roll(t, (int(off[1] * ppu), int(off[0] * ppu)), (0, 1))
    return np.tile(t, (shape[0] // t.shape[0] + 1, shape[1] // t.shape[1] + 1))[:shape[0], :shape[1]]


def tile_rg(name, ppu, shape, off):
    f = os.path.join(TEX, name + ("@2x" if ppu == 2 else "") + ".png")
    t = np.asarray(Image.open(f).convert("RGB"), float) / 255.0
    t = np.roll(t, (int(off[1] * ppu), int(off[0] * ppu)), (0, 1))
    return np.tile(t, (shape[0] // t.shape[0] + 1, shape[1] // t.shape[1] + 1, 1))[:shape[0], :shape[1]]


def displace(a, rg, scale_px):
    h, w = a.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    return ndi.map_coordinates(a, [yy + scale_px * (rg[..., 1] - .5), xx + scale_px * (rg[..., 0] - .5)], order=1, mode="constant")


def shift(a, dx, dy):
    return ndi.shift(a, (dy, dx), order=1, mode="constant")


def sheet_geom(cw, ch, hu, wu):
    hw, hh = wu / 2 + MARGIN, hu / 2 + MARGIN
    j = [(-3, 2), (4, -3), (-2, -4), (3, 3)]           # cut-paper corner jitter
    return [(-hw + j[0][0], -hh + j[0][1]), (hw + j[1][0], -hh + j[1][1]), (hw + j[2][0], hh + j[2][1]), (-hw + j[3][0], hh + j[3][1])]


def poly_mask(pts, ppu, cw, ch):
    im = Image.new("L", (int(cw * ppu), int(ch * ppu)), 0)
    ImageDraw.Draw(im).polygon([((x + cw / 2) * ppu, (y + ch / 2) * ppu) for x, y in pts], fill=255)
    return np.asarray(im, float) / 255.0


def rgba(rgb, a):
    out = np.zeros(a.shape + (4,), np.uint8)
    out[..., :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    out[..., 3] = np.clip(a * 255 + .5, 0, 255).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


# ------------------------------------------------------------------ bake one word
INSET = {"paint_1": (0, 0.0, 0.0), "paint_2": (3.0, 2.0, -2.0), "paint_3": (9.0, -2.5, 2.5)}   # erosion units, shift dx, dy


def bake_word(word, g, cw, ch, geom):
    cfg = WORDS[word]
    d = os.path.join(OUTD, word); os.makedirs(d, exist_ok=True)
    vb = "%g %g %d %d" % (-cw / 2, -ch / 2, cw, ch)
    sheet = sheet_geom(cw, ch, g["hu"], g["wu"])
    rect_d = "M" + " L".join("%.2f,%.2f" % p for p in sheet) + "Z"
    gp = geom_path(geom)
    c = cfg["paints"]
    rng = np.random.RandomState(abs(hash_word(word)) % 2 ** 31)

    def svg(body, defs=""):
        return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="%s" width="%d" height="%d">%s%s</svg>\n' % (vb, cw, ch, ("<defs>" + defs + "</defs>") if defs else "", body)
    files = {}
    files["sheet"] = svg('<path d="%s%s" fill-rule="evenodd" fill="%s" stroke="%s" stroke-width="2" stroke-linejoin="round"/>' % (rect_d, gp, SHEET, SHEET_EDGE))
    # vector overspray: three halo strokes + specks around the cut edges, on the sheet only (not inside the glyph, not past the sheet)
    a4 = ndi.gaussian_filter(hires(g, TR), 0.7) > .5
    dist = ndi.distance_transform_edt(~a4) / TR                       # units outside the glyph
    h4, w4 = a4.shape
    pts = []
    ys, xs = np.where((dist > .3) & (dist < 18))
    pick = rng.rand(len(ys)) < np.exp(-dist[ys, xs] / 5.5) * 0.0045
    for y, x in zip(ys[pick], xs[pick]):
        pts.append(((x + .5) / TR - w4 / TR / 2, (y + .5) / TR - h4 / TR / 2, .45 + rng.rand() ** 2 * 1.5, .5 + rng.rand() * .45))
    spk = "".join('<circle cx="%.1f" cy="%.1f" r="%.2f" opacity="%.2f"/>' % p for p in pts)
    halo = "".join('<path d="%s" fill="none" stroke="%s" stroke-width="%g" stroke-linejoin="round" opacity="%g"/>' % (gp, c[1], w_, o) for w_, o in ((24, .10), (13, .14), (6, .2)))
    cp = '<clipPath id="sh"><path d="%s" clip-rule="evenodd"/></clipPath>' % rect_d
    files["overspray"] = svg('<g clip-path="url(#sh)">%s<g fill="%s">%s</g></g>' % (halo, c[1], spk), cp)
    pk = {}
    for k, (er, dx, dy) in INSET.items():
        gk = geom.buffer(-er) if er else geom
        pk[k] = geom_path(gk, dx, dy)
        i = int(k[-1]) - 1
        files[k] = svg('<path d="%s" fill-rule="evenodd" fill="%s"/>' % (pk[k], c[i]))
    files["word"] = svg("".join('<path d="%s" fill-rule="evenodd" fill="%s"/>' % (pk["paint_%d" % (i + 1)], c[i]) for i in range(3)))
    for k, s in files.items():
        open(os.path.join(d, k + ".svg"), "w", encoding="utf-8").write(s)
    # PNG bake 1x / 2x
    for ppu, suf in ((1, ""), (2, "@2x")):
        A = paste_mask(g, ppu, cw, ch)
        shp = (A.shape[0], A.shape[1])
        off = (int(rng.rand() * 512), int(rng.rand() * 512))
        patch = tile("spray_patch_%d" % (abs(hash_word(word)) % 3), ppu, shp, off)
        rough = tile_rg("spray_rough_%d" % (abs(hash_word(word)) % 3), ppu, shp, (off[1], off[0]))
        grain = tile("grain", ppu, shp, (off[1] // 2, off[0] // 2))
        ink = hexrgb("#3f3859")
        dist_in = ndi.distance_transform_edt(A > .5) / ppu
        layers = {}
        for k, (er, dx, dy) in INSET.items():
            ak = (dist_in > er).astype(float) if er else (A > .5).astype(float)
            ak = shift(ndi.gaussian_filter(ak, .5 * ppu), dx * ppu, dy * ppu)
            ak = ndi.gaussian_filter(displace(ak, rough, 1.8 * ppu), .45 * ppu)
            cov = {"paint_1": .88 + .12 * patch, "paint_2": .35 + .65 * patch, "paint_3": .12 + .9 * np.clip(patch * 1.25 - .15, 0, 1)}[k]
            col = hexrgb(c[int(k[-1]) - 1])
            col = col[None, None, :] * (1 - grain[..., None] * .42) + ink[None, None, :] * grain[..., None] * .42
            layers[k] = (col, ak * cov)
        # word = composite of the three coats over transparent
        acc = np.zeros(shp + (3,)); aa = np.zeros(shp)
        for k in ("paint_1", "paint_2", "paint_3"):
            col, a_ = layers[k]
            acc = acc * (1 - a_[..., None]) + col * a_[..., None]; aa = aa + a_ - aa * a_
        accn = np.where(aa[..., None] > 1e-4, acc / np.maximum(aa[..., None], 1e-4) * 1.0, 0)
        # the premultiplied accumulation above already blended; recover straight colour
        word_rgb = acc / np.maximum(aa[..., None], 1e-4)
        # sheet
        S = poly_mask(sheet, ppu, cw, ch)
        hole = ndi.gaussian_filter(displace((A > .5).astype(float), rough, 1.2 * ppu), .4 * ppu)
        sa = S * (1 - hole)
        paper = hexrgb(SHEET)[None, None, :] * (.94 + .1 * tile("blot", ppu, shp, (off[0] // 3, off[1] // 3))[..., None]) * (1 - .1 * grain[..., None])
        edge_d = ndi.distance_transform_edt(sa > .5) / ppu
        paper = np.where((edge_d < 2.0)[..., None], hexrgb(SHEET_EDGE)[None, None, :], paper)
        # overspray: speck tile x halo around the cut edges, on the sheet only
        speck = tile("spray_speck_%d" % (abs(hash_word(word)) % 3), ppu, shp, (off[1], off[0]))
        out_d = ndi.distance_transform_edt(A < .5) / ppu
        halo_a = np.clip(1 - out_d / 18, 0, 1) ** 1.6
        halo_soft = ndi.gaussian_filter(np.clip(1 - out_d / 12, 0, 1) ** 2, 2 * ppu)
        osa = np.clip(speck * halo_a * .9 + halo_soft * .16, 0, 1) * (A < .5) * (S > .5)
        pngs = {"sheet": rgba(paper, sa), "overspray": rgba(np.broadcast_to(hexrgb(c[1]), shp + (3,)), osa),
                "word": rgba(word_rgb, aa)}
        for k in INSET:
            pngs[k] = rgba(np.broadcast_to(layers[k][0], shp + (3,)), layers[k][1])
        for k, im in pngs.items():
            im.save(os.path.join(d, k + suf + ".png"))
    return dict(sheet_quad=[list(p) for p in sheet])


def hash_word(w):
    h = 7
    for ch_ in w:
        h = (h * 31 + ord(ch_)) & 0x7fffffff
    return h


# ------------------------------------------------------------------ motion recipe
def motion(cw, ch, info):
    peel_n = math.radians(-38)         # fold normal (points to the peeled side): up and to the right = top-right corner lifts first
    return {
        "note": "NF5 end stamp. Times in seconds from the moment the fight ends. Easings: linear, in_quad, in_cubic, out_cubic, in_out_quad, in_out_cubic, out_back (standard Penner forms, t clamped 0..1). "
                "All coordinates are stamp-local units (1 unit = 1 wheel capture px, y down, origin = stamp centre = wheel centre (960,468)) unless noted.",
        "fps": 60, "total_s": 1.0, "hold_after": "the painted word (layer 'word') stays until the result screen closes",
        "wheel": {"centre_xy": list(WHEEL_C), "R1": R1},
        "stamp": {"angle_deg": ANGLE, "angle_note": "whole stamp (sheet, overspray, paint) rotated about the wheel centre; negative = counter-clockwise on screen",
                  "word_width_R": WIDTH_R, "word_width_px": STAMP_W, "same_font_size_for_both_words": True,
                  "canvas_units": [cw, ch], "pivot": "canvas centre",
                  "word_size_px": {w: [round(i["wu"], 1), round(i["hu"], 1)] for w, i in info.items()}},
        "words": {w: {"side": v["side"], "paint_colours_bottom_to_top": v["paints"], "colour_src": v["src"],
                      "sheet_colour": SHEET, "sheet_edge": SHEET_EDGE} for w, v in WORDS.items()},
        "layer_order_bottom_to_top": ["paint_1", "paint_2", "paint_3", "(word = the three coats pre-merged, use instead of 1-3 when only the end state is needed)", "sheet_shadow", "sheet", "overspray"],
        "phases": [
            {"name": "stencil_drop", "t0": 0.0, "t1": 0.16, "easing": "in_quad", "layers": ["sheet", "overspray(not yet visible)"],
             "scale": [1.18, 1.0], "offset_y": [-70, 0], "extra_rot_deg": [4.0, 0.0], "alpha": [0.0, 1.0], "alpha_t1": 0.06,
             "shadow": {"offset": [3, 6], "blur_sigma": 5, "alpha": 0.55, "note": "blurred offset copy of the sheet alpha, ink #0b0a10, like f9_sh"}},
            {"name": "stencil_squash", "t0": 0.16, "t1": 0.24, "easing": "out_cubic", "layers": ["sheet"], "scale_xy": [[1.035, 0.955], [1.0, 1.0]], "note": "contact squash about the stamp centre, settles to 1"},
            {"name": "paint_layer_1", "t0": 0.20, "t1": 0.38, "easing": "in_out_quad", "layer": "paint_1", "reveal": {"type": "sweep", "dir_deg": 8, "softness": 0.28}, "alpha": [0, 1]},
            {"name": "paint_layer_2", "t0": 0.28, "t1": 0.46, "easing": "in_out_quad", "layer": "paint_2", "reveal": {"type": "sweep", "dir_deg": 188, "softness": 0.28}, "alpha": [0, 1]},
            {"name": "paint_layer_3", "t0": 0.36, "t1": 0.54, "easing": "in_out_quad", "layer": "paint_3", "reveal": {"type": "sweep", "dir_deg": 8, "softness": 0.28}, "alpha": [0, 1]},
            {"name": "overspray", "t0": 0.20, "t1": 0.50, "easing": "out_cubic", "layer": "overspray", "alpha": [0, 1], "note": "child of the sheet: it moves, folds and fades with the sheet, never drawn on the wheel"},
            {"name": "hold", "t0": 0.54, "t1": 0.62},
            {"name": "peel", "t0": 0.62, "t1": 0.96, "layers": ["sheet", "overspray", "sheet_shadow"],
             "corner": "top_right", "fold_normal_deg": round(math.degrees(peel_n), 1),
             "fold_normal_note": "unit vector n = (cos a, sin a) in stamp-local space, points to the side that lifts. extent d_max / d_min = max / min of dot(p, n) over the 4 sheet corners (sheet_quad in this file per word).",
             "fold_position": {"easing": "in_out_quad", "from": "d_max", "to": "d_min - 0.05*(d_max-d_min)", "note": "fold_d(t) = d_max - e*(d_max-d_min)*1.05; points with dot(p,n) > fold_d are the flap, the rest stays flat"},
             "curl_theta_deg": {"easing": "in_quad", "from": 0, "to": 172, "note": "flap affine q = (I - (1-cos th) n n^T) p + (1-cos th) fold_d n ; th > 90 means the flap lies over the flat part (back face: darken x0.78, no overspray, alpha 0.9)"},
             "flap_lift": {"scale_peak": 1.05, "note": "flap scale about the fold line point nearest the stamp centre: 1 + 0.05 sin(th)"},
             "drift_and_fade": {"t0": 0.88, "t1": 0.96, "easing": "in_quad", "offset_along_n": 80, "alpha": [1, 0], "note": "the whole peeled sheet slides along n and fades out at the end"},
             "result": "the painted word (layer 'word') with the stencil bridges of the face stays on the wheel"},
        ],
        "sheet_quads": {w: info[w]["quad"] for w in info},
        "godot": "Compose in a Control / Node2D at the wheel centre: rotate the parent by stamp.angle_deg, draw layers in layer_order with the per-phase values; draw_set_transform_matrix for the flap affine; the half-plane (dot(p,n) > fold_d) is a polygon clip of the sheet quad (use draw_colored_polygon with the layer texture and UVs, or two draws with a clip rect rotated into n). Sweeps are a Light2D-free shader: alpha *= smoothstep(0, softness, r*(1+softness) - s) with s = projection onto dir_deg normalised 0..1.",
    }


# ------------------------------------------------------------------ compose (preview only, kit layers + json)
EASE = {"linear": lambda t: t, "in_quad": lambda t: t * t, "in_cubic": lambda t: t ** 3, "out_cubic": lambda t: 1 - (1 - t) ** 3,
        "in_out_quad": lambda t: 2 * t * t if t < .5 else 1 - (-2 * t + 2) ** 2 / 2,
        "in_out_cubic": lambda t: 4 * t ** 3 if t < .5 else 1 - (-2 * t + 2) ** 3 / 2,
        "out_back": lambda t: 1 + 2.70158 * (t - 1) ** 3 + 1.70158 * (t - 1) ** 2}


def ramp(t, t0, t1, e="linear"):
    return EASE[e](min(1, max(0, (t - t0) / (t1 - t0))))


class Kit:
    def __init__(self, word, M):
        self.M = M; d = os.path.join(OUTD, word)
        self.im = {k: Image.open(os.path.join(d, k + ".png")).convert("RGBA") for k in LAYERS}
        self.cw, self.ch = M["stamp"]["canvas_units"]
        self.quad = np.array(M["sheet_quads"][word])
        self.ph = {p["name"]: p for p in M["phases"]}

    def ph_val(self, name, key, t):
        p = self.ph[name]; e = ramp(t, p["t0"], p["t1"], p.get("easing", "linear"))
        a = p[key]; return a[0] + (a[1] - a[0]) * e


def place(img, view, centre_off, scale, rot_deg, size, alpha=1.0):
    """draw `img` (layer, 1 px/unit) onto a frame of `size` with: stamp centre at `centre_off`, uniform/xy scale, rotation (deg, y down)."""
    sx, sy = scale if isinstance(scale, tuple) else (scale, scale)
    th = math.radians(rot_deg); c, s = math.cos(th), math.sin(th)
    # forward: p = C + R S (u - w/2)  ->  inverse for PIL
    w, h = img.size
    inv = np.array([[c / sx, s / sx], [-s / sy, c / sy]])      # (S^-1 R^-1)
    a = np.array([[inv[0, 0], inv[0, 1]], [inv[1, 0], inv[1, 1]]])
    cx, cy = centre_off
    b0 = w / 2 - (a[0, 0] * cx + a[0, 1] * cy); b1 = h / 2 - (a[1, 0] * cx + a[1, 1] * cy)
    out = img.transform(size, Image.AFFINE, (a[0, 0], a[0, 1], b0, a[1, 0], a[1, 1], b1), Image.BILINEAR)
    if alpha < 1:
        al = out.getchannel("A").point(lambda v: int(v * alpha)); out.putalpha(al)
    return out


def affine_img(img, M2, t2, size):
    """draw img (layer pixel coords, origin top-left, centre w/2,h/2 = local 0,0) mapped by local q = M2 p + t2, then into frame by the caller's `view`
    -> returns image in local-centred frame `size` (same size as img) for later place()"""
    w, h = img.size
    Mi = np.linalg.inv(M2)
    # out pixel (x,y) local (x-w/2, y-h/2) -> source local p = Mi (q - t2)
    ox = np.array([w / 2, h / 2])
    A = Mi; b = ox - A @ ox - Mi @ t2 + (ox - ox)       # src_px = A (out_px - ox) + ox - Mi t2
    b = ox - A @ ox - Mi @ t2
    return img.transform((w, h), Image.AFFINE, (A[0, 0], A[0, 1], b[0], A[1, 0], A[1, 1], b[1]), Image.BILINEAR)


def sweep_mask(shape, dir_deg, r, soft):
    h, w = shape; th = math.radians(dir_deg); n = np.array([math.cos(th), math.sin(th)])
    yy, xx = np.mgrid[0:h, 0:w]
    pr = (xx - w / 2) * n[0] + (yy - h / 2) * n[1]
    lo, hi = pr.min(), pr.max(); sN = (pr - lo) / (hi - lo)
    return np.clip((r * (1 + soft) - sN) / soft, 0, 1)


def over(base, top):
    return Image.alpha_composite(base, top)


def frame(kit, wheel_img, t, crop=(360, 18, 1560, 918)):
    W, H = crop[2] - crop[0], crop[3] - crop[1]
    base = wheel_img.crop(crop).convert("RGBA")
    C = (WHEEL_C[0] - crop[0], WHEEL_C[1] - crop[1])
    ang = kit.M["stamp"]["angle_deg"]
    im = kit.im
    # paint coats (under the sheet)
    for i, name in enumerate(("paint_1", "paint_2", "paint_3")):
        p = kit.ph["paint_layer_%d" % (i + 1)]
        e = ramp(t, p["t0"], p["t1"], p["easing"])
        if e <= 0:
            continue
        L = im[name].copy()
        m = sweep_mask(L.size[::-1], p["reveal"]["dir_deg"], e, p["reveal"]["softness"])
        L.putalpha(Image.fromarray((np.asarray(L.getchannel("A"), float) * m).astype(np.uint8)))
        base = over(base, place(L, None, C, 1.0, ang, (W, H)))
    # sheet group
    dr = kit.ph["stencil_drop"]; pe = kit.ph["peel"]
    if t < pe["t1"]:
        e = ramp(t, dr["t0"], dr["t1"], dr["easing"])
        sc = 1.18 + (1.0 - 1.18) * e; oy = -70 * (1 - e); rot = 4.0 * (1 - e)
        al = ramp(t, 0, dr["alpha_t1"])
        sq = ramp(t, kit.ph["stencil_squash"]["t0"], kit.ph["stencil_squash"]["t1"], "out_cubic")
        sxy = (sc, sc) if t < kit.ph["stencil_squash"]["t0"] else (1.035 + (1 - 1.035) * sq, .955 + (1 - .955) * sq)
        osa = ramp(t, kit.ph["overspray"]["t0"], kit.ph["overspray"]["t1"], "out_cubic")
        sheet, ov = im["sheet"].copy(), im["overspray"].copy()
        ov.putalpha(ov.getchannel("A").point(lambda v: int(v * osa)))
        grp = over(sheet.copy(), ov)
        grp.putalpha(sheet.getchannel("A"))
        # shadow
        sh_a = np.asarray(sheet.getchannel("A"), float) / 255 * 0.55
        sh = Image.fromarray((sh_a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5))
        shadow = Image.merge("RGBA", (Image.new("L", sh.size, 11), Image.new("L", sh.size, 10), Image.new("L", sh.size, 16), sh))
        pu = (t - pe["t0"]) / (pe["t1"] - pe["t0"])
        n = np.array([math.cos(math.radians(pe["fold_normal_deg"])), math.sin(math.radians(pe["fold_normal_deg"]))])
        q = kit.quad
        dmax = float((q @ n).max()); dmin = float((q @ n).min())
        if t < pe["t0"]:
            dyn = (sxy, oy, rot)
            for lay, a_ in ((shadow, 1.0), (grp, al)):
                off = (C[0] + (3 if lay is shadow else 0), C[1] + oy + (6 if lay is shadow else 0))
                base = over(base, place(lay, None, off, sxy, ang + rot, (W, H), al))
        else:
            ep = ramp(t, pe["t0"], pe["t1"], "in_out_quad")
            fold_d = dmax - ep * (dmax - dmin) * 1.05
            th = math.radians(172 * ramp(t, pe["t0"], pe["t1"], "in_quad"))
            fade_p = pe["drift_and_fade"]; fe = ramp(t, fade_p["t0"], fade_p["t1"], "in_quad")
            drift = n * 80 * fe; alpha = 1 - fe
            w_, h_ = grp.size
            yy, xx = np.mgrid[0:h_, 0:w_]; proj = (xx - w_ / 2) * n[0] + (yy - h_ / 2) * n[1]
            for lay, is_sh in ((shadow, True), (grp, False)):
                A = np.asarray(lay.getchannel("A"), float)
                flat = lay.copy(); flat.putalpha(Image.fromarray((A * (proj < fold_d)).astype(np.uint8)))
                flap = lay.copy(); flap.putalpha(Image.fromarray((A * (proj >= fold_d)).astype(np.uint8)))
                c_ = math.cos(th)
                M2 = np.eye(2) - (1 - c_) * np.outer(n, n)
                t2 = (1 - c_) * fold_d * n
                flapT = affine_img(flap, M2, t2, lay.size)
                if not is_sh and c_ < 0:
                    arr = np.asarray(flapT, float); arr[..., :3] *= .78; arr[..., 3] *= .9
                    flapT = Image.fromarray(arr.astype(np.uint8), "RGBA")
                off = (C[0] + (3 if is_sh else 0) + drift[0], C[1] + (6 if is_sh else 0) + drift[1])
                base = over(base, place(flat, None, off, 1.0, ang, (W, H), alpha))
                base = over(base, place(flapT, None, off, 1.0 + .05 * math.sin(th) * 0, ang, (W, H), alpha))
    # painted word stays; nothing else
    return base.convert("RGB")


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "kit"
    os.makedirs(OUTD, exist_ok=True)
    if mode == "kit":
        gs = load_masks()
        cw, ch = canvas_units(gs)
        info = {}
        for w, g in gs.items():
            geom, _ = trace(g)
            r = bake_word(w, g, cw, ch, geom)
            info[w] = dict(wu=g["wu"], hu=g["hu"], quad=r["sheet_quad"])
            print(w, "path pts", sum(len(p.exterior.coords) + sum(len(i.coords) for i in p.interiors) for p in (geom.geoms if geom.geom_type == "MultiPolygon" else [geom])))
        json.dump(motion(cw, ch, info), open(MOTION, "w", encoding="utf-8"), indent=1)
        print("kit done", cw, ch)
    else:
        M = json.load(open(MOTION, encoding="utf-8"))
        wheel = Image.open(os.path.join(PORT, "refs", "wheel", "idle.png")).convert("RGBA")
        os.makedirs(CRIT, exist_ok=True)
        times = [0.0, 0.08, 0.16, 0.30, 0.44, 0.58, 0.78, 1.0]
        tw, th_ = 600, 450
        sheet = Image.new("RGB", (tw * 4, th_ * 4 + 0), (10, 12, 16))
        from PIL import ImageDraw as D
        for r, w in enumerate(WORDS):
            kit = Kit(w, M)
            for i, t in enumerate(times):
                f = frame(kit, wheel, t).resize((tw, th_), Image.LANCZOS)
                D.Draw(f).text((6, 4), "%s t=%.2f" % (w, t), fill=(255, 255, 255))
                sheet.paste(f, ((i % 4) * tw, (r * 2 + i // 4) * th_))
            fr = [frame(kit, wheel, k / 25.0).resize((800, 600), Image.LANCZOS) for k in range(0, 26)] + [frame(kit, wheel, 1.0).resize((800, 600), Image.LANCZOS)] * 25
            fr = [x.convert("P", palette=Image.ADAPTIVE, colors=128) for x in fr]
            fr[0].save(os.path.join(CRIT, "end_stamp_%s.gif" % w.lower()), save_all=True, append_images=fr[1:], duration=40, loop=0, optimize=False)
        sheet.save(os.path.join(CRIT, "sheet.png"))
        print("preview done")


if __name__ == "__main__":
    main()
