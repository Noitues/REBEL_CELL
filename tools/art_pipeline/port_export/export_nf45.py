"""NF45: fight UI sticker kit (SEND IT lettering with the f14_sp1 spray mottle, drop shadows, OPERATIVE panel, energy pips).
Run from art-pass:
    python tools/art_pipeline/port_export/export_nf45.py kit      render ui.svg layers with headless Edge -> refs/fight_ui/ (pngs 1x / @2x, fight_ui.json)
    python tools/art_pipeline/port_export/export_nf45.py check    recompose the 3 stickers from kit files only vs the ui.svg render (mean / p99), writes the sheet
Source: refs/vector/wheel/idle/ui.svg (frame 1920 x 1080). Every layer png of one sticker has the SAME rect (frame px) so layers stack at the
same offset; the compositor (compose) reads ONLY refs/fight_ui/ files + fight_ui.json.
Fonts: Oxanium labels use assets/fonts/ShareTechMono-Regular.ttf (overnight default 51125b6c); Anton from assets/fonts; Big Shoulders Stencil
Display (SEND IT) is the Google font the wheel renders already use (pk_common.edge path). Nothing is downloaded by this script beyond that page load.
"""
import copy
import json
import os
import re
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
REFS = ROOT + "/docs/handoff/art_fw1/port/refs"
SRC = REFS + "/vector/wheel/idle/ui.svg"
KIT = REFS + "/fight_ui"
SHEET = "D:/rc_tmp/critic/nf45/sheet.png"
WORK = "D:/rc_tmp/nf45w"
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
NS = "http://www.w3.org/2000/svg"
ET.register_namespace("", NS)
W, H = 1920, 1080
PAD = 6

# the wvShadow feDropShadow, read from ui.svg at kit time and written to the json
SHADOW_ONLY = ('<filter id="nf45Sh" x="-20%%" y="-20%%" width="140%%" height="160%%" color-interpolation-filters="sRGB">'
               '<feGaussianBlur in="SourceAlpha" stdDeviation="%s"/><feOffset dx="%s" dy="%s" result="o"/>'
               '<feFlood flood-color="%s" flood-opacity="%s"/><feComposite in2="o" operator="in"/></filter>')


def q(t):
    return "{%s}%s" % (NS, t)


def tg(e):
    return e.tag.split("}")[1]


def fontcss():
    f = "file:///" + ROOT + "/assets/fonts/"
    return ("@font-face{font-family:'Oxanium';src:url('%sShareTechMono-Regular.ttf');font-weight:100 900}"
            "@font-face{font-family:'Anton';src:url('%sAnton-Regular.ttf')}" % (f, f))


GF = '<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Big+Shoulders+Stencil+Display:wght@900&display=swap">'


def render(svg_text, scale):
    """Transparent 1920x1080 frame render at scale 1 or 2 -> RGBA uint8 array."""
    os.makedirs(WORK, exist_ok=True)
    html = ('<!doctype html><meta charset=utf-8>' + GF + '<style>' + fontcss() +
            'html,body{margin:0;background:transparent}svg{display:block}</style><body>' + svg_text)
    hp = WORK + "/page.html"
    out = WORK + "/shot.png"
    open(hp, "w", encoding="utf8").write(html)
    if os.path.exists(out):
        os.remove(out)
    prof = tempfile.mkdtemp(prefix="nf45_")
    try:
        subprocess.run([EDGE, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--user-data-dir=" + prof,
                        "--virtual-time-budget=12000", "--force-device-scale-factor=%d" % scale,
                        "--default-background-color=00000000", "--screenshot=" + out,
                        "--window-size=%d,%d" % (W, H), "file:///" + hp], timeout=180, capture_output=True)
    finally:
        import shutil
        shutil.rmtree(prof, ignore_errors=True)
    return np.array(Image.open(out).convert("RGBA"))


def load():
    root = ET.parse(SRC).getroot()
    return root, list(root)


def wrap(root, chain_children, extra_defs=""):
    """New frame svg: the original defs (+extra) and the given elements (already ancestor-wrapped)."""
    r = ET.Element(q("svg"), {"width": str(W), "height": str(H), "viewBox": "0 0 %d %d" % (W, H)})
    r.append(copy.deepcopy(list(root)[0]))
    if extra_defs:
        d = ET.fromstring('<defs xmlns="%s">%s</defs>' % (NS, extra_defs))
        r.append(d)
    for c in chain_children:
        r.append(c)
    return ET.tostring(r, encoding="unicode")


def plain(el):
    """Copy of a wvShadow-filtered g without its filter (the sticker paper itself)."""
    c = copy.deepcopy(el)
    c.attrib.pop("filter", None)
    return c


def shadow_only(el, sh):
    """Copy of el (a g with filter=url(#wvShadow)) whose filter gives the shadow alone."""
    c = copy.deepcopy(el)
    c.set("filter", "url(#nf45Sh)")
    return c


def ancestors_with(parts, leafs):
    """parts: list of ancestor elements (outermost first); returns outermost copy containing only leafs."""
    node = None
    inner = None
    for a in parts:
        n = ET.Element(a.tag, dict(a.attrib))
        if inner is not None:
            inner.append(n)
        else:
            node = n
        inner = n
    for l in leafs:
        inner.append(l)
    return node


def shadow_params(root):
    s = ET.tostring(root, encoding="unicode")
    m = re.search(r'<filter id="wvShadow"[^>]*><feDropShadow dx="([-\d.]+)" dy="([-\d.]+)" stdDeviation="([-\d.]+)" flood-color="([^"]+)" flood-opacity="([-\d.]+)"', s)
    return dict(dx=float(m.group(1)), dy=float(m.group(2)), std=float(m.group(3)), colour=m.group(4), opacity=float(m.group(5)))


def f14_recipe(root):
    f = [e for e in root.iter(q("filter")) if e.get("id") == "f14_sp1"][0]
    steps = []
    for p in f:
        d = {"op": tg(p)}
        d.update({k: v for k, v in p.attrib.items()})
        steps.append(d)
    return dict(id="f14_sp1", region=dict(f.attrib), primitives=steps)


def bbox(a):
    ys, xs = np.nonzero(a[..., 3] > 0)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


def build_layers(root, kids):
    sh = shadow_params(root)
    sdef = SHADOW_ONLY % (sh["std"], sh["dx"], sh["dy"], sh["colour"], sh["opacity"])
    # --- SEND IT
    g18 = kids[18]
    a1 = g18[0]
    a2 = a1[0]
    send_children = list(a2)  # shadow, torn paper, clip speckles, f14 lettering
    chain = [g18, a1, a2]
    stk = {}
    stk["send_it"] = dict(layers={
        "shadow": [ancestors_with(chain, [shadow_only(send_children[0], sh)])],
        "body": [ancestors_with(chain, [plain(send_children[0]), copy.deepcopy(send_children[1]), copy.deepcopy(send_children[2])])],
        "lettering": [ancestors_with(chain, [copy.deepcopy(send_children[3])])],
    }, order=["shadow", "body", "lettering"])
    # --- OPERATIVE panel (root siblings 9..16)
    stk["operative"] = dict(layers={
        "shadow": [shadow_only(kids[9], sh)],
        "body": [plain(kids[9])] + [copy.deepcopy(k) for k in kids[10:17]],
    }, order=["shadow", "body"])
    # --- energy pips: ring i, label (group 17 children 1..4)
    g17 = kids[17]
    ring = copy.deepcopy(g17[2])  # centre pip, cx 610
    stk["energy_pip"] = dict(layers={
        "shadow": [shadow_ring(ring, sh)],
        "ring": [ring],
        "label": [copy.deepcopy(g17[4])],
    }, order=["shadow", "ring", "label"])
    return stk, sh, sdef


def shadow_ring(ring, sh):
    """The pip carries no shadow in ui.svg; the same wvShadow recipe is applied for the port (convention)."""
    g = ET.Element(q("g"), {"filter": "url(#nf45Sh)"})
    g.append(copy.deepcopy(ring))
    return g


def kit():
    root, kids = load()
    stk, sh, sdef = build_layers(root, kids)
    os.makedirs(KIT, exist_ok=True)
    J = {"source": "refs/vector/wheel/idle/ui.svg", "frame": [W, H], "scales": [1, 2], "shadow": sh, "f14": f14_recipe(root),
         "fonts": {"oxanium_replacement": "assets/fonts/ShareTechMono-Regular.ttf", "anton": "assets/fonts/Anton-Regular.ttf",
                   "big_shoulders_stencil": "Google font Big Shoulders Stencil Display 900 (SEND IT; no local file)"},
         "stickers": {}}
    for name, s in stk.items():
        imgs = {}
        for sc in (1, 2):
            for lay, els in s["layers"].items():
                imgs[(lay, sc)] = render(wrap(root, els, sdef), sc)
        # rect (frame px, integer) from the 2x union
        boxes = [bbox(imgs[(lay, 2)]) for lay in s["layers"]]
        x0 = max(0, min(b[0] for b in boxes) // 2 - PAD)
        y0 = max(0, min(b[1] for b in boxes) // 2 - PAD)
        x1 = min(W, -(-max(b[2] for b in boxes) // 2) + PAD)
        y1 = min(H, -(-max(b[3] for b in boxes) // 2) + PAD)
        files = {}
        for (lay, sc), a in imgs.items():
            crop = a[y0 * sc:y1 * sc, x0 * sc:x1 * sc]
            fn = "%s_%s%s.png" % (name, lay, "@2x" if sc == 2 else "")
            Image.fromarray(crop).save(KIT + "/" + fn)
            files.setdefault(lay, {})[str(sc)] = fn
        J["stickers"][name] = {"rect": [int(x0), int(y0), int(x1 - x0), int(y1 - y0)], "order": s["order"], "files": files}
    # placement notes
    J["stickers"]["send_it"]["placement"] = {"transform": "translate(1640,960) rotate(-3)", "lettering": {
        "text": "SEND IT", "font": "Big Shoulders Stencil Display", "weight": 900, "size": 74, "letter_spacing": 4,
        "x": 0, "y": 26, "anchor": "middle", "ink": "#0b0a10", "filter": "f14_sp1"}}
    J["stickers"]["operative"]["placement"] = {"labels": [
        {"text": "OPERATIVE", "font": "Anton", "size": 22, "x": 72, "y": 908, "ls": 1.5, "colour": "#ffb21f"},
        {"text": "FREE LOSSES", "font": "ShareTechMono (was Oxanium 700)", "size": 11, "x": 212, "y": 932, "ls": 1, "colour": "#7d8898"}]}
    J["stickers"]["energy_pip"]["placement"] = {
        "ring_centres": [[574, 962], [610, 962], [646, 962]], "ring_png_centre": [610, 962], "r": 13, "stroke": "#ffb21f", "stroke_w": 3.4,
        "note": "ui.svg draws no shadow on the pips; the wvShadow recipe is applied by convention (same dx dy std opacity).",
        "label": {"text": "ENERGY 0 / 3", "font": "ShareTechMono (was Oxanium 700)", "size": 14, "x": 610, "y": 1006, "anchor": "middle", "ls": 1,
                  "colour": "#7d8898", "file": "assets/fonts/ShareTechMono-Regular.ttf"}}
    json.dump(J, open(KIT + "/fight_ui.json", "w", encoding="utf8"), indent=1)
    print("kit written", {k: v["rect"] for k, v in J["stickers"].items()})
    reference(root)


def reference(root):
    """ui.svg itself, rendered with the same fonts at 1x / 2x, kept for check (not in the kit)."""
    txt = open(SRC, encoding="utf8").read()
    for sc in (1, 2):
        Image.fromarray(render(txt, sc)).save(WORK + "/ref%d.png" % sc)


def over(base, layer, x, y):
    """alpha-over layer (RGBA float 0..1 premult-free) onto base canvas at x, y"""
    h, w = layer.shape[:2]
    b = base[y:y + h, x:x + w]
    la = layer[..., 3:4]
    ba = b[..., 3:4]
    oa = la + ba * (1 - la)
    ocol = (layer[..., :3] * la + b[..., :3] * ba * (1 - la)) / np.maximum(oa, 1e-6)
    base[y:y + h, x:x + w] = np.concatenate([ocol, oa], axis=2)


def compose(J, name, sc, skip=()):
    """Recompose one sticker from kit files only; returns full-frame float RGBA canvas at scale sc."""
    s = J["stickers"][name]
    canvas = np.zeros((H * sc, W * sc, 4), np.float32)
    x0, y0 = s["rect"][0] * sc, s["rect"][1] * sc
    for lay in s["order"]:
        if lay in skip:
            continue
        a = np.array(Image.open(KIT + "/" + s["files"][lay][str(sc)]).convert("RGBA")).astype(np.float32) / 255
        if name == "energy_pip" and lay != "label":
            pl = J["stickers"][name]["placement"]
            cx0 = pl["ring_png_centre"][0]
            for cx, cy in pl["ring_centres"]:
                over(canvas, a, x0 + (cx - cx0) * sc, y0)
        else:
            over(canvas, a, x0, y0)
    return canvas


def diff_stats(ref, comp, rect, sc):
    x, y, w, h = [v * sc for v in rect]
    r = ref[y:y + h, x:x + w].astype(np.float32) / 255
    c = comp[y:y + h, x:x + w]
    # compare premultiplied over mid grey so alpha errors count
    g = np.array([0.2, 0.2, 0.25], np.float32)
    rp = r[..., :3] * r[..., 3:4] + g * (1 - r[..., 3:4])
    cp = c[..., :3] * c[..., 3:4] + g * (1 - c[..., 3:4])
    d = np.abs(rp - cp).max(axis=2) * 255
    return float(d.mean()), float(np.percentile(d, 99)), rp, cp, d


def check():
    J = json.load(open(KIT + "/fight_ui.json", encoding="utf8"))
    for n, s in J["stickers"].items():
        for lay, fs in s["files"].items():
            for sc, f in fs.items():
                assert os.path.exists(KIT + "/" + f), f
    ok = True
    tiles = []
    for name, s in J["stickers"].items():
        for sc in (1, 2):
            ref = np.array(Image.open(WORK + "/ref%d.png" % sc).convert("RGBA"))
            comp = compose(J, name, sc, ("shadow",) if name == "energy_pip" else ())
            if name == "energy_pip":  # reference crop includes only the pips area (rect covers one ring + label union)
                pass
            m, p99, rp, cp, d = diff_stats(ref, comp, s["rect"], sc)
            print("%-11s %dx  mean %.3f  p99 %.2f" % (name, sc, m, p99))
            if sc == 2:
                tiles.append((name, rp, cp, d))
            if m > 2.0 or p99 > 40:
                ok = False
    # sheet: ui.svg | kit | diff (x4) per sticker, 2x crops, downscaled to fit
    rows = []
    for name, rp, cp, d in tiles:
        a = (rp * 255).astype(np.uint8)
        b = (cp * 255).astype(np.uint8)
        dd = np.clip(d * 4, 0, 255).astype(np.uint8)
        dd = np.stack([dd] * 3, axis=2)
        rows.append((name, np.concatenate([a, b, dd], axis=1)))
    mw = max(r[1].shape[1] for r in rows)
    mw = min(mw, 2400)
    parts = []
    for name, r in rows:
        im = Image.fromarray(r)
        if im.width > mw:
            im = im.resize((mw, int(im.height * mw / im.width)), Image.LANCZOS)
        lab = Image.new("RGB", (mw, 22), (20, 20, 24))
        ImageDraw.Draw(lab).text((6, 5), name + "   ui.svg | kit composite | diff x4", fill=(255, 178, 31))
        parts += [lab, im]
    H2 = sum(p.height for p in parts)
    sheet = Image.new("RGB", (mw, H2), (20, 20, 24))
    y = 0
    for p in parts:
        sheet.paste(p, (0, y))
        y += p.height
    os.makedirs(os.path.dirname(SHEET), exist_ok=True)
    sheet.save(SHEET)
    print("sheet", SHEET, "PASS" if ok else "FAIL")
    return 0 if ok else 1


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "check"
    if cmd == "kit":
        kit()
    else:
        sys.exit(check())
