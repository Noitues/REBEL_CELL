"""PK3 items 1 + 3 (PNGs): sprite atlas PNGs (refs/atlas/png/<id>.png + atlas.png sheet), the blurred-blob LUT and the blurred category icon sprites (mist) in refs/textures/.
Run after export_paint.py and export_textures.py. Edge headless (transparent screenshot) + scipy."""
import json, os, re, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

PORT = pc.OUT
ATL = os.path.join(PORT, "refs", "atlas")
TEX = os.path.join(PORT, "refs", "textures")
WORK = os.path.join(PORT, "work")
CELL = 160


def shot(html, name, w, h, scale=1):
    hp = os.path.join(WORK, name + ".html")
    open(hp, "w", encoding="utf-8").write("<!doctype html><meta charset=utf-8><style>html,body{margin:0;background:transparent}svg{position:absolute}</style><body>" + html)
    png = os.path.join(WORK, name + ".png")
    pc.edge(["--screenshot=" + png, "--window-size=%d,%d" % (w, h + 150), "--default-background-color=00000000", "--force-device-scale-factor=%d" % scale], hp, 8000)
    return Image.open(png).convert("RGBA")


def sprites():
    meta = json.load(open(os.path.join(ATL, "atlas.json")))
    sp = meta["sprites"]
    sp["rect"] = {"svg": "refs/atlas/svg/rect.svg", "png": "refs/atlas/png/rect.png", "kind": "rect", "pivot_local": [0, 0], "mode": "fill", "d": None, "bbox_local": [-.5, -.5, .5, .5],
                  "tint": "white unit square: scale_xy = (w, h) px, rot_deg about the centre; outline per placement"}
    open(os.path.join(ATL, "svg", "rect.svg"), "w").write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="-0.5 -0.5 1 1" width="128" height="128"><rect x="-.5" y="-.5" width="1" height="1" fill="#fff"/></svg>')
    os.makedirs(os.path.join(ATL, "png"), exist_ok=True)
    ids = list(sp)
    cols = 6
    html = ""
    for i, sid in enumerate(ids):
        svg = open(os.path.join(ATL, "svg", sid + ".svg"), encoding="utf-8").read()
        svg = svg.replace("<svg ", '<svg style="left:%dpx;top:%dpx" ' % ((i % cols) * CELL, (i // cols) * CELL), 1)
        html += svg
    im = shot(html, "pk3_atlas", cols * CELL, ((len(ids) + cols - 1) // cols) * CELL)
    im.crop((0, 0, cols * CELL, ((len(ids) + cols - 1) // cols) * CELL)).save(os.path.join(ATL, "atlas.png"))
    for i, sid in enumerate(ids):
        x, y = (i % cols) * CELL, (i // cols) * CELL
        c = im.crop((x, y, x + CELL, y + CELL))
        bb = c.getbbox()
        c = c.crop(bb) if bb else c
        c.save(os.path.join(ATL, "png", sid + ".png"))
        sp[sid]["atlas_cell"] = [x, y, CELL, CELL]
        sp[sid]["png_size"] = list(c.size)
    json.dump(meta, open(os.path.join(ATL, "atlas.json"), "w"), indent=1)
    print("sprites", len(ids))


def blob_lut():
    """alpha of a disc of radius r blurred with gaussian sigma 16 (wvBlur), at distance d from the centre: x = d (0..N-1 px), y = r - 8 (r 8..80). 8-bit, no mip"""
    sig, R0, R1, N = 16.0, 8, 80, 176
    rows = []
    c = 280
    yy, xx = np.mgrid[0:2 * c, 0:2 * c]
    rr = np.hypot(xx - c, yy - c)
    for r in range(R0, R1 + 1):
        disc = (rr <= r).astype(np.float32)
        b = gaussian_filter(disc, sig, mode="constant")
        rows.append(b[c, c:c + N])
    a = np.clip(np.round(np.array(rows) * 255), 0, 255).astype(np.uint8)
    Image.fromarray(a, "L").save(os.path.join(TEX, "blob_lut.png"))
    json.dump({"sigma_px": sig, "r_min": R0, "r_max": R1, "width_d_px": N, "note": "texel (x = d, y = r - r_min) = alpha of the blurred disc at distance d; sample bilinear. Use per blob: alpha_blob = lut(d, r) * opacity"},
              open(os.path.join(TEX, "blob_lut.json"), "w"), indent=1)


def mist():
    sig = 9
    out = {}
    wv = pc.rd(os.path.join(pc.WV_DIR, "wv2.js"))
    isz_att, isz_oth = 118, 104
    for typ in ("ATTACK", "DEFEND", "HEAL", "STATUS"):
        svg = open(os.path.join(PORT, "refs", "icons", "svg", "wedge_%s_ink.svg" % typ), encoding="utf-8").read()
        inner = re.sub(r"^<svg[^>]*>|</svg>$", "", svg.strip())
        isz = (isz_att if typ == "ATTACK" else isz_oth) * 1.18
        k = isz / 100.0
        pad = int(3 * sig + 4)
        S = int(isz + 2 * pad)
        for scale, suf in ((1, ""), (2, "@2x")):
            html = ('<svg width="%d" height="%d" viewBox="%s %s %d %d"><defs><filter id="b" x="-50%%" y="-50%%" width="200%%" height="200%%"><feGaussianBlur stdDeviation="%d"/></filter></defs>'
                    '<g filter="url(#b)"><g transform="scale(%.4f)">%s</g></g></svg>') % (S, S, -S / 2, -S / 2, S, S, sig, k, inner)
            im = shot(html, "pk3_mist_%s_%d" % (typ, scale), S, S, scale)
            im = im.crop((0, 0, S * scale, S * scale))
            a = np.asarray(im)[..., 3]
            Image.fromarray(a, "L").save(os.path.join(TEX, "mist_%s%s.png" % (typ, suf)))
        out[typ] = {"size_1x": S, "icon_px": round(isz, 1), "centre": "texture centre = icon slot centre", "colour": "#0b0a10", "alpha_scale": 0.42, "file_1x": "refs/textures/mist_%s.png" % typ,
                    "file_2x": "refs/textures/mist_%s@2x.png" % typ}
    json.dump({"note": "wvMist: blurred ink category icon under the wedge icon: alpha = texture, colour ink, x .42, clipped to the paint sector (sigma 9)", "sprites": out}, open(os.path.join(TEX, "mist.json"), "w"), indent=1)


if __name__ == "__main__":
    os.makedirs(WORK, exist_ok=True)
    sprites()
    blob_lut()
    mist()
