"""PK2 item 5: region masks for cards, reseeded renders (cards; the wheel ones come from export_wheel_layers.py --only reseed) and refs/bands.json v2.
Bands = worst of 3 reseeds x 1.25 (mean, p99; edge SSIM deficit x 1.25). Run from art-pass: python tools/art_pipeline/port_export/export_calibrate.py [--only masks,render,bands]"""
import argparse, json, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
import parity_v2 as pv
import numpy as np
from PIL import Image, ImageDraw

WORK = os.path.join(pc.OUT, "work")
CARDS = os.path.join(pc.OUT, "refs", "cards")
WHEEL = os.path.join(pc.OUT, "refs", "wheel")
STILLS = ["idle", "idle_clean", "mid_sendit_corp_attack", "mid_sendit_ours_attack", "spin_end"]
CARD_REG = {"art": 1, "title": 2, "number": 3, "cost": 4, "icons": 5, "mark": 6}
KIND_REG = {"art": "art", "title": "title", "number": "number", "cost": "cost", "picto": "icons", "leaf": "icons", "tokrow": "icons", "word": "icons", "mark": "mark"}
FLOOR = {"blur_mean": 0.5, "blur_p99": 3.0, "ssim_deficit": 0.02}
FACTOR = 1.25


def card_masks():
    lay = json.load(open(os.path.join(pc.OUT, "cards_layout.json")))
    for c in lay["cards"]:
        im = Image.new("L", (288, 288), 0)
        d = ImageDraw.Draw(im)
        for kind in ("art", "icons", "number", "cost", "mark", "title"):  # later = on top
            for e in c["elements"]:
                if KIND_REG.get(e["kind"]) == kind:
                    x, y, w, h = e["bbox"]
                    d.rectangle((x, y, x + w, y + h), fill=CARD_REG[kind])
        im.save(os.path.join(CARDS, c["id"].replace(" ", "_") + "_id.png"))
    print("card masks", len(lay["cards"]))
    return [c["id"] for c in lay["cards"]]


def render_cards(ids, seeds=(0, 1, 2, 3)):
    import export_cards as ec
    files = pc.fw_files()
    cell, COLS = 288, 8
    for k in seeds:
        body = ("pk2Seed(%d);const rows=pkRows();let s='';rows.forEach((r,i)=>{s+=`<g transform=\"translate(${(i%%%d)*%d},${Math.floor(i/%d)*%d})\">${pkCard(r)}</g>`});"
                "document.body.innerHTML=svg9(%d,%d,s)" % (k, COLS, cell, COLS, cell, COLS * cell, ((len(ids) + COLS - 1) // COLS) * cell))
        js = pc.rd(os.path.join(pc.HERE, "pk2_layers.js")) + pc.rd(os.path.join(pc.HERE, "pk_cards_page.js"))
        p = ec.build("pk2_cards_seed%d" % k, "ground7=()=>\"\";" + js, body, files, bg="transparent")
        png = os.path.join(WORK, "pk2_cards_seed%d.png" % k)
        h = ((len(ids) + COLS - 1) // COLS) * cell
        pc.shot(p, png, COLS * cell, h + 100, transparent=True, budget=30000)
        im = Image.open(png).convert("RGBA")
        od = os.path.join(WORK, "reseed_cards", str(k))
        os.makedirs(od, exist_ok=True)
        for i, cid in enumerate(ids):
            x, y = (i % COLS) * cell, (i // COLS) * cell
            im.crop((x, y, x + cell, y + cell)).save(os.path.join(od, cid.replace(" ", "_") + ".png"))
        print("cards seed", k)


def stats_for(ref_p, test_p, mask_p, names):
    ref, ra = pv.load(ref_p)
    test, ta = pv.load(test_p)
    mask = np.asarray(Image.open(mask_p).convert("L"))
    allsel = ((ra > 0) | (ta > 0)) if ra is not None else (mask > 0)
    return pv.evaluate(ref, test, mask, names, allsel)


def band_from(worsts):
    """worsts: list of stats dicts (one per reseed) for one region -> band"""
    m = max(w["blur_mean"] for w in worsts)
    p = max(w["blur_p99"] for w in worsts)
    s = min(w["edge_ssim"] for w in worsts)
    return {"blur_mean": round(max(FLOOR["blur_mean"], m * FACTOR), 2), "blur_p99": round(max(FLOOR["blur_p99"], p * FACTOR), 2),
            "edge_ssim_min": round(1 - max(FLOOR["ssim_deficit"], (1 - s) * FACTOR), 4),
            "worst_reseed": {"blur_mean": round(m, 3), "blur_p99": round(p, 3), "edge_ssim": round(s, 4)}, "pixels": worsts[0]["pixels"]}


def do_bands(ids):
    wnames = {"wedge_%02d" % (i + 1): 1 + i for i in range(12)}
    wnames.update({"hub": 20, "needles": 21, "tags": 22, "drips": 23, "wheel_ring_gaps": 30})
    sets, sanity = {}, {}
    for n in STILLS:
        ref_p, mask_p = os.path.join(WHEEL, n + ".png"), os.path.join(WHEEL, n + "_id.png")
        per = [stats_for(ref_p, os.path.join(WORK, "reseed", str(k), n + ".png"), mask_p, wnames) for k in (1, 2, 3)]
        s0 = stats_for(ref_p, os.path.join(WORK, "reseed", "0", n + ".png"), mask_p, wnames)
        regs = {}
        for nm in per[0]:
            if all(nm in p for p in per):
                regs[nm] = dict(band_from([p[nm] for p in per]), id=wnames.get(nm, 0))
        sets["wheel/" + n] = {"ref": "refs/wheel/%s.png" % n, "mask": "refs/wheel/%s_id.png" % n, "size_px": [1920, 1080], "regions": regs}
        sanity["wheel/" + n] = {"seed0_vs_ref_max_blur_mean": max(v["blur_mean"] for v in s0.values()), "reseed_means": {nm: [p[nm]["blur_mean"] for p in per] for nm in list(per[0])[:3]}}
        print(n, "regions", len(regs), "seed0 max mean", sanity["wheel/" + n]["seed0_vs_ref_max_blur_mean"])
    cnames = {k: v for k, v in CARD_REG.items()}
    for cid in ids:
        nm = cid.replace(" ", "_")
        ref_p, mask_p = os.path.join(CARDS, nm + ".png"), os.path.join(CARDS, nm + "_id.png")
        per = [stats_for(ref_p, os.path.join(WORK, "reseed_cards", str(k), nm + ".png"), mask_p, cnames) for k in (1, 2, 3)]
        s0 = stats_for(ref_p, os.path.join(WORK, "reseed_cards", "0", nm + ".png"), mask_p, cnames)
        regs = {}
        for r in per[0]:
            if all(r in p for p in per):
                regs[r] = dict(band_from([p[r] for p in per]), id=cnames.get(r, 0))
        sets["card/" + cid] = {"ref": "refs/cards/%s.png" % nm, "mask": "refs/cards/%s_id.png" % nm, "size_px": [288, 288], "regions": regs}
        sanity["card/" + cid] = {"seed0_vs_ref_max_blur_mean": max(v["blur_mean"] for v in s0.values()) if s0 else None}
    out = {"version": 2,
           "supersedes": "refs/wheel/bands.json (PK1 proposal)",
           "metric": {"blur": "Gaussian sigma 4 px at 1x on RGB (RGBA composited over grey 128), mean and p99 over the region of |blur(ref) - blur(test)| (RGB mean, 0-255)",
                      "edge": "SSIM (Gaussian window sigma 2, L = 255) between the Sobel magnitudes (grey, pre-blur sigma 1.5, magnitude / 4 clipped 0-255), mean over the region",
                      "regions": "wheel: ids in <still>_id.png (wedge_NN = NN, hub 20, needles 21, tags 22, drips 23, ring gaps 30); cards: art 1, title 2, number 3, cost 4, icons 5 (picto, leaf, token row, word), mark 6 (bounding boxes from cards_layout.json, later kinds on top); plus 'all' computed by the script (wheel: id > 0; cards: alpha > 0)",
                      "pass": "blur_mean <= band.blur_mean AND blur_p99 <= band.blur_p99 AND edge_ssim >= band.edge_ssim_min",
                      "script": "tools/art_pipeline/port_export/parity_v2.py"},
           "calibration": {"method": "each reference re-rendered with 3 paint seeds (rng8 streams + feTurbulence seeds shifted, PK2S = 1, 2, 3); stats of ref vs each reseed; band = worst x 1.25 "
                                     "(blur_mean, blur_p99), edge_ssim_min = 1 - (1 - worst) x 1.25; floors blur_mean 0.5, blur_p99 3.0, ssim deficit 0.02. 'all' is banded too (wheel: mask id > 0; cards: alpha > 0): "
                                     "it is the entry named all in each set", "factor": FACTOR, "floors": FLOOR, "sanity": sanity},
           "sets": sets}
    json.dump(out, open(os.path.join(pc.OUT, "refs", "bands.json"), "w"), indent=1)
    print("bands sets", len(sets))


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="masks,render,bands")
    a = ap.parse_args()
    only = a.only.split(",")
    ids = card_masks() if "masks" in only else [c["id"] for c in json.load(open(os.path.join(pc.OUT, "cards_layout.json")))["cards"]]
    if "render" in only:
        render_cards(ids)
    if "bands" in only:
        do_bands(ids)
