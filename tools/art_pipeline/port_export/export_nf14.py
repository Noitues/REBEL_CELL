"""NF14 (2026-12-10): talent wheel segments filled with the zoomed-in perk icon. Reads fw1 tools/art_pipeline/fourwedge/talent_fill.json
(made by nf14_fill.py) and writes docs/handoff/art_fw1/port/refs/perks/talent_fill/{talent_fill.json, svg/, png/} (the field art per talent)
and the sheet D:/rc_tmp/critic/nf14/sheet.png.  Run from art-pass, never with cwd D:/rc_tmp:  python tools/art_pipeline/port_export/export_nf14.py [--only fill,field,sheet]"""
import argparse, json, math, os, shutil, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
sys.path.insert(0, pc.FW_DIR)
import nf13_perks as gen
import nf14_fill as nf

REFS = os.path.join(pc.OUT, "refs", "perks", "talent_fill")
OUT = r"D:/rc_tmp/critic/nf14"
WORK = os.path.join(OUT, "work")
K_GAME = 1.2  # in-game wheel scale (outer edge 250 -> 300 px, as in the perks.png capture)
SSR = 3
PAPER, INK = (220, 207, 182), (20, 22, 28)


def talents():
    return [p for p in gen.load() if p["kind"] == "talent"]


def do_fill():
    fill = nf.compute(3.0, WORK)
    os.makedirs(REFS, exist_ok=True)
    json.dump(fill, open(os.path.join(pc.FW_DIR, "talent_fill.json"), "w"), indent=1)
    shutil.copy(os.path.join(pc.FW_DIR, "talent_fill.json"), os.path.join(REFS, "talent_fill.json"))
    print("fill", len(fill["talents"]), "extent", fill["field_extent_units"])


def load_fill():
    return json.load(open(os.path.join(REFS, "talent_fill.json")))


def ppu(fill):
    smax = fill.get("max_scale") or max(v["scale"] for r in fill["layouts"]["w2"]["fit"].values() for v in r.values())
    return int(math.ceil(2 * K_GAME * smax)), smax


def do_field():
    from PIL import Image
    fill = load_fill()
    E = fill["field_extent_units"]
    pp, _ = ppu(fill)
    size = 2 * E * pp
    for d in ("svg", "png"):
        os.makedirs(os.path.join(REFS, d), exist_ok=True)
    for p in talents():
        svg = nf.field_svg(p, E, size)
        sp = os.path.join(REFS, "svg", "field_%s.svg" % p["id"])
        open(sp, "w", encoding="utf-8").write(svg)
        hp = os.path.join(WORK, "field_%s.html" % p["id"])
        os.makedirs(WORK, exist_ok=True)
        open(hp, "w", encoding="utf-8").write("<!doctype html><meta charset=utf-8><style>html,body{margin:0}svg{display:block}</style><body>" + svg)
        pc.shot(hp, os.path.join(REFS, "png", "field_%s.png" % p["id"]), size, size, transparent=True, budget=4000)
    im = Image.open(os.path.join(REFS, "png", "field_%s.png" % talents()[0]["id"]))
    print("field", len(talents()), "px per unit", pp, "png", im.size)


def render_cell(canvas_layer, fimg, pp, fill, layout, pid, loc, cx, cy, ssr, key="fit"):
    """paint the filled segment `loc` of talent `pid` into RGBA `canvas_layer`, wheel centre at (cx, cy) game px, supersampled by ssr"""
    from PIL import Image, ImageDraw
    e = fill["layouts"][layout][key][pid][loc["id"]]
    k = K_GAME * ssr
    f = e["scale"] * k / pp  # field png px -> canvas px
    w, h = int(fimg.width * f), int(fimg.height * f)
    tex = fimg.resize((max(1, w), max(1, h)), Image.LANCZOS)
    # texture centre (unit 0,0) at tex centre; unit (centre_uv) must land at the anchor
    ax, ay = cx * ssr + e["anchor_px"][0] * k, cy * ssr + e["anchor_px"][1] * k
    ox = ax - (w / 2 + e["centre_uv"][0] * pp * f)
    oy = ay - (h / 2 + e["centre_uv"][1] * pp * f)
    mask = Image.new("L", canvas_layer.size, 0)
    poly = [(cx * ssr + x * k, cy * ssr + y * k) for x, y in loc["poly_px"]]
    ImageDraw.Draw(mask).polygon(poly, fill=255)
    body = tuple(int(gen.BODY["talent"][i:i + 2], 16) for i in (1, 3, 5)) + (255,)
    layer = Image.new("RGBA", canvas_layer.size, body)  # past the art's edge the field is flat colour (Godot: clamp)
    layer.paste(tex, (int(round(ox)), int(round(oy))))
    layer.putalpha(Image.composite(layer.getchannel("A"), Image.new("L", layer.size, 0), mask))
    canvas_layer.alpha_composite(layer)
    ImageDraw.Draw(canvas_layer).line(poly + [poly[0]], fill=INK + (255,), width=int(2.2 * ssr), joint="curve")
    return poly


def wheel_img(fill, imgs, pp, order, ssr=SSR, key="fit"):
    from PIL import Image, ImageDraw
    S = 660
    layer = Image.new("RGBA", (S * ssr, S * ssr), PAPER + (255,))
    cx = cy = S / 2
    locs = [l for l in fill["layouts"]["w2"]["locations"] if l["id"] != "core"]
    d = ImageDraw.Draw(layer)
    r = nf.CORE_R * K_GAME * ssr
    d.ellipse([cx * ssr - r, cy * ssr - r, cx * ssr + r, cy * ssr + r], outline=(90, 84, 74, 255), width=2 * ssr)
    for loc, pid in zip(locs, order):
        render_cell(layer, imgs[pid], pp, fill, "w2", pid, loc, cx, cy, ssr, key)
    return layer.resize((S, S), Image.LANCZOS).convert("RGB")


def do_sheet():
    from PIL import Image, ImageDraw
    import build_fw1 as b1
    fill = load_fill()
    pp, smax = ppu(fill)
    ids = fill["talents"]
    imgs = {i: Image.open(os.path.join(REFS, "png", "field_%s.png" % i)).convert("RGBA") for i in ids}
    A = ids[:9]
    B = ids[9:] + ids[:3]
    B = B[::-1]
    wa, wb = wheel_img(fill, imgs, pp, A), wheel_img(fill, imgs, pp, B)
    f, f2, f3 = b1.font(26), b1.font(18), b1.font(14)
    W = 2160
    sh = Image.new("RGB", (W, 2600), (10, 12, 16))
    d = ImageDraw.Draw(sh)
    d.text((20, 10), "NF14 - talent wheel, segments filled with the zoomed-in perk icon (in-game size, k=%.1f; wheel2 radii; upright rule)" % K_GAME, fill=(244, 246, 250), font=f)
    sh.paste(wa, (20, 60))
    sh.paste(wb, (720, 60))
    d.text((20, 724), "layout A: " + " ".join(A), fill=(200, 206, 216), font=f3)
    d.text((720, 724), "layout B: " + " ".join(B), fill=(200, 206, 216), font=f3)
    d.text((1400, 70), "Rule: upright on screen; scale = biggest keeping the whole picto", fill=(191, 240, 160), font=f2)
    d.text((1400, 96), "(white + ink outline) inside the segment, 3 ref px margin; anchor: within 7% of best, nearest the middle.", fill=(191, 240, 160), font=f2)
    d.text((1400, 122), "Core stays empty (dashed): signatures only.", fill=(200, 206, 216), font=f2)
    # grid: each talent in its hardest location
    locs = {l["id"]: l for l in fill["layouts"]["w2"]["locations"]}
    y0 = 770
    d.text((20, y0 - 34), "Hardest location per talent (smallest scale), 1x game px", fill=(191, 240, 160), font=f2)
    x, y, rowh = 20, y0, 0
    for n, pid in enumerate(ids):
        row = fill["layouts"]["w2"]["fit"][pid]
        lid = min((k for k in row if k != "core"), key=lambda k: (row[k]["scale"], k))
        loc = locs[lid]
        xs, ys = [p[0] for p in loc["poly_px"]], [p[1] for p in loc["poly_px"]]
        ssr = 3
        SW_, SH_ = int((max(xs) - min(xs)) * K_GAME) + 12, int((max(ys) - min(ys)) * K_GAME) + 12
        layer = Image.new("RGBA", (SW_ * ssr, SH_ * ssr), PAPER + (255,))
        cx = SW_ / 2 - (max(xs) + min(xs)) / 2 * K_GAME
        cy = SH_ / 2 - (max(ys) + min(ys)) / 2 * K_GAME
        render_cell(layer, imgs[pid], pp, fill, "w2", pid, loc, cx, cy, ssr)
        tile = layer.resize((SW_, SH_), Image.LANCZOS).convert("RGB")
        if x + SW_ > W - 20:
            x, y, rowh = 20, y + rowh + 20, 0
        sh.paste(tile, (x, y))
        d.text((x, y + SH_ + 2), "%s %s s%.2f key %sx%s px" % (pid, lid, row[lid]["scale"], row[lid]["key_px"][0], row[lid]["key_px"][1]), fill=(244, 246, 250), font=f3)
        x += SW_ + 20
        rowh = max(rowh, SH_ + 22)
    y0 = y + rowh - 3 * 0
    sh = sh.crop((0, 0, W, y0 + 10))
    os.makedirs(OUT, exist_ok=True)
    sh.save(os.path.join(OUT, "sheet.png"))
    print("sheet", sh.size)


def do_sheet_b():
    """variant B (zoom + crop) next to A (fit): two layouts x (A | B), and the thin-ring grid for B"""
    from PIL import Image, ImageDraw
    import build_fw1 as b1
    fill = load_fill()
    pp, _ = ppu(fill)
    ids = fill["talents"]
    imgs = {i: Image.open(os.path.join(REFS, "png", "field_%s.png" % i)).convert("RGBA") for i in ids}
    LA, LB = ids[:9], (ids[9:] + ids[:3])[::-1]
    f, f2, f3 = b1.font(26), b1.font(18), b1.font(14)
    W = 2160
    sh = Image.new("RGB", (W, 5200), (10, 12, 16))
    d = ImageDraw.Draw(sh)
    d.text((20, 10), "NF14 B - zoom and crop (right) next to the whole-picto fit A (left); in-game size k=%.1f, upright" % K_GAME, fill=(244, 246, 250), font=f)
    y = 56
    for name, order in (("layout A: ", LA), ("layout B: ", LB)):
        sh.paste(wheel_img(fill, imgs, pp, order, key="fit"), (20, y))
        sh.paste(wheel_img(fill, imgs, pp, order, key="fit_b"), (720, y))
        d.text((20, y + 664), name + " ".join(order) + "   [A fit]", fill=(200, 206, 216), font=f3)
        d.text((720, y + 664), name + " ".join(order) + "   [B zoom]", fill=(191, 240, 160), font=f3)
        y += 690
    d.text((1400, 70), "B: key shape ~1.8x segment depth (thin rings),", fill=(191, 240, 160), font=f2)
    d.text((1400, 96), "~1.2x inscribed size (ring 0, core). Anchor = segment", fill=(191, 240, 160), font=f2)
    d.text((1400, 122), "middle, zoom centre = the talent's focus.", fill=(191, 240, 160), font=f2)
    d.text((20, y), "Thin rings, B zoom: each talent at its thinnest-ring location where least of the picto survives (grid), game px", fill=(191, 240, 160), font=f2)
    y += 34
    locs = {l["id"]: l for l in fill["layouts"]["w2"]["locations"]}
    x, rowh = 20, 0
    for pid in ids:
        row = fill["layouts"]["w2"]["fit_b"][pid]
        lid = min((k for k in row if k.startswith(("r1", "r2"))), key=lambda k: (row[k]["key_visible"], k))
        loc = locs[lid]
        xs, ys = [p[0] for p in loc["poly_px"]], [p[1] for p in loc["poly_px"]]
        ssr = 3
        SW_, SH_ = int((max(xs) - min(xs)) * K_GAME) + 12, int((max(ys) - min(ys)) * K_GAME) + 12
        layer = Image.new("RGBA", (SW_ * ssr, SH_ * ssr), PAPER + (255,))
        cx = SW_ / 2 - (max(xs) + min(xs)) / 2 * K_GAME
        cy = SH_ / 2 - (max(ys) + min(ys)) / 2 * K_GAME
        render_cell(layer, imgs[pid], pp, fill, "w2", pid, loc, cx, cy, ssr, "fit_b")
        tile = layer.resize((SW_, SH_), Image.LANCZOS).convert("RGB")
        if x + SW_ > W - 20:
            x, y, rowh = 20, y + rowh + 20, 0
        sh.paste(tile, (x, y))
        d.text((x, y + SH_ + 2), "%s %s %.0f%% key, focus: %s" % (pid, lid, row[lid]["key_visible"] * 100, fill["focus"][pid]["what"][:34]), fill=(244, 246, 250), font=f3)
        x += SW_ + 20
        rowh = max(rowh, SH_ + 22)
    sh = sh.crop((0, 0, W, y + rowh + 10))
    sh.save(os.path.join(OUT, "sheet_b.png"))
    print("sheet_b", sh.size)


SIX = ["STEADY", "REFIT", "FRESH", "RETOOL", "SHORTF", "BADW"]
OLD_FILL = os.path.join(OUT, "talent_fill_nf14.json")  # the NF14 B numbers (fw1 ded922ae6), the left-hand side of the NF15 sheet
OUT15 = r"D:/rc_tmp/critic/nf15"


def do_sheet_nf15():
    """NF15: the six retuned talents, each in every thin-ring location, NF14 B | NF15 side by side; then the full wheel (two layouts) with NF15"""
    from PIL import Image, ImageDraw
    import build_fw1 as b1
    fill = load_fill()
    old = json.load(open(OLD_FILL))
    pp, _ = ppu(fill)
    ids = fill["talents"]
    imgs = {i: Image.open(os.path.join(REFS, "png", "field_%s.png" % i)).convert("RGBA") for i in ids}
    f, f2, f3 = b1.font(26), b1.font(18), b1.font(14)
    W, ZS, ssr = 2160, 0.7, 3
    locs = [l for l in fill["layouts"]["w2"]["locations"] if l["ring"] in (1, 2)]
    sh = Image.new("RGB", (W, 9000), (10, 12, 16))
    d = ImageDraw.Draw(sh)
    d.text((20, 10), "NF15 - the six weak thin-ring crops retuned: NF14 B (left) | NF15 (right), every thin-ring location (wheel2 radii, 0.7x game px)", fill=(244, 246, 250), font=f)
    y = 56

    def tile(fl, pid, loc):
        xs, ys = [p[0] for p in loc["poly_px"]], [p[1] for p in loc["poly_px"]]
        SW_, SH_ = int((max(xs) - min(xs)) * K_GAME) + 12, int((max(ys) - min(ys)) * K_GAME) + 12
        layer = Image.new("RGBA", (SW_ * ssr, SH_ * ssr), PAPER + (255,))
        cx = SW_ / 2 - (max(xs) + min(xs)) / 2 * K_GAME
        cy = SH_ / 2 - (max(ys) + min(ys)) / 2 * K_GAME
        render_cell(layer, imgs[pid], pp, fl, "w2", pid, loc, cx, cy, ssr, "fit_b")
        t = layer.resize((SW_, SH_), Image.LANCZOS).convert("RGB")
        return t.resize((int(SW_ * ZS), int(SH_ * ZS)), Image.LANCZOS)
    for pid in SIX:
        d.text((20, y), "%s - key part: %s" % (pid, fill["nf15_keypart"][pid][0]["what"]), fill=(191, 240, 160), font=f2)
        y += 30
        x, rowh = 20, 0
        for loc in locs:
            e, o = fill["layouts"]["w2"]["fit_b"][pid][loc["id"]], old["layouts"]["w2"]["fit_b"][pid][loc["id"]]
            a = fill["layouts"]["w2"]["fit"][pid][loc["id"]]["scale"]
            to, tn = tile(old, pid, loc), tile(fill, pid, loc)
            if x + to.width + tn.width + 14 > W - 20:
                x, y, rowh = 20, y + rowh + 14, 0
            sh.paste(to, (x, y))
            sh.paste(tn, (x + to.width + 8, y))
            d.text((x, y + to.height + 2), "%s NF14 B x%.2f A" % (loc["id"], o["scale"] / a), fill=(200, 206, 216), font=f3)
            d.text((x + to.width + 8, y + tn.height + 2), "NF15 x%.2f A%s" % (e["scale"] / a, " (<1.3)" if e.get("weak") else ""),
                   fill=(255, 150, 120) if e.get("weak") else (191, 240, 160), font=f3)
            x += to.width + tn.width + 30
            rowh = max(rowh, to.height + 22)
        y += rowh + 24
    LA, LB = ids[:9], (ids[9:] + ids[:3])[::-1]
    d.text((20, y), "Full wheel with NF15 (in-game size k=%.1f), two layouts. A: %s" % (K_GAME, " ".join(LA)), fill=(191, 240, 160), font=f2)
    d.text((720, y + 24), "B: " + " ".join(LB), fill=(191, 240, 160), font=f2)
    y += 54
    sh.paste(wheel_img(fill, imgs, pp, LA, key="fit_b"), (20, y))
    sh.paste(wheel_img(fill, imgs, pp, LB, key="fit_b"), (720, y))
    y += 670
    sh = sh.crop((0, 0, W, y))
    os.makedirs(OUT15, exist_ok=True)
    sh.save(os.path.join(OUT15, "sheet.png"))
    print("sheet nf15", sh.size)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="fill,field,sheet,sheet_b")
    only = ap.parse_args().only.split(",")
    if "fill" in only:
        do_fill()
    if "field" in only:
        do_field()
    if "sheet" in only:
        do_sheet()
    if "sheet_b" in only:
        do_sheet_b()
    if "sheet_nf15" in only:
        do_sheet_nf15()  # NF15: --only fill,sheet_nf15
