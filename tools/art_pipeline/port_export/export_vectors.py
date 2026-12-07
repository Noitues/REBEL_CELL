"""PK2 items 1 + 3: card vectors + role layers (refs/vector/cards/<ID>.svg, <ID>/<role>.svg, cards_layers.json) and icons
(refs/icons/ svg + png 1x/2x). Run from art-pass: python tools/art_pipeline/port_export/export_vectors.py [--only cards,icons,check] [--ids FORTIFY,...]
Generator is D:/rc_art/fw1 (read-only); hooks: pk_hooks.js (PK1) + pk2_layers.js + pk2_cards.js."""
import argparse, json, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
from PIL import Image, ImageChops
import numpy as np

WORK = os.path.join(pc.OUT, "work")
VEC = os.path.join(pc.OUT, "refs", "vector", "cards")
ICO = os.path.join(pc.OUT, "refs", "icons")


def page_file(name, extra, body, files, bg="transparent"):
    os.makedirs(WORK, exist_ok=True)
    p = os.path.join(WORK, name + ".html")
    with open(p, "w", encoding="utf-8") as f:
        f.write(pc.page(files, extra, body, bg=bg))
    return p


def js(n):
    return pc.rd(os.path.join(pc.HERE, n))


def do_cards(files, ids=None, batch=6):
    layout = json.load(open(os.path.join(pc.OUT, "cards_layout.json")))
    allids = [c["id"] for c in layout["cards"]]
    order = ["FORTIFY"] + [i for i in allids if i != "FORTIFY"]
    if ids:
        order = [i for i in order if i in ids]
    extra = "ground7=()=>\"\";" + js("pk_hooks.js") + js("pk_cards_page.js") + js("pk2_layers.js") + js("pk2_cards.js")
    res = []
    for b in range(0, len(order), batch):
        part = order[b:b + batch]
        p = page_file("pk2_cards_%d" % (b // batch), extra, "pk2Run(%s)" % json.dumps(part), files)
        got = pc.dump_json(p, 40000)
        res += got
        print("batch", b // batch, [g["id"] for g in got], [g.get("error", "")[:80] for g in got if "error" in g])
    os.makedirs(VEC, exist_ok=True)
    index = []
    for c in res:
        if "error" in c:
            index.append({"id": c["id"], "error": c["error"][:300]})
            continue
        nm = c["id"].replace(" ", "_")
        open(os.path.join(VEC, nm + ".svg"), "w", encoding="utf-8").write(c["svg"])
        d = os.path.join(VEC, nm)
        os.makedirs(d, exist_ok=True)
        for l in c["layers"]:
            fn = l["role"] + ".svg"
            open(os.path.join(d, fn), "w", encoding="utf-8").write(l.pop("svg"))
            l["file"] = "refs/vector/cards/%s/%s" % (nm, fn)
        meta = {k: c[k] for k in c if k not in ("svg",)}
        meta["full_svg"] = "refs/vector/cards/%s.svg" % nm
        meta["size_px"] = [288, 288]
        meta["z_order_note"] = "z_runs lists the roles in paint order (runs of consecutive leaves); a role can appear in several runs, so stacking whole role layers is exact only when no role is interleaved (see recompose in README)"
        json.dump(meta, open(os.path.join(d, "layers.json"), "w"), indent=1)
        index.append({"id": c["id"], "family": c["family"], "decomposed": c["decomposed"], "roles": [l["role"] for l in c["layers"]],
                      "interleaved": len(c["z_runs"]) > len(c["layers"]), "layers_json": "refs/vector/cards/%s/layers.json" % nm})
    json.dump({"note": "PK2 card vectors. Full SVG = the generator's card (288 x 288, transparent, 1x). Per-card layers.json: roles, files, z_runs, items "
                       "(kind, args, 2D matrix in card px = title transform), die_cut_paths. Text stays <text> (Godot's SVG importer drops text: draw titles / numbers from items).",
               "cards": index}, open(os.path.join(pc.OUT, "cards_layers.json"), "w"), indent=1)
    print("cards", len(index), "decomposed", sum(1 for i in index if i.get("decomposed")))


def render_inline(svgs, cell, name="pk2_inline", scale=1, cols=8):
    """render a list of standalone svg strings in one page (fonts loaded), return list of RGBA images (cell px each)"""
    fams, load = pc.fw_fonts()
    fl = "".join("&family=" + f for f in fams)[1:]
    loads = ",".join("document.fonts.load('900 40px \"%s\"')" % f for f in load)
    n = len(svgs)
    rows = (n + cols - 1) // cols
    html = ("<!doctype html><meta charset=utf-8><link rel=stylesheet href=\"https://fonts.googleapis.com/css2?%s&display=swap\">"
            "<style>html,body{margin:0;background:transparent}.c{position:absolute;width:%dpx;height:%dpx;overflow:hidden}svg{display:block}</style><body>" % (fl, cell, cell))
    for i, s in enumerate(svgs):
        html += "<div class=c style=\"left:%dpx;top:%dpx\">%s</div>" % ((i % cols) * cell, (i // cols) * cell, s)
    html += "<script>Promise.all([%s]).finally(()=>{document.title='ok'});</script>" % loads
    p = os.path.join(WORK, name + ".html")
    open(p, "w", encoding="utf-8").write(html)
    png = os.path.join(WORK, name + ".png")
    pc.shot(p, png, cols * cell, rows * cell + 100, transparent=True, budget=30000)
    im = Image.open(png).convert("RGBA")
    return [im.crop(((i % cols) * cell, (i // cols) * cell, (i % cols) * cell + cell, (i // cols) * cell + cell)) for i in range(n)]


def recompose(ids):
    out = {}
    for cid in ids:
        nm = cid.replace(" ", "_")
        meta = json.load(open(os.path.join(VEC, nm, "layers.json")))
        full = open(os.path.join(VEC, nm + ".svg"), encoding="utf-8").read()
        roles = [l["role"] for l in meta["layers"]]
        svgs = [full] + [open(os.path.join(VEC, nm, r + ".svg"), encoding="utf-8").read() for r in roles]
        ims = render_inline(svgs, 288, "pk2_recomp_" + nm, cols=len(svgs))
        ref = Image.open(os.path.join(pc.OUT, "refs", "cards", nm + ".png")).convert("RGBA")
        comp = Image.new("RGBA", (288, 288), (0, 0, 0, 0))
        for im in ims[1:]:
            comp = Image.alpha_composite(comp, im)

        def over_grey(a):
            g = Image.new("RGBA", a.size, (128, 128, 128, 255))
            return np.asarray(Image.alpha_composite(g, a).convert("RGB")).astype(np.float32)
        r, f, c = over_grey(ref), over_grey(ims[0]), over_grey(comp)
        d = lambda a, b: {"mean_abs": round(float(np.abs(a - b).mean()), 3), "p99": round(float(np.percentile(np.abs(a - b).mean(-1), 99)), 2),
                          "max": round(float(np.abs(a - b).max()), 1), "pixels_over_8": int((np.abs(a - b).mean(-1) > 8).sum())}
        out[cid] = {"layer_stack_vs_full_svg": d(c, f), "full_svg_vs_ref_png": d(f, r), "layer_stack_vs_ref_png": d(c, r), "roles_stacked": roles,
                    "interleaved": len(meta["z_runs"]) > len(roles), "z_runs": len(meta["z_runs"])}
        if len(meta["z_runs"]) > len(roles):  # exact z-order: stack by runs is not possible from role files; report only
            pass
        print(cid, json.dumps(out[cid]))
    json.dump(out, open(os.path.join(pc.OUT, "recompose_check.json"), "w"), indent=1)
    return out


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="cards,icons,check")
    ap.add_argument("--ids", default="")
    a = ap.parse_args()
    only = a.only.split(",")
    files = pc.fw_files()
    ids = [i for i in a.ids.split(",") if i] or None
    if "cards" in only:
        do_cards(files, ids)
    if "check" in only:
        recompose(ids or ["FORTIFY"])
    if "icons" in only:
        import export_icons
        export_icons.main()
