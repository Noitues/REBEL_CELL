"""NF4 NOTE (2026-12-09): the EXPOSED_V21 card parts of this script are superseded by export_nf4.py (EXPOSED took the clover, V21 removed); only --only icons is still valid.
NF2 (2026-12-08): EXPOSED_V21 (status clover proposal, locked EXPOSED untouched) + pictograms POWERS / TOXIN into refs/icons.
Run from art-pass after `export_cards.py --only json` (cards_layout.json: merge the EXPOSED_V21 entry by hand, add "proposal_for": "EXPOSED"):
    python tools/art_pipeline/port_export/export_nf2.py [--only cards,masks,vectors,bands,icons,sheet]
- cards / masks / vectors / bands: export_nf1 functions for the id EXPOSED_V21 only (cards_layers.json and bands.json merged, not truncated)
- icons: picto_POWERS / picto_TOXIN only (svg, png1x, png2x, icons.json entries); the other icons are not rewritten
  (the wheel icon page does not know the fw1 NF1 pictograms, so their PIC10 definitions are injected from nf1_lib.js)
- sheet: D:/rc_tmp/critic/nf2/sheet.png (needs fw1 build_nf2.py output in <OUT>/work)"""
import argparse, json, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
import export_nf1 as e1
import export_vectors as ev
from PIL import Image, ImageDraw

IDS = ["EXPOSED_V21"]
ICONS = ["POWERS", "TOXIN"]
ICO = os.path.join(pc.OUT, "refs", "icons")
OUT = r"D:/rc_tmp/critic/nf2"


def pic10_defs():
    """the PIC10.POWERS / PIC10.TOXIN assignments of fw1 nf1_lib.js (up to the MASTER KEY comment)"""
    s = pc.rd(os.path.join(pc.FW_DIR, "nf1_lib.js"))
    return s[s.index("PIC10.POWERS="):s.index("/* ---------- MASTER KEY")]


def do_icons():
    sys.path.insert(0, pc.WV_DIR)
    import build_wv6 as m6
    W1 = m6.w1
    engine = W1.b1.extract_engine(W1.b1.rd(W1.MOCK))
    html = W1.page(engine, "pk2Icons()")
    extra = "<script>" + pic10_defs() + pc.rd(os.path.join(pc.HERE, "pk2_layers.js")) + pc.rd(os.path.join(pc.HERE, "pk2_icons.js")) + "</script>"
    marker = "<script>Promise.all("
    html = html.replace(marker, extra + marker, 1)
    p = os.path.join(ev.WORK, "pk_nf2_icons.html")
    open(p, "w", encoding="utf-8").write(html)
    ico = [i for i in pc.dump_json(p, 30000) if i["name"] in ["picto_" + k for k in ICONS]]
    assert len(ico) == 2, [i["name"] for i in ico]
    for i in ico:
        open(os.path.join(ICO, "svg", i["name"] + ".svg"), "w", encoding="utf-8").write(i["svg"])
    for scale, sub in ((1, "png1x"), (2, "png2x")):
        svgs = [i["svg"].replace('width="128" height="128"', 'width="%d" height="%d"' % (128 * scale, 128 * scale)) for i in ico]
        for i, im in zip(ico, ev.render_inline(svgs, 128 * scale, "pk_nf2_icons_%dx" % scale, cols=2)):
            im.save(os.path.join(ICO, sub, i["name"] + ".png"))
    jp = os.path.join(ICO, "icons.json")
    d = json.load(open(jp))
    have = {m["name"] for m in d["icons"]}
    for i in ico:
        if i["name"] not in have:
            d["icons"].append({k: v for k, v in i.items() if k != "svg"})
    pic = sorted((m for m in d["icons"] if m["group"] == "picto"), key=lambda m: m["name"])
    d["icons"] = pic + [m for m in d["icons"] if m["group"] != "picto"]  # pictos come first, sorted, as the exporter writes them
    json.dump(d, open(jp, "w"), indent=1)
    print("icons", [i["name"] for i in ico], "total", len(d["icons"]))


def do_sheet():
    import build_fw1 as b1
    f, f2 = b1.font(28), b1.font(20)
    pad = 16
    one = Image.open(os.path.join(OUT, "work", "cards_1x.png")).convert("RGB")
    two = Image.open(os.path.join(OUT, "work", "cards_2x.png")).convert("RGB")
    W = two.width + 2 * pad + 40 + 576
    H = 90 + 30 + two.height + 30 + 340
    sh = Image.new("RGB", (W, H), (10, 12, 16))
    d = ImageDraw.Draw(sh)
    d.text((pad, 14), "NF2 · EXPOSED status clover (proposal EXPOSED_V21) next to the locked EXPOSED · new icons POWERS, TOXIN", fill=(244, 246, 250), font=f)
    d.text((pad, 52), "v21: \"A wedge takes +1 from everything. Fades by 1 each turn.\" (family MARK, BUFF). N = MARK crosshair, E cleanse, S immune, W x2 (as WEAKENED, TOXIN).",
           fill=(142, 152, 168), font=f2)
    d.text((pad, 90), "2x   left: locked EXPOSED (CARD_LOCK #29, unchanged)   right: EXPOSED_V21 (proposal)", fill=(191, 240, 160), font=f2)
    sh.paste(two, (pad, 120))
    x = pad + two.width + 40
    d.text((x, 90), "1x", fill=(191, 240, 160), font=f2)
    sh.paste(one, (x, 120))
    y = 120 + two.height + 20
    d.text((pad, y), "refs/icons (new, same look as the other pictos): picto_POWERS, picto_TOXIN at 2x (256 px, left) and 1x (128 px)", fill=(191, 240, 160), font=f2)
    for k, n in enumerate(ICONS):
        for j, sub in enumerate(("png2x", "png1x")):
            im = Image.open(os.path.join(ICO, sub, "picto_%s.png" % n)).convert("RGBA")
            bg = Image.new("RGBA", im.size, (28, 32, 40, 255))
            bg.alpha_composite(im)
            sh.paste(bg.convert("RGB"), (pad + k * 440 + j * 276, y + 34))
        d.text((pad + k * 440, y + 34 + 262), "picto_" + n, fill=(200, 206, 216), font=f2)
    sh.save(os.path.join(OUT, "sheet.png"))
    print("sheet", sh.size)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="cards,masks,vectors,bands,icons,sheet")
    only = ap.parse_args().only.split(",")
    files = pc.fw_files()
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
