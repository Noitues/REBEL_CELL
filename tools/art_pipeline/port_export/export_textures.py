"""PK3 item 1: the SVG filter outputs (feTurbulence based) captured as tileable textures with the generators' own filter parameters.
Writes refs/textures/<name>.png (1x) and <name>@2x.png (2x) + refs/textures/textures.json. Edge headless renders each feTurbulence with stitchTiles="stitch"
(the tile is the filter primitive subregion) and a feColorMatrix that carries the exact matrix the generator applies (color-interpolation-filters sRGB so the
numbers are raw). Parameters are read from the generator source by regex (wv1_lib.js filtersWV, fw14_lib.js filters14), not typed.
Run from art-pass: python tools/art_pipeline/port_export/export_textures.py"""
import json, os, re, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
import numpy as np
from PIL import Image

TEX = os.path.join(pc.OUT, "refs", "textures")
WORK = os.path.join(pc.OUT, "work")
GREY_A = "0 0 0 1 0  0 0 0 1 0  0 0 0 1 0  0 0 0 0 1"


def grey_from_a(mul, add):
    return "0 0 0 %s %s  0 0 0 %s %s  0 0 0 %s %s  0 0 0 0 1" % (mul, add, mul, add, mul, add)


def patch_grey(m):
    r = m.split()[15:20]  # alpha row: R G B A offset
    return " ".join("%s %s %s 0 %s " % (r[0], r[1], r[2], r[4]) for _ in range(3)) + " 0 0 0 0 1"


def src_params():
    """read the filter parameters from the generator files"""
    wv = pc.rd(os.path.join(pc.WV_DIR, "wv1_lib.js"))
    fw = pc.rd(os.path.join(pc.FW_DIR, "fw14_lib.js"))
    P = {}
    m = re.search(r'wvTorn\$\{k\}.*?baseFrequency="([\d.]+)" numOctaves="(\d+)" seed="\$\{(\d+)\+k\*(\d+)\}".*?scale="([\d.]+)"', wv)
    P["torn"] = dict(freq=float(m[1]), oct=int(m[2]), seed0=int(m[3]), seed_step=int(m[4]), scale=float(m[5]), n=4)
    m = re.search(r'wvTornP\$\{k\}.*?baseFrequency="([\d.]+)" numOctaves="(\d+)" seed="\$\{(\d+)\+k\*(\d+)\}".*?scale="([\d.]+)"', wv)
    P["tornP"] = dict(freq=float(m[1]), oct=int(m[2]), seed0=int(m[3]), seed_step=int(m[4]), scale=float(m[5]), n=4)
    m = re.search(r'id="wvGrain".*?baseFrequency="([\d.]+)" numOctaves="(\d+)" seed="(\d+)".*?values="([^"]+)"', wv)
    P["grain"] = dict(freq=float(m[1]), oct=int(m[2]), seed=int(m[3]), matrix=m[4])
    m = re.search(r'id="wvBlot".*?baseFrequency="([\d.]+)" numOctaves="(\d+)" seed="(\d+)".*?values="([^"]+)"', wv)
    P["blot"] = dict(freq=float(m[1]), oct=int(m[2]), seed=int(m[3]), matrix=m[4])
    f = fw[fw.index("function filters14"):fw.index("const SPRAY14")]
    ts = re.findall(r'<feTurbulence type="fractalNoise" baseFrequency="([\d.]+)" numOctaves="(\d+)" seed="\$\{(\d+)\+i\*?(\d*)\}?"? ?result="(\w+)"', f)
    ts = re.findall(r'baseFrequency="([\d.]+)" numOctaves="(\d+)" seed="\$\{(\d+)(?:\+i\*(\d+)|\+i)?\}" result="(\w+)"', f)
    P["spray"] = {}
    for fr, o, s0, st, res in ts:
        P["spray"][res] = dict(freq=float(fr), oct=int(o), seed0=int(s0), seed_step=int(st) if st else 1, n=3)
    P["spray"]["patch_matrix"] = re.search(r'in="b" type="matrix" values="([^"]+)"', f)[1]
    P["spray"]["dots_matrix"] = re.search(r'in="sp" type="matrix" values="([^"]+)"', f)[1]
    P["spray"]["rough_scale"] = float(re.search(r'in2="g" scale="([\d.]+)"', f)[1])
    P["spray"]["soft_blur"] = float(re.search(r'in="rough" stdDeviation="([\d.]+)"', f)[1])
    P["spray"]["halo_dilate"] = float(re.search(r'operator="dilate" radius="([\d.]+)"', f)[1])
    P["spray"]["halo_blur"] = float(re.search(r'in="dil" stdDeviation="([\d.]+)"', f)[1])
    P["spray"]["speck_alpha"] = float(re.search(r'values="1 0 0 0 0  0 1 0 0 0  0 0 1 0 0  0 0 0 ([\d.]+) 0"', f)[1])
    return P


def jobs(P):
    """list of (name, size, freq, oct, seed, matrix, kind, extra)"""
    J = []
    DISP = "1 0 0 0 0  0 1 0 0 0  0 0 0 0 .5  0 0 0 0 1"
    for key, name in (("torn", "torn"), ("tornP", "tornp")):
        p = P[key]
        for k in range(p["n"]):
            J.append(dict(name="%s_disp_%d" % (name, k), size=512, freq=p["freq"], oct=p["oct"], seed=p["seed0"] + k * p["seed_step"], matrix=DISP, kind="disp",
                          scale=p["scale"], use="%s: displacement map; offset_px = scale * (RG - 0.5), sampled at the pixel position; wedge index k = i %% 4" % key))
    g, b = P["grain"], P["blot"]
    gm = [x for x in g["matrix"].split()]
    # grain alpha row: last row of the matrix "0 0 0 -2.2 1.25"
    ga = gm[15:20]
    ba = b["matrix"].split()[15:20]
    J.append(dict(name="grain", size=256, freq=g["freq"], oct=g["oct"], seed=g["seed"], matrix=grey_from_a(ga[3], ga[4]), kind="mask",
                  use="wvGrain: grey = alpha of the dark grain layer; colour constant, layer opacity from the generator (o.grain, default .42)", colour_matrix=gm[:15]))
    J.append(dict(name="blot", size=512, freq=b["freq"], oct=b["oct"], seed=b["seed"], matrix=grey_from_a(ba[3], ba[4]), kind="mask",
                  use="wvBlot: grey = alpha of the pale blotch layer; colour white, layer opacity .28"))
    s = P["spray"]
    for k in range(3):
        J.append(dict(name="spray_patch_%d" % k, size=512, freq=s["b"]["freq"], oct=s["b"]["oct"], seed=s["b"]["seed0"] + k * s["b"]["seed_step"],
                      matrix=patch_grey(s["patch_matrix"]), kind="patch",
                      use="f14_sp: patchy opacity; multiply the stencil alpha by grey (= clamp(R + .56))"))
        J.append(dict(name="spray_rough_%d" % k, size=128, freq=s["g"]["freq"], oct=s["g"]["oct"], seed=s["g"]["seed0"] + k * s["g"]["seed_step"], matrix=DISP, kind="disp",
                      scale=s["rough_scale"], use="f14_sp: edge roughness displacement of the stencil (offset_px = 1.8 * (RG - 0.5)), then blur .45"))
        J.append(dict(name="spray_speck_%d" % k, size=256, freq=s["sp"]["freq"], oct=s["sp"]["oct"], seed=s["sp"]["seed0"] + k * s["sp"]["seed_step"],
                      matrix=grey_from_a(*s["dots_matrix"].split()[18:20]), kind="mask",
                      use="f14_sp: overspray specks; grey = dot alpha; multiply by the halo (stencil alpha dilated 2 px, blurred 3.5), colour white, alpha x .42"))
    return J


def build_page(js, scale_note):
    cols = 5
    cell = 512
    parts = []
    for i, j in enumerate(js):
        x, y = (i % cols) * cell, (i // cols) * cell
        S = j["size"]
        m = j["matrix"]
        parts.append(
            '<svg style="position:absolute;left:%dpx;top:%dpx" width="%d" height="%d" viewBox="0 0 %d %d"><defs>'
            '<filter id="f%d" x="0" y="0" width="%d" height="%d" filterUnits="userSpaceOnUse" color-interpolation-filters="sRGB">'
            '<feTurbulence type="fractalNoise" baseFrequency="%s" numOctaves="%d" seed="%d" stitchTiles="stitch"/>'
            '<feColorMatrix type="matrix" values="%s"/></filter></defs><rect width="%d" height="%d" filter="url(#f%d)"/></svg>'
            % (x, y, S, S, S, S, i, S, S, j["freq"], j["oct"], j["seed"], m, S, S, i))
    rows = (len(js) + cols - 1) // cols
    return "<!doctype html><meta charset=utf-8><style>html,body{margin:0;background:#000}svg{display:block}</style><body>" + "".join(parts), cols * cell, rows * cell


def main():
    os.makedirs(TEX, exist_ok=True)
    os.makedirs(WORK, exist_ok=True)
    P = src_params()
    J = jobs(P)
    meta = {}
    for batch in range(0, len(J), 10):
        js = J[batch:batch + 10]
        html, W, H = build_page(js, "")
        hp = os.path.join(WORK, "pk3_tex_%d.html" % batch)
        open(hp, "w", encoding="utf-8").write(html)
        for sc, suffix in ((1, ""), (2, "@2x")):
            png = os.path.join(WORK, "pk3_tex_%d_%dx.png" % (batch, sc))
            pc.edge(["--screenshot=" + png, "--window-size=%d,%d" % (W, H + 200), "--force-device-scale-factor=%d" % sc], hp, 8000)
            im = Image.open(png).convert("RGB")
            for i, j in enumerate(js):
                x, y, S = (i % 5) * 512 * sc, (i // 5) * 512 * sc, j["size"] * sc
                t = im.crop((x, y, x + S, y + S))
                if j["kind"] in ("mask", "patch"):
                    t = t.convert("L")
                t.save(os.path.join(TEX, j["name"] + suffix + ".png"))
    for j in J:
        a = np.asarray(Image.open(os.path.join(TEX, j["name"] + ".png"))).astype(np.float32)
        b = np.asarray(Image.open(os.path.join(TEX, j["name"] + "@2x.png")).resize((j["size"], j["size"]), Image.BOX)).astype(np.float32)
        c = float(np.corrcoef(a.ravel(), b.ravel())[0, 1])
        meta[j["name"]] = {k: v for k, v in j.items() if k not in ("name",)}
        meta[j["name"]].update({"file_1x": "refs/textures/%s.png" % j["name"], "file_2x": "refs/textures/%s@2x.png" % j["name"],
                                "size_1x": j["size"], "size_2x": j["size"] * 2, "channels": "RG displacement (B = 128)" if j["kind"] == "disp" else "grey",
                                "mean_1x": round(float(a.mean()), 2), "corr_1x_vs_2x_boxdown": round(c, 3)})
    json.dump({"params_read_from_generators": P, "textures": meta, "tile": "all stitched (seamless when repeated); world size of one tile = size_1x px at 1x"},
              open(os.path.join(TEX, "textures.json"), "w"), indent=1)
    print(len(J), "textures")


if __name__ == "__main__":
    main()
