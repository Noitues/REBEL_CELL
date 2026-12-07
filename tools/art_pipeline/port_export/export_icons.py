"""PK2 item 3: icons (refs/icons/svg/*.svg, png1x / png2x, icons.json). Called by export_vectors.py --only icons."""
import json, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
import export_vectors as ev
sys.path.insert(0, pc.WV_DIR)
import build_wv6 as m6

W1 = m6.w1
ICO = os.path.join(pc.OUT, "refs", "icons")


def main():
    engine = W1.b1.extract_engine(W1.b1.rd(W1.MOCK))
    html = W1.page(engine, "pk2Icons()")
    extra = "<script>" + pc.rd(os.path.join(pc.HERE, "pk2_layers.js")) + pc.rd(os.path.join(pc.HERE, "pk2_icons.js")) + "</script>"
    marker = "<script>Promise.all("
    html = html.replace(marker, extra + marker, 1)
    p = os.path.join(ev.WORK, "pk2_icons.html")
    open(p, "w", encoding="utf-8").write(html)
    ico = pc.dump_json(p, 30000)
    os.makedirs(os.path.join(ICO, "svg"), exist_ok=True)
    for sub in ("png1x", "png2x"):
        os.makedirs(os.path.join(ICO, sub), exist_ok=True)
    for i in ico:
        open(os.path.join(ICO, "svg", i["name"] + ".svg"), "w", encoding="utf-8").write(i["svg"])
    for scale, sub in ((1, "png1x"), (2, "png2x")):
        svgs = [i["svg"].replace('width="128" height="128"', 'width="%d" height="%d"' % (128 * scale, 128 * scale)) for i in ico]
        ims = ev.render_inline(svgs, 128 * scale, "pk2_icons_%dx" % scale, cols=12)
        for i, im in zip(ico, ims):
            im.save(os.path.join(ICO, sub, i["name"] + ".png"))
    meta = [{k: v for k, v in i.items() if k != "svg"} for i in ico]
    json.dump({"note": "viewBox -64 -64 128 128, drawn at size 100 (k = 1) centred; PNG 128 px (1x) and 256 px (2x), transparent. "
                       "picto_* = all PIC10 pictograms; wedge_<TYPE>_* = the category icons as the wheel draws them; tag_<GLYPH>_* = status glyphs on tags.",
               "icons": meta}, open(os.path.join(ICO, "icons.json"), "w"), indent=1)
    print("icons", len(ico))
