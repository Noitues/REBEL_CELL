"""NF3: card texture tiles for the Godot card build (B3d): baked, seamless, 1x + @2x, params read from the fw1 generators.
  python tools/art_pipeline/port_export/export_nf3.py bake    -> refs/textures/card_*.png (+@2x), textures.json card entries
  python tools/art_pipeline/port_export/export_nf3.py check   -> recompose FORTIFY / VIRUS / DRAIN in Edge with the filters replaced by the tiles,
                                                                  numbers into refs/textures/card_textures_check.json, sheet D:/rc_tmp/critic/nf3/sheet.png
Run from art-pass. Existing wheel textures are never rewritten (textures.json is merged, only card_* keys are touched).
Units: filters run in the filtered element's user space (card local units, card group scale ~0.62 on the 288 card). 1x tile = 1 texel per local unit."""
import base64, io, json, os, re, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
import numpy as np
from PIL import Image, ImageDraw

TEX = os.path.join(pc.OUT, "refs", "textures")
WORK = os.path.join(pc.OUT, "work")
FWD = pc.FW_DIR
SHEET_DIR = r"D:/rc_tmp/critic/nf3"
M3 = lambda r: " ".join(("%s  " % r) for _ in range(3)) + " 0 0 0 0 1"
DISP = "1 0 0 0 0  0 1 0 0 0  0 0 0 0 .5  0 0 0 0 1"


def src():
    """filter parameters, regex-read from the fw1 generator source (file:line recorded by grep at write time)"""
    f11 = pc.rd(os.path.join(FWD, "fw11_lib.js"))
    f12 = pc.rd(os.path.join(FWD, "fw12_lib.js"))
    P = {}
    # zine toner (filters11 tn): speckle layer + streak layer
    m = re.search(r'baseFrequency="\$\{f\}" numOctaves="(\d+)" seed="(\d+)".*?values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  ([\d.-]+) 0 0 0 ([\d.-]+)"', f11, re.S)
    P["speck"] = dict(oct=int(m[1]), seed=int(m[2]), mul=m[3], add=m[4])
    m = re.search(r'baseFrequency="([\d. ]+)" numOctaves="(\d+)" seed="(\d+)" result="s".*?values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 ([\d.-]+) 0 ([\d.-]+)"', f11, re.S)
    P["streak"] = dict(freq=m[1], oct=int(m[2]), seed=int(m[3]), mul=m[4], add=m[5])
    P["speck"]["freq"] = 0.95  # the only f used by the locked + NF1 cards (toner11(...,.25,.95) in the zine "halftone" style); see CARD_TEXTURES.md
    # f12_wax
    m = re.search(r'baseFrequency="([\d. ]+)" numOctaves="(\d+)" seed="(\d+)" result="n".*?values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  ([\d.-]+) 0 0 0 ([\d.-]+)".*?'
                  r'baseFrequency="([\d. ]+)" numOctaves="(\d+)" seed="(\d+)" result="d".*?scale="([\d.]+)"', f12, re.S)
    P["wax_skip"] = dict(freq=m[1], oct=int(m[2]), seed=int(m[3]), mul=m[4], add=m[5])
    P["wax_disp"] = dict(freq=m[6], oct=int(m[7]), seed=int(m[8]), scale=float(m[9]))
    return P


def jobs(P):
    s, k, w, d = P["speck"], P["streak"], P["wax_skip"], P["wax_disp"]
    return [
        dict(name="_zine_speck", size=512, freq=s["freq"], oct=s["oct"], seed=s["seed"], matrix=M3("%s 0 0 0 %s" % (s["mul"], s["add"]))),
        dict(name="_zine_streak", size=512, freq=k["freq"], oct=k["oct"], seed=k["seed"], matrix=M3("0 0 %s 0 %s" % (k["mul"], k["add"]))),
        dict(name="card_wax_skip", size=128, freq=w["freq"], oct=w["oct"], seed=w["seed"], matrix=M3("%s 0 0 0 %s" % (w["mul"], w["add"]))),
        dict(name="card_wax_disp", size=256, freq=d["freq"], oct=d["oct"], seed=d["seed"], matrix=DISP),
    ]


def page(js):
    cell, parts = 520, []
    for i, j in enumerate(js):
        x, y, S = (i % 4) * cell, (i // 4) * cell, j["size"]
        parts.append('<svg style="position:absolute;left:%dpx;top:%dpx" width="%d" height="%d" viewBox="0 0 %d %d"><defs>'
                     '<filter id="f%d" x="0" y="0" width="%d" height="%d" filterUnits="userSpaceOnUse" color-interpolation-filters="sRGB">'
                     '<feTurbulence type="fractalNoise" baseFrequency="%s" numOctaves="%d" seed="%d" stitchTiles="stitch"/>'
                     '<feColorMatrix type="matrix" values="%s"/></filter></defs><rect width="%d" height="%d" filter="url(#f%d)"/></svg>'
                     % (x, y, S, S, S, S, i, S, S, j["freq"], j["oct"], j["seed"], j["matrix"], S, S, i))
    rows = (len(js) + 3) // 4
    return "<!doctype html><meta charset=utf-8><style>html,body{margin:0;background:#000}svg{display:block}</style><body>" + "".join(parts), 4 * cell, rows * cell


def halftone_cell(p, r, tpu):
    """one lattice cell (p x p local units, texel per unit tpu): white dot r on black, 8x supersampled; the lattice is rotated 45 deg at sample time"""
    n, ss = int(round(p * tpu)), 8
    im = Image.new("L", (n * ss, n * ss), 0)
    c = n * ss / 2
    ImageDraw.Draw(im).ellipse([c - r * tpu * ss, c - r * tpu * ss, c + r * tpu * ss, c + r * tpu * ss], fill=255)
    return im.resize((n, n), Image.BOX)


HT = [("p6_r135", 6.0, 1.35), ("p6_r15", 6.0, 1.5), ("p6_r16", 6.0, 1.6), ("p6_r17", 6.0, 1.7), ("p55_r16", 5.5, 1.6)]


def bake():
    P = src()
    J = jobs(P)
    os.makedirs(WORK, exist_ok=True)
    raw = {}
    html, W, H = page(J)
    hp = os.path.join(WORK, "nf3_tex.html")
    open(hp, "w", encoding="utf-8").write(html)
    for sc, suf in ((1, ""), (2, "@2x")):
        png = os.path.join(WORK, "nf3_tex_%dx.png" % sc)
        pc.edge(["--screenshot=" + png, "--window-size=%d,%d" % (W, H + 200), "--force-device-scale-factor=%d" % sc], hp, 8000)
        im = Image.open(png).convert("RGB")
        for i, j in enumerate(J):
            x, y, S = (i % 4) * 520 * sc, (i // 4) * 520 * sc, j["size"] * sc
            raw[(j["name"], suf)] = im.crop((x, y, x + S, y + S))
    out = {}

    def save(name, suf, img):
        img.save(os.path.join(TEX, name + suf + ".png"))
    for suf in ("", "@2x"):
        sp = np.asarray(raw[("_zine_speck", suf)].convert("L"))
        st = np.asarray(raw[("_zine_streak", suf)].convert("L"))
        z = np.zeros(sp.shape + (3,), np.uint8)
        z[..., 0], z[..., 1] = sp, st
        save("card_zine_grain", suf, Image.fromarray(z))
        # newsprint: the dark ground (#0d0e12) with the toner (#5d6370) speckle + streak (opacity .25) composited on it, no radial wash
        g = np.array([0x0d, 0x0e, 0x12], np.float32)
        t = np.array([0x5d, 0x63, 0x70], np.float32)
        a_sp, a_st = sp[..., None] / 255.0, st[..., None] / 255.0 * 0.25
        c = g + (t - g) * a_st  # streak first (feMerge order: ss under g)
        c = c + (t - c) * a_sp
        save("card_newsprint", suf, Image.fromarray(np.clip(c + .5, 0, 255).astype(np.uint8)))
        save("card_wax_skip", suf, raw[("card_wax_skip", suf)].convert("L"))
        save("card_wax_disp", suf, raw[("card_wax_disp", suf)])
    for tag, p, r in HT:
        for suf, tpu in (("", 4), ("@2x", 8)):
            save("card_halftone_" + tag, suf, halftone_cell(p, r, tpu))
    ent = {}
    s, k, w, d = P["speck"], P["streak"], P["wax_skip"], P["wax_disp"]
    ent["card_zine_grain"] = dict(size_1x=512, size_2x=1024, units="1 texel per local unit at 1x", channels="R = speckle alpha, G = streak alpha, B 0", seamless=True,
                                  colour="#5d6370", streak_opacity=0.25, speck=dict(freq=s["freq"], oct=s["oct"], seed=s["seed"], alpha="clamp(%s*R + %s)" % (s["mul"], s["add"])),
                                  streak=dict(freq=k["freq"], oct=k["oct"], seed=k["seed"], alpha="clamp(%s*B + %s)" % (k["mul"], k["add"])),
                                  src="fw11_lib.js filters11 tn (zine11 style halftone: toner11(-r,-r,2r,2r,spk,.25,.95))")
    ent["card_newsprint"] = dict(size_1x=512, size_2x=1024, channels="RGB opaque", seamless=True, colour_ground="#0d0e12", colour_toner="#5d6370",
                                 note="ground + toner speckle + streak (.25) pre-composited; the radial wash zw11 is NOT baked (draw as gradient, see CARD_TEXTURES.md)")
    ent["card_wax_skip"] = dict(size_1x=128, size_2x=256, channels="grey = coverage mask", seamless=True, freq=w["freq"], oct=w["oct"], seed=w["seed"],
                                alpha="clamp(%s*R + %s)" % (w["mul"], w["add"]), src="fw12_lib.js filters12 f12_wax (first turbulence)")
    ent["card_wax_disp"] = dict(size_1x=256, size_2x=512, channels="RG displacement, B 128", seamless=True, freq=d["freq"], oct=d["oct"], seed=d["seed"],
                                scale=d["scale"], offset_px="scale * (RG - 0.5) in local units", src="fw12_lib.js filters12 f12_wax (second turbulence + feDisplacementMap)")
    for tag, p, r in HT:
        ent["card_halftone_" + tag] = dict(cell_units=p, dot_radius_units=r, size_1x=int(p * 4), size_2x=int(p * 8), channels="grey: dot 255 on 0",
                                           texels_per_unit_1x=4, texels_per_unit_2x=8, lattice_rotation_deg=45, src="fw9_lib.js dotPat9(id, base, dot, r, p, 45)")
    jp = os.path.join(TEX, "textures.json")
    T = json.load(open(jp, encoding="utf-8"))
    for key in [k2 for k2 in T["textures"] if k2.startswith("card_")]:
        del T["textures"][key]
    for key, v in ent.items():
        v["file_1x"], v["file_2x"] = "refs/textures/%s.png" % key, "refs/textures/%s@2x.png" % key
        T["textures"][key] = v
    json.dump(T, open(jp, "w", encoding="utf-8"), indent=1)
    print("baked", len(ent))


# ---------------------------------------------------------------- check
def b64(img):
    b = io.BytesIO()
    img.save(b, "PNG")
    return "data:image/png;base64," + base64.b64encode(b.getvalue()).decode()


def tiled(name, n_units, rgba_fn):
    """the @2x tile repeated to cover n_units local units at 2 texels per unit (feImage cannot tile)"""
    im = np.asarray(Image.open(os.path.join(TEX, name + "@2x.png")))
    reps = int(np.ceil(n_units * 2 / im.shape[0]))
    t = np.tile(im, (reps, reps) + (1,) * (im.ndim - 2))
    return b64(Image.fromarray(rgba_fn(t)))


def build_variants(svg):
    """replace the noise primitives of f11tn / f12_wax / f14_sp with feImage tiles (colour matrices kept / folded into the bake)."""
    N = 520  # local units covered (card local box is about +-232)
    X = -N / 2
    fi = lambda href, res: '<feImage href="%s" x="%d" y="%d" width="%d" height="%d" preserveAspectRatio="none" result="%s"/>' % (href, X, X, N, N, res)
    # --- zine toner: g = speckle alpha in colour, ss = streak alpha*.25
    def rgba_col(rgb, ch, mulA=1.0):
        def f(t):
            a = (t[..., ch].astype(np.float32) * mulA).clip(0, 255).astype(np.uint8)
            o = np.zeros(t.shape[:2] + (4,), np.uint8)
            o[..., 0], o[..., 1], o[..., 2], o[..., 3] = rgb[0], rgb[1], rgb[2], a
            return o
        return f
    speck = tiled("card_zine_grain", N, rgba_col((0x5d, 0x63, 0x70), 0))
    streak = tiled("card_zine_grain", N, rgba_col((0x5d, 0x63, 0x70), 1, 0.25))

    svg = re.sub(r'(<filter id="f11tn[0-9a-f]+"[^>]*>).*?</filter>',
                 lambda m: m[1] + fi(streak, "ss") + fi(speck, "g") + '<feMerge><feMergeNode in="ss"/><feMergeNode in="g"/></feMerge></filter>', svg, flags=re.S)
    # --- wax: mask (alpha = grey) then displacement
    def rgba_alpha(t):
        o = np.zeros(t.shape[:2] + (4,), np.uint8)
        o[..., 3] = t
        return o
    wmask = tiled("card_wax_skip", N, rgba_alpha)
    wdisp = tiled("card_wax_disp", N, lambda t: t)
    wax = (lambda head: head + fi(wmask, "m") + '<feComposite in="SourceGraphic" in2="m" operator="in" result="c"/>' + fi(wdisp, "d")
           + '<feDisplacementMap in="c" in2="d" scale="3.2" xChannelSelector="R" yChannelSelector="G"/></filter>')
    svg = re.sub(r'(<filter id="f12_wax"[^>]*>).*?</filter>', lambda m: wax(m[1]), svg, flags=re.S)
    # --- spray: the existing baked textures (PAINT_RECIPE): patch (grey = clamp(R+.56)), rough (RG disp), speck (grey dot alpha)
    def spray(i):
        patch = tiled("spray_patch_%d" % i, N, rgba_alpha_white)
        rough = tiled("spray_rough_%d" % i, N, lambda t: t)
        spk = tiled("spray_speck_%d" % i, N, rgba_alpha_white)
        return patch, rough, spk

    def rgba_alpha_white(t):
        o = np.full(t.shape[:2] + (4,), 255, np.uint8)
        o[..., 3] = t
        return o
    for i in range(3):
        ids = re.findall(r'<filter id="(f14_sp%d)"' % i, svg)
        if not ids:
            continue
        patch, rough, spk = spray(i)

        def rep(m, patch=patch, rough=rough, spk=spk):
            return (m[1] + fi(patch, "bm") + '<feComposite in="SourceGraphic" in2="bm" operator="arithmetic" k1="1" k2="0" k3="0" k4="0" result="pv"/>' + fi(rough, "g")
                    + '<feDisplacementMap in="pv" in2="g" scale="1.8" xChannelSelector="R" yChannelSelector="G" result="rough"/><feGaussianBlur in="rough" stdDeviation=".45" result="soft"/>'
                    '<feMorphology in="SourceAlpha" operator="dilate" radius="2" result="dil"/><feGaussianBlur in="dil" stdDeviation="3.5" result="halo"/>' + fi(spk, "dots")
                    + '<feComposite in="dots" in2="halo" operator="in" result="spk"/><feColorMatrix in="spk" type="matrix" values="1 0 0 0 0  0 1 0 0 0  0 0 1 0 0  0 0 0 .42 0" result="spk2"/>'
                    '<feMerge><feMergeNode in="spk2"/><feMergeNode in="soft"/></feMerge></filter>')
        svg = re.sub(r'(<filter id="f14_sp%d"[^>]*>).*?</filter>' % i, rep, svg, flags=re.S)
    return svg


def render_svgs(items, scale):
    """items: [(name, svg)] -> list of RGBA arrays (288 px cards at 1x), over transparent"""
    os.makedirs(WORK, exist_ok=True)
    out = []
    for name, svg in items:
        hp = os.path.join(WORK, "nf3_chk_%s.html" % name)
        open(hp, "w", encoding="utf-8").write('<!doctype html><meta charset=utf-8><style>html,body{margin:0;background:transparent}svg{display:block}</style><body>' + svg)
        png = os.path.join(WORK, "nf3_chk_%s.png" % name)
        pc.edge(["--screenshot=" + png, "--window-size=288,288", "--default-background-color=00000000", "--force-device-scale-factor=%d" % scale], hp, 8000)
        out.append(np.asarray(Image.open(png).convert("RGBA")))
    return out


def over_grey(a):
    al = a[..., 3:4] / 255.0
    return a[..., :3] * al + 128 * (1 - al)


def stats(a, b):
    d = np.abs(a - b)
    return dict(mean_abs=round(float(d.mean()), 3), p99=round(float(np.percentile(d, 99)), 2), max=round(float(d.max()), 1))


def check():
    vec = os.path.join(pc.OUT, "refs", "vector", "cards")
    ids = ["FORTIFY", "VIRUS", "DRAIN"]
    res, rows = {}, []
    for cid in ids:
        svg = pc.rd(os.path.join(vec, cid + ".svg"))
        ref = np.asarray(Image.open(os.path.join(pc.OUT, "refs", "cards", cid + ".png")).convert("RGBA"))
        full, tl = render_svgs([(cid + "_full", svg), (cid + "_tiles", build_variants(svg))], 1)
        r, f, t = over_grey(ref.astype(np.float32)), over_grey(full.astype(np.float32)), over_grey(tl.astype(np.float32))
        res[cid] = dict(full_svg_vs_ref=stats(f, r), tiles_vs_ref=stats(t, r), tiles_vs_full_svg=stats(t, f))
        rows.append((r, f, t))
    os.makedirs(SHEET_DIR, exist_ok=True)
    sheet = Image.new("RGB", (288 * 3 + 40, (288 + 10) * len(ids) + 10), (60, 60, 60))
    for i, row in enumerate(rows):
        for j, im in enumerate(row):
            sheet.paste(Image.fromarray(im.clip(0, 255).astype(np.uint8)), (10 + j * 298, 10 + i * 298))
    sheet.save(os.path.join(SHEET_DIR, "sheet.png"))
    json.dump({"note": "FORTIFY / VIRUS / DRAIN full card SVG (refs/vector/cards) rendered in Edge at 1x over grey 128; filters f11tn, f12_wax, f14_sp replaced by the @2x tiles "
                       "(feImage, tiled), f9_sh kept (blur+offset, no noise). 'ref' = refs/cards PNG. Noise is not phase-identical (stitched tiles), so mean/p99 are the measure.",
               "cards": res}, open(os.path.join(TEX, "card_textures_check.json"), "w"), indent=1)
    print(json.dumps(res, indent=1))


if __name__ == "__main__":
    {"bake": bake, "check": check}[sys.argv[1]]()
