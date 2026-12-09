"""NF4 (2026-12-09): EXPOSED takes the status clover (kit id EXPOSED; the NF2 proposal EXPOSED_V21 is removed, kit back to 85 ids) and the 34 power
cards get the 2B ring (bigger icons inside the ring). Every other card is left byte-equal.
Run from art-pass (the fw1 build chain is read through pk_common.fw_files -> build_nf4):
    python tools/art_pipeline/port_export/export_nf4.py [--only layout,cleanup,cards,masks,vectors,bands,sheet]
- layout: cards_layout.json regenerated (export_cards.do_json), only the NF4 ids are taken from it (other entries and the header keep the file's
  current content; PAYLOAD measures differently on a fresh run, which is older drift and not part of NF4)
- cleanup: every EXPOSED_V21 file / entry removed (refs/cards, _id mask, refs/vector/cards, cards_layers.json, bands.json, work/reseed_cards)
- cards / masks / vectors / bands: export_nf1 functions for the NF4 ids (EXPOSED + the 34 power cards); cards_layers.json and bands.json are merged
- sheet: D:/rc_tmp/critic/nf4/sheet.png (needs fw1 build_nf4.py output in <OUT>/work and the old kit PNGs in <OUT>/old)"""
import argparse, glob, json, os, shutil, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
import export_cards as ecards
import export_nf1 as e1

POWER = ["SIDEEFFECT", "INCUBATE", "CARRIER", "DEADLINE", "BULWARK", "BREACH", "SPOILS", "AMPLIFIER", "HARDWIRE", "BELT", "MOMENTUM", "WIDEBAND",
         "KILLLIST", "SHORTCIRCUIT", "FOCUS", "RECYCLE", "DEEPSCAN", "CAPACITOR", "FEEDBACK", "LIFELINE", "SOLDER", "KWALL", "ULINE", "DEADHAND",
         "DEADAIR", "DOUBLETAP", "ECHO", "FIRSTSTRIKE", "NEXUS", "BRAND", "PLAGUEHEART", "TSUITE", "WILDFIRE", "TWINSOUL"]  # v21 KIND_POWER (cards.json)
IDS = ["EXPOSED"] + POWER
OUT = r"D:/rc_tmp/critic/nf4"


def do_layout(files):
    p = os.path.join(pc.OUT, "cards_layout.json")
    old = json.load(open(p))
    new = ecards.do_json(files)
    nw = {c["id"]: c for c in new["cards"]}
    cards = [nw[c["id"]] if c["id"] in IDS else c for c in old["cards"] if c["id"] != "EXPOSED_V21"]
    assert [c["id"] for c in cards] == [c["id"] for c in new["cards"]], "card order differs from the fresh run"
    old["cards"] = cards
    json.dump(old, open(p, "w", encoding="utf-8"), indent=1)
    print("layout", len(cards), "cards, replaced", len(IDS))


def do_cleanup():
    n = 0
    for pat in ("refs/cards/EXPOSED_V21*.png", "work/reseed_cards/*/EXPOSED_V21*.png", "work/pk3_card_EXPOSED_V21*.png"):
        for f in glob.glob(os.path.join(pc.OUT, pat)):
            os.remove(f)
            n += 1
    for f in ("refs/vector/cards/EXPOSED_V21", ):
        shutil.rmtree(os.path.join(pc.OUT, f), ignore_errors=True)
    p = os.path.join(pc.OUT, "refs", "vector", "cards", "EXPOSED_V21.svg")
    if os.path.exists(p):
        os.remove(p)
        n += 1
    lp = os.path.join(pc.OUT, "cards_layers.json")
    d = json.load(open(lp))
    d["cards"] = [c for c in d["cards"] if c["id"] != "EXPOSED_V21"]
    json.dump(d, open(lp, "w"), indent=1)
    bp = os.path.join(pc.OUT, "refs", "bands.json")
    b = json.load(open(bp))
    for sets in (b["sets"], b["v2"]["sets"]):
        sets.pop("card/EXPOSED_V21", None)
    json.dump(b, open(bp, "w"), indent=1)
    print("cleanup, files removed", n)

HAND = ["INCUBATE", "DEADLINE", "BULWARK", "KWALL", "CAPACITOR", "LIFELINE", "DEADAIR", "TWINSOUL"]
FAMS = ("icon/picto colour: AIM #ff2a5f, BLAST #ffd21f, DELAY #ffd21f, HAYWIRE #b052ff, HOT #ff5a1f, JAM #1fe0ff, MARK #ff2a5f, VIRUS #b052ff"
        "  |  no colour of their own (fallback used): CLASS lime, DRAIN mint, FOLLOW-UP cyan, POOL yellow, REFLECT cyan, REWIRE white")


def do_sheet():
    from PIL import Image, ImageDraw
    sys.path.insert(0, pc.FW_DIR)
    import build_fw1 as b1
    f, f2 = b1.font(26), b1.font(18)
    W = lambda nm: Image.open(os.path.join(OUT, "work", nm)).convert("RGBA")
    pad, bg = 16, (10, 12, 16)
    old = Image.open(os.path.join(OUT, "old", "EXPOSED.png")).convert("RGBA")
    new1, new2 = W("exposed_1x.png"), W("exposed_2x.png")
    mods = {m: (W("pw_%s_1x.png" % m), W("pw_%s_2x.png" % m)) for m in ("before", "2b", "2bc")}
    wild = W("wild_2x.png")
    SW = 1860
    H = 20 + 40 + 40 + 576 + 30 + 40 + 3 * 150 + 40 + 6 * 288 + 40 + 576 + 120
    sh = Image.new("RGB", (SW, H), bg)
    d = ImageDraw.Draw(sh)

    def paste(im, x, y):
        b = Image.new("RGBA", im.size, bg + (255,))
        b.alpha_composite(im)
        sh.paste(b.convert("RGB"), (x, y))
    y = 12
    d.text((pad, y), "NF4 · EXPOSED takes the status clover · power rings 2B (bigger icons in the ring) · preview C (ring tinted by v21 family)", fill=(244, 246, 250), font=f)
    y += 40
    d.text((pad, y), "(a) EXPOSED: left = the retired power face (CARD_LOCK #29), middle = new status clover at 1x (N MARK crosshair, E cleanse, S immune, W x2), right = new at 2x",
           fill=(191, 240, 160), font=f2)
    y += 28
    paste(old, pad, y)
    paste(new1, pad + 300, y)
    paste(new2, pad + 600, y)
    y += 576 + 14
    d.text((pad, y), "(b) hand row, 8 power cards, sticker ~50 px wide (cell 66 px, left) and 2x (cell 132 px, right).  rows: before (FW16 ring) | 2B | 2B + C (tint)",
           fill=(191, 240, 160), font=f2)
    y += 30
    ids = [c["id"] for c in json.load(open(os.path.join(pc.OUT, "cards_layout.json")))["cards"]]
    pw = [i for i in POWER]
    for r, (m, lab) in enumerate((("before", "before"), ("2b", "2B"), ("2bc", "2B + C"))):
        im2 = mods[m][1]
        for k, cid in enumerate(HAND):
            i = pw.index(cid)
            cx, cy = (i % 6) * 576, (i // 6) * 576
            cell = im2.crop((cx, cy, cx + 576, cy + 576))
            paste(cell.resize((66, 66), Image.LANCZOS), pad + 90 + k * 70, y + r * 150 + 40)
            paste(cell.resize((132, 132), Image.LANCZOS), 640 + 80 + k * 136, y + r * 150 + 6)
        d.text((pad, y + r * 150 + 52), lab, fill=(244, 246, 250), font=f2)
        d.text((640, y + r * 150 + 52), lab, fill=(244, 246, 250), font=f2)
    y += 3 * 150 + 10
    d.text((pad, y), "(c) all 34 power cards at 2B (1x, 288 cell). Order: v21 KIND_POWER order of cards.json. Icon scale per card in README (1.0 to 1.54, fitted inside the ring).",
           fill=(191, 240, 160), font=f2)
    y += 28
    paste(mods["2b"][0], pad, y)
    y += 6 * 288 + 10
    d.text((pad, y), "(item 5, option only, not in the kit) WILDFIRE: left = as built (EXPOSED shown as +SWORD), right = EXPOSED shown with its own picture MARK", fill=(191, 240, 160), font=f2)
    y += 28
    paste(wild, pad, y)
    y += 576 + 8
    d.text((pad, y), "(preview C, sheet only) family colours: " + FAMS, fill=(142, 152, 168), font=f2)
    sh = sh.crop((0, 0, SW, y + 40))
    sh.save(os.path.join(OUT, "sheet.png"))
    print("sheet", sh.size)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="layout,cleanup,cards,masks,vectors,bands,sheet")
    only = ap.parse_args().only.split(",")
    files = pc.fw_files() if set(only) - {"sheet"} else None
    if "layout" in only:
        do_layout(files)
    if "cleanup" in only:
        do_cleanup()
    if "cards" in only:
        e1.do_cards(files, IDS)
    if "masks" in only:
        e1.do_masks(IDS)
    if "vectors" in only:
        e1.do_vectors(files, IDS)
    if "bands" in only:
        e1.do_bands(IDS)
    if "sheet" in only:
        do_sheet()
