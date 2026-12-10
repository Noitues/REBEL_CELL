"""NF11 (2026-12-09, designer "keep inverted"): inverted corp (print) status stickers <KIND>_corp_n<k> / CHARGED_corp_nocount, a copy of the port's FwWheelKitSticker inversion
(body fill = family colour, outline / icon / count = the print body's dark fill). Adds svg, role parts, png 2x and layers.json entries in refs/vector/wheel/stickers; nothing existing changes.
Run from art-pass, never with cwd D:/rc_tmp:
    python tools/art_pipeline/port_export/export_nf11.py [--only stickers,sheet]
Needs the wv1 worktree's build_nf11_wheel.py (pk_common.WV_DIR); the sheet needs build_nf11_wheel.py --out D:/rc_tmp/critic/nf11 first (work/strip.png) and the Godot capture D:/rc_tmp/fwb27_sheets/corp_inverted.png."""
import argparse, json, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
import export_vectors as ev
import export_nf8 as e8

OUT = r"D:/rc_tmp/critic/nf11"
STK = e8.STK
GODOT_SHEET = r"D:/rc_tmp/fwb27_sheets/corp_inverted.png"


def do_stickers():
    sys.path.insert(0, pc.WV_DIR)
    import build_nf11_wheel as bw
    W1 = bw.w1
    engine = W1.b1.extract_engine(W1.b1.rd(W1.MOCK))
    html = bw.page(engine, "nf11Extract()")
    p = os.path.join(ev.WORK, "pk_nf11_stickers.html")
    open(p, "w", encoding="utf-8").write(html)
    items = pc.dump_json(p, 30000)
    wrap = lambda inner, w, h, defs: ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="%g %g %d %d" width="%d" height="%d">%s%s</svg>' % (-w / 2, -h / 2, w, h, w, h, defs, inner))
    index, svgs, names = [], [], []
    for it in items:
        name = "%s_corp_%s" % (it["kind"], it["tag"])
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
        index.append({"name": name, "kind": it["kind"], "count": it["count"], "style": it["style"], "harm_filled": it["harm"], "glyph_colour": it["glyph_colour"],
                      "family_colour": it["family_colour"], "dark_colour": it["dark"], "svg": "refs/vector/wheel/stickers/%s.svg" % name,
                      "png2x": "refs/vector/wheel/stickers/png/%s.png" % name, "tilt_transform": it["transform"], "box_px": [bw_, bh_], "sticker_size_px": [w, h], "parts_in_paint_order": parts})
        svgs.append(full.replace('width="%d" height="%d"' % (bw_, bh_), 'width="%d" height="%d"' % (bw_ * 2, bh_ * 2)))
        names.append(name)
    cell = max(max(i["box_px"]) for i in index) * 2
    for n, im in zip(names, ev.render_inline(svgs, cell, "pk_nf11_stickers_2x", cols=6)):
        bx = [i for i in index if i["name"] == n][0]["box_px"]
        im.crop((0, 0, bx[0] * 2, bx[1] * 2)).save(os.path.join(STK, "png", n + ".png"))
    jp = os.path.join(STK, "layers.json")
    d = json.load(open(jp))
    new = {i["name"]: i for i in index}
    old = {s["name"]: s for s in d["stickers"]}
    d["stickers"] = [new.get(s["name"], s) for s in d["stickers"]] + [i for i in index if i["name"] not in old]
    d["note_nf11"] = ("NF11 (2026-12-09, designer: keep inverted): style \"corp\" = the print sticker with its colours inverted, as the port draws it (FwWheelKitSticker.CORP_CHIP_STYLE = inverted): "
                      "body fill = family_colour, outline / icon details / count = dark_colour (the print body fill). Icon: family shapes -> dark, #000 details -> family, #fff details -> dark. "
                      "family_colour = glyph_colour for harm stickers (VIRUS #b052ff, CORRODE #b052ff, WEAKENED #1fe0ff, TOXIN #34f5a0, EXPOSED #ff7f9f), the print body outline for hollow ones (THORNS, CHARGED #2fd6ff). "
                      "JAM and MARK have no kit sticker files and are not drawn by the port, so they have no corp variant. The slap (rebel) stickers are unchanged.")
    json.dump(d, open(jp, "w"), indent=1)
    print("corp stickers written", len(index))


def do_sheet():
    from PIL import Image, ImageDraw
    sys.path.insert(0, pc.FW_DIR)
    import build_fw1 as b1
    f, f2 = b1.font(26), b1.font(18)
    bg, pad = (10, 12, 16), 16
    op = lambda *a: Image.open(os.path.join(*a)).convert("RGBA")
    SW = 2100
    sh = Image.new("RGB", (SW, 1500), bg)
    d = ImageDraw.Draw(sh)
    y = 12
    d.text((pad, y), "NF11 · inverted corp status stickers: kit | Godot", fill=(244, 246, 250), font=f)
    y += 40
    d.text((pad, y), "(a) kit, 2x: top = print as before, bottom = inverted corp. VIRUS, CORRODE, WEAKENED, TOXIN, EXPOSED, THORNS, CHARGED nocount, CHARGED n1", fill=(191, 240, 160), font=f2)
    y += 28
    s = op(OUT, "work", "strip.png")
    s2 = s.resize((s.width * 2, s.height * 2), Image.LANCZOS).crop((0, 20, s.width * 2, s.height * 2 - 20))
    sh.paste(s2.convert("RGB"), (pad, y))
    y += s2.height + 10
    d.text((pad, y), "(b) left: Godot crop (corp_inverted.png, ATTACK corp [inverted], 5x nearest) of the six visible statuses TOXIN, CORRODE, VIRUS / CHARGED, THORNS, EXPOSED; right: the kit's inverted stickers in the same order, same scale", fill=(191, 240, 160), font=f2)
    y += 28
    g = Image.open(GODOT_SHEET).convert("RGBA").crop((124, 68, 252, 130))
    g = g.resize((g.width * 5, g.height * 5), Image.NEAREST)
    sh.paste(g.convert("RGB"), (pad, y))
    order = [("TOXIN_corp_n1", 0, 0), ("CORRODE_corp_n2", 1, 0), ("VIRUS_corp_n1", 2, 0), ("CHARGED_corp_n1", 0, 1), ("THORNS_corp_n1", 1, 1), ("EXPOSED_corp_n1", 2, 1)]
    for nm, cx, cy in order:
        im = op(STK, "png", nm + ".png")
        im = im.resize((int(im.width * 1.25 * 5 / 2 * 0.5), int(im.height * 1.25 * 5 / 2 * 0.5)), Image.LANCZOS) if False else im.resize((im.width * 5 // 4, im.height * 5 // 4), Image.LANCZOS)
        sh.alpha_composite(im, (0, 0)) if False else sh.paste(im.convert("RGB"), (g.width + 60 + cx * 200, y + 10 + cy * 150), im)
    y += g.height + 10
    d.text((pad, y), "(c) on a wedge of refs/wheel/idle at in-game size (3x crop of the 1x frame): all 8 inverted stickers", fill=(191, 240, 160), font=f2)
    y += 28
    idle = op(pc.OUT, "refs", "wheel", "idle.png")
    names = ["VIRUS_corp_n1", "CORRODE_corp_n2", "WEAKENED_corp_n2", "TOXIN_corp_n1", "EXPOSED_corp_n1", "THORNS_corp_n1", "CHARGED_corp_nocount", "CHARGED_corp_n1"]
    x0, y0 = 985, 600
    for i, nm in enumerate(names):
        s = op(STK, "png", nm + ".png")
        s = s.resize((s.width // 2, s.height // 2), Image.LANCZOS)
        px, py = x0 + (i % 4) * 78, y0 + (i // 4) * 52
        idle.alpha_composite(s, (int(px - s.width / 2), int(py - s.height / 2)))
    crop = idle.crop((930, 565, 1290, 690))
    crop = crop.resize((crop.width * 3, crop.height * 3), Image.LANCZOS)
    sh.paste(crop.convert("RGB"), (pad, y))
    y += crop.height + 10
    sh = sh.crop((0, 0, SW, y))
    sh.save(os.path.join(OUT, "sheet.png"))
    print("sheet", sh.size)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="stickers,sheet")
    only = ap.parse_args().only.split(",")
    if "stickers" in only:
        do_stickers()
    if "sheet" in only:
        do_sheet()
