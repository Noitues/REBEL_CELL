"""NF13 (2026-12-09, designer 2B): 24 PLACEHOLDER perk stickers (15 talents, 9 implants) from fw1's perks_v24.json + nf13_perks.py.
Writes docs/handoff/art_fw1/port/refs/perks/{svg,png1x,png2x,layers.json,perks_v24.json} and the sheet D:/rc_tmp/critic/nf13/sheet.png.
Run from art-pass, never with cwd D:/rc_tmp:   python tools/art_pipeline/port_export/export_nf13.py [--only stickers,sheet]
png1x = 64 px (the in-game die: implant chip die 62 px, wheel2 sticker icons 34-48 px), png2x = 128 px; svg viewBox -64 -64 128 128 (the icons box)."""
import argparse, json, os, shutil, sys, textwrap
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
sys.path.insert(0, pc.FW_DIR)
import nf13_perks as gen

REFS = os.path.join(pc.OUT, "refs", "perks")
OUT = r"D:/rc_tmp/critic/nf13"
WORK = os.path.join(OUT, "work")


def nm(p):
    return "perk_" + p["id"]


def render(perks, size, name):
    """one page, transparent, a size x size cell per sticker -> list of RGBA images"""
    from PIL import Image
    cols = 6
    rows = (len(perks) + cols - 1) // cols
    html = "<!doctype html><meta charset=utf-8><style>html,body{margin:0;background:transparent}.c{position:absolute;width:%dpx;height:%dpx}svg{display:block}</style><body>" % (size, size)
    for i, p in enumerate(perks):
        html += '<div class=c style="left:%dpx;top:%dpx">%s</div>' % ((i % cols) * size, (i // cols) * size, gen.sticker_svg(p, size))
    os.makedirs(WORK, exist_ok=True)
    hp, pp = os.path.join(WORK, name + ".html"), os.path.join(WORK, name + ".png")
    open(hp, "w", encoding="utf-8").write(html)
    pc.shot(hp, pp, cols * size, rows * size + 120, transparent=True, budget=8000)
    im = Image.open(pp).convert("RGBA")
    return [im.crop(((i % cols) * size, (i // cols) * size, (i % cols) * size + size, (i // cols) * size + size)) for i in range(len(perks))]


def do_stickers():
    perks = gen.load()
    for d in ("svg", "png1x", "png2x"):
        os.makedirs(os.path.join(REFS, d), exist_ok=True)
    for p in perks:
        open(os.path.join(REFS, "svg", nm(p) + ".svg"), "w", encoding="utf-8").write(gen.sticker_svg(p, 128))
    for size, d in ((64, "png1x"), (128, "png2x")):
        for p, im in zip(perks, render(perks, size, "nf13_" + d)):
            im.save(os.path.join(REFS, d, nm(p) + ".png"))
    shutil.copy(os.path.join(pc.FW_DIR, "perks_v24.json"), os.path.join(REFS, "perks_v24.json"))
    entries = [{"name": nm(p), "id": p["id"], "player_name": p["name"], "kind": p["kind"], "tier": p["tier"], "rule": p["rule"], "picto": p["picto_desc"],
                "svg": "refs/perks/svg/%s.svg" % nm(p), "png1x": "refs/perks/png1x/%s.png" % nm(p), "png2x": "refs/perks/png2x/%s.png" % nm(p),
                "placeholder": True, "layers_in_paint_order": ["shadow", "die-cut body (talent: circle, implant: chip die with pins)", "picto (white fill + ink outline)"]} for p in perks]
    json.dump({"note": ("NF13 PLACEHOLDER perk stickers (designer 2026-12-09, 2B); names may change, so every sticker is generated from refs/perks/perks_v24.json "
                        "(fw1 tools/art_pipeline/fourwedge/nf13_perks.py). viewBox -64 -64 128 128; png1x 64 px, png2x 128 px, transparent. "
                        "Talent = round die-cut, violet body #7b3cff; implant = square chip die with pins, green body #1fd6a0; ink #14161c; picto white + ink outline (CARD_LOCK style). "
                        "No player name on the sticker."), "stickers": entries}, open(os.path.join(REFS, "layers.json"), "w"), indent=1)
    print("stickers", len(entries))


def do_sheet():
    from PIL import Image, ImageDraw
    import build_fw1 as b1
    perks = gen.load()
    f, f2, f3 = b1.font(28), b1.font(20), b1.font(16)
    bg, pad = (10, 12, 16), 20
    SW, CW, CH = 2160, 700, 150
    op = lambda p, d: Image.open(os.path.join(REFS, d, nm(p) + ".png")).convert("RGBA")
    groups = [("TALENTS (round die-cut)", [p for p in perks if p["kind"] == "talent"]), ("IMPLANTS (square chip die with pins)", [p for p in perks if p["kind"] == "implant"])]
    rows = sum((len(g) + 2) // 3 for _, g in groups)
    sh = Image.new("RGB", (SW, 60 + 2 * 50 + rows * CH + 700), bg)
    d = ImageDraw.Draw(sh)
    d.text((pad, 12), "NF13 - %d perk stickers (24 v24 + 5 older implants) (PLACEHOLDER, names may change) - one picto per perk, from perks_v24.json" % len(perks), fill=(244, 246, 250), font=f)
    y = 60
    for title, g in groups:
        d.text((pad, y), "%s - %d" % (title, len(g)), fill=(191, 240, 160), font=f2)
        y += 40
        for i, p in enumerate(g):
            x, yy = pad + (i % 3) * CW, y + (i // 3) * CH
            sh.paste(op(p, "png2x"), (x, yy), op(p, "png2x"))
            d.text((x + 140, yy + 6), p["name"] + ("  [%s]" % p["tier"] if p["kind"] == "talent" else ""), fill=(244, 246, 250), font=f2)
            ty = yy + 34
            for ln in textwrap.wrap(p["rule"], 46)[:4]:
                d.text((x + 140, ty), ln, fill=(200, 206, 216), font=f3)
                ty += 19
            for ln in textwrap.wrap("picto: " + p["picto_desc"], 52)[:2]:
                d.text((x + 140, ty), ln, fill=(120, 130, 146), font=f3)
                ty += 19
        y += ((len(g) + 2) // 3) * CH + 10
    d.text((pad, y), "In-game size (1x, 64 px; the chip die is 62 px, wheel2 icons 34-48 px), 4x nearest: left a mock of today's implant (letter chip, NotebookChip, D = DEADMAN), then FRESH RECRUIT (talent), BALLAST (implant)", fill=(191, 240, 160), font=f2)
    y += 40
    page = Image.new("RGBA", (300, 96), (236, 230, 214, 255))
    pd = ImageDraw.Draw(page)
    for yy in range(20, 96, 18):
        pd.line([(0, yy), (300, yy)], fill=(176, 196, 222, 255))
    # mock of the existing letter chip: a die with the implant's initial (no pictogram exists yet)
    pd.rounded_rectangle([14, 14, 76, 76], 10, fill=(34, 38, 48, 255), outline=(20, 22, 28, 255), width=3)
    pd.text((38, 28), "D", fill=(244, 246, 250, 255), font=b1.font(34))
    for k, pid in enumerate(("FRESH", "I_BALLAST")):
        p = [q for q in perks if q["id"] == pid][0]
        s = op(p, "png1x")
        page.alpha_composite(s, (96 + k * 96, 16))
    big = page.resize((page.width * 4, page.height * 4), Image.NEAREST)
    sh.paste(big.convert("RGB"), (pad, y))
    y += big.height + 12
    d.text((pad, y), "Note: no perk had art; the five older implants (DEADMAN, FILTER, PLATED, ETCHING, SNAPNUDGE) are included. Godot draws an implant as a letter chip die; a talent is a wheel2 sticker slot.", fill=(200, 206, 216), font=f3)
    sh = sh.crop((0, 0, SW, y + 40))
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
