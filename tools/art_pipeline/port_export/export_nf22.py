"""NF22 talent wheel (Look B, NF21 C-blended spray) port kit.  Run from art-pass:
    python tools/art_pipeline/port_export/export_nf22.py export [--kit D:/rc_tmp/critic/nf22/kit]   copy the kit built by fw1 nf22_run.py into refs/perks/talent_wheel/ and write the golden
    python tools/art_pipeline/port_export/export_nf22.py compose --layout 1|2 --out wheel.png      rebuild one wheel from the kit files only
    python tools/art_pipeline/port_export/export_nf22.py check                                       recompose both golden wheels and compare with the stored composites
compose_wheel22 reads ONLY talent_wheel_look.json and the layer pngs next to it (numpy + PIL). It extends export_nf19.compose_wheel with: drip tint / clash colour,
and the fleck pass (pass 2) between the fills and the pictos / names. Reference = the NF21 render (D:/rc_tmp/critic/nf21/work/wheel_C21_<n>.png, fw1 87a0bbbd8)."""
import json, os, sys, shutil, argparse
sys.dont_write_bytecode = True
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from export_nf19 import W, TW, load, rgba, over, diff_stats, heat, LAYOUT_NAMES

NF21 = r"D:/rc_tmp/critic/nf21/work"


def hexrgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32)


def drip22(canvas, pa, atlas, look, fill, fmeta, d, colour):
    """as export_nf19.drip, but colour (RGB 0..255, already x0.93) replaces the sampled tint when not None"""
    rule = look["drips_rule"]
    cell = rule["atlas_cells"][d["variant"]]
    nominal, (ax, ay) = rule["nominal_width_px"], rule["anchor_px"]
    x, y = W / 2 + d["x"] * 2, W / 2 + d["y"] * 2
    if colour is None:
        ox, oy = int(round(x - 5 - (W / 2 + fmeta["x"] * 2))), int(round(y - 18 - (W / 2 + fmeta["y"] * 2)))
        patch = fill[max(0, oy):max(0, oy) + 10, max(0, ox):max(0, ox) + 10]
        wgt = patch[..., 3:4] / 255.0
        colour = (patch[..., :3] * wgt).sum((0, 1)) / max(wgt.sum(), 1e-6) * 0.93 if wgt.sum() > 0 else np.array([128, 128, 128], np.float32)
    s = d["width"] * 2 / nominal
    c = atlas[cell["y"]:cell["y"] + cell["h"], cell["x"]:cell["x"] + cell["w"]]
    hl = c[..., 0:1] / 255.0
    lay = np.concatenate([colour[None, None, :] * (1 - hl) + 255.0 * hl, c[..., 3:4]], axis=2)
    im = Image.fromarray(np.clip(lay, 0, 255).astype(np.uint8), "RGBA").resize((max(1, int(round(cell["w"] * s))), cell["h"]), Image.LANCZOS)
    over(canvas, pa, np.array(im, np.float32), x - ax * s, y - 2 - ay)


def clash_slot(look, assign):
    cl = look["drips_rule"]["clash"]
    order = {s["id"]: s["order"] for s in look["slots"]}
    s = min(assign, key=lambda l: (cl["rank"][assign[l]][l], order[l]))
    cyc = cl["family_cycle"]
    f = cyc[(cyc.index(look["talents"][assign[s]]["family"]) + 2) % 4]
    return s, hexrgb(look["families"][f]["hues"][cl["hue"]]) * 0.93


def compose_wheel22(kit, assign, with_ink=True, paper=True):
    look = load(kit)
    canvas = np.array(Image.open(os.path.join(kit, "paper_page.png")).convert("RGB"), np.float32) if paper else np.full((W, W, 3), 238, np.float32)
    pa = np.zeros((W, W), np.float32)
    atlas = rgba(kit, look["drips_rule"]["atlas"]["png"])
    slots = sorted(look["slots"], key=lambda s: s["order"])
    cslot, ccol = clash_slot(look, assign)
    for s in slots:                                   # pass 1: fill + drips
        pid = assign.get(s["id"])
        if pid is None:
            continue
        fam = look["talents"][pid]["family"]
        fm = look["fills"][fam][s["id"]]
        fill = rgba(kit, fm["png"])
        over(canvas, pa, fill, W / 2 + fm["x"] * 2, W / 2 + fm["y"] * 2)
        for i, d in enumerate(s["drips"]):
            col = None
            if d["tint"] > 0:
                col = hexrgb(look["families"][fam]["hues"][d["tint"]]) * 0.93
            if s["id"] == cslot and i == 0:
                col = ccol
            drip22(canvas, pa, atlas, look, fill, fm, d, col)
    for s in slots:                                   # pass 2: flecks
        pid = assign.get(s["id"])
        if pid is None:
            continue
        fk = look["flecks"][look["talents"][pid]["family"]][s["id"]]
        over(canvas, pa, rgba(kit, fk["png"]), W / 2 + fk["x"] * 2, W / 2 + fk["y"] * 2)
    for s in slots:                                   # pass 3: picto / name
        pid = assign.get(s["id"])
        if pid is None:
            continue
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


def slots_svg(look, path):
    with open(path, "w") as f:   # vector: slot polygons, game units, y down, origin = wheel centre
        f.write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="-304 -304 608 608" width="608" height="608" fill="none" stroke="#2a3a88" stroke-width="1.5">' + chr(10))
        for sl in look["slots"]:
            f.write('<polygon id="%s" points="%s"/>' % (sl["id"], " ".join("%g,%g" % tuple(p) for p in sl["poly"])) + chr(10))
        f.write("</svg>" + chr(10))


def export(kit_src):
    if os.path.isdir(TW):
        shutil.rmtree(TW)
    os.makedirs(TW + "/golden")
    for sub in ("fill", "fleck", "ink_slot", "picto", "names"):
        shutil.copytree(os.path.join(kit_src, sub), os.path.join(TW, sub))
    for f in ("paper_page.png", "ink_wheel.png", "drips_atlas.png", "talent_wheel_look.json"):
        shutil.copy(os.path.join(kit_src, f), TW)
    look = load(TW)
    golden = {"note": "kit composite (compose_wheel22, kit files only) vs the NF21 render (D:/rc_tmp/critic/nf21/work/wheel_C21_<n>.png, fw1 87a0bbbd8, same seeds and layouts as "
                      "the NF19 golden). Per-pixel mean |diff| over RGB 0..255 inside the wheel disc.", "layouts": {}}
    for n, nm in LAYOUT_NAMES.items():
        assign = look["layouts"]["golden_" + nm]
        comp = compose_wheel22(TW, assign)
        Image.fromarray(comp).save(os.path.join(TW, "golden", "composite_%s.png" % nm), optimize=True)
        ref = np.array(Image.open(os.path.join(NF21, "wheel_C21_%s.png" % n)).convert("RGB"))
        Image.fromarray(ref).save(os.path.join(TW, "golden", "nf21_render_%s.png" % nm), optimize=True)
        heat(comp, ref).save(os.path.join(TW, "golden", "diff_x4_%s.png" % nm), optimize=True)
        e = {"assign": assign, "clash": look["layouts_clash"]["golden_" + nm], "vs_nf21_render": diff_stats(comp, ref)}
        e["band"] = {k + "_max": round(e["vs_nf21_render"][k] * 1.25 + 0.05, 2) for k in ("mean", "p99", "blur_mean", "blur_p99")}
        golden["layouts"][nm] = e
        print(nm, e["vs_nf21_render"])
    json.dump(golden, open(os.path.join(TW, "golden", "golden.json"), "w"), indent=1)
    slots_svg(look, os.path.join(TW, "slots.svg"))


def check():
    look, golden = load(TW), json.load(open(os.path.join(TW, "golden", "golden.json")))
    bad = 0
    for nm, e in golden["layouts"].items():
        comp = compose_wheel22(TW, look["layouts"]["golden_" + nm])
        st = np.array(Image.open(os.path.join(TW, "golden", "composite_%s.png" % nm)).convert("RGB"))
        same = int(np.abs(comp.astype(int) - st.astype(int)).max()) <= 1
        ref = np.array(Image.open(os.path.join(TW, "golden", "nf21_render_%s.png" % nm)).convert("RGB"))
        d = diff_stats(comp, ref)
        ok = same and all(d[k] <= e["band"][k + "_max"] for k in ("mean", "p99", "blur_mean", "blur_p99"))
        print(nm, "OK" if ok else "FAIL", d, "composite reproduces:", same)
        bad += 0 if ok else 1
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["export", "compose", "check"])
    ap.add_argument("--kit", default=r"D:/rc_tmp/critic/nf22/kit")
    ap.add_argument("--layout", default="1")
    ap.add_argument("--out", default="wheel.png")
    a = ap.parse_args()
    if a.cmd == "export":
        export(a.kit)
    elif a.cmd == "compose":
        look = load(TW)
        Image.fromarray(compose_wheel22(TW, look["layouts"]["golden_" + LAYOUT_NAMES[a.layout]])).save(a.out)
    else:
        check()
