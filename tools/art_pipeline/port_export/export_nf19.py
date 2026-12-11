"""NF19 talent wheel (Look B) port kit.  Run from art-pass:
    python tools/art_pipeline/port_export/export_nf19.py export  [--kit D:/rc_tmp/critic/nf19/kit]   copy the kit built by fw1 nf19_run.py into refs/perks/talent_wheel/ and write the golden
    python tools/art_pipeline/port_export/export_nf19.py compose --layout 1|2 --out wheel.png        rebuild one wheel from the kit files only
    python tools/art_pipeline/port_export/export_nf19.py check                                         recompose both golden wheels and compare with the stored composites
The compositor (compose_wheel) reads ONLY talent_wheel_look.json and the layer pngs next to it (numpy + PIL): it is the reference for the Godot port.
Diff numbers: per-pixel mean absolute difference over RGB (0..255) inside the wheel disc (radius 600 px of the 1216 canvas), mean and p99."""
import json, os, sys, shutil, argparse
sys.dont_write_bytecode = True
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
TW = os.path.join(ROOT, "docs", "handoff", "art_fw1", "port", "refs", "perks", "talent_wheel")
NF18 = r"D:/rc_tmp/critic/nf18/work"
W = 1216


def load(kit):
    return json.load(open(os.path.join(kit, "talent_wheel_look.json")))


def rgba(kit, rel):
    return np.array(Image.open(os.path.join(kit, rel)).convert("RGBA"), np.float32)


def over(canvas, pa, layer, px, py, scale=1.0):
    """straight-alpha RGBA layer (float 0..255) onto canvas (HxWx3 float) at native top-left (px, py), optional resample; pa = union paint alpha, updated"""
    if scale != 1.0:
        im = Image.fromarray(layer.astype(np.uint8), "RGBA")
        im = im.resize((max(1, int(round(layer.shape[1] * scale))), max(1, int(round(layer.shape[0] * scale)))), Image.LANCZOS)
        layer = np.array(im, np.float32)
    h, w = layer.shape[:2]
    x0, y0 = int(round(px)), int(round(py))
    cx0, cy0, cx1, cy1 = max(0, x0), max(0, y0), min(W, x0 + w), min(W, y0 + h)
    if cx1 <= cx0 or cy1 <= cy0:
        return
    sub = layer[cy0 - y0:cy1 - y0, cx0 - x0:cx1 - x0]
    a = sub[..., 3:4] / 255.0
    canvas[cy0:cy1, cx0:cx1] = canvas[cy0:cy1, cx0:cx1] * (1 - a) + sub[..., :3] * a
    pa[cy0:cy1, cx0:cx1] = pa[cy0:cy1, cx0:cx1] * (1 - a[..., 0]) + a[..., 0]


def drip(canvas, pa, atlas, look, fill, fmeta, d):
    """one drip stamp: atlas cell stretched in x to the drip width, tinted by the fill colour above the spawn point (see drips_rule in the json)"""
    rule = look["drips_rule"]
    cell = rule["atlas_cells"][d["variant"]]
    nominal, (ax, ay) = rule["nominal_width_px"], rule["anchor_px"]
    x, y = W / 2 + d["x"] * 2, W / 2 + d["y"] * 2                    # spawn, native px
    ox, oy = int(round(x - 5 - (W / 2 + fmeta["x"] * 2))), int(round(y - 18 - (W / 2 + fmeta["y"] * 2)))
    patch = fill[max(0, oy):max(0, oy) + 10, max(0, ox):max(0, ox) + 10]
    wgt = patch[..., 3:4] / 255.0
    tint = (patch[..., :3] * wgt).sum((0, 1)) / max(wgt.sum(), 1e-6) * 0.93 if wgt.sum() > 0 else np.array([128, 128, 128], np.float32)
    s = d["width"] * 2 / nominal
    c = atlas[cell["y"]:cell["y"] + cell["h"], cell["x"]:cell["x"] + cell["w"]]
    hl = c[..., 0:1] / 255.0
    lay = np.concatenate([tint[None, None, :] * (1 - hl) + 255.0 * hl, c[..., 3:4]], axis=2)
    im = Image.fromarray(np.clip(lay, 0, 255).astype(np.uint8), "RGBA").resize((max(1, int(round(cell["w"] * s))), cell["h"]), Image.LANCZOS)
    over(canvas, pa, np.array(im, np.float32), x - ax * s, y - 2 - ay)


def compose_wheel(kit, assign, with_ink=True, paper=True):
    """assign {slot id: talent id}; returns uint8 HxWx3. Order per slot: fill, drips, picto / name; then the ink multiply with the 0.45 coverage rule"""
    look = load(kit)
    canvas = np.array(Image.open(os.path.join(kit, "paper_page.png")).convert("RGB"), np.float32) if paper else np.full((W, W, 3), 238, np.float32)
    pa = np.zeros((W, W), np.float32)
    atlas = rgba(kit, look["drips_rule"]["atlas"]["png"])
    for s in sorted(look["slots"], key=lambda s: s["order"]):
        pid = assign.get(s["id"])
        if pid is None:
            continue
        fam = look["talents"][pid]["family"]
        fm = look["fills"][fam][s["id"]]
        fill = rgba(kit, fm["png"])
        over(canvas, pa, fill, W / 2 + fm["x"] * 2, W / 2 + fm["y"] * 2)
        for d in s["drips"]:
            drip(canvas, pa, atlas, look, fill, fm, d)
        if s["kind"] == "thin":
            nm = look["names"][pid][s["id"]]
            over(canvas, pa, rgba(kit, nm["png"]), W / 2 + nm["x"] * 2, W / 2 + nm["y"] * 2)
        else:
            pm = look["pictos"][pid]
            f = pm["scale"][s["id"]]
            cx, cy = s["picto"]["centre"]
            over(canvas, pa, rgba(kit, pm["png"]), W / 2 + (cx + f * pm["x"]) * 2, W / 2 + (cy + f * pm["y"]) * 2, f)
    if with_ink:
        ink = rgba(kit, look["ink"]["png"])
        a = ink[..., 3] / 255.0 * (1 - 0.45 * np.clip(pa, 0, 1))
        canvas = canvas * (1 - a[..., None] * (1 - ink[..., :3] / 255.0))
    return np.clip(canvas + 0.5, 0, 255).astype(np.uint8)


def disc():
    yy, xx = np.mgrid[0:W, 0:W]
    return np.hypot(xx - W / 2, yy - W / 2) <= 600


def blur(a, r=4):
    from PIL import ImageFilter
    return np.array(Image.fromarray(a).filter(ImageFilter.GaussianBlur(r)))


def diff_stats(a, b):
    """raw: per-pixel; blur: both images Gaussian-blurred (radius 4 px) first, which drops the spray speckle / drip position noise and keeps colour, shape and tone"""
    m = disc()
    out = {}
    for k, (x, y) in (("", (a, b)), ("blur_", (blur(a), blur(b)))):
        d = np.abs(x.astype(np.float32) - y.astype(np.float32)).mean(2)
        out[k + "mean"] = round(float(d[m].mean()), 3)
        out[k + "p99"] = round(float(np.percentile(d[m], 99)), 2)
    return out


def heat(a, b, gain=4.0):
    d = np.abs(a.astype(np.float32) - b.astype(np.float32)).mean(2)
    return Image.fromarray(np.clip(d * gain, 0, 255).astype(np.uint8), "L")


LAYOUT_NAMES = {"1": "all_filled", "2": "half_empty"}


def export(kit_src):
    if os.path.isdir(TW):
        shutil.rmtree(TW)
    os.makedirs(TW + "/golden")
    for sub in ("fill", "ink_slot", "picto", "names"):
        shutil.copytree(os.path.join(kit_src, sub), os.path.join(TW, sub))
    for f in ("paper_page.png", "ink_wheel.png", "drips_atlas.png", "talent_wheel_look.json"):
        shutil.copy(os.path.join(kit_src, f), TW)
    look = load(TW)
    golden = {"note": "kit composite (compose_wheel, kit files only) vs the NF18 render (D:/rc_tmp/critic/nf18/work/wheel_B<n>.png, fw1 3840afc02) and vs the same generator "
                      "with family-keyed paint seeds (what the baked fills are made from). Per-pixel mean |diff| over RGB 0..255 inside the wheel disc.", "layouts": {}}
    for n, nm in LAYOUT_NAMES.items():
        assign = look["layouts"]["golden_" + nm]
        comp = compose_wheel(TW, assign)
        Image.fromarray(comp).save(os.path.join(TW, "golden", "composite_%s.png" % nm), optimize=True)
        ref18 = np.array(Image.open(os.path.join(NF18, "wheel_B%s.png" % n)).convert("RGB"))
        Image.fromarray(ref18).save(os.path.join(TW, "golden", "nf18_render_%s.png" % nm), optimize=True)
        heat(comp, ref18).save(os.path.join(TW, "golden", "diff_x4_%s.png" % nm), optimize=True)
        e = {"assign": assign, "vs_nf18_render": diff_stats(comp, ref18)}
        refm = os.path.join(kit_src, "refs", "ref_B%s.png" % n)
        if os.path.exists(refm):
            e["vs_family_seed_render"] = diff_stats(comp, np.array(Image.open(refm).convert("RGB")))
        # without ink and drips-free regions would need more layers; the ink-less composite shows how much the paint alone differs
        golden["layouts"][nm] = e
        print(nm, e)
    # bands: allowed per-layout mean / p99 = measured x 1.25 (rounded up), the check recomposes and also requires the stored composite to be matched to <= 1 level
    for nm, e in golden["layouts"].items():
        v = e["vs_nf18_render"]
        e["band"] = {k + "_max": round(v[k] * 1.25 + 0.05, 2) for k in ("mean", "p99", "blur_mean", "blur_p99")}
    json.dump(golden, open(os.path.join(TW, "golden", "golden.json"), "w"), indent=1)
    with open(os.path.join(TW, "slots.svg"), "w") as f:   # vector: slot polygons, game units, y down, origin = wheel centre
        f.write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="-304 -304 608 608" width="608" height="608" fill="none" stroke="#2a3a88" stroke-width="1.5">' + chr(10))
        for sl in look["slots"]:
            f.write('<polygon id="%s" points="%s"/>' % (sl["id"], " ".join("%g,%g" % tuple(p) for p in sl["poly"])) + chr(10))
        f.write("</svg>" + chr(10))


def check():
    look, golden = load(TW), json.load(open(os.path.join(TW, "golden", "golden.json")))
    bad = 0
    for nm, e in golden["layouts"].items():
        comp = compose_wheel(TW, look["layouts"]["golden_" + nm])
        st = np.array(Image.open(os.path.join(TW, "golden", "composite_%s.png" % nm)).convert("RGB"))
        same = int(np.abs(comp.astype(int) - st.astype(int)).max()) <= 1
        ref = np.array(Image.open(os.path.join(TW, "golden", "nf18_render_%s.png" % nm)).convert("RGB"))
        d = diff_stats(comp, ref)
        ok = same and all(d[k] <= e["band"][k + "_max"] for k in ("mean", "p99", "blur_mean", "blur_p99"))
        print(nm, "OK" if ok else "FAIL", d, "composite reproduces:", same)
        bad += 0 if ok else 1
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["export", "compose", "check"])
    ap.add_argument("--kit", default=r"D:/rc_tmp/critic/nf19/kit")
    ap.add_argument("--layout", default="1")
    ap.add_argument("--out", default="wheel.png")
    a = ap.parse_args()
    if a.cmd == "export":
        export(a.kit)
    elif a.cmd == "compose":
        look = load(TW)
        Image.fromarray(compose_wheel(TW, look["layouts"]["golden_" + LAYOUT_NAMES[a.layout]])).save(a.out)
    else:
        check()
