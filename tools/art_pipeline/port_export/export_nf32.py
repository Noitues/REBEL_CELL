"""NF32 talent wheel ui kit: tray (name 9-patch tinted by family, picto sticker, tape, 73 baked names), drag (stencil card + ticks, holes cut at runtime), highlight (streak tile + stroke recipe).
Run from art-pass:
    python tools/art_pipeline/port_export/export_nf32.py merge [--kit D:/rc_tmp/critic/nf32/kit/ui]   copy the kit to refs/perks/talent_wheel/ui/ and write ui/golden/ (two mid-drag frames) from the kit files
    python tools/art_pipeline/port_export/export_nf32.py compose --frame major|minor --out f.png    compose one golden frame from the kit files only
    python tools/art_pipeline/port_export/export_nf32.py check      recompose both frames (must equal the stored goldens, +-1), name rule on all 73 (cap >= 30 px, major tray: the picto sticker never touches the name text)
Everything below reads ui/ui.json, ui/** and the NF22 wheel kit (talent_wheel_look.json, picto/, fill/, golden/composite_half_empty.png, paper_page.png) only; no fw1 code.
The kit is baked by fw1 tools/art_pipeline/fourwedge/nf32_run.py (+ nf32_lib.py)."""
import json, os, sys, zlib, math, argparse, shutil
sys.dont_write_bytecode = True
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
TW = os.path.normpath(os.path.join(HERE, "..", "..", "..", "docs", "handoff", "art_fw1", "port", "refs", "perks", "talent_wheel"))
UI = TW + "/ui"
KIT32 = r"D:/rc_tmp/critic/nf32/kit/ui"
W = 1216
KK = 2.24
S_GAME = 296.0 / (250 * KK)          # png px -> game px on the wheel screen layout of the golden frames (wheel outer radius 296)
DY = 14
FRAME_H = int(round(720 / S_GAME))
LIT = {"major": ["r0_0", "r0_2"], "minor": ["r2_0", "r1_2"]}


def sstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Kit:
    def __init__(s, root=None):
        s.root = root or UI
        s.ui = json.load(open(s.root + "/ui.json"))
        s.look = json.load(open(TW + "/talent_wheel_look.json"))
        s._img = {}

    def img(s, rel, base=None):
        k = (base or s.root) + "/" + rel
        if k not in s._img:
            s._img[k] = Image.open(k).convert("RGBA")
        return s._img[k]

    def fam(s, pid):
        return s.look["talents"][pid]["family"]


# ------------------------------------------------------------------ pieces
def nine_patch(img, m, dw, dh):
    l, t, r, b = m
    sw, sh = img.size
    xs, xd = [0, l, sw - r, sw], [0, l, dw - r, dw]
    ys, yd = [0, t, sh - b, sh], [0, t, dh - b, dh]
    out = Image.new("RGBA", (dw, dh), (0, 0, 0, 0))
    for j in range(3):
        for i in range(3):
            pw, ph = xd[i + 1] - xd[i], yd[j + 1] - yd[j]
            if pw <= 0 or ph <= 0:
                continue
            p = img.crop((xs[i], ys[j], xs[i + 1], ys[j + 1]))
            if p.size != (pw, ph):
                p = p.resize((pw, ph), Image.BICUBIC)
            out.paste(p, (xd[i], yd[j]))
    return out


def tint(fill, pal):
    """fill png (R = t, G = mottle) -> family colour: lerp3(palette, t) * (0.86 + 0.28 * mottle); alpha kept"""
    a = np.array(fill, np.float32)
    t, m = a[..., 0] / 255, a[..., 1] / 255
    p = np.array(pal, np.float32)
    f = t * (len(p) - 1)
    i = np.clip(np.floor(f).astype(int), 0, len(p) - 2)
    fr = (f - i)[..., None]
    col = (p[i] * (1 - fr) + p[i + 1] * fr) * (0.86 + 0.28 * m)[..., None]
    out = np.concatenate([np.clip(col + 0.5, 0, 255), a[..., 3:]], -1).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def sticker(k, spec, w, h, fam, middle=None):
    """a die-cut sticker of body w x h from rim / fill / ink layers of `spec` (a nine-patch or a fixed-size one). Returns (tile RGBA centred on the body, (cx, cy) of the body in the tile).
    middle(canvas, bx, by) draws what sits between the fill and the ink; (bx, by) = body top-left in the tile."""
    ext = spec["ext"]
    dw, dh = w + ext[0] + ext[2], h + ext[1] + ext[3]
    mx, my = max(ext[0], ext[2]), max(ext[1], ext[3])
    tw, th = w + 2 * mx, h + 2 * my
    out = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    ox, oy = mx - ext[0], my - ext[1]
    lay = {}
    for nm in ("rim", "fill", "ink"):
        im = k.img(spec[nm])
        if "margins" in spec:
            im = nine_patch(im, spec["margins"], dw, dh)
        if nm == "fill":
            im = tint(im, k.ui["recipes"]["tint"]["palette"][fam])
        lay[nm] = im
    out.alpha_composite(lay["rim"], (ox, oy))
    out.alpha_composite(lay["fill"], (ox, oy))
    if middle:
        middle(out, mx, my)
    out.alpha_composite(lay["ink"], (ox, oy))
    return out, (tw / 2.0, th / 2.0)


def place_picto(k, canvas, pid, cx, cy, rel):
    """stencil picto png centred (bbox centre) at (cx, cy) png px, scale `rel` (1.0 = the lobe cap): top-left = centre + 2 * rel * (x, y), size = rel * (w, h)"""
    e = k.look["pictos"][pid]
    im = k.img(e["png"], TW)
    sz = (max(2, int(round(rel * e["w"]))), max(2, int(round(rel * e["h"]))))
    im = im.resize(sz, Image.LANCZOS)
    canvas.alpha_composite(im, (int(round(cx + 2 * rel * e["x"])), int(round(cy + 2 * rel * e["y"]))))


def place_name(k, canvas, pid, cx, cy):
    e = k.ui["tray"]["names"][pid]
    canvas.alpha_composite(k.img(e["png"]), (int(round(cx - e["anchor"][0])), int(round(cy - e["anchor"][1]))))


def major_name_tile(k, pid):
    n = k.ui["tray"]["names"][pid]
    w, h = n["major_sticker"]
    pad = k.ui["tray"]["major"]["text_zone_x"]

    def mid(cv, bx, by):
        place_name(k, cv, pid, bx + (pad[0] + w + pad[1]) / 2.0, by + h / 2.0)
    return sticker(k, k.ui["tray"]["name_nine_patch"], w, h, k.fam(pid), mid), (w, h)


def picto_tile(k, pid):
    spec = k.ui["tray"]["picto_sticker"]
    rel = k.ui["tray"]["major"]["picto_scale_rel_lobe"]

    def mid(cv, bx, by):
        place_picto(k, cv, pid, bx + 42, by + 42, rel)
    return sticker(k, spec, 84, 84, k.fam(pid), mid)


def minor_tile(k, pid):
    n = k.ui["tray"]["names"][pid]
    w, h = n["minor_sticker"]
    mn = k.ui["tray"]["minor"]
    z = mn["text_zone_x"]

    def mid(cv, bx, by):
        place_picto(k, cv, pid, bx + mn["picto_centre_x"], by + h / 2.0, mn["picto_scale_rel_lobe"])
        place_name(k, cv, pid, bx + (z[0] + w + z[1]) / 2.0, by + h / 2.0)
    return sticker(k, k.ui["tray"]["name_nine_patch"], w, h, k.fam(pid), mid)[0]


def rot_about(tile, centre, deg):
    """rotate about `centre` (tile px), expand; returns (img, new centre)"""
    w, h = tile.size
    rad = math.radians(deg)
    nw = int(math.ceil(abs(w * math.cos(rad)) + abs(h * math.sin(rad)))) + 2
    nh = int(math.ceil(abs(w * math.sin(rad)) + abs(h * math.cos(rad)))) + 2
    cv = Image.new("RGBA", (nw, nh), (0, 0, 0, 0))
    ox, oy = int(round(nw / 2 - centre[0])), int(round(nh / 2 - centre[1]))
    cv.alpha_composite(tile, (ox, oy))
    return cv.rotate(deg, resample=Image.BICUBIC), (nw / 2.0, nh / 2.0)


def major_item(k, pid, with_meta=False):
    """MAJOR tray item: name sticker + the taped picto sticker whose body overlaps the name sticker's body by `join_overlap` px (rim over rim, never over the text zone)"""
    mj = k.ui["tray"]["major"]
    (nt, nc), (w, h) = major_name_tile(k, pid)
    pt, pc = picto_tile(k, pid)
    pt, pc = rot_about(pt, pc, mj["picto_tilt_deg"])
    X0, Y0 = 400, 200                                     # name tile centre on the item canvas
    cv = Image.new("RGBA", (X0 * 2 + 900, Y0 * 2 + 300), (0, 0, 0, 0))
    cv.alpha_composite(nt, (int(X0 - nc[0] + w / 2), int(Y0 - nc[1])))        # name body left edge at X0 - w/2 + w/2 = X0
    name_left = X0
    name_top = Y0 - h / 2.0
    pcx = name_left + mj["join_overlap"] - 42
    pcy = Y0 + mj["picto_dy"]
    nm_alpha = np.array(cv)[..., 3].copy()
    cv.alpha_composite(pt, (int(round(pcx - pc[0])), int(round(pcy - pc[1]))))
    pic_only = np.zeros_like(nm_alpha)
    pa = np.array(pt)[..., 3]
    pic_only[int(round(pcy - pc[1])):int(round(pcy - pc[1])) + pa.shape[0], int(round(pcx - pc[0])):int(round(pcx - pc[0])) + pa.shape[1]] = pa
    tp = k.ui["tray"]["tape"]
    tape = k.img(tp["png"]).rotate(mj["tape_angle_deg"], resample=Image.BICUBIC, expand=True)
    jx, jy = name_left + mj["join_overlap"] / 2.0, name_top + mj["tape_dy_from_name_top"]
    cv.alpha_composite(tape, (int(round(jx - tape.width / 2)), int(round(jy - tape.height / 2))))
    box = cv.getbbox()
    out = cv.crop(box)
    if not with_meta:
        return out
    n = k.ui["tray"]["names"][pid]
    zone_l = X0 + k.ui["tray"]["major"]["text_zone_x"][0]
    txt = np.zeros_like(nm_alpha)
    e = n
    nx = int(round(X0 + (mj["text_zone_x"][0] + w + mj["text_zone_x"][1]) / 2.0 - e["anchor"][0]))
    ny = int(round(Y0 - e["anchor"][1]))
    na = np.array(k.img(e["png"]))[..., 3]
    txt[ny:ny + na.shape[0], nx:nx + na.shape[1]] = na
    body = np.zeros_like(nm_alpha)
    body[int(name_top):int(name_top + h), name_left:name_left + w] = 255
    return out, {"text_touch_px": int(((txt > 8) & (pic_only > 8)).sum()), "picto_over_body_px": int(((body > 0) & (pic_only > 128)).sum()),
                 "picto_px": int((pic_only > 128).sum()), "text_px": int((txt > 8).sum()), "name_text_left_px": int(zone_l - (name_left))}


def minor_item(k, pid):
    return minor_tile(k, pid).crop(minor_tile(k, pid).getbbox())


# ------------------------------------------------------------------ highlight recipe
def u(slot, kk):
    return (zlib.crc32(("%s:%d" % (slot, kk)).encode()) % 10007) / 10007.0


def slot_mask(k, sid):
    s = [x for x in k.look["slots"] if x["id"] == sid][0]
    im = Image.new("L", (W, W), 0)
    ImageDraw.Draw(im).polygon([(608 + x * KK, 608 + y * KK) for x, y in s["poly_ref"]], fill=255)
    return np.array(im) > 127


def streak_sample(tile, along, across, off):
    r = (along + 256 * off).astype(np.int64) % 256
    c = (across + 128 * off).astype(np.int64) % 256
    return tile[r, c]


def scribble(k, rgb, sid):
    """6B: highlighter strokes on one slot, from ui.json highlight recipe; multiply blend"""
    hl = k.ui["highlight"]
    tile = np.array(k.img(hl["streak_tile"]["png"]).convert("L"), np.float32) / 255
    acid = np.array(hl["colour_rgb"], np.float32) / 255
    M = slot_mask(k, sid)
    ys, xs = np.nonzero(M)
    cx, cy = xs.mean(), ys.mean()
    ang = math.radians((28 + 34 * u(sid, 0)) * (-1 if u(sid, 1) < 0.5 else 1))
    dx, dy = math.cos(ang), math.sin(ang)
    nx, ny = -dy, dx
    perp = (xs - cx) * nx + (ys - cy) * ny
    lo, hi = perp.min() - 10, perp.max() + 10
    wd = 30 + 8 * u(sid, 2)
    step = wd * 0.88
    o = lo + u(sid, 3) * step
    i = 0
    gy, gx = np.mgrid[0:W, 0:W].astype(np.float32)
    ts = np.linspace(-700, 700, 700)
    while o < hi:
        b = 20 + 10 * i
        px, py = cx + nx * o + dx * ts, cy + ny * o + dy * ts
        ok = (px >= 0) & (px < W) & (py >= 0) & (py < W)
        ins = np.zeros(len(ts), bool)
        ins[ok] = M[py[ok].astype(int), px[ok].astype(int)]
        if ins.sum() >= 6:
            t0, t1 = ts[ins].min(), ts[ins].max()
            if i % 5 == 3:
                t1 = t0 + (t1 - t0) * (0.35 + 0.20 * u(sid, b + 1))
            t0 -= 24 * u(sid, b + 2)
            t1 += 24 * u(sid, b + 3)
            if i % 2:
                t0, t1 = t1, t0
            A, f, ph = 3 + 3 * u(sid, b + 4), 0.7 + 0.8 * u(sid, b + 5), u(sid, b + 6)
            n = 14
            tt = np.linspace(t0, t1, n)
            wob = A * np.sin(2 * math.pi * (f * np.arange(n) / 13.0 + ph))
            pts = [(cx + nx * (o + wob[j]) + dx * tt[j], cy + ny * (o + wob[j]) + dy * tt[j]) for j in range(n)]
            w = wd * (0.85 + 0.30 * u(sid, b))
            im = Image.new("L", (W, W), 0)
            d = ImageDraw.Draw(im)
            d.line(pts, fill=255, width=int(w), joint="curve")
            for p in (pts[0], pts[-1]):
                d.ellipse([p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2], fill=255)
            m = np.array(im, np.float32) / 255
            along, across = (gx - cx) * dx + (gy - cy) * dy, (gx - cx) * nx + (gy - cy) * ny
            e = streak_sample(tile, along, across, u(sid, b + 7))
            a = sstep(0.4, 0.62, ndi.gaussian_filter(m, 2.2) + (e - 0.5) * 0.25)
            s2 = streak_sample(tile, along, across, u(sid, b + 9))
            a = np.clip(a * (0.82 + 0.18 * s2) * (0.62 + 0.16 * u(sid, b + 8)), 0, 1)[..., None]
            rgb = rgb * (1 - a + a * acid[None, None, :])
        o += step
        i += 1
    return rgb


# ------------------------------------------------------------------ drag
def stencil_cut(k, pid, rot=0.0):
    """the dragged MAJOR: (card RGBA with holes + shade + ticks, hole-only alpha (1 = cut), silhouette alpha without holes), all rotated by `rot`, same size"""
    dm = k.ui["drag"]["major"]
    card = np.array(k.img(k.ui["drag"]["stencil_card"]["png"]), np.float32)
    ticks = k.img(k.ui["drag"]["stencil_card"]["ticks"])
    ch, cw = card.shape[:2]
    e = k.look["pictos"][pid]
    rel = dm["hole_picto_scale_rel_lobe"]
    pim = k.img(e["png"], TW).resize((max(2, int(round(rel * e["w"]))), max(2, int(round(rel * e["h"])))), Image.LANCZOS)
    m = np.zeros((ch, cw), np.float32)
    cx, cy = cw / 2 + dm["hole_offset"][0], ch / 2 + dm["hole_offset"][1]
    x0, y0 = int(round(cx + 2 * rel * e["x"])), int(round(cy + 2 * rel * e["y"]))
    pa = (np.array(pim)[..., 3] >= 128).astype(np.float32)
    ph, pw = pa.shape
    sx0, sy0 = max(0, x0), max(0, y0)
    m[sy0:min(ch, y0 + ph), sx0:min(cw, x0 + pw)] = pa[sy0 - y0:min(ch, y0 + ph) - y0, sx0 - x0:min(cw, x0 + pw) - x0]
    hole = (ndi.gaussian_filter(m, 0.8) > 0.4).astype(np.float32)
    ring = np.clip(ndi.binary_dilation(hole > 0.5, iterations=3).astype(np.float32) - hole, 0, 1)
    sil = card[..., 3] / 255
    rgb = card[..., :3] * (1 - 0.35 * ndi.gaussian_filter(ring, 0.8) * (sil > 0.02))[..., None]
    al = sil * (1 - hole)
    out = np.concatenate([np.clip(rgb + 0.5, 0, 255), np.clip(al[..., None] * 255 + 0.5, 0, 255)], -1).astype(np.uint8)
    cim = Image.fromarray(out, "RGBA")
    cim.alpha_composite(ticks)
    sim = Image.fromarray(np.clip(sil * 255 + 0.5, 0, 255).astype(np.uint8), "L")
    him = Image.fromarray(np.clip(hole * 255 + 0.5, 0, 255).astype(np.uint8), "L")
    if rot:
        cim, sim, him = (x.rotate(rot, resample=Image.BICUBIC, expand=True) for x in (cim, sim, him))
    return cim, np.array(sim, np.float32) / 255, np.array(him, np.float32) / 255


def shadow_rgba(alpha, col, blur, amt):
    a = ndi.gaussian_filter(alpha, blur) * amt
    return Image.fromarray(np.dstack([np.full(a.shape + (1,), c, np.uint8) for c in col] + [np.clip(a * 255 + 0.5, 0, 255).astype(np.uint8)[..., None]]), "RGBA")


def put(img, t, cx, cy, rot=0.0, shadow=None, sc=1.0):
    """paste an RGBA tile centred at (cx, cy), optionally scaled and rotated, with a drop shadow spec {colour, offset, blur_sigma, alpha}"""
    if sc != 1.0:
        t = t.resize((int(t.width * sc), int(t.height * sc)), Image.LANCZOS)
    t = t.rotate(rot, resample=Image.BICUBIC, expand=True)
    if shadow:
        s = shadow_rgba(np.array(t)[..., 3].astype(np.float32) / 255, shadow["colour"], shadow["blur_sigma"], shadow["alpha"] / 1.0)
        img.alpha_composite(s, (int(cx - t.width / 2 + shadow["offset"][0]), int(cy - t.height / 2 + shadow["offset"][1])))
    img.alpha_composite(t, (int(cx - t.width / 2), int(cy - t.height / 2)))


def slot_centroid(k, sid):
    ys, xs = np.nonzero(slot_mask(k, sid))
    return xs.mean(), ys.mean()


# ------------------------------------------------------------------ frames
def frame(k, kind):
    """a mid-drag frame in png px (1216 x FRAME_H): half-empty wheel, the legal slots highlighted, the held item over its target, the tray below"""
    rgb = np.array(Image.open(TW + "/golden/composite_half_empty.png").convert("RGB"), np.float32)
    for sid in LIT[kind]:
        rgb = scribble(k, rgb, sid)
    dr = k.ui["drag"]
    page = np.array(Image.open(TW + "/paper_page.png").convert("RGB"), np.float32)
    fr = np.zeros((FRAME_H, W, 3), np.float32)
    keep = W - DY
    fr[:keep] = rgb[DY:]
    fr[keep:] = page[:FRAME_H - keep][::-1]
    img = Image.fromarray(np.clip(fr + 0.5, 0, 255).astype(np.uint8)).convert("RGBA")
    if kind == "major":
        pid, target = "AP", "r0_0"
        cx, cy = slot_centroid(k, target)
        o = dr["major"]["card_offset_from_slot_centroid"]
        px, py = cx + o[0], cy + o[1] - DY
        card, sil, hole = stencil_cut(k, pid, dr["major"]["card_rot_deg"])
        sh = dr["major"]["drop_shadow"]
        shadow = shadow_rgba(sil, sh["colour"], sh["blur_sigma"], sh["alpha"])
        x0, y0 = int(px - card.width / 2), int(py - card.height / 2)
        img.alpha_composite(shadow, (x0 + sh["offset"][0], y0 + sh["offset"][1]))
        # preview: the target slot's family fill shows through the holes
        fe = k.look["fills"][k.fam(pid)][target]
        fl = Image.new("RGBA", (W, FRAME_H), (0, 0, 0, 0))
        fl.alpha_composite(k.img(fe["png"], TW), (int(608 + fe["x"] * 2), int(608 + fe["y"] * 2 - DY)))
        fa = np.array(fl, np.float32)
        hm = np.zeros((FRAME_H, W), np.float32)
        hm[y0:y0 + hole.shape[0], x0:x0 + hole.shape[1]] = hole * 0.80
        fa[..., 3] *= hm
        img.alpha_composite(Image.fromarray(fa.astype(np.uint8), "RGBA"))
        img.alpha_composite(card, (x0, y0))
    else:
        mn = dr["minor"]
        cx, cy = slot_centroid(k, "r2_0")
        o = mn["offset_from_slot_centroid"]
        put(img, minor_item(k, "W_RELAY"), min(cx + o[0], W - 190), cy + o[1] - DY, mn["rot_deg"], mn["drop_shadow"], mn["scale"])
    # tray: 2 MAJORs + 2 MINORs
    tr = k.ui["tray"]
    items = [major_item(k, "BANK"), major_item(k, "COMBO"), minor_item(k, "SKEET"), minor_item(k, "W_TILL")]
    gap = tr["tray_gap"]
    sc = tr["tray_scale"]
    tot = sum(t.width * sc for t in items) + gap * 3
    x = W / 2 - tot / 2
    ty = FRAME_H - 92 / S_GAME / 2
    for j, t in enumerate(items):
        w = t.width * sc
        put(img, t, x + w / 2, ty, tr["tray_tilts_deg"][j], None, sc)
        x += w + gap
    return img.convert("RGB")


def crc(im):
    return int(zlib.crc32(np.array(im).tobytes()))


def write_golden(k):
    os.makedirs(UI + "/golden", exist_ok=True)
    g = {"note": "NF32: two mid-drag frames composed from ui/ kit files only (png px, 1216 x %d; game px = png px * %.4f on this screen layout). No reference render exists: the check is reproduction." % (FRAME_H, S_GAME), "frames": {}}
    for kind in ("major", "minor"):
        im = frame(k, kind)
        im.save(UI + "/golden/frame_%s.png" % kind, optimize=True)
        g["frames"][kind] = {"png": "golden/frame_%s.png" % kind, "crc": crc(im), "held": "AP stencil cut over r0_0" if kind == "major" else "W_RELAY sticker over r2_0",
                             "lit": LIT[kind], "tray": ["BANK", "COMBO", "SKEET", "W_TILL"]}
    json.dump(g, open(UI + "/golden/golden.json", "w"), indent=1)


def merge(kit):
    if os.path.isdir(UI):
        shutil.rmtree(UI)
    shutil.copytree(kit, UI)
    k = Kit()
    k.ui["drag"]["major"]["baked_example"] = {"png": "drag/example_cut_AP.png", "note": "AP ROUNDS cut by the recipe above, no rotation, no drop shadow, ticks on: the expected output of the hole shader for one talent (reference only; the port cuts at runtime)"}
    stencil_cut(k, "AP", 0)[0].save(UI + "/drag/example_cut_AP.png", optimize=True)
    json.dump(k.ui, open(UI + "/ui.json", "w"), indent=1)
    write_golden(Kit())


def check():
    k = Kit()
    g = json.load(open(UI + "/golden/golden.json"))
    bad = 0
    for kind, e in g["frames"].items():
        im = frame(k, kind)
        st = np.array(Image.open(UI + "/" + e["png"]).convert("RGB"), int)
        d = int(np.abs(np.array(im, int) - st).max())
        ok = d <= 1
        print("frame", kind, "OK" if ok else "FAIL", "max diff", d)
        bad += 0 if ok else 1
    names = k.ui["tray"]["names"]
    pids = sorted(k.look["talents"])
    miss = [p for p in pids if p not in names or not os.path.exists(UI + "/" + names[p]["png"])]
    capmin = min(names[p]["cap_px"] for p in pids)
    print("names", len(names), "missing", miss, "min cap px", capmin, "(floor 30)")
    bad += 0 if not miss and len(names) == len(pids) and capmin >= 30 else 1
    worst, touch, fr, tc = 0.0, 0, [], []
    for p in pids:
        _, m = major_item(k, p, True)
        touch += m["text_touch_px"]
        tc.append((m["text_touch_px"] / max(1, m["text_px"]), p))
        f = m["picto_over_body_px"] / max(1, m["picto_px"])
        fr.append((f, p))
    fr.sort(reverse=True)
    tc.sort(reverse=True)
    lo = min(fr)
    print("MAJOR tray, all %d: picto sticker over the name body (share of the picto sticker): min %.3f (%s) max %.3f (%s); name text covered by the picto sticker: max %.3f (%s)" % (len(pids), lo[0], lo[1], fr[0][0], fr[0][1], tc[0][0], tc[0][1]))
    bad += 0 if 0.18 <= lo[0] and fr[0][0] <= 0.35 and tc[0][0] <= 0.03 else 1
    for f in ("name_rim", "name_fill", "name_ink", "picto_sticker_rim", "picto_sticker_fill", "picto_sticker_ink", "tape"):
        if not os.path.exists(UI + "/tray/%s.png" % f):
            print("missing", f)
            bad += 1
    print("CHECK", "OK" if not bad else "FAIL")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["merge", "compose", "check"])
    ap.add_argument("--kit", default=KIT32)
    ap.add_argument("--frame", default="major")
    ap.add_argument("--out", default="frame.png")
    a = ap.parse_args()
    if a.cmd == "merge":
        merge(a.kit)
    elif a.cmd == "compose":
        frame(Kit(a.kit if os.path.exists(a.kit + "/ui.json") else None), a.frame).save(a.out)
    else:
        check()
