"""NF9 (2026-12-09): wheel status stickers WEAKENED (JAM colour), TOXIN (DRAIN colour, a stand-in in port_params), EXPOSED (MARK colour), filled = harms, next to the NF8 stickers
in refs/vector/wheel/stickers (svg, role parts, png 2x, layers.json appended; every existing sticker file is left alone). Run from art-pass, never with cwd D:/rc_tmp:
    python tools/art_pipeline/port_export/export_nf9.py [--only stickers,sheet]
The wheel page comes from the wv1 worktree's build_nf9_wheel.py (pk_common.WV_DIR). Sheet: D:/rc_tmp/critic/nf9/sheet.png (needs build_nf9_wheel.py --out D:/rc_tmp/critic/nf9 first: work/stickers.png)."""
import argparse, json, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
import export_vectors as ev
import export_nf8 as e8

OUT = r"D:/rc_tmp/critic/nf9"
STK = e8.STK
NEW = ["WEAKENED", "TOXIN", "EXPOSED"]
FAMILY = {"WEAKENED": ("JAM", "#1fe0ff", "existing picto colour"), "TOXIN": ("DRAIN", "#34f5a0", "stand-in in port_params (orchestrator default, designer to confirm)"),
          "EXPOSED": ("MARK", "#ff2a5f", "existing picto colour")}


def do_stickers():
    sys.path.insert(0, pc.WV_DIR)
    import build_nf9_wheel as bw
    W1 = bw.w1
    engine = W1.b1.extract_engine(W1.b1.rd(W1.MOCK))
    html = bw.page(engine, "nf9Extract()")
    p = os.path.join(ev.WORK, "pk_nf9_stickers.html")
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
        fam = FAMILY[it["kind"]]
        index.append({"name": name, "kind": it["kind"], "count": it["count"], "style": it["style"], "harm_filled": it["harm"], "glyph_colour": it["glyph_colour"],
                      "family": fam[0], "family_colour_source": fam[2], "svg": "refs/vector/wheel/stickers/%s.svg" % name,
                      "png2x": "refs/vector/wheel/stickers/png/%s.png" % name, "tilt_transform": it["transform"], "box_px": [bw_, bh_], "sticker_size_px": [w, h], "parts_in_paint_order": parts})
        svgs.append(full.replace('width="%d" height="%d"' % (bw_, bh_), 'width="%d" height="%d"' % (bw_ * 2, bh_ * 2)))
        names.append(name)
    cell = max(max(i["box_px"]) for i in index) * 2
    for n, im in zip(names, ev.render_inline(svgs, cell, "pk_nf9_stickers_2x", cols=6)):
        bx = [i for i in index if i["name"] == n][0]["box_px"]
        im.crop((0, 0, bx[0] * 2, bx[1] * 2)).save(os.path.join(STK, "png", n + ".png"))
    jp = os.path.join(STK, "layers.json")
    d = json.load(open(jp))
    have = {s["name"] for s in d["stickers"]}
    d["stickers"] = d["stickers"] + [i for i in index if i["name"] not in have]
    d["note_nf9"] = ("NF9 (2026-12-09): WEAKENED (glyph = its card N slot, JAM colour), TOXIN (DRAIN colour, a stand-in in port_params), EXPOSED (MARK colour): harms, so filled (black face, "
                     "hot-red rim; print: dark red face) with the glyph filled in its family colour and the white stack number. Same files as above (svg, role parts, png 2x).")
    json.dump(d, open(jp, "w"), indent=1)
    print("stickers +", len(index))


def do_sheet():
    from PIL import Image, ImageDraw
    sys.path.insert(0, pc.FW_DIR)
    import build_fw1 as b1
    f, f2 = b1.font(26), b1.font(18)
    bg, pad = (10, 12, 16), 16
    op = lambda *a: Image.open(os.path.join(*a)).convert("RGBA")
    SW = 1900
    sh = Image.new("RGB", (SW, 1200), bg)
    d = ImageDraw.Draw(sh)
    y = 12
    d.text((pad, y), "NF9 · wheel status stickers WEAKENED, TOXIN, EXPOSED", fill=(244, 246, 250), font=f)
    y += 40
    d.text((pad, y), "(a) all harm stickers, 2x: VIRUS, JAM, MARK, CORRODE, WEAKENED (JAM cyan), TOXIN (DRAIN green, stand-in), EXPOSED (MARK red); top row slap = ours, bottom row print = corp", fill=(191, 240, 160), font=f2)
    y += 28
    strip = op(OUT, "work", "stickers.png")
    st2 = strip.resize((strip.width * 2, strip.height * 2), Image.LANCZOS).crop((0, 20, strip.width * 2, strip.height * 2 - 20))
    sh.paste(st2.convert("RGB"), (pad, y))
    y += st2.height + 10
    d.text((pad, y), "(b) on a wedge of refs/wheel/idle (2x crop): WEAKENED 2, TOXIN 1, EXPOSED 1 beside the existing VIRUS-immune sticker", fill=(191, 240, 160), font=f2)
    y += 28
    idle = op(pc.OUT, "refs", "wheel", "idle.png")
    pos = {"WEAKENED_slap_n2": e8.STICK_POS["CORRODE_slap_n2"], "TOXIN_slap_n1": e8.STICK_POS["THORNS_slap_n1"], "EXPOSED_slap_n1": (1222, 626)}
    for nm, p in pos.items():
        s = op(STK, "png", nm + ".png")
        s = s.resize((s.width // 2, s.height // 2), Image.LANCZOS)
        idle.alpha_composite(s, (int(p[0] - s.width / 2), int(p[1] - s.height / 2)))
    crop = idle.crop(e8.CROP)
    crop = crop.resize((crop.width * 2, crop.height * 2), Image.LANCZOS)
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
