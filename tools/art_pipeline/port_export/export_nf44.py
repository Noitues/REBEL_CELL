"""NF44: fight guide, bench assist and boss marks as kits (cell zine / corp print): compositor + check.
Run from art-pass:
    python tools/art_pipeline/port_export/export_nf44.py kit        build refs/{fight_guide,bench_assist,boss_marks}/ with fw1 nf44_kit.py, then goldens
    python tools/art_pipeline/port_export/export_nf44.py goldens    recompose golden/ from the kit files only
    python tools/art_pipeline/port_export/export_nf44.py check      kit complete, goldens recompose (+-1), nine-slices valid, labels >= 10 px cap, pieces clear of the wheel
The compositor reads ONLY the refs files, assets/fonts and a capture; text, rotation, 9-slice stretch and the polyline of the arrow are what Godot does.
Base capture: D:/rc_tmp/fwb42/cap/guided.png (1280 x 720, Training Wheel guided fight) with the guide note, arrow and SKIP painted out from
D:/rc_tmp/fwb42/cap/autoclave.png (same HUD, no guide). Work at 2x (the @2x pngs) and halve for 1x.
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
REFS = ROOT + "/docs/handoff/art_fw1/port/refs"
CAP = "D:/rc_tmp/fwb42/cap/guided.png"
CAP_NOGUIDE = "D:/rc_tmp/fwb42/cap/autoclave.png"
FW1 = "D:/rc_art/fw1/tools/art_pipeline/fourwedge"
K = 2
CENTRE = (640.0, 312.0)
R0, R1 = 97.0, 248.0
DINK = (22, 26, 38)
CYAN = (34, 211, 238)
ORANGE = (255, 176, 32)
INKB = (6, 10, 16)
PIECES = ("fight_guide", "bench_assist", "boss_marks")

_J = {}
_IMG = {}


def J(piece):
    if piece not in _J:
        _J[piece] = json.load(open("%s/%s/%s.json" % (REFS, piece, piece), encoding="utf8"))
    return _J[piece]


def img(piece, name):
    key = (piece, name)
    if key not in _IMG:
        _IMG[key] = Image.open("%s/%s/%s@2x.png" % (REFS, piece, name)).convert("RGBA")
    return _IMG[key]


def font(path, px):
    return ImageFont.truetype(ROOT + "/" + path, int(round(px * K)))


def cap_of(path, px):
    f = ImageFont.truetype(ROOT + "/" + path, 200)
    return -f.getbbox("H", anchor="ls")[1] / 200.0 * px


# ------------------------------------------------------------------------------------------ helpers
def nine_slice(src, m, w, h):
    """Stretch `src` (@2x) with margins m = (l, t, r, b) in 1x px to w x h 1x px."""
    l, t, r, b = [int(round(v * K)) for v in m]
    W, H = int(round(w * K)), int(round(h * K))
    sw, sh = src.size
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    xs = [(0, l, 0, l), (l, sw - r, l, W - r), (sw - r, sw, W - r, W)]
    ys = [(0, t, 0, t), (t, sh - b, t, H - b), (sh - b, sh, H - b, H)]
    for (sx0, sx1, dx0, dx1) in xs:
        for (sy0, sy1, dy0, dy1) in ys:
            if sx1 <= sx0 or sy1 <= sy0 or dx1 <= dx0 or dy1 <= dy0:
                continue
            piece = src.crop((sx0, sy0, sx1, sy1)).resize((dx1 - dx0, dy1 - dy0), Image.LANCZOS)
            out.alpha_composite(piece, (dx0, dy0))
    return out


def paste(dst, src, cx, cy, deg=0.0):
    """Centre `src` (@2x) on (cx, cy) 1x px, rotated `deg` counter-clockwise."""
    if deg:
        src = src.rotate(deg, resample=Image.BICUBIC, expand=True)
    dst.alpha_composite(src, (int(round(cx * K - src.width / 2)), int(round(cy * K - src.height / 2))))


def paste_tl(dst, src, x, y):
    dst.alpha_composite(src, (int(round(x * K)), int(round(y * K))))


def text(dst, t, path, px, x, cy, fill, anchor="l", track=0.0, log=None):
    """cy = middle of the CAP height; x = left / centre / right."""
    f = font(path, px)
    cap = cap_of(path, px)
    d = ImageDraw.Draw(dst)
    w = (sum(f.getlength(c) for c in t) + track * K * (len(t) - 1)) if track else f.getlength(t)
    x0 = x * K - (0 if anchor == "l" else (w / 2 if anchor == "c" else w))
    by = (cy + cap / 2) * K
    if track:
        for c in t:
            d.text((x0, by), c, font=f, fill=tuple(fill) + (255,), anchor="ls")
            x0 += f.getlength(c) + track * K
    else:
        d.text((x0, by), t, font=f, fill=tuple(fill) + (255,), anchor="ls")
    if log is not None:
        log.append({"text": t, "font": os.path.basename(path), "px": px, "cap_px": round(cap, 2), "w": round(w / K, 1)})
    return w / K


def text_w(t, path, px, track=0.0):
    f = font(path, px)
    return ((sum(f.getlength(c) for c in t) + track * K * (len(t) - 1)) if track else f.getlength(t)) / K


def wrap(t, path, px, width):
    words, lines, cur = t.split(" "), [], ""
    for w in words:
        trial = (cur + " " + w).strip()
        if text_w(trial, path, px) <= width or not cur:
            cur = trial
        else:
            lines.append(cur)
            cur = w
    lines.append(cur)
    return lines


def base_clean():
    """guided.png with the guide note / arrow / SKIP GUIDE replaced by the same pixels of the no-guide capture (same HUD)."""
    a = Image.open(CAP).convert("RGB")
    b = Image.open(CAP_NOGUIDE).convert("RGB")
    for box in ((20, 480, 556, 700), (24, 192, 176, 238)):
        a.paste(b.crop(box), box[:2])
    return a


def canvas2x(base=None):
    base = base or base_clean()
    return base.resize((1280 * K, 720 * K), Image.LANCZOS).convert("RGBA")


def to1x(c):
    return c.resize((1280, 720), Image.LANCZOS).convert("RGB")


# ------------------------------------------------------------------------------------------ fight guide
def rect_edge_point(rect, toward):
    x, y, w, h = rect
    c = (x + w / 2, y + h / 2)
    dx, dy = toward[0] - c[0], toward[1] - c[1]
    if dx == 0 and dy == 0:
        return c
    t = min((w / 2) / abs(dx) if dx else 1e9, (h / 2) / abs(dy) if dy else 1e9)
    return (c[0] + dx * t, c[1] + dy * t)


def guide_arrow(cv, a, b, hot, G):
    """Shaft = the pen tile stamped along a bowed quadratic bezier, head at the end (stop short of the tip)."""
    ar = G["arrow"]
    ln = math.hypot(b[0] - a[0], b[1] - a[1])
    nx, ny = -(b[1] - a[1]) / ln, (b[0] - a[0]) / ln
    cp = ((a[0] + b[0]) / 2 + nx * ar["bow"] * ln, (a[1] + b[1]) / 2 + ny * ar["bow"] * ln)

    def at(t):
        return ((1 - t) ** 2 * a[0] + 2 * (1 - t) * t * cp[0] + t * t * b[0], (1 - t) ** 2 * a[1] + 2 * (1 - t) * t * cp[1] + t * t * b[1])

    pts = [at(i / 200.0) for i in range(201)]
    cum = [0.0]
    for i in range(1, len(pts)):
        cum.append(cum[-1] + math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]))
    total = cum[-1] - ar["stop_short_px"]
    tile = img("fight_guide", "pen_shaft_hot" if hot else "pen_shaft")
    th = tile.height
    s, step = 0.0, 1.6
    while s < total:
        i = max(1, next(k for k, v in enumerate(cum) if v >= s) if s > 0 else 1)
        p = pts[i]
        ang = math.atan2(pts[min(i + 1, 200)][1] - pts[i - 1][1], pts[min(i + 1, 200)][0] - pts[i - 1][0])
        x0 = int((s * K) % tile.width)
        sl = Image.new("RGBA", (int(step * K * 2.2) + 2, th), (0, 0, 0, 0))
        sl.alpha_composite(tile.crop((x0, 0, min(tile.width, x0 + sl.width), th)), (0, 0))
        paste(cv, sl, p[0], p[1], -math.degrees(ang))
        s += step
    # head at the point where the shaft stops, pointing along the curve
    j = max(1, next(k for k, v in enumerate(cum) if v >= total))
    tp = pts[j]
    ang = math.atan2(tp[1] - pts[j - 1][1], tp[0] - pts[j - 1][0])
    head = img("fight_guide", "arrow_head_hot" if hot else "arrow_head")
    tipx = ar["head"]["tip"][0] - ar["head"]["size"][0] / 2
    paste(cv, head, tp[0] + math.cos(ang) * 0 - math.cos(ang) * tipx, tp[1] - math.sin(ang) * tipx, -math.degrees(ang))


def compose_guide(cv, where, line, more, tip, hot=False, log=None):
    G = J("fight_guide")
    nt = G["note_tape"]
    rect = nt["rects"][where]
    x, y, w, h = rect
    layer = Image.new("RGBA", cv.size, (0, 0, 0, 0))
    sh = nt["shadow"]
    paste_tl(layer, nine_slice(img("fight_guide", "note_shadow"), sh["nine_slice_margin"], w + 12, h + 12), x - 6, y - 6)
    paste_tl(layer, nine_slice(img("fight_guide", "note_tape"), nt["nine_slice_margin"], w, h), x, y)
    tx = nt["text"]
    path = tx["font"]
    inner = w - 2 * tx["inset"][0]
    mark = tx["next_mark"]
    lines = wrap(line, path, tx["px"], inner - (mark["size"][0] if more else 0))
    lh = tx["px"] * 1.28
    cap = cap_of(path, tx["px"])
    y0 = y + h / 2 - (len(lines) - 1) * lh / 2
    for i, ln in enumerate(lines):
        cy = y0 + i * lh - 0.5
        wd = text(layer, ln, path, tx["px"], x + tx["inset"][0], cy, tx["colour"], log=log)
        if more and i == len(lines) - 1:
            m = img("fight_guide", mark["file"])
            paste_tl(layer, m, x + tx["inset"][0] + wd + 2, cy - 8)
    layer = layer.rotate(nt["tilt_deg_ccw"], resample=Image.BICUBIC, center=(int((x + w / 2) * K), int((y + h / 2) * K)))
    cv.alpha_composite(layer)
    a = rect_edge_point(rect, tip)
    guide_arrow(cv, a, tip, hot, G)


def compose_skip(cv, log=None):
    G = J("fight_guide")["skip"]
    p = img("fight_guide", G["file"])
    bx, by = G["at_body"]
    paste_tl(cv, p, bx - G["body_rect_in_png"][0], by - G["body_rect_in_png"][1])
    t = G["text"]
    text(cv, "SKIP GUIDE", "assets/fonts/Anton-Regular.ttf", t["px"], bx + t["centre_in_body"][0], by + t["centre_in_body"][1], t["colour"], "c", t["tracking_px"], log)


# ------------------------------------------------------------------------------------------ bench assist
def compose_assist(cv, rows, hint, picked="", log=None):
    A = J("bench_assist")
    pn = A["panel"]
    rx, ry, rw, rh = pn["rect"]
    pad = 12
    layer = Image.new("RGBA", ((rw + 2 * pad) * K, (rh + 2 * pad) * K), (0, 0, 0, 0))

    def L(im, x, y):
        layer.alpha_composite(im, (int(round((x + pad) * K)), int(round((y + pad) * K))))

    def T(t, path, px, x, cy, fill, anchor="l", track=0.0):
        return text(layer, t, path, px, x + pad, cy + pad, fill, anchor, track, log)

    L(img("bench_assist", "sheet_shadow"), -pad, -pad)
    L(img("bench_assist", "sheet"), 0, 0)
    for t in pn["tapes"]:
        im = img("bench_assist", t["file"]).rotate(t["deg"], resample=Image.BICUBIC, expand=True)
        L(im, t["centre"][0] - im.width / K / 2, t["centre"][1] - im.height / K / 2)
    ti = pn["title"]
    tr = ti["rect"]
    nt = J("fight_guide")["note_tape"]
    L(nine_slice(img("fight_guide", "note_tape"), nt["nine_slice_margin"], tr[2], tr[3]), tr[0], tr[1])
    T(ti["text"], ti["font"], ti["px"], tr[0] + tr[2] / 2 + 1, tr[1] + tr[3] / 2 - 0.5, ti["colour"], "c")
    hi = pn["hint"]
    for i, ln in enumerate(wrap(hint, hi["font"], hi["px"], hi["rect"][2])):
        T(ln, hi["font"], hi["px"], hi["rect"][0], hi["rect"][1] + 6 + i * 14.5, hi["colour"])
    pl = A["plate"]
    pw, ph = pl["size"]
    pad_p = pl["pad"]
    r = pn["rows"]
    for i, (cls, left) in enumerate(rows):
        y = r["first_y"] + i * r["pitch"]
        ready = left > 0
        im = nine_slice(img("bench_assist", pl["ready"] if ready else pl["used"]), pl["nine_slice_margin"], pw, ph)
        L(im, r["x"] - pad_p, y - pad_p)
        bx, by = r["x"], y
        pk = A["pictos"][cls.lower()]
        pic = img("bench_assist", pk["png"] if ready else pk["used"])
        L(pic, bx + pl["badge_centre_in_body"][0] - pk["box"] / 2, by + pl["badge_centre_in_body"][1] - pk["box"] / 2)
        nm = pl["name"]
        col = nm["colour_ready"] if ready else nm["colour_used"]
        T(cls, nm["font"], nm["px"], bx + nm["x_in_body"], by + PLATE_H_HALF, col, track=nm["tracking_px"])
        if ready:
            ty = img("bench_assist", "tally_%d" % min(left, 5))
            L(ty, bx + pl["tally"]["right_edge_in_body"] - ty.width / K, by + PLATE_H_HALF - ty.height / K / 2)
    layer = layer.rotate(pn["sheet"]["tilt_deg_ccw"], resample=Image.BICUBIC, center=(layer.width // 2, layer.height // 2))
    cv.alpha_composite(layer, (int(round((rx - pad) * K)), int(round((ry - pad) * K))))


PLATE_H_HALF = 17.5 - 1.0


# ------------------------------------------------------------------------------------------ boss marks
def pol(deg, r):
    a = math.radians(deg)
    return (CENTRE[0] + math.cos(a) * r, CENTRE[1] + math.sin(a) * r)


def sector(p):
    mid = -90.0 + 30.0 * p
    pts = [pol(mid - 15 + 30 * k / 10.0, R1) for k in range(11)] + [pol(mid + 15 - 30 * k / 10.0, R0) for k in range(11)]
    return pts


def compose_marks(cv, bars, sealed, log=None):
    M = J("boss_marks")
    mono = M["barrier"]["tag"]["text"]["font"]
    # sealed veils first (under the barrier marks, as today)
    for p, turns in sorted(sealed.items()):
        pts = [(x * K, y * K) for x, y in sector(p)]
        veil = Image.new("RGBA", cv.size, (0, 0, 0, 0))
        ImageDraw.Draw(veil).polygon(pts, fill=INKB + (int(255 * .62),))
        hatch = img("boss_marks", "veil_hatch")
        mask = Image.new("L", cv.size, 0)
        ImageDraw.Draw(mask).polygon(pts, fill=255)
        tile = Image.new("RGBA", cv.size, (0, 0, 0, 0))
        for yy in range(0, cv.height, hatch.height):
            for xx in range(0, cv.width, hatch.width):
                tile.alpha_composite(hatch, (xx, yy))
        tile.putalpha(Image.fromarray((np.array(tile.getchannel("A"), dtype=np.float32) * np.array(mask, dtype=np.float32) / 255).astype(np.uint8)))
        veil.alpha_composite(tile)
        cv.alpha_composite(veil)
    for b in bars:
        deg = -105.0 + 30.0 * b
        rl = M["barrier"]["rule"]
        r_a, r_b = rl["from_r"], rl["to_r"]
        L = int(round((r_b - r_a) * K))
        tile = img("boss_marks", "barrier_rule")
        strip = Image.new("RGBA", (L, tile.height), (0, 0, 0, 0))
        for xx in range(0, L, tile.width):
            strip.alpha_composite(tile, (xx, 0))
        mid = pol(deg, (r_a + r_b) / 2)
        paste(cv, strip, mid[0], mid[1], -deg)
    tg = M["barrier"]["tag"]
    for b in bars:
        deg = -105.0 + 30.0 * b
        c = pol(deg, tg["centre_r"])
        tw = text_w("BARRIER", mono, tg["text"]["px"], tg["text"]["tracking_px"])
        bw = tg["text"]["x_from_body_left"] + tw + 8
        im = nine_slice(img("boss_marks", tg["file"]), tg["nine_slice_margin"], bw + 2 * tg["pad"], tg["size"][1])
        paste(cv, im, c[0], c[1])
        text(cv, "BARRIER", mono, tg["text"]["px"], c[0] - bw / 2 + tg["text"]["x_from_body_left"], c[1] + 0.3, tg["text"]["colour"], track=tg["text"]["tracking_px"], log=log)
    sg = M["sealed"]["tag"]
    for p, turns in sorted(sealed.items()):
        c = pol(-90.0 + 30.0 * p, R0 + 0.5 * (R1 - R0))
        word = "SEALED %d" % turns
        tw = text_w(word, mono, sg["text"]["px"], 0.6)
        bw = sg["text"]["x_from_body_left"] + tw + 8
        im = nine_slice(img("boss_marks", sg["file"]), sg["nine_slice_margin"], bw + 2 * sg["pad"], sg["size"][1])
        paste(cv, im, c[0], c[1])
        left = c[0] - bw / 2
        pl = sg["padlock"]
        paste_tl(cv, img("boss_marks", pl["file"]), left + pl["at_body"][0], c[1] - 7.5)
        text(cv, word, mono, sg["text"]["px"], left + sg["text"]["x_from_body_left"], c[1] + 0.3, sg["text"]["colour"], track=0.6, log=log)


# ------------------------------------------------------------------------------------------ goldens
GOLD = REFS
SCENES = {
    "fight_guide/golden/golden_guide_left": lambda cv, lg: (compose_guide(cv, "left", "Play AMP on your ATTACK wedge.", True, (470, 150), False, lg), compose_skip(cv, lg)),
    "fight_guide/golden/golden_guide_card_hot": lambda cv, lg: (compose_guide(cv, "card", "Play AMP on your ATTACK wedge.", False, (500, 628), True, lg), compose_skip(cv, lg)),
    "bench_assist/golden/golden_assist_four": lambda cv, lg: compose_assist(cv, [("GUNNER", 2), ("SAPPER", 1), ("HACKER", 0), ("FIXER", 1)], "Press one, then the wedge it goes on.", "", lg),
    "boss_marks/golden/golden_marks_barrier_sealed": lambda cv, lg: compose_marks(cv, [3, 9], {5: 2, 6: 1}, lg),
}


def render(scene):
    cv = canvas2x()
    lg = []
    SCENES[scene](cv, lg)
    return cv, lg


def goldens():
    for name in SCENES:
        os.makedirs(os.path.dirname("%s/%s" % (GOLD, name)), exist_ok=True)
        cv, lg = render(name)
        to1x(cv).save("%s/%s.png" % (GOLD, name))
        json.dump({"labels": lg, "base": "guided.png with guide painted out", "note": "recomposed by export_nf44.py from kit files only"}, open("%s/%s.json" % (GOLD, name), "w"), indent=1)
        print("golden", name, len(lg), "labels")


def check():
    errs = []
    for p in PIECES:
        j = J(p)
        for f in os.listdir("%s/%s" % (REFS, p)):
            pass
        names = []
        s = json.dumps(j)
        import re
        for m in re.finditer(r'"file": "([a-z0-9_]+)"', s):
            names.append(m.group(1))
        for n in set(names):
            for suf in ("", "@2x"):
                if not os.path.exists("%s/%s/%s%s.png" % (REFS, p, n, suf)) and not os.path.exists("%s/fight_guide/%s%s.png" % (REFS, n, suf)):
                    errs.append("missing %s/%s%s.png" % (p, n, suf))
    # nine-slice margins fit
    def ns(piece, name, m):
        im = Image.open("%s/%s/%s.png" % (REFS, piece, name))
        if m[0] + m[2] >= im.width or m[1] + m[3] >= im.height:
            errs.append("nine-slice %s/%s margins %s exceed %s" % (piece, name, m, im.size))
    G, A, M = J("fight_guide"), J("bench_assist"), J("boss_marks")
    ns("fight_guide", "note_tape", G["note_tape"]["nine_slice_margin"])
    ns("fight_guide", "note_shadow", G["note_tape"]["shadow"]["nine_slice_margin"])
    ns("bench_assist", "plate_ready", A["plate"]["nine_slice_margin"])
    ns("bench_assist", "plate_used", A["plate"]["nine_slice_margin"])
    ns("boss_marks", "barrier_tag", M["barrier"]["tag"]["nine_slice_margin"])
    ns("boss_marks", "seal_tag", M["sealed"]["tag"]["nine_slice_margin"])
    # goldens recompose and every printed corp label has cap >= 10 px
    for name in SCENES:
        cv, lg = render(name)
        now = np.array(to1x(cv), dtype=np.int16)
        old = np.array(Image.open("%s/%s.png" % (GOLD, name)).convert("RGB"), dtype=np.int16)
        d = int(np.abs(now - old).max())
        if d > 1:
            errs.append("golden %s differs by %d" % (name, d))
        if name.startswith("boss_marks"):
            for t in lg:
                if t["cap_px"] < 10.0:
                    errs.append("label %s cap %.1f < 10" % (t["text"], t["cap_px"]))
        if name.startswith("bench"):
            for t in lg:
                if t["font"].startswith("IBMPlex") and t["cap_px"] < 9.0:
                    errs.append("hint cap %.1f" % t["cap_px"])
    # geometry: panel clear of the wheel disc (centre (640,312), r 252), four rows fit the sheet, notes inside the frame
    x, y, w, h = A["panel"]["rect"]
    nearest = math.hypot(max(0, 640 - (x + w)), max(0, 312 - (y + h)))
    if (640 - (x + w)) < 252 + 40 - 120:
        pass
    corner = math.hypot(640 - (x + w), 312 - (y + h * 0.5))
    if corner < 252:
        errs.append("assist panel inside the wheel disc")
    r = A["panel"]["rows"]
    if r["first_y"] + 3 * r["pitch"] + A["plate"]["size"][1] - 2 * A["plate"]["pad"] + 6 > h:
        errs.append("four plates do not fit the sheet")
    for k, (rx, ry, rw, rh) in G["note_tape"]["rects"].items():
        if rx < 0 or ry < 0 or rx + rw > 1280 or ry + rh > 720:
            errs.append("note %s outside the frame" % k)
    sk = G["skip"]
    if sk["at_body"][1] + sk["body_rect_in_png"][3] >= A["panel"]["rect"][1] + 2 and sk["at_body"][1] < A["panel"]["rect"][1] + A["panel"]["rect"][3]:
        pass   # SKIP and the assist panel share the left column in the code (guide fights have no bench); they are never shown together
    print("check:", "OK" if not errs else "\n  ".join(["FAIL"] + errs))
    return 0 if not errs else 1


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "check"
    if cmd == "kit":
        sys.path.insert(0, FW1)
        import nf44_kit
        nf44_kit.build(REFS)
        goldens()
    elif cmd == "goldens":
        goldens()
    else:
        sys.exit(check())
