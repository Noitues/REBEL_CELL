"""NF12 (2026-12-09, designer 1B): FIELD_REFIT hourglass picto (refs/icons) and wheel stickers FIELD_REFIT_{slap,print,corp}_{n1,n2} (refs/vector/wheel/stickers: svg, role parts,
png 2x, layers.json entries). Nothing existing changes. Run from art-pass, never with cwd D:/rc_tmp:
    python tools/art_pipeline/port_export/export_nf12.py [--only icons,stickers,sheet]
Needs the wv1 worktree's build_nf12_wheel.py (pk_common.WV_DIR); the sheet needs build_nf12_wheel.py --out D:/rc_tmp/critic/nf12 first (work/strip.png)."""
import argparse, json, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
import export_vectors as ev
import export_nf8 as e8

OUT = r"D:/rc_tmp/critic/nf12"
STK, ICO = e8.STK, e8.ICO
FR = "#ffb21f"


def do_icons():
    sys.path.insert(0, pc.WV_DIR)
    import build_wv6 as m6
    W1 = m6.w1
    engine = W1.b1.extract_engine(W1.b1.rd(W1.MOCK))
    html = W1.page(engine, "pk2Icons()")
    marker = "<script>Promise.all("
    extra = "<script>" + pc.rd(os.path.join(pc.FW_DIR, "nf8_pictos.js")) + pc.rd(os.path.join(pc.WV_DIR, "nf12_picto.js")) + pc.rd(os.path.join(pc.HERE, "pk2_layers.js")) + pc.rd(os.path.join(pc.HERE, "pk2_icons.js")) + "</script>"
    html = html.replace(marker, extra + marker, 1)
    p = os.path.join(ev.WORK, "pk_nf12_icons.html")
    open(p, "w", encoding="utf-8").write(html)
    ico = [i for i in pc.dump_json(p, 30000) if i["name"] == "picto_FIELD_REFIT"]
    assert len(ico) == 1, "picto not produced"
    i = ico[0]
    open(os.path.join(ICO, "svg", i["name"] + ".svg"), "w", encoding="utf-8").write(i["svg"])
    for scale, sub in ((1, "png1x"), (2, "png2x")):
        svg = i["svg"].replace('width="128" height="128"', 'width="%d" height="%d"' % (128 * scale, 128 * scale))
        ev.render_inline([svg], 128 * scale, "pk_nf12_icons_%dx" % scale, cols=1)[0].save(os.path.join(ICO, sub, i["name"] + ".png"))
    jp = os.path.join(ICO, "icons.json")
    d = json.load(open(jp))
    if i["name"] not in {m["name"] for m in d["icons"]}:
        d["icons"].append({k: v for k, v in i.items() if k != "svg"})
    pic = sorted((m for m in d["icons"] if m["group"] == "picto"), key=lambda m: m["name"])
    d["icons"] = pic + [m for m in d["icons"] if m["group"] != "picto"]
    json.dump(d, open(jp, "w"), indent=1)
    print("icons + FIELD_REFIT, total", len(d["icons"]))


def do_stickers():
    sys.path.insert(0, pc.WV_DIR)
    import build_nf12_wheel as bw
    W1 = bw.w1
    engine = W1.b1.extract_engine(W1.b1.rd(W1.MOCK))
    html = bw.page(engine, "nf12Extract()")
    p = os.path.join(ev.WORK, "pk_nf12_stickers.html")
    open(p, "w", encoding="utf-8").write(html)
    items = pc.dump_json(p, 30000)
    wrap = lambda inner, w, h, defs: ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="%g %g %d %d" width="%d" height="%d">%s%s</svg>' % (-w / 2, -h / 2, w, h, w, h, defs, inner))
    index, svgs, names = [], [], []
    for it in items:
        name = "%s_%s_%s" % (it["kind"], it["style"], it["tag"])
        w, h = it["size"]["w"], it["size"]["h"]
        bw_, bh_ = w + 36, h + 36
        full = wrap(it["full"], bw_, bh_, it["defs"])
        open(os.path.join(STK, name + ".svg"), "w", encoding="utf-8").write(full)
        d = os.path.join(STK, name)
        os.makedirs(d, exist_ok=True)
        parts = []
        for pt in it["parts"]:
            fn = pt["role"] + ".svg"
            open(os.path.join(d, fn), "w", encoding="utf-8").write(wrap(pt["svg"], bw_, bh_, it["defs"]))
            parts.append({k: v for k, v in pt.items() if k != "svg"} | {"file": "refs/vector/wheel/stickers/%s/%s" % (name, fn)})
        index.append({"name": name, "kind": it["kind"], "count": it["count"], "style": it["style"], "harm_filled": False, "glyph_colour": it["glyph_colour"],
                      "family_colour": it["family_colour"], "dark_colour": it["dark"], "svg": "refs/vector/wheel/stickers/%s.svg" % name,
                      "png2x": "refs/vector/wheel/stickers/png/%s.png" % name, "tilt_transform": it["transform"], "box_px": [bw_, bh_], "sticker_size_px": [w, h], "parts_in_paint_order": parts})
        svgs.append(full.replace('width="%d" height="%d"' % (bw_, bh_), 'width="%d" height="%d"' % (bw_ * 2, bh_ * 2)))
        names.append(name)
    cell = max(max(i["box_px"]) for i in index) * 2
    for n, im in zip(names, ev.render_inline(svgs, cell, "pk_nf12_stickers_2x", cols=6)):
        bx = [i for i in index if i["name"] == n][0]["box_px"]
        im.crop((0, 0, bx[0] * 2, bx[1] * 2)).save(os.path.join(STK, "png", n + ".png"))
    jp = os.path.join(STK, "layers.json")
    d = json.load(open(jp))
    new = {i["name"]: i for i in index}
    old = {s["name"]: s for s in d["stickers"]}
    d["stickers"] = [new.get(s["name"], s) for s in d["stickers"]] + [i for i in index if i["name"] not in old]
    d["note_nf12"] = ("NF12 (2026-12-09, designer 1B): FIELD_REFIT = a corp mode card stays on its wedge one more turn and counts down; count = turns left (n1, n2). It is a help (hollow) sticker: "
                      "slap = white face + ink rim, print = dark face + corp-cyan rim, corp = the NF11 inverted print (body fill = family_colour, outline / icon details / count = dark_colour #0a2430). "
                      "Icon (hourglass, picto_FIELD_REFIT) in glyph_colour %s on slap / print, dark on corp. %s is a STAND-IN colour (port_params LATE amber, the timing colour; not a status family colour), designer to confirm." % (FR, FR))
    json.dump(d, open(jp, "w"), indent=1)
    print("stickers written", len(index))


def do_sheet():
    from PIL import Image, ImageDraw
    sys.path.insert(0, pc.FW_DIR)
    import build_fw1 as b1
    f, f2 = b1.font(26), b1.font(18)
    bg, pad = (10, 12, 16), 16
    op = lambda *a: Image.open(os.path.join(*a)).convert("RGBA")
    SW = 1500
    sh = Image.new("RGB", (SW, 1600), bg)
    d = ImageDraw.Draw(sh)
    y = 12
    d.text((pad, y), "NF12 · FIELD REFIT: hourglass picto + sticker (stand-in colour %s)" % FR, fill=(244, 246, 250), font=f)
    y += 40
    d.text((pad, y), "(a) picto_FIELD_REFIT (ink outline, as on cards) 256 px | beside CLOCK, CHARGED, BOLT for comparison", fill=(191, 240, 160), font=f2)
    y += 28
    x = pad
    for nm in ("FIELD_REFIT", "CLOCK", "CHARGED", "BOLT"):
        im = op(ICO, "png2x", "picto_%s.png" % nm)
        bgp = Image.new("RGBA", im.size, (200, 205, 214, 255)) if nm == "FIELD_REFIT" else Image.new("RGBA", im.size, (60, 66, 78, 255))
        bgp.alpha_composite(im)
        sh.paste(bgp.convert("RGB"), (x, y))
        x += im.width + 12
    y += 256 + 12
    d.text((pad, y), "(b) kit strip 2x: slap | print | inverted corp, n1 and n2 (wedge-size crop at 1x below)", fill=(191, 240, 160), font=f2)
    y += 28
    s = op(OUT, "work", "strip.png")
    s2 = s.resize((s.width * 2, s.height * 2), Image.LANCZOS)
    sh.paste(s2.convert("RGB"), (pad, y))
    y += s2.height + 10
    d.text((pad, y), "(c) on a corp wedge of refs/wheel/idle (3x crop of the 1x frame): FIELD_REFIT n2 (inverted) beside a CHARGED chip (inverted), and n1 next to them", fill=(191, 240, 160), font=f2)
    y += 28
    idle = op(pc.OUT, "refs", "wheel", "idle.png")
    names = ["CHARGED_corp_nocount", "FIELD_REFIT_corp_n2", "FIELD_REFIT_corp_n1", "CHARGED_corp_n1"]
    x0, y0 = 985, 600
    for i, nm in enumerate(names):
        s = op(STK, "png", nm + ".png")
        s = s.resize((s.width // 2, s.height // 2), Image.LANCZOS)
        px, py = x0 + (i % 4) * 78, y0
        idle.alpha_composite(s, (int(px - s.width / 2), int(py - s.height / 2)))
    crop = idle.crop((930, 565, 1290, 640))
    crop = crop.resize((crop.width * 3, crop.height * 3), Image.LANCZOS)
    sh.paste(crop.convert("RGB"), (pad, y))
    y += crop.height + 10
    sh = sh.crop((0, 0, SW, y))
    sh.save(os.path.join(OUT, "sheet.png"))
    print("sheet", sh.size)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="icons,stickers,sheet")
    only = ap.parse_args().only.split(",")
    for k, fn in (("icons", do_icons), ("stickers", do_stickers), ("sheet", do_sheet)):
        if k in only:
            fn()
