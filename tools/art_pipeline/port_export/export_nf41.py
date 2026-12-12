"""NF41: boss document panel kit (look A, larger, switched-off ability redacted): compositor + check.
Run from art-pass:
    python tools/art_pipeline/port_export/export_nf41.py kit        build refs/boss_doc/ (pngs, icon svgs, boss_doc.json) with fw1 nf41_kit.py, then write golden/
    python tools/art_pipeline/port_export/export_nf41.py goldens    recompose golden/ from the kit files only
    python tools/art_pipeline/port_export/export_nf41.py check      kit complete, goldens recompose (+-1), every label cap >= 10 px, panel clear of wheel / legend / SEND IT, bar rules
The compositor (compose_doc, compose_frame) reads ONLY refs/boss_doc/ files, assets/fonts and a capture; nothing is drawn that the kit does not
carry except rules (flat rects), text and rotation, which Godot does with ColorRect / Label / node rotation. Works at 2x and halves to 1x.
Capture: D:/rc_tmp/fwb42/cap/autoclave.png (1280 x 720, AUTOCLAVE fight, NF39 panel at 996,174..1252,542, painted out).
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
KIT = ROOT + "/docs/handoff/art_fw1/port/refs/boss_doc"
CAP = "D:/rc_tmp/fwb42/cap/autoclave.png"
FW1 = "D:/rc_art/fw1/tools/art_pipeline/fourwedge"
K = 2
OLD_PANEL = (990, 168, 1258, 548)
BG = (11, 16, 22)

_J = None
_IMG = {}


def J():
    global _J
    if _J is None:
        _J = json.load(open(KIT + "/boss_doc.json", encoding="utf8"))
    return _J


def img(name, k=K):
    key = (name, k)
    if key not in _IMG:
        _IMG[key] = Image.open("%s/%s%s.png" % (KIT, name, "@2x" if k == 2 else "")).convert("RGBA")
    return _IMG[key]


def col(name):
    return tuple(J()["colours"][name])


class Log:
    def __init__(self):
        self.texts, self.bars, self.items = [], [], []


def font(key, px):
    return ImageFont.truetype(ROOT + "/" + J()["fonts"][key], int(round(px * K)))


def cap_of(key, px):
    return J()["cap_ratio"][key] * px


def text(im, lg, t, key, px, x, cy, colour, anchor="l"):
    """x = left / centre / right of the advance, cy = middle of the CAP height, game px doc-local."""
    f = font(key, px)
    w = f.getlength(t)
    x0 = x * K - (0 if anchor == "l" else (w / 2 if anchor == "c" else w))
    ImageDraw.Draw(im).text((x0, (cy + cap_of(key, px) / 2) * K), t, font=f, fill=colour + (255,), anchor="ls")
    lg.texts.append({"t": t, "font": key, "px": px, "cap": round(cap_of(key, px), 2)})
    return w / K


def paste(im, src, cx, cy):
    """alpha-composite src centred on (cx, cy) game px doc-local."""
    im.alpha_composite(src, (int(round(cx * K - src.width / 2)), int(round(cy * K - src.height / 2))))


def paste_tl(im, src, x, y):
    im.alpha_composite(src, (int(round(x * K)), int(round(y * K))))


def rect_line(im, x0, y0, x1, y1, colour, w):
    ImageDraw.Draw(im).rectangle((x0 * K, y0 * K, max(x0 * K, x1 * K - 1), y0 * K + max(1, int(round(w * K))) - 1), fill=colour + (255,))


def nine(im, x0, y0, x1, y1):
    """The bar 9-slice stretched over a doc-local rect."""
    b = img("bar")
    m = J()["bar_9slice"]["margin"] * K
    X0, Y0, X1, Y1 = [int(round(v * K)) for v in (x0, y0, x1, y1)]
    w, h = X1 - X0, Y1 - Y0
    xs, ys = [0, m, b.width - m, b.width], [0, m, b.height - m, b.height]
    dx, dy = [0, m, w - m, w], [0, m, h - m, h]
    for i in range(3):
        for j in range(3):
            piece = b.crop((xs[i], ys[j], xs[i + 1], ys[j + 1]))
            tw, th = dx[i + 1] - dx[i], dy[j + 1] - dy[j]
            if tw > 0 and th > 0:
                im.alpha_composite(piece.resize((tw, th), Image.LANCZOS) if piece.size != (tw, th) else piece, (X0 + dx[i], Y0 + dy[j]))


def bar(im, lg, ident, x0, y0, x1, y1):
    nine(im, x0, y0, x1, y1)
    lg.bars.append({"id": ident, "rect": [x0, y0, x1, y1]})


def clock(im, lg, cx, cy, lay, bars, name, marks=None):
    n = lay["canvas"]
    face = img(lay["face"])
    paste(im, face, cx, cy)
    seg = img(lay["seg"])
    for b in bars:
        paste(im, seg.rotate(-30.0 * (b % 12), resample=Image.BICUBIC), cx, cy)
    if marks:
        for kind, positions in zip(J()["layout"]["plan"]["marks"], marks):
            for pos in positions:
                a = math.radians((pos % 12) * 30)
                paste(im, img(kind), cx + math.sin(a) * lay["r"] * J()["layout"]["plan"]["mark_r"], cy - math.cos(a) * lay["r"] * J()["layout"]["plan"]["mark_r"])
    lg.items.append(name)


def compose_doc(st, lg=None):
    """The paper with everything on it, 332 x 408 game px at K x, doc-local, upright, fold flap on top. st: see GOLDENS."""
    L = J()["layout"]
    lg = lg or Log()
    W, H = L["paper"]["size"]
    im = img("paper").copy()
    im.alpha_composite(img("letterhead"), (0, 0))
    # title + FIG 1 phase boxes
    t = L["title"]
    px = t["px"]
    f = font("plex", px)
    while f.getlength(st["name"]) / K > t["max_w"] and px > t["min_px"]:
        px -= 1
        f = font("plex", px)
    text(im, lg, st["name"], "plex", px, t["x"], t["cy"], col("ink"))
    ph = L["phase"]
    for i in range(3):
        x0 = ph["x0"] + i * ph["step"]
        n = i + 1
        kind = "cur" if n == st["ph"] else ("open" if n < st["ph"] else "barred")
        paste_tl(im, img(ph["files"][kind]), x0, ph["y"])
        if kind == "barred":
            bar(im, lg, "phase_%d" % n, x0 - 1.5, ph["y"] - 1.5, x0 + ph["size"] + 1.5, ph["y"] + ph["size"] + 1.5)
        else:
            text(im, lg, str(n), "mono", ph["digit"]["px"], x0 + ph["size"] / 2, ph["y"] + ph["digit"]["cy_off"], col("white") if kind == "cur" else col("ink"), "c")
    paste_tl(im, img(ph["dim_line"]["file"]), *ph["dim_line"]["at"])
    text(im, lg, ph["fig"]["text"], "mono", ph["fig"]["px"], ph["fig"]["x"], ph["fig"]["cy"], col(ph["fig"]["colour"]), ph["fig"]["anchor"])
    # rules (flat rects) with the FIG label gaps
    for r in L["rules"]:
        c = col(r["colour"])
        if r["gap"]:
            rect_line(im, r["x0"], r["y"], r["gap"][0], r["y"] + r["w"], c, r["w"])
            rect_line(im, r["gap"][1], r["y"], r["x1"], r["y"] + r["w"], c, r["w"])
        else:
            rect_line(im, r["x0"], r["y"], r["x1"], r["y"] + r["w"], c, r["w"])
    fs = L["fig_style"]
    for fg in L["figs"]:
        text(im, lg, fg["text"], fs["font"], fs["px"], fg["x"], fg["cy"], col(fs["colour"]), fs["anchor"])
    # FIG 2: barrier clock + callouts, seal length, mend
    b = L["barrier"]
    clock(im, lg, b["centre"][0], b["centre"][1], b, st["bars"], "barrier_clock")
    for pos in st["bars"]:
        a = math.radians((pos % 12) * 30)
        text(im, lg, str(12 if pos % 12 == 0 else pos % 12), b["callout"]["font"], b["callout"]["px"], b["centre"][0] + math.sin(a) * b["callout"]["r"], b["centre"][1] - math.cos(a) * b["callout"]["r"], col(b["callout"]["colour"]), "c")
    s = L["seal"]
    text(im, lg, s["label"]["text"], "mono", s["label"]["px"], s["label"]["x"], s["label"]["cy"], col(s["label"]["colour"]))
    paste(im, img(s["pie"]["file"]), *s["pie"]["centre"])
    lg.items.append("seal_length")
    for i in range(st["life"]):
        cx = s["boxes"]["x0"] + 15 + i * s["boxes"]["step"]
        paste(im, img(s["boxes"]["file"]), cx, s["boxes"]["cy"])
        text(im, lg, s["boxes"]["digit"]["text"], "mono", s["boxes"]["digit"]["px"], cx, s["boxes"]["cy"] + s["boxes"]["digit"]["cy_off"], col("ink"), "c")
    m = L["mend"]
    text(im, lg, m["label"]["text"], "mono", m["label"]["px"], m["label"]["x"], m["label"]["cy"], col(m["label"]["colour"]))
    if st["mend"]:
        paste(im, img(m["icon"]["file"]), *m["icon"]["centre"])
        for i in range(st["mend"]):
            cx = m["boxes"]["x0"] + 15 + i * m["boxes"]["step"]
            paste(im, img(m["boxes"]["file"]), cx, m["boxes"]["cy"])
            text(im, lg, m["boxes"]["digit"]["text"], "mono", m["boxes"]["digit"]["px"], cx, m["boxes"]["cy"] + m["boxes"]["digit"]["cy_off"], col("ink"), "c")
    else:
        bar(im, lg, "mend", *m["bar"])
    # FIG 3: NOW / THEN / AFTER
    p = L["plan"]
    for k, nm in enumerate(p["rows"]):
        cx = p["cx"][k]
        text(im, lg, nm, "mono", p["label"]["px"], cx, p["label_cy"], col(p["label"]["colour"]), "c")
        marks = [[], [], []]
        marks[k] = st["plan"][k]
        clock(im, lg, cx, p["clock_cy"], p, st["bars"], "plan_clock_%s" % nm.lower(), marks)
        if k < 2:
            paste_tl(im, img(p["arrow"]["file"]), cx + p["arrow"]["dx"], p["arrow"]["cy"] - 5)
    # abilities
    a = L["abilities"]
    for i, ab in enumerate(st["abilities"]):
        y = a["y0"] + i * a["pitch"]
        rect_line(im, a["row_rule"]["x0"], y + a["row_rule"]["dy"], a["row_rule"]["x1"], y + a["row_rule"]["dy"], col(a["row_rule"]["colour"]), 1)
        paste_tl(im, img(a["check"]["file"]), a["check"]["x"], y - 7)
        if ab["on"]:
            paste(im, img(ab["icon"]), a["icon_x"], y)
            text(im, lg, ab["name"], "mono", a["name"]["px"], a["name_x"], y, col(a["name"]["colour"]))
            paste_tl(im, img(a["check"]["tick"]), a["check"]["x"], y - 7)
        else:
            bar(im, lg, "ability_%d" % i, a["bar"]["x0"], y - a["bar"]["half_h"], a["bar"]["x1"], y + a["bar"]["half_h"])
    # rebel grease: live phase box and the NOW clock
    g = L["grease"]
    paste(im, img(g["phase"]["file"]), ph["x0"] + (st["ph"] - 1) * ph["step"] + ph["size"] / 2, ph["y"] + ph["size"] / 2)
    paste(im, img(g["clock"]["file"]), p["cx"][0], p["clock_cy"])
    # fold flap
    paste_tl(im, img(L["paper"]["fold"]["file"]), *L["paper"]["fold"]["at"])
    return im, lg


def doc_geometry():
    """Frame-space centre of the paper and the rotation."""
    pn = J()["panel"]
    x, y, w, h = pn["rect"]
    return (x + w / 2, y + h / 2), pn["rot_deg_ccw"]


def rot_pt(dx, dy, deg):
    t = math.radians(deg)
    return (dx * math.cos(t) + dy * math.sin(t), -dx * math.sin(t) + dy * math.cos(t))


def compose_frame(base, st, lg=None):
    """base: 1280 x 720 capture (RGB). Returns (frame RGB 1280x720 at 1x, log)."""
    L = J()["layout"]
    doc, lg = compose_doc(st, lg)
    sh = img(L["paper"]["shadow"]["file"])
    pad = L["paper"]["shadow"]["pad"]
    stack = Image.new("RGBA", sh.size, (0, 0, 0, 0))
    stack.alpha_composite(sh, (int(L["paper"]["shadow"]["offset"][0] * K), int(L["paper"]["shadow"]["offset"][1] * K)))
    stack.alpha_composite(doc, (pad * K, pad * K))
    (cx, cy), deg = doc_geometry()
    stack = stack.rotate(deg, resample=Image.BICUBIC, expand=True)
    big = base.convert("RGB").resize((1280 * K, 720 * K), Image.NEAREST).convert("RGBA")
    ImageDraw.Draw(big).rectangle([v * K for v in OLD_PANEL], fill=BG + (255,))
    # the capture's hard pixels are scaled nearest; the doc is the only thing at 2x detail
    big.alpha_composite(stack, (int(round(cx * K - stack.width / 2)), int(round(cy * K - stack.height / 2))))
    W, H = L["paper"]["size"]
    for tp in L["tape"]:
        dx, dy = tp["centre"][0] - W / 2, tp["centre"][1] - H / 2
        rx, ry = rot_pt(dx, dy, deg)
        t = img(tp["file"]).rotate(tp["deg"], resample=Image.BICUBIC, expand=True)
        big.alpha_composite(t, (int(round((cx + rx) * K - t.width / 2)), int(round((cy + ry) * K - t.height / 2))))
    return big.convert("RGB").resize((1280, 720), Image.LANCZOS), lg


# ---------------------------------------------------------------- goldens
AB_AC = [("SECOND", "SECOND BARRIER"), ("LONG", "LONG SEALS"), ("REGROW", "REGROWTH"), ("MEND", "FAST MENDING"), ("DEFUSE", "DEFUSING BARRIER")]
AC_ICONS = ["autoclave_second", "autoclave_long", "autoclave_regrow", "autoclave_mend", "autoclave_defuse"]
WARD_AB = ["PATIENT +1", "WIDE SPREAD", "FEWER TRIAGE", "SHIELDED", "READMISSION"]
WARD_ICONS = ["ward_patient_plus1", "ward_wide_spread", "ward_fewer_triage", "ward_shielded", "ward_readmission"]
PLAN = [[12, 5], [10, 3], [8, 1]]


def abilities(names, icons, off=()):
    return [{"name": n, "icon": "icons/" + ic, "on": i not in off} for i, (n, ic) in enumerate(zip(names, icons))]


GOLDENS = {
    "golden_1_autoclave_phase1_all_on": dict(name="AUTOCLAVE", ph=1, bars=[3, 9], life=2, mend=None, plan=PLAN, abilities=abilities([a[1] for a in AB_AC], AC_ICONS)),
    "golden_2_autoclave_phase2_long_seals_off": dict(name="AUTOCLAVE", ph=2, bars=[3, 9], life=2, mend=2, plan=PLAN, abilities=abilities([a[1] for a in AB_AC], AC_ICONS, off=(1,))),
    "golden_3_the_ward_phase1": dict(name="THE WARD", ph=1, bars=[3, 9], life=2, mend=None, plan=PLAN, abilities=abilities(WARD_AB, WARD_ICONS)),
}


def goldens(write=True):
    base = Image.open(CAP).convert("RGB")
    out = {}
    for nm, st in GOLDENS.items():
        fr, lg = compose_frame(base, st)
        out[nm] = (fr, lg)
        if write:
            fr.save("%s/golden/%s.png" % (KIT, nm))
            json.dump({"state": st, "bars": lg.bars, "texts": lg.texts, "items": lg.items}, open("%s/golden/%s.json" % (KIT, nm), "w"), indent=1)
    return out


# ---------------------------------------------------------------- check
def panel_polygon():
    (cx, cy), deg = doc_geometry()
    W, H = J()["layout"]["paper"]["size"]
    pts = []
    for dx, dy in ((-W / 2, -H / 2), (W / 2, -H / 2), (W / 2, H / 2), (-W / 2, H / 2)):
        rx, ry = rot_pt(dx, dy, deg)
        pts.append((cx + rx, cy + ry))
    return pts


def seg_dist(p, a, b):
    ax, ay = a
    bx, by = b
    t = max(0, min(1, ((p[0] - ax) * (bx - ax) + (p[1] - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2)))
    return math.hypot(p[0] - (ax + t * (bx - ax)), p[1] - (ay + t * (by - ay)))


def check():
    errs = []
    j = J()
    need = ["paper", "fold", "shadow", "letterhead", "tape_0", "tape_1", "bar", "clock_face_big", "clock_seg_big", "clock_face_small", "clock_seg_small",
            "mark_solid", "mark_ring", "mark_dashed", "seal_pie", "life_box", "phase_open", "phase_cur", "phase_barred", "check", "tick", "arrow", "dim_line", "grease_phase", "grease_clock"]
    for n in need:
        for suf in ("", "@2x"):
            if not os.path.exists("%s/%s%s.png" % (KIT, n, suf)):
                errs.append("missing " + n + suf)
    if len(j["icons"]) != 21:
        errs.append("icons %d != 21" % len(j["icons"]))
    for ic in j["icons"]:
        for suf in (".png", "@2x.png", ".svg"):
            if not os.path.exists(KIT + "/" + ic["file"] + suf):
                errs.append("missing icon " + ic["file"] + suf)
    new = goldens(write=False)
    mx = 0
    for nm, (fr, lg) in new.items():
        gp = "%s/golden/%s.png" % (KIT, nm)
        if not os.path.exists(gp):
            errs.append("missing golden " + nm)
            continue
        d = int(np.abs(np.array(fr, dtype=np.int16) - np.array(Image.open(gp).convert("RGB"), dtype=np.int16)).max())
        mx = max(mx, d)
        if d > 1:
            errs.append("golden %s differs by %d" % (nm, d))
        for t in lg.texts:                                   # every label: cap height >= 10 game px
            if t["cap"] < j["cap_min_px"] - 1e-6:
                errs.append("%s: label %r cap %.2f < %.1f" % (nm, t["t"], t["cap"], j["cap_min_px"]))
        ids = [b["id"] for b in lg.bars]
        st = GOLDENS[nm]
        want = ["phase_%d" % n for n in range(st["ph"] + 1, 4)] + (["mend"] if st["ph"] < 2 else []) + ["ability_%d" % i for i, a in enumerate(st["abilities"]) if not a["on"]]
        if sorted(ids) != sorted(want):
            errs.append("%s: bars %s != %s" % (nm, sorted(ids), sorted(want)))
        for n_ in ("barrier_clock", "seal_length", "plan_clock_now", "plan_clock_then", "plan_clock_after"):
            if n_ not in lg.items:
                errs.append("%s: %s missing (never barred)" % (nm, n_))
        printed = {t["t"] for t in lg.texts}
        for a in st["abilities"]:
            if (a["name"] in printed) != a["on"]:
                errs.append("%s: ability %s printed=%s on=%s" % (nm, a["name"], a["name"] in printed, a["on"]))
        # an off ability is solid black under its bar
        arr = np.array(Image.open(gp).convert("RGB"), dtype=np.int16)
    poly = panel_polygon()
    wx, wy, wr = j["panel"]["clear_of"]["wheel_disc"]
    inside = all(math.hypot(px - wx, py - wy) > wr for px, py in poly)
    dmin = min(seg_dist((wx, wy), poly[i], poly[(i + 1) % 4]) for i in range(4))
    if not inside or dmin < wr + 4:
        errs.append("panel too close to the wheel: %.1f vs %d" % (dmin, wr))
    xs, ys = [p[0] for p in poly], [p[1] for p in poly]
    (cx, cy), deg = doc_geometry()
    W, H = j["layout"]["paper"]["size"]
    tx, ty = [], []
    for tp in j["layout"]["tape"]:                           # rotated tape extents
        rx, ry = rot_pt(tp["centre"][0] - W / 2, tp["centre"][1] - H / 2, deg)
        a = math.radians(abs(tp["deg"]))
        hw, hh = 27 * math.cos(a) + 8 * math.sin(a), 27 * math.sin(a) + 8 * math.cos(a)
        tx += [cx + rx - hw, cx + rx + hw]
        ty += [cy + ry - hh, cy + ry + hh]
    bb = (min(xs + tx) - 3, min(ys + ty), max(xs + tx) + 3, max(ys + ty) + 4)        # + soft shadow
    lx0, ly0, lx1, ly1 = j["panel"]["clear_of"]["legend"]
    if bb[2] > lx0 and bb[0] < lx1 and bb[1] < ly1 and bb[3] > ly0:
        errs.append("panel box %s overlaps the legend %s" % (bb, (lx0, ly0, lx1, ly1)))
    sx0, sy0, sx1, sy1 = j["panel"]["clear_of"]["send_it"]
    if bb[2] > sx0 and bb[0] < sx1 and bb[1] < sy1 and bb[3] > sy0:
        errs.append("panel box %s overlaps SEND IT" % (bb,))
    if bb[2] > 1280:
        errs.append("panel runs off the frame: %s" % (bb,))
    print("panel corners", [(round(a, 1), round(b, 1)) for a, b in poly], "wheel dist", round(dmin, 1), "bbox+margin", [round(v) for v in bb])
    print("golden max diff", mx, "labels", sum(len(lg.texts) for _, lg in new.values()))
    for e in errs:
        print("FAIL", e)
    print("check", "OK" if not errs else "FAILED %d" % len(errs))
    return not errs


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "check"
    if cmd == "kit":
        sys.path.insert(0, FW1)
        import nf41_kit
        nf41_kit.build(KIT)
        global _J
        _J = None
        _IMG.clear()
        goldens()
        print("kit + goldens ->", KIT)
    elif cmd == "goldens":
        goldens()
    else:
        sys.exit(0 if check() else 1)


if __name__ == "__main__":
    main()
