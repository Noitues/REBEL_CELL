"""PK3 follow-up: refs/bands.json v3. Per region band = max(v2 band, Edge render of the exported vector (full.svg / card svg) vs the PK1 PNG x 1.25) for blur mean / p99;
edge SSIM min = min(v2, 1 - (1 - ssim_render) x 1.25). v2 kept in the file (`v2`). Run from art-pass: python tools/art_pipeline/port_export/export_bands_v3.py"""
import json, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
sys.path.insert(0, pc.FW_DIR)
import parity_v2 as pv
import export_vectors as ev
import export_calibrate as ec
import proof_paint as pp
import numpy as np
from PIL import Image

PORT, WORK = pc.OUT, os.path.join(pc.OUT, "work")
F = 1.25


def widen(b, s):
    nb = dict(b)
    nb["blur_mean"] = round(max(b["blur_mean"], s["blur_mean"] * F), 2)
    nb["blur_p99"] = round(max(b["blur_p99"], s["blur_p99"] * F), 2)
    nb["edge_ssim_min"] = round(min(b["edge_ssim_min"], 1 - (1 - s["edge_ssim"]) * F), 4)
    nb["render_floor"] = {"blur_mean": s["blur_mean"], "blur_p99": s["blur_p99"], "edge_ssim": s["edge_ssim"]}
    return nb


def main():
    bj = json.load(open(os.path.join(PORT, "refs", "bands.json")))
    if bj.get("version") == 3:
        v2 = bj["v2"]
    else:
        v2 = {"version": 2, "calibration": bj["calibration"], "sets": bj["sets"]}
    sets = json.loads(json.dumps(v2["sets"]))
    floors = {}
    for n in ec.STILLS:
        svg = open(os.path.join(PORT, "refs", "vector", "wheel", n, "full.svg"), encoding="utf-8").read()
        t = pp.render_stack("bands3_" + n, [svg], False)
        png = os.path.join(WORK, "pk3_full_%s.png" % n)
        Image.fromarray(np.round(t[..., :3] * 255).astype(np.uint8)).save(png)
        s = sets["wheel/" + n]
        names = {k: v["id"] for k, v in s["regions"].items() if k != "all"}
        mask = np.asarray(Image.open(os.path.join(PORT, "refs", "wheel", n + "_id.png")).convert("L"))
        ref, _ = pv.load(os.path.join(PORT, "refs", "wheel", n + ".png"))
        test, _ = pv.load(png)
        st = pv.evaluate(ref, test, mask, names, mask > 0)
        for k, b in s["regions"].items():
            if k in st:
                b2 = widen(b, st[k])
                s["regions"][k] = b2
        floors["wheel/" + n] = {k: v["blur_mean"] for k, v in st.items()}
        print(n, "max floor mean", max(floors["wheel/" + n].values()))
    layout = json.load(open(os.path.join(PORT, "cards_layout.json")))
    ids = [c["id"] for c in layout["cards"]]
    svgs = [open(os.path.join(PORT, "refs", "vector", "cards", c.replace(" ", "_") + ".svg"), encoding="utf-8").read() for c in ids]
    ims = ev.render_inline(svgs, 288, "pk3_cards_full", cols=8)
    for cid, im in zip(ids, ims):
        nm = cid.replace(" ", "_")
        png = os.path.join(WORK, "pk3_card_%s.png" % nm)
        im.save(png)
        s = sets["card/" + cid]
        names = dict(ec.CARD_REG)
        mask = np.asarray(Image.open(os.path.join(PORT, "refs", "cards", nm + "_id.png")).convert("L"))
        ref, ra = pv.load(os.path.join(PORT, "refs", "cards", nm + ".png"))
        test, ta = pv.load(png)
        allsel = (ra > 0) | (ta > 0)
        st = pv.evaluate(ref, test, mask, names, allsel)
        for k, b in s["regions"].items():
            if k in st:
                s["regions"][k] = widen(b, st[k])
    out = {"version": 3, "supersedes": "v2 (kept under `v2`)", "metric": bj["metric"],
           "calibration": {"method": "band = max(v2 band, x 1.25 of the Edge render of the exported vector (wheel: full.svg; card: refs/vector/cards/<ID>.svg) vs the PK1 PNG) for blur mean / p99; "
                                     "edge_ssim_min = min(v2, 1 - (1 - render ssim) x 1.25). Each region carries `render_floor`. Reason: that raster difference (1.3 to 1.9 mean on the wheel) is not reachable by any renderer.",
                           "factor": F},
           "sets": sets, "v2": v2}
    json.dump(out, open(os.path.join(PORT, "refs", "bands.json"), "w"), indent=1)
    print("v3 written", len(sets))


if __name__ == "__main__":
    main()
