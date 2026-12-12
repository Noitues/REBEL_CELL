"""NF42 (2026-12-11): the 49 implant stickers that had no art (63 b_implant_* in port-campaign-b minus the 14 of NF13), same recipe as NF13
(fw1 nf13_perks.sticker_svg; pictos from fw1 nf42_perks.py -> perks_nf42.json). Appends to refs/perks/{svg,png1x,png2x,layers.json}, copies perks_nf42.json,
checks that every b_implant_* has a file, writes the sheet D:/rc_tmp/critic/nf42/sheet.png.
Run from art-pass, never with cwd D:/rc_tmp:   python tools/art_pipeline/port_export/export_nf42.py [--only stickers,sheet]"""
import argparse, json, os, shutil, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
sys.path.insert(0, pc.FW_DIR)
import nf13_perks as gen
import export_nf13 as e13

REFS = e13.REFS
OUT = r"D:/rc_tmp/critic/nf42"
e13.WORK = os.path.join(OUT, "work")
nm = e13.nm


def new_perks():
    return json.load(open(os.path.join(pc.FW_DIR, "perks_nf42.json"), encoding="utf-8"))["perks"]


def all_implants():
    return [p for p in gen.load() if p["kind"] == "implant"] + new_perks()


def do_stickers():
    perks = new_perks()
    for size, d in ((64, "png1x"), (128, "png2x")):
        for p, im in zip(perks, e13.render(perks, size, "nf42_" + d)):
            im.save(os.path.join(REFS, d, nm(p) + ".png"))
    for p in perks:
        open(os.path.join(REFS, "svg", nm(p) + ".svg"), "w", encoding="utf-8").write(gen.sticker_svg(p, 128))
    shutil.copy(os.path.join(pc.FW_DIR, "perks_nf42.json"), os.path.join(REFS, "perks_nf42.json"))
    lp = os.path.join(REFS, "layers.json")
    lay = json.load(open(lp, encoding="utf-8"))
    keep = [e for e in lay["stickers"] if e["id"] not in {p["id"] for p in perks}]
    lay["stickers"] = keep + [{"name": nm(p), "id": p["id"], "game_id": p["game_id"], "player_name": p["name"], "kind": p["kind"], "tier": p["tier"], "rule": p["rule"], "picto": p["picto_desc"],
                               "svg": "refs/perks/svg/%s.svg" % nm(p), "png1x": "refs/perks/png1x/%s.png" % nm(p), "png2x": "refs/perks/png2x/%s.png" % nm(p),
                               "placeholder": True, "nf42": True, "layers_in_paint_order": ["shadow", "die-cut body (implant: chip die with pins)", "picto (white fill + ink outline)"]} for p in perks]
    json.dump(lay, open(lp, "w", encoding="utf-8"), indent=1)
    ids = {d["game_id"] for d in json.load(open(os.path.join(pc.FW_DIR, "perks_nf42.json")))["perks"]}
    src = json.load(open(os.path.join(pc.FW_DIR, "nf42_implants_src.json"), encoding="utf-8"))
    missing = [d["id"] for d in src if not os.path.exists(os.path.join(REFS, "png1x", "perk_I_%s.png" % d["proto"]))]
    print("stickers", len(perks), "implants in game", len(src), "missing files", missing)


def do_sheet():
    from PIL import Image, ImageDraw
    import build_fw1 as b1
    perks = all_implants()
    newids = {p["id"] for p in new_perks()}
    f, f2, f3 = b1.font(28), b1.font(20), b1.font(15)
    bg, pad = (10, 12, 16), 20
    SW = 2160
    op = lambda p, d: Image.open(os.path.join(REFS, d, nm(p) + ".png")).convert("RGBA")
    # 1x grid: in-game die 64 px on a notebook page, 8 columns of cell 130 px wide with the name beneath (new = green mark)
    cw, ch, cols = 140, 112, 15
    rows = (len(perks) + cols - 1) // cols
    big = [p for p in new_perks() if p["id"] in ("I_AUTODOC", "I_BACKDOOR", "I_CAPACITOR", "I_GHOSTPTR", "I_LEDGERCHIP", "I_PLAGUE", "I_SLEEPER", "I_ZERODAY")]
    sh = Image.new("RGB", (SW, 60 + 40 + rows * ch + 60 + 40 + 2 * 160 + 80), bg)
    d = ImageDraw.Draw(sh)
    d.text((pad, 12), "NF42 - 63 implant stickers at in-game size (64 px chip die); %d new, marked N (the 14 of NF13 unmarked)" % len(new_perks()), fill=(244, 246, 250), font=f)
    y = 60
    page = Image.new("RGBA", (SW - 2 * pad, rows * ch + 10), (236, 230, 214, 255))
    pd = ImageDraw.Draw(page)
    for yy in range(18, page.height, 18):
        pd.line([(0, yy), (page.width, yy)], fill=(176, 196, 222, 255))
    for i, p in enumerate(perks):
        x, yy = (i % cols) * cw + 10, (i // cols) * ch + 6
        page.alpha_composite(op(p, "png1x"), (x + 22, yy))
        pd.text((x, yy + 68), p["name"][:16], fill=(20, 22, 28, 255), font=f3)
        if p["id"] in newids:
            pd.text((x, yy), "N", fill=(10, 140, 90, 255), font=f2)
    sh.paste(page.convert("RGB"), (pad, y))
    y += page.height + 14
    d.text((pad, y), "2x (128 px) of eight, the ones with the most to read", fill=(191, 240, 160), font=f2)
    y += 36
    for i, p in enumerate(big):
        x, yy = pad + (i % 4) * 530, y + (i // 4) * 160
        sh.paste(op(p, "png2x"), (x, yy), op(p, "png2x"))
        d.text((x + 140, yy + 6), p["name"], fill=(244, 246, 250), font=f2)
        d.text((x + 140, yy + 34), "picto: " + p["picto_desc"][:46], fill=(120, 130, 146), font=f3)
    y += 2 * 160 + 10
    sh = sh.crop((0, 0, SW, y))
    os.makedirs(OUT, exist_ok=True)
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
