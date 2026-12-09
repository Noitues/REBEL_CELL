"""NF7 (2026-12-09): EXPOSED glyph C (three arrows in onto a dot, MARK colour) into the kit: the EXPOSED clover N slot, WILDFIRE row 2 (EXPOSED instead of +SWORD), picto_EXPOSED in refs/icons.
Every other card is byte-equal. Run from art-pass (the fw1 build chain is read through pk_common.fw_files -> build_nf7.NF7_KIT_FILES):
    python tools/art_pipeline/port_export/export_nf7.py [--only layout,cards,masks,vectors,bands,icons,sheet]
Same steps as export_nf6.py for the ids EXPOSED + WILDFIRE; icons adds picto_EXPOSED only (svg, png1x, png2x, icons.json). Sheet: D:/rc_tmp/critic/nf7/sheet.png
(needs fw1 build_nf7.py --out D:/rc_tmp/critic/nf7)."""
import argparse, json, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
import export_cards as ecards
import export_vectors as ev
import export_nf1 as e1
import export_nf6 as e6

IDS = ["EXPOSED", "WILDFIRE"]
OUT = r"D:/rc_tmp/critic/nf7"
ICO = os.path.join(pc.OUT, "refs", "icons")
e6.IDS = IDS  # do_layout reads the module-level IDS


def pic10_defs():
    s = pc.rd(os.path.join(pc.FW_DIR, "nf7_cards.js"))
    return s[s.index("PIC10.EXPOSED="):s.index("(()=>{const i=ROWS16")]


def do_icons():
    sys.path.insert(0, pc.WV_DIR)
    import build_wv6 as m6
    W1 = m6.w1
    engine = W1.b1.extract_engine(W1.b1.rd(W1.MOCK))
    html = W1.page(engine, "pk2Icons()")
    extra = "<script>" + pic10_defs() + pc.rd(os.path.join(pc.HERE, "pk2_layers.js")) + pc.rd(os.path.join(pc.HERE, "pk2_icons.js")) + "</script>"
    marker = "<script>Promise.all("
    html = html.replace(marker, extra + marker, 1)
    p = os.path.join(ev.WORK, "pk_nf7_icons.html")
    open(p, "w", encoding="utf-8").write(html)
    ico = [i for i in pc.dump_json(p, 30000) if i["name"] == "picto_EXPOSED"]
    assert len(ico) == 1, "picto_EXPOSED not produced"
    i = ico[0]
    open(os.path.join(ICO, "svg", i["name"] + ".svg"), "w", encoding="utf-8").write(i["svg"])
    for scale, sub in ((1, "png1x"), (2, "png2x")):
        svgs = [i["svg"].replace('width="128" height="128"', 'width="%d" height="%d"' % (128 * scale, 128 * scale))]
        for _, im in zip(ico, ev.render_inline(svgs, 128 * scale, "pk_nf7_icons_%dx" % scale, cols=1)):
            im.save(os.path.join(ICO, sub, i["name"] + ".png"))
    jp = os.path.join(ICO, "icons.json")
    d = json.load(open(jp))
    if i["name"] not in {m["name"] for m in d["icons"]}:
        d["icons"].append({k: v for k, v in i.items() if k != "svg"})
    pic = sorted((m for m in d["icons"] if m["group"] == "picto"), key=lambda m: m["name"])
    d["icons"] = pic + [m for m in d["icons"] if m["group"] != "picto"]
    json.dump(d, open(jp, "w"), indent=1)
    print("icons +picto_EXPOSED, total", len(d["icons"]))


def do_sheet():
    from PIL import Image, ImageDraw
    sys.path.insert(0, pc.FW_DIR)
    import build_fw1 as b1
    f, f2 = b1.font(26), b1.font(18)
    bg, pad = (10, 12, 16), 16
    op = lambda *a: Image.open(os.path.join(*a)).convert("RGBA")
    cards, wild, pics = op(OUT, "work", "cards.png"), op(OUT, "work", "wild.png"), op(OUT, "work", "pics.png")
    SW = 1700
    sh = Image.new("RGB", (SW, 1180), bg)
    d = ImageDraw.Draw(sh)

    def paste(im, x, y):
        b = Image.new("RGBA", im.size, bg + (255,))
        b.alpha_composite(im)
        sh.paste(b.convert("RGB"), (x, y))
    y = 12
    d.text((pad, y), "NF7 · EXPOSED status glyph C (three arrows in onto a dot, MARK colour) in the kit", fill=(244, 246, 250), font=f)
    y += 40
    d.text((pad, y), "(a) EXPOSED clover (new, left) | MARK card (right, for comparison). The N slot of EXPOSED is the glyph, the clover's other three leaves unchanged.", fill=(191, 240, 160), font=f2)
    y += 28
    paste(cards, pad, y)
    paste(wild, pad + 860, y)
    d.text((pad + 860, y + 404), "(b) WILDFIRE: EXPOSED shown as the glyph (was +SWORD); NF6 tint / overlap kept", fill=(191, 240, 160), font=f2)
    y += 440
    d.text((pad, y), "(c) picto_EXPOSED beside picto_MARK at 1x (128 px) and 2x (256 px), as exported to refs/icons", fill=(191, 240, 160), font=f2)
    y += 28
    paste(pics, pad, y)
    y += 270
    d.text((pad, y), "(d) hand size, sticker ~50 px wide (the card at 50 px, left; at 100 px, right)", fill=(191, 240, 160), font=f2)
    y += 28
    for k, nm in enumerate(("EXPOSED", "MARK")):
        c = cards.crop((k * 400, 0, k * 400 + 400, 400))
        paste(c.resize((50, 50), Image.LANCZOS), pad + k * 70, y + 20)
        paste(c.resize((100, 100), Image.LANCZOS), 300 + k * 120, y)
    w = wild
    paste(w.resize((50, 50), Image.LANCZOS), pad + 140, y + 20)
    paste(w.resize((100, 100), Image.LANCZOS), 300 + 240, y)
    d.text((pad, y + 110), "EXPOSED | MARK | WILDFIRE", fill=(142, 152, 168), font=f2)
    y += 140
    sh = sh.crop((0, 0, SW, y))
    sh.save(os.path.join(OUT, "sheet.png"))
    print("sheet", sh.size)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="layout,cards,masks,vectors,bands,icons,sheet")
    only = ap.parse_args().only.split(",")
    files = pc.fw_files() if set(only) - {"sheet", "icons"} else None
    if "layout" in only:
        e6.do_layout(files)
    if "cards" in only:
        e1.do_cards(files, IDS)
    if "masks" in only:
        e1.do_masks(IDS)
    if "vectors" in only:
        e1.do_vectors(files, IDS)
    if "bands" in only:
        e1.do_bands(IDS)
    if "icons" in only:
        do_icons()
    if "sheet" in only:
        do_sheet()
