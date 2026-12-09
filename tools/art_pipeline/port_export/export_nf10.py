"""NF10 (2026-12-09, designer 1A): harm stickers VIRUS, CORRODE, WEAKENED, TOXIN, EXPOSED redrawn with the icon in the family colour (MARK / EXPOSED in the lighter tint #ff7f9f).
Overwrites those sticker files in refs/vector/wheel/stickers (svg, role parts, png 2x) and their layers.json entries; hollow stickers and everything else are left alone.
JAM and MARK have no sticker files in the kit (sheet only). Run from art-pass, never with cwd D:/rc_tmp:
    python tools/art_pipeline/port_export/export_nf10.py [--only stickers,sheet]
Needs the wv1 worktree's build_nf10_wheel.py (pk_common.WV_DIR); sheet needs build_nf10_wheel.py --out D:/rc_tmp/critic/nf10 first (work/before.png, after.png)."""
import argparse, json, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
import export_vectors as ev
import export_nf8 as e8
import export_nf9 as e9

OUT = r"D:/rc_tmp/critic/nf10"
STK = e8.STK
FAMILY = {"VIRUS": ("VIRUS", "#b052ff"), "CORRODE": ("VIRUS", "#b052ff"), "WEAKENED": ("JAM", "#1fe0ff"), "TOXIN": ("DRAIN", "#34f5a0"), "EXPOSED": ("MARK", "#ff7f9f")}


def do_stickers():
    sys.path.insert(0, pc.WV_DIR)
    import build_nf10_wheel as bw
    W1 = bw.w1
    engine = W1.b1.extract_engine(W1.b1.rd(W1.MOCK))
    html = bw.page(engine, "nf10Extract()")
    p = os.path.join(ev.WORK, "pk_nf10_stickers.html")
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
                      "family": fam[0], "svg": "refs/vector/wheel/stickers/%s.svg" % name,
                      "png2x": "refs/vector/wheel/stickers/png/%s.png" % name, "tilt_transform": it["transform"], "box_px": [bw_, bh_], "sticker_size_px": [w, h], "parts_in_paint_order": parts})
        svgs.append(full.replace('width="%d" height="%d"' % (bw_, bh_), 'width="%d" height="%d"' % (bw_ * 2, bh_ * 2)))
        names.append(name)
    cell = max(max(i["box_px"]) for i in index) * 2
    for n, im in zip(names, ev.render_inline(svgs, cell, "pk_nf10_stickers_2x", cols=6)):
        bx = [i for i in index if i["name"] == n][0]["box_px"]
        im.crop((0, 0, bx[0] * 2, bx[1] * 2)).save(os.path.join(STK, "png", n + ".png"))
    jp = os.path.join(STK, "layers.json")
    d = json.load(open(jp))
    new = {i["name"]: i for i in index}
    old = {s["name"]: s for s in d["stickers"]}
    d["stickers"] = [new.get(s["name"], s) for s in d["stickers"]] + [i for i in index if i["name"] not in old]
    d["note_nf10"] = ("NF10 (2026-12-09, designer 1A): the harm (filled) stickers draw the icon in the family colour: VIRUS #b052ff, CORRODE = VIRUS family #b052ff, WEAKENED = JAM #1fe0ff, "
                      "TOXIN = DRAIN #34f5a0 (stand-in), EXPOSED = MARK family in the lighter tint #ff7f9f (MARK red #ff2a5f mixed 40 % with white; it would melt into the hot-red rim). "
                      "These five sticker entries (slap and print) replace the NF8 / NF9 ones; the white stack number, faces, rims and tilt are unchanged.")
    json.dump(d, open(jp, "w"), indent=1)
    print("stickers replaced", len(index))


def do_sheet():
    from PIL import Image, ImageDraw
    sys.path.insert(0, pc.FW_DIR)
    import build_fw1 as b1
    f, f2 = b1.font(26), b1.font(18)
    bg, pad = (10, 12, 16), 16
    op = lambda *a: Image.open(os.path.join(*a)).convert("RGBA")
    SW = 1900
    sh = Image.new("RGB", (SW, 1400), bg)
    d = ImageDraw.Draw(sh)
    y = 12
    d.text((pad, y), "NF10 · harm sticker icons in their family colour", fill=(244, 246, 250), font=f)
    y += 40
    for lab, fn in (("(a) before (NF9: white icons except WEAKENED / TOXIN / EXPOSED), 2x. VIRUS, JAM, MARK, CORRODE, WEAKENED, TOXIN, EXPOSED; top slap, bottom print", "before.png"),
                    ("(b) after: VIRUS purple #b052ff, JAM cyan #1fe0ff, MARK tint #ff7f9f, CORRODE purple (VIRUS family), WEAKENED cyan, TOXIN green #34f5a0, EXPOSED tint #ff7f9f", "after.png")):
        d.text((pad, y), lab, fill=(191, 240, 160), font=f2)
        y += 28
        s = op(OUT, "work", fn)
        s2 = s.resize((s.width * 2, s.height * 2), Image.LANCZOS).crop((0, 20, s.width * 2, s.height * 2 - 20))
        sh.paste(s2.convert("RGB"), (pad, y))
        y += s2.height + 10
    d.text((pad, y), "(c) on a wedge of refs/wheel/idle at in-game size (3x crop of the 1x frame): all 7 harm stickers, two rows", fill=(191, 240, 160), font=f2)
    y += 28
    idle = op(pc.OUT, "refs", "wheel", "idle.png")
    # JAM / MARK have no exported file: render them from the after strip (1x, 910 wide, cells 130 apart, slap row at y 60)
    strip = op(OUT, "work", "after.png")
    def cell(i):
        c = strip.crop((i * 130 + 12, 22, i * 130 + 118, 98))
        px = c.load()
        for yy in range(c.height):
            for xx in range(c.width):
                r, g, b, _a = px[xx, yy]
                if abs(r - 12) + abs(g - 20) + abs(b - 27) < 6:
                    px[xx, yy] = (r, g, b, 0)
        return c
    order = ["VIRUS_slap_n1", "JAM", "MARK", "CORRODE_slap_n2", "WEAKENED_slap_n2", "TOXIN_slap_n1", "EXPOSED_slap_n1"]
    x0, y0 = 985, 600
    for i, nm in enumerate(order):
        if nm in ("JAM", "MARK"):
            s = cell(i)
        else:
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
