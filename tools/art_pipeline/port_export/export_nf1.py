"""NF1 (overnight 2026-12-08): add the 20 NF1 cards to the port kit without touching the 65 locked entries.
Run from art-pass after export_cards.py --only json (which now reads the NF1 chain, pk_common.fw_files):
    python tools/art_pipeline/port_export/export_nf1.py [--only cards,pictos,masks,vectors,bands]
- refs/cards/<ID>.png (1x) and <ID>_id.png masks for the NF1 ids only; refs/pictos/<KEY>.png + pictos.json entries for POWERS, TOXIN
- refs/vector/cards/<ID>(.svg, /role svgs, layers.json) via export_vectors.do_cards(ids); cards_layers.json index merged (partial runs truncate it)
- refs/bands.json: v2 bands for the NF1 cards from 3 reseeds (export_calibrate method) + the v3 widening (export_bands_v3 method), merged."""
import argparse, json, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
import export_cards as ecards
import export_vectors as ev
from PIL import Image, ImageDraw

NEW_PICTOS = ["POWERS", "TOXIN"]


def nf1_ids():
    sys.path.insert(0, pc.FW_DIR)
    import build_nf1 as bn
    return list(bn.IDS)


def all_ids():
    return [c["id"] for c in json.load(open(os.path.join(pc.OUT, "cards_layout.json")))["cards"]]


def do_cards(files, ids):
    """render every card (pkRows order), save only the NF1 crops"""
    order = all_ids()
    cell, cols = 288, 8
    body = ("const rows=pkRows();let s='';rows.forEach((r,i)=>{s+=`<g transform=\"translate(${(i%%%d)*%d},${Math.floor(i/%d)*%d})\">${pkCard(r)}</g>`});"
            "document.body.innerHTML=svg9(%d,%d,s)" % (cols, cell, cols, cell, cols * cell, ((len(order) + cols - 1) // cols) * cell))
    p = ecards.build("pk_nf1_cards_png", "ground7=()=>\"\";" + pc.rd(os.path.join(pc.HERE, "pk_cards_page.js")), body, files, bg="transparent")
    png = os.path.join(pc.OUT, "work", "pk_nf1_cards_all.png")
    pc.shot(p, png, cols * cell, ((len(order) + cols - 1) // cols) * cell + 100, transparent=True, budget=30000)
    im = Image.open(png).convert("RGBA")
    for i, cid in enumerate(order):
        if cid in ids:
            x, y = (i % cols) * cell, (i // cols) * cell
            im.crop((x, y, x + cell, y + cell)).save(os.path.join(pc.OUT, "refs", "cards", cid + ".png"))
    print("card pngs", len(ids))


def do_pictos(files):
    cs = 160
    body = ("const K=%s;let s='';K.forEach((k,i)=>{s+=`<g transform=\"translate(${i*%d+%d},%d)\">${picto9(k,0,0,110)}</g>`});"
            "document.body.innerHTML=svg9(%d,%d,s)" % (json.dumps(NEW_PICTOS), cs, cs // 2, cs // 2, cs * len(NEW_PICTOS), cs))
    p = ecards.build("pk_nf1_pictos", "ground7=()=>\"\";", body, files, bg="transparent")
    png = os.path.join(pc.OUT, "work", "pk_nf1_pictos.png")
    pc.shot(p, png, cs * len(NEW_PICTOS), cs + 100, transparent=True)
    im = Image.open(png).convert("RGBA")
    od = os.path.join(pc.OUT, "refs", "pictos")
    for i, k in enumerate(NEW_PICTOS):
        im.crop((i * cs, 0, i * cs + cs, cs)).save(os.path.join(od, k + ".png"))
    pj = os.path.join(od, "pictos.json")
    d = json.load(open(pj))
    have = {m["key"] for m in d["pictos"]}
    meta = {"POWERS": {"key": "POWERS", "nm": "POWERS", "d": "power symbol: your power cards (NF1, ECHO CHAMBER)", "cat": "STATUS", "t": "new"},
            "TOXIN": {"key": "TOXIN", "nm": "TOXIN", "d": "poison flask with a skull (NF1, TOXIN)", "cat": "HEAL", "t": "new"}}
    for k in NEW_PICTOS:
        if k not in have:
            d["pictos"].append(meta[k])
    d["pictos"].sort(key=lambda m: m["key"])
    json.dump(d, open(pj, "w"), indent=1)
    print("pictos", NEW_PICTOS)


def do_masks(ids):
    import export_calibrate as ec
    lay = json.load(open(os.path.join(pc.OUT, "cards_layout.json")))
    for c in lay["cards"]:
        if c["id"] not in ids:
            continue
        im = Image.new("L", (288, 288), 0)
        d = ImageDraw.Draw(im)
        for kind in ("art", "icons", "number", "cost", "mark", "title"):
            for e in c["elements"]:
                if ec.KIND_REG.get(e["kind"]) == kind:
                    x, y, w, h = e["bbox"]
                    d.rectangle((x, y, x + w, y + h), fill=ec.CARD_REG[kind])
        im.save(os.path.join(ec.CARDS, c["id"] + "_id.png"))
    print("masks", len(ids))


def do_vectors(files, ids):
    idx_p = os.path.join(pc.OUT, "cards_layers.json")
    old = json.load(open(idx_p))
    ev.do_cards(files, ids)
    new = json.load(open(idx_p))
    keep = [c for c in old["cards"] if c["id"] not in ids]
    order = all_ids()
    merged = sorted(keep + new["cards"], key=lambda c: order.index(c["id"]) if c["id"] in order else 999)
    old["cards"] = merged
    json.dump(old, open(idx_p, "w"), indent=1)
    print("cards_layers.json", len(merged), "entries")


def do_bands(ids):
    import export_calibrate as ec
    import export_bands_v3 as b3
    import parity_v2 as pv
    import numpy as np
    ec.render_cards(all_ids())  # reseeds 0..3 of every card (crops by pkRows order), work/ only
    bj_p = os.path.join(pc.OUT, "refs", "bands.json")
    bj = json.load(open(bj_p))
    cnames = dict(ec.CARD_REG)
    svgs = [open(os.path.join(ev.VEC, c + ".svg"), encoding="utf-8").read() for c in ids]
    ims = ev.render_inline(svgs, 288, "pk_nf1_bands_full", cols=8)
    for cid, im in zip(ids, ims):
        ref_p, mask_p = os.path.join(ec.CARDS, cid + ".png"), os.path.join(ec.CARDS, cid + "_id.png")
        per = [ec.stats_for(ref_p, os.path.join(ec.WORK, "reseed_cards", str(k), cid + ".png"), mask_p, cnames) for k in (1, 2, 3)]
        regs = {r: dict(ec.band_from([p[r] for p in per]), id=cnames.get(r, 0)) for r in per[0] if all(r in p for p in per)}
        v2set = {"ref": "refs/cards/%s.png" % cid, "mask": "refs/cards/%s_id.png" % cid, "size_px": [288, 288], "regions": regs}
        bj["v2"]["sets"]["card/" + cid] = v2set
        png = os.path.join(ec.WORK, "pk3_card_%s.png" % cid)
        im.save(png)
        mask = np.asarray(Image.open(mask_p).convert("L"))
        ref, ra = pv.load(ref_p)
        test, ta = pv.load(png)
        st = pv.evaluate(ref, test, mask, cnames, (ra > 0) | (ta > 0))
        s = json.loads(json.dumps(v2set))
        for k, b in s["regions"].items():
            if k in st:
                s["regions"][k] = b3.widen(b, st[k])
        bj["sets"]["card/" + cid] = s
    json.dump(bj, open(bj_p, "w"), indent=1)
    print("bands", len(ids), "card sets added; total sets", len(bj["sets"]))


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="cards,pictos,masks,vectors,bands")
    a = ap.parse_args()
    only = a.only.split(",")
    files = pc.fw_files()
    ids = nf1_ids()
    if "cards" in only:
        do_cards(files, ids)
    if "pictos" in only:
        do_pictos(files)
    if "masks" in only:
        do_masks(ids)
    if "vectors" in only:
        do_vectors(files, ids)
    if "bands" in only:
        do_bands(ids)
