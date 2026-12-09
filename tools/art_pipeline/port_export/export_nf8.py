"""NF8 (2026-12-09): the v22 CORRODE + THORNS cards (kit 87), pictograms CORRODE / THORNS / CHARGED in refs/icons, wheel status stickers CORRODE / THORNS / CHARGED
(refs/vector/wheel/stickers). Every other card and sticker is byte-equal. Run from art-pass (the fw1 chain is read through pk_common.fw_files -> build_nf8.NF8_KIT_FILES,
the wheel sticker page through the wv1 worktree's build_nf8_wheel.py):
    python tools/art_pipeline/port_export/export_nf8.py [--only layout,cards,masks,vectors,bands,icons,stickers,sheet]
Layout appends CORRODE, THORNS (86, 87) to cards_layout.json; cards / masks / vectors / bands are the NF1 steps for those two ids; icons adds picto_CORRODE / THORNS / CHARGED
(svg, png1x, png2x, icons.json); stickers writes refs/vector/wheel/stickers/. Sheet: D:/rc_tmp/critic/nf8/sheet.png (needs fw1 build_nf8.py --out D:/rc_tmp/critic/nf8)."""
import argparse, json, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
import export_cards as ecards
import export_vectors as ev
import export_nf1 as e1

IDS = ["CORRODE", "THORNS"]
PICS = ["CORRODE", "THORNS", "CHARGED"]
OUT = r"D:/rc_tmp/critic/nf8"
ICO = os.path.join(pc.OUT, "refs", "icons")
STK = os.path.join(pc.OUT, "refs", "vector", "wheel", "stickers")


def do_layout(files):
    p = os.path.join(pc.OUT, "cards_layout.json")
    old = json.load(open(p))
    new = ecards.do_json(files)
    have = [c["id"] for c in old["cards"]]
    nw = {c["id"]: c for c in new["cards"]}
    assert [c["id"] for c in new["cards"]][:len(have)] == have, "fresh run order differs from the kit"
    old["cards"] = old["cards"] + [nw[i] for i in IDS if i not in have]
    json.dump(old, open(p, "w", encoding="utf-8"), indent=1)
    print("layout", len(old["cards"]), "cards")


def icon_page_extra():
    return "<script>" + pc.rd(os.path.join(pc.FW_DIR, "nf8_pictos.js")) + pc.rd(os.path.join(pc.HERE, "pk2_layers.js")) + pc.rd(os.path.join(pc.HERE, "pk2_icons.js")) + "</script>"


def do_icons():
    sys.path.insert(0, pc.WV_DIR)
    import build_wv6 as m6
    W1 = m6.w1
    engine = W1.b1.extract_engine(W1.b1.rd(W1.MOCK))
    html = W1.page(engine, "pk2Icons()")
    marker = "<script>Promise.all("
    html = html.replace(marker, icon_page_extra() + marker, 1)
    p = os.path.join(ev.WORK, "pk_nf8_icons.html")
    open(p, "w", encoding="utf-8").write(html)
    ico = [i for i in pc.dump_json(p, 30000) if i["name"] in ["picto_" + k for k in PICS]]
    assert len(ico) == len(PICS), "pictos not produced"
    for i in ico:
        open(os.path.join(ICO, "svg", i["name"] + ".svg"), "w", encoding="utf-8").write(i["svg"])
    for scale, sub in ((1, "png1x"), (2, "png2x")):
        svgs = [i["svg"].replace('width="128" height="128"', 'width="%d" height="%d"' % (128 * scale, 128 * scale)) for i in ico]
        for i, im in zip(ico, ev.render_inline(svgs, 128 * scale, "pk_nf8_icons_%dx" % scale, cols=len(ico))):
            im.save(os.path.join(ICO, sub, i["name"] + ".png"))
    jp = os.path.join(ICO, "icons.json")
    d = json.load(open(jp))
    have = {m["name"] for m in d["icons"]}
    for i in ico:
        if i["name"] not in have:
            d["icons"].append({k: v for k, v in i.items() if k != "svg"})
    pic = sorted((m for m in d["icons"] if m["group"] == "picto"), key=lambda m: m["name"])
    d["icons"] = pic + [m for m in d["icons"] if m["group"] != "picto"]
    json.dump(d, open(jp, "w"), indent=1)
    print("icons +", PICS, "total", len(d["icons"]))


def do_stickers():
    sys.path.insert(0, pc.WV_DIR)
    import build_nf8_wheel as bw
    W1 = bw.w1
    engine = W1.b1.extract_engine(W1.b1.rd(W1.MOCK))
    html = bw.page(engine, "nf8Extract()")
    p = os.path.join(ev.WORK, "pk_nf8_stickers.html")
    open(p, "w", encoding="utf-8").write(html)
    items = pc.dump_json(p, 30000)
    os.makedirs(STK, exist_ok=True)
    wrap = lambda inner, w, h, defs: ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="%g %g %d %d" width="%d" height="%d">%s%s</svg>' % (-w / 2, -h / 2, w, h, w, h, defs, inner))
    index, svgs, names = [], [], []
    for it in items:
        name = "%s_%s_%s" % (it["kind"], it["style"], it["tag"])
        w, h = it["size"]["w"], it["size"]["h"]
        bw_, bh_ = w + 36, h + 36  # die-cut border, drop shadow and the tilt fit inside
        full = wrap(it["full"], bw_, bh_, it["defs"])
        open(os.path.join(STK, name + ".svg"), "w", encoding="utf-8").write(full)
        d = os.path.join(STK, name)
        os.makedirs(d, exist_ok=True)
        parts = []
        for pt in it["parts"]:
            fn = pt["role"] + ".svg"
            open(os.path.join(d, fn), "w", encoding="utf-8").write(wrap(pt["svg"], bw_, bh_, it["defs"]))
            parts.append({k: v for k, v in pt.items() if k != "svg"} | {"file": "refs/vector/wheel/stickers/%s/%s" % (name, fn)})
        index.append({"name": name, "kind": it["kind"], "count": it["count"], "style": it["style"], "harm_filled": it["harm"], "svg": "refs/vector/wheel/stickers/%s.svg" % name,
                      "png2x": "refs/vector/wheel/stickers/png/%s.png" % name, "tilt_transform": it["transform"], "box_px": [bw_, bh_], "sticker_size_px": [w, h], "parts_in_paint_order": parts})
        svgs.append(full.replace('width="%d" height="%d"' % (bw_, bh_), 'width="%d" height="%d"' % (bw_ * 2, bh_ * 2)))
        names.append(name)
    os.makedirs(os.path.join(STK, "png"), exist_ok=True)
    cell = max(max(i["box_px"]) for i in index) * 2
    for n, im in zip(names, ev.render_inline(svgs, cell, "pk_nf8_stickers_2x", cols=6)):
        bx = [i for i in index if i["name"] == n][0]["box_px"]
        im.crop((0, 0, bx[0] * 2, bx[1] * 2)).save(os.path.join(STK, "png", n + ".png"))
    json.dump({"note": "NF8 wheel status stickers (2026-12-09), the wedge_st look: statusWV from wv1 wv1_lib.js, nothing redefined. Filled (black face, hot-red rim, white glyph) = harms: CORRODE (and VIRUS / JAM / MARK); "
                       "hollow (white face, cyan glyph; print style: cyan outline) = helps: THORNS, CHARGED. Every svg is centred on the sticker centre; box_px is the svg size, sticker_size_px the face. "
                       "Placement: see port README (NF8). Text stays <text> in the svgs; items for Godot: parts[].attrs (count: x, y, font size, family, fill).",
               "stickers": index}, open(os.path.join(STK, "layers.json"), "w"), indent=1)
    print("stickers", len(index))


def do_sheet():
    from PIL import Image, ImageDraw
    sys.path.insert(0, pc.FW_DIR)
    import build_fw1 as b1
    f, f2 = b1.font(26), b1.font(18)
    bg, pad = (10, 12, 16), 16
    op = lambda *a: Image.open(os.path.join(*a)).convert("RGBA")
    port = pc.OUT
    SW = 1500
    sh = Image.new("RGB", (SW, 1900), bg)
    d = ImageDraw.Draw(sh)

    def paste(im, x, y):
        b = Image.new("RGBA", im.size, bg + (255,))
        b.alpha_composite(im)
        sh.paste(b.convert("RGB"), (x, y))
    y = 12
    d.text((pad, y), "NF8 · v22 CORRODE + THORNS cards, three pictograms, three wheel status stickers", fill=(244, 246, 250), font=f)
    y += 40
    d.text((pad, y), "(a) 288 px: CORRODE | THORNS | VIRUS | WEAKENED | COUNTERMEASURE (CORRODE and THORNS new)", fill=(191, 240, 160), font=f2)
    y += 28
    ids = ["CORRODE", "THORNS", "VIRUS", "WEAKENED", "COUNTER"]
    for k, i in enumerate(ids):
        paste(op(port, "refs", "cards", i + ".png"), pad + k * 292, y)
    y += 296
    d.text((pad, y), "(b) 50 px (hand size), same order", fill=(191, 240, 160), font=f2)
    y += 28
    for k, i in enumerate(ids):
        paste(op(port, "refs", "cards", i + ".png").resize((50, 50), Image.LANCZOS), pad + k * 70, y)
    y += 70
    d.text((pad, y), "(c) pictograms as exported (refs/icons png2x, 256 px at 0.75): CORRODE, THORNS, CHARGED, then the nearest existing: VIRUS, WOUNDED, ORB (STATUS), BOLT, CLOCK, HASBLOCK", fill=(191, 240, 160), font=f2)
    y += 28
    for k, n in enumerate(["CORRODE", "THORNS", "CHARGED", "VIRUS", "WOUNDED", "ORB", "BOLT", "CLOCK", "HASBLOCK"]):
        paste(op(ICO, "png2x", "picto_%s.png" % n).resize((160, 160), Image.LANCZOS), pad + k * 164, y)
    y += 170
    d.text((pad, y), "(d) wheel status stickers (existing look): VIRUS (harm, filled), CORRODE 2 (harm, filled), THORNS 1, CHARGED, block 3 (hollow, help); slap row = ours, print row = corp", fill=(191, 240, 160), font=f2)
    y += 28
    strip = op(OUT, "work", "stickers.png")
    paste(strip.resize((strip.width * 2, strip.height * 2), Image.LANCZOS).crop((0, 20, strip.width * 2, strip.height * 2 - 20)), pad, y)
    y += strip.height * 2 - 40 + 10
    d.text((pad, y), "(e) on a wedge of refs/wheel/idle (2x crop): the existing VIRUS-immune sticker on the green HEAL wedge, with CORRODE 2, THORNS 1, CHARGED placed beside it", fill=(191, 240, 160), font=f2)
    y += 28
    idle = op(port, "refs", "wheel", "idle.png")
    for nm, pos in STICK_POS.items():
        st = op(STK, "png", nm + ".png")
        st = st.resize((st.width // 2, st.height // 2), Image.LANCZOS)
        idle.alpha_composite(st, (int(pos[0] - st.width / 2), int(pos[1] - st.height / 2)))
    crop = idle.crop(CROP)
    crop = crop.resize((crop.width * 2, crop.height * 2), Image.LANCZOS)
    paste(crop, pad, y)
    y += crop.height + 10
    sh = sh.crop((0, 0, SW, y))
    sh.save(os.path.join(OUT, "sheet.png"))
    print("sheet", sh.size)


STICK_POS = {"CORRODE_slap_n2": (1140, 626), "THORNS_slap_n1": (1140, 672), "CHARGED_slap_nocount": (1205, 626)}
CROP = (940, 560, 1280, 800)

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="layout,cards,masks,vectors,bands,icons,stickers,sheet")
    only = ap.parse_args().only.split(",")
    files = pc.fw_files() if set(only) - {"sheet", "icons", "stickers"} else None
    if "layout" in only:
        do_layout(files)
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
    if "stickers" in only:
        do_stickers()
    if "sheet" in only:
        do_sheet()
