"""NF6 (2026-12-09): the 34 power rings take the family tint (1A) and bigger icons that overlap the ring (2B, nf6_cards.js); every other card is byte-equal.
Run from art-pass (the fw1 build chain is read through pk_common.fw_files -> build_nf6.NF6_KIT_FILES):
    python tools/art_pipeline/port_export/export_nf6.py [--only layout,cards,masks,vectors,bands,sheet]
Same steps as export_nf4.py for the 34 POWER ids (no EXPOSED, no cleanup). Sheet: D:/rc_tmp/critic/nf6/sheet.png (needs fw1 build_nf6.py --out D:/rc_tmp/critic/nf6)."""
import argparse, json, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
import export_cards as ecards
import export_nf1 as e1
import export_nf4 as e4

IDS = list(e4.POWER)
OUT = r"D:/rc_tmp/critic/nf6"
HAND = e4.HAND


def do_layout(files):
    p = os.path.join(pc.OUT, "cards_layout.json")
    old = json.load(open(p))
    new = ecards.do_json(files)
    nw = {c["id"]: c for c in new["cards"]}
    cards = [nw[c["id"]] if c["id"] in IDS else c for c in old["cards"]]
    assert [c["id"] for c in cards] == [c["id"] for c in new["cards"]], "card order differs from the fresh run"
    old["cards"] = cards
    json.dump(old, open(p, "w", encoding="utf-8"), indent=1)
    print("layout", len(cards), "cards, replaced", len(IDS))


def do_params():
    """port_params.json: power_ring_tint = family -> colour (read from the fw1 page: ICO14 colour, pictogram colour, or the stand-in)"""
    import re, subprocess, tempfile
    sys.path.insert(0, pc.FW_DIR)
    import build_fw9 as b9, build_fw1 as b1, build_nf6 as bn6
    b9.FILES = bn6.NF6_KIT_FILES
    hp = os.path.join(tempfile.mkdtemp(), "fams.html")
    open(hp, "w", encoding="utf-8").write(b9.page("pageNf4Fams()"))
    r = subprocess.run([b1.EDGE, "--headless=new", "--disable-gpu", "--user-data-dir=" + tempfile.mkdtemp(), "--virtual-time-budget=9000", "--dump-dom",
                        "file:///" + hp.replace("\\", "/")], capture_output=True, text=True, timeout=180)
    rows = re.search(r'id="fams"[^>]*>(.*?)</pre>', r.stdout, re.S).group(1).strip().split(chr(10))
    fam = {}
    for ln in rows:
        f, c, src = ln.rsplit(" ", 2)
        fam[f] = {"value": c, "source": "stand-in (orchestrator default, designer to confirm)" if src == "fallback" else "existing " + src + " colour"}
    pp = os.path.join(pc.OUT, "port_params.json")
    d = json.load(open(pp, encoding="utf-8"))
    d["power_ring_tint"] = {
        "rule": {"value": "NF6: the 34 v21 KIND_POWER cards draw ring + stem in the colour of their v21 card family (cards.json family); title, cost and icons unchanged. "
                 "Icons overlap the ring (scale vs the NF4 face in README NF6).", "src": "fw1:nf6_cards.js, nf4_cards.js:nf4FamCol"},
        "families": fam,
        "card_family": {k: v for k, v in zip(e4.POWER, e4_fam())}}
    json.dump(d, open(pp, "w", encoding="utf-8"), indent=1)
    print("params", len(fam), "families")


def e4_fam():
    import re
    s = open(os.path.join(pc.FW_DIR, "nf4_cards.js"), encoding="utf-8").read()
    m = dict(re.findall(r'(\w+):"([A-Z-]+)"', re.search(r"const NF4_FAM=\{(.*?)\};", s, re.S).group(1)))
    return [m[i] for i in e4.POWER]


def do_sheet():
    from PIL import Image, ImageDraw
    sys.path.insert(0, pc.FW_DIR)
    import build_fw1 as b1
    f, f2 = b1.font(26), b1.font(18)
    W = lambda nm: Image.open(os.path.join(OUT, "work", nm)).convert("RGBA")
    bg, pad = (10, 12, 16), 16
    p4, p6 = W("pw_2b_2x.png"), W("pw_nf6_2x.png")
    all6 = W("pw_nf6_1x.png")
    pics, cards, wild = W("exp_pics.png"), W("exp_cards.png"), W("exp_wild.png")
    SW = 2420
    H = 40 + 30 + 2 * 150 + 20 + 30 + 6 * 288 + 20 + 30 + 190 + 410 + 410 + 110
    sh = Image.new("RGB", (SW, H), bg)
    d = ImageDraw.Draw(sh)

    def paste(im, x, y):
        b = Image.new("RGBA", im.size, bg + (255,))
        b.alpha_composite(im)
        sh.paste(b.convert("RGB"), (x, y))
    y = 12
    d.text((pad, y), "NF6 · power rings: family tint (1A) + icons overlapping the ring (2B) · EXPOSED pictogram candidates (sheet only)", fill=(244, 246, 250), font=f)
    y += 40
    d.text((pad, y), "(a) hand row, 8 power cards, sticker ~50 px wide (cell 66 px, left) and 2x (cell 132 px, right).  rows: NF4 (kit before this round) | NF6 (tint + overlap)",
           fill=(191, 240, 160), font=f2)
    y += 30
    for r, (im2, lab) in enumerate(((p4, "NF4"), (p6, "NF6"))):
        for k, cid in enumerate(HAND):
            i = e4.POWER.index(cid)
            cx, cy = (i % 6) * 576, (i // 6) * 576
            cell = im2.crop((cx, cy, cx + 576, cy + 576))
            paste(cell.resize((66, 66), Image.LANCZOS), pad + 60 + k * 70, y + r * 150 + 40)
            paste(cell.resize((132, 132), Image.LANCZOS), 700 + 60 + k * 136, y + r * 150 + 6)
        d.text((pad, y + r * 150 + 52), lab, fill=(244, 246, 250), font=f2)
        d.text((700, y + r * 150 + 52), lab, fill=(244, 246, 250), font=f2)
    y += 2 * 150 + 20
    d.text((pad, y), "(b) all 34 power cards at NF6 (1x, 288 cell). Order: v21 KIND_POWER order of cards.json. Icon scale per card in README.", fill=(191, 240, 160), font=f2)
    y += 30
    paste(all6, pad, y)
    y += 6 * 288 + 20
    d.text((pad, y), "(c) EXPOSED pictogram candidates (not in the kit). Pictos, left to right: MARK crosshair | AIM AT needle target | TARGETS bullseye | HAYWIRE reticle (all taken) | "
           "EXPOSED A stripped shield | B bare wedge + | C three arrows in | D wedge, armour plate off", fill=(191, 240, 160), font=f2)
    y += 30
    paste(pics, pad, y)
    y += 190
    d.text((pad, y - 10), "cards, left to right: current EXPOSED (MARK crosshair) | MARK card | EXPOSED with A | B | C | D in the N slot", fill=(142, 152, 168), font=f2)
    paste(cards, pad, y + 14)
    y += 414
    d.text((pad, y - 8), "WILDFIRE: as built (+SWORD for EXPOSED) | with A | B | C | D", fill=(142, 152, 168), font=f2)
    paste(wild, pad, y + 16)
    y += 420
    d.text((pad, y), "v22 lobes check (CARD_FACE_TEXT.md): WEAKENED, TOXIN, EXPOSED = +1 / IMMUNE / CLEANSE / x2. Current clovers MATCH: N = the status glyph (the ATTACK leaf shows the status icon, not '1', as VIRUS and JAM), E IMMUNE, S CLEANSE, W x2. "
           "Candidate A-D replaces only the EXPOSED N glyph (MARK colour, not the crosshair); clovers not redrawn.", fill=(191, 240, 160), font=f2)
    y += 30
    d.text((pad, y), "family tint colours (NF4 preview C, stand-ins marked *): " + e4.FAMS.replace("no colour of their own (fallback used)", "* stand-ins"), fill=(142, 152, 168), font=f2)
    sh = sh.crop((0, 0, SW, y + 40))
    sh.save(os.path.join(OUT, "sheet.png"))
    print("sheet", sh.size)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="layout,cards,masks,vectors,bands,sheet")
    only = ap.parse_args().only.split(",")
    files = pc.fw_files() if set(only) - {"sheet", "params"} else None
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
    if "params" in only:
        do_params()
    if "sheet" in only:
        do_sheet()
