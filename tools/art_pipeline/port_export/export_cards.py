"""PK1 item 2 + 4a/4b: cards_layout.json (golden layout), refs/cards/<id>.png (card 1x), refs/pictos/<KEY>.png.
Run from art-pass: python tools/art_pipeline/port_export/export_cards.py [--only json,cards,pictos]"""
import argparse, os, sys, json
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
from PIL import Image


def build(name, extra, body, files, bg="#0a0c10"):
    wd = os.path.join(pc.OUT, "work")
    os.makedirs(wd, exist_ok=True)
    p = os.path.join(wd, name + ".html")
    with open(p, "w", encoding="utf-8") as f:
        f.write(pc.page(files, extra, body, bg=bg))
    return p


def slot_of(e, d):
    S, L, sc, cell = d["frame_units"]["SLOT13"], d["frame_units"]["LEAF13"], d["scale"], d["cell"]
    fx, fy = (e["cx"] - cell / 2) / sc, (e["cy"] - cell / 2) / sc
    S = dict(S); S.update({"leaf_" + k: v for k, v in L.items()}); S["centre"] = [0, 0]
    best = min(S.items(), key=lambda kv: (kv[1][0] - fx) ** 2 + (kv[1][1] - fy) ** 2)
    dist = ((best[1][0] - fx) ** 2 + (best[1][1] - fy) ** 2) ** .5
    return (best[0] if dist < 38 else "free"), round(fx, 1), round(fy, 1)


def do_json(files):
    hooks = pc.rd(os.path.join(pc.HERE, "pk_hooks.js"))
    cards_js = pc.rd(os.path.join(pc.HERE, "pk_cards_page.js"))
    p = build("pk_cards_json", hooks + cards_js, "pkRun()", files)
    d = pc.dump_json(p, 30000)
    for c in d["cards"]:
        for e in c["elements"]:
            e["slot"], e["frame_x"], e["frame_y"] = slot_of(e, d)
            if e["kind"] == "picto" and e["colour"] is None:
                e["colour"] = "#ffffff"  # white pictogram, ink outline #14161c
    d["tolerances"] = {"position_px": 2.0, "size_rel": 0.04, "rotation_deg": 2.0, "colour": "exact hex (fill), +-6 per channel after render",
                       "note": "cx,cy,bbox in card px at 1x (cell x cell, card centre = cell/2); frame_x/y in frame units (card px / scale); "
                               "scale = group scale from card root; rot_deg = accumulated rotation of the parent frame + the item's own rot arg"}
    d["source"] = {"generator": "D:/rc_art/fw1 art/fw1 tools/art_pipeline/fourwedge/ (FW22 chain)", "hooks": "tools/art_pipeline/port_export/pk_hooks.js"}
    with open(os.path.join(pc.OUT, "cards_layout.json"), "w", encoding="utf-8") as f:
        json.dump(d, f, indent=1)
    print("cards", len(d["cards"]), "elements", sum(len(c["elements"]) for c in d["cards"]))
    return d


COLS = 8


def do_cards(files, ids):
    cell = 288
    body = ("const rows=pkRows();let s='';rows.forEach((r,i)=>{s+=`<g transform=\"translate(${(i%%%d)*%d},${Math.floor(i/%d)*%d})\">${pkCard(r)}</g>`});"
            "document.body.innerHTML=svg9(%d,%d,s)" % (COLS, cell, COLS, cell, COLS * cell, ((len(ids) + COLS - 1) // COLS) * cell))
    # the cards page: no hooks (reference pixels come from the unmodified generator)
    js = pc.rd(os.path.join(pc.HERE, "pk_cards_page.js"))
    p = build("pk_cards_png", "ground7=()=>\"\";" + js, body.replace("PKC.CELL", str(cell)), files, bg="transparent")
    png = os.path.join(pc.OUT, "work", "pk_cards_all.png")
    h = ((len(ids) + COLS - 1) // COLS) * cell
    pc.shot(p, png, COLS * cell, h + 100, transparent=True, budget=30000)
    im = Image.open(png).convert("RGBA")
    od = os.path.join(pc.OUT, "refs", "cards")
    os.makedirs(od, exist_ok=True)
    for i, cid in enumerate(ids):
        x, y = (i % COLS) * cell, (i // COLS) * cell
        im.crop((x, y, x + cell, y + cell)).save(os.path.join(od, cid.replace(" ", "_") + ".png"))
    print("card pngs", len(ids))


def do_pictos(files):
    body = ("const K=Object.keys(PIC10).sort();const cs=160,cols=10;let s='';K.forEach((k,i)=>{s+=`<g transform=\"translate(${(i%cols)*cs+cs/2},${Math.floor(i/cols)*cs+cs/2})\">${picto9(k,0,0,110)}</g>`});"
            "window.PK_KEYS=K;document.body.innerHTML=svg9(cols*cs,Math.ceil(K.length/cols)*cs,s);"
            "const pre=document.createElement('pre');pre.id='pk_out';pre.textContent=JSON.stringify({keys:K,meta:K.map(k=>({key:k,nm:PIC10[k].nm,d:PIC10[k].d,cat:PIC10[k].c,t:PIC10[k].t||null}))});pre.style.display='none';document.body.appendChild(pre)")
    p = build("pk_pictos", "ground7=()=>\"\";", body, files, bg="transparent")
    meta = pc.dump_json(p, 20000)
    png = os.path.join(pc.OUT, "work", "pk_pictos_all.png")
    n = len(meta["keys"])
    pc.shot(p, png, 1600, ((n + 9) // 10) * 160 + 100, transparent=True, budget=20000)
    im = Image.open(png).convert("RGBA")
    od = os.path.join(pc.OUT, "refs", "pictos")
    os.makedirs(od, exist_ok=True)
    for i, k in enumerate(meta["keys"]):
        x, y = (i % 10) * 160, (i // 10) * 160
        im.crop((x, y, x + 160, y + 160)).save(os.path.join(od, k + ".png"))
    with open(os.path.join(od, "pictos.json"), "w") as f:
        json.dump({"size_px": 160, "draw_size_arg": 110, "note": "picto9(key,0,0,110) centred, transparent", "pictos": meta["meta"]}, f, indent=1)
    print("pictos", n)


def card_params(files):
    """live constants of the card generator -> work/pk_card_params.json (read by export_params.py)"""
    js = pc.rd(os.path.join(pc.HERE, "pk_cards_page.js"))
    body = ("const pre=document.createElement('pre');pre.id='pk_out';try{pre.textContent=JSON.stringify(pkCardParams())}catch(e){pre.textContent=JSON.stringify({error:String(e.stack)})};document.body.innerHTML='';document.body.appendChild(pre)")
    p = build("pk_card_params", js, body, files)
    d = pc.dump_json(p, 15000)
    json.dump(d, open(os.path.join(pc.OUT, "work", "pk_card_params.json"), "w"), indent=1)
    print("card params", list(d["consts"]))


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="json,cards,pictos,params")
    a = ap.parse_args()
    files = pc.fw_files()
    only = a.only.split(",")
    d = None
    if "json" in only:
        d = do_json(files)
    if "cards" in only:
        if d is None:
            d = json.load(open(os.path.join(pc.OUT, "cards_layout.json")))
        do_cards(files, [c["id"] for c in d["cards"]])
    if "pictos" in only:
        do_pictos(files)
    if "params" in only:
        card_params(files)
