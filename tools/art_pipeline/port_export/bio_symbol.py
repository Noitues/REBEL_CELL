"""BIO1: the standard biohazard symbol as ONE compound path (no masks, no clip paths).

Writes port/refs/icons/biohazard.svg (white body), biohazard_outline.svg (ink outline = body grown by OW) and biohazard.json
(path d, fill rule, viewBox, outline width). The JS generators (fw1 fw13_lib.js bioPic13, wv1 copy) embed the same `d` strings:
run `python bio_symbol.py --js` to print the two consts.

Construction (after the 1966 Dow / Baldwin symbol as drawn in 29 CFR 1910.145 and ANSI Z35.1; the proportions are my reading of
that drawing, NOT measured from the standard's text). Unit a = 10 design units, three-fold symmetry, arm axes at -90, 30, 150 deg:
  * arm disc        radius 4.3a, centre 4.2a out on the arm axis (the three discs interlock round the centre)
  * arm eye         radius 3.0a, centre 6.0a on the same axis; it breaks through the disc's outer edge (reach 9.0a > 8.5a), so
                    each arm is a crescent with two pointed horns (circle-circle intersections)
  * centre          solid dot radius 0.9a inside a gap ring (cut radius 1.5a)
  * three spokes    0.6a wide gaps from the centre out to 5.0a on the angles between the arms (axis + 60 deg): the arms interlock
body = (arm discs - eyes - gap ring - spokes) U dot. Outline = body.buffer(OW). Everything in design units, then the whole
shape is scaled by K and moved down by DY (the old bioPic13 transform: translate(0,4) scale(.56)); the emitted path is in the
final pictogram units.
"""
import json, math, os, sys
sys.dont_write_bytecode = True
from shapely.geometry import Point, LineString
from shapely.ops import unary_union
from shapely import affinity

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "..", "docs", "handoff", "art_fw1", "port", "refs", "icons"))
A = 10.0
ANG = (-90, 30, 150)
K, DY = 0.56, 4.0          # old bioPic13 placement
OW = 16 * K                # old outline growth (lay(16): stroke 2e) in pictogram units
QS = 96                    # segments per quarter circle


def P(a, d):
    return (math.cos(math.radians(a)) * d, math.sin(math.radians(a)) * d)


def disc(c, r):
    return Point(*c).buffer(r, quad_segs=QS)


def build(arm=(4.3, 4.2), eye=(3.0, 6.0), dot=0.9, gap=1.5, spoke=(0.6, 5.0)):
    arms = unary_union([disc(P(a, arm[1] * A), arm[0] * A) for a in ANG])
    cut = unary_union([disc(P(a, eye[1] * A), eye[0] * A) for a in ANG] + [disc((0, 0), gap * A)]
                      + [LineString([(0, 0), P(a + 60, spoke[1] * A)]).buffer(spoke[0] * A / 2, cap_style=2) for a in ANG])
    body = unary_union([arms.difference(cut), disc((0, 0), dot * A)])
    body = affinity.scale(body, K, K, origin=(0, 0))
    return affinity.translate(body, 0, DY)


def polys(g):
    return list(g.geoms) if g.geom_type == "MultiPolygon" else [g]


def to_d(g, tol=0.02):
    g = g.simplify(tol)
    out = []
    for p in polys(g):
        for ring in [p.exterior] + list(p.interiors):
            pts = list(ring.coords)[:-1]
            out.append("M" + " L".join("%.2f,%.2f" % q for q in pts) + "Z")
    return "".join(out)


def main():
    body = build()
    outl = body.buffer(OW, join_style=1, quad_segs=QS)
    outl = outl.__class__(outl) if False else outl
    # the outline is one solid (holes of the body that are narrower than 2*OW fill in; larger ones stay as holes, like the old grown layer)
    d_body, d_out = to_d(body), to_d(outl)
    x0, y0, x1, y1 = outl.bounds
    pad = 2
    vb = [round(x0 - pad), round(y0 - pad), round(x1 - x0 + 2 * pad), round(y1 - y0 + 2 * pad)]
    vb = [-int(max(abs(x0), abs(x1)) + pad + 1), -int(max(abs(y0), abs(y1)) + pad + 1)] ; vb += [-2 * vb[0], -2 * vb[1]]
    os.makedirs(OUT, exist_ok=True)
    hdr = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="%s">' % " ".join(map(str, vb))
    open(os.path.join(OUT, "biohazard.svg"), "w").write(hdr + '<path fill-rule="evenodd" fill="#fff" d="%s"/></svg>' % d_body)
    open(os.path.join(OUT, "biohazard_outline.svg"), "w").write(hdr + '<path fill-rule="evenodd" fill="#14161c" d="%s"/></svg>' % d_out)
    json.dump({"note": "BIO1 standard biohazard, one compound path each, no masks / clips. Coordinates = pictogram units (the old bioPic13 frame, "
                       "centre 0,0, symbol radius ~39). Draw outline (ink) first, then body (white).",
               "viewBox": vb, "fill_rule": "evenodd", "outline_width": round(OW, 3), "body_d": d_body, "outline_d": d_out,
               "design": {"unit_a": A, "angles": ANG, "scale": K, "dy": DY}}, open(os.path.join(OUT, "biohazard.json"), "w"), indent=1)
    if "--js" in sys.argv:
        print("const BIO_D=%s,BIO_O=%s;" % (json.dumps(d_body), json.dumps(d_out)))
    print("body %d chars, outline %d chars, bounds %s" % (len(d_body), len(d_out), [round(v, 1) for v in outl.bounds]), file=sys.stderr)
    return body, outl


def preview(path, scale=3, col="#ffffff"):
    from PIL import Image, ImageDraw
    body, outl = main()
    n = 100 * scale
    im = Image.new("RGB", (2 * n, 2 * n), (200, 90, 40))
    dr = ImageDraw.Draw(im, "RGBA")
    def draw(g, fill):
        for p in polys(g):
            dr.polygon([(n + x * scale, n + y * scale) for x, y in p.exterior.coords], fill=fill)
            for i in p.interiors:
                dr.polygon([(n + x * scale, n + y * scale) for x, y in i.coords], fill=(200, 90, 40, 255))
    draw(outl, (20, 22, 28, 255))
    draw(body, (255, 255, 255, 255))
    im.save(path)


if __name__ == "__main__":
    if "--preview" in sys.argv:
        preview(sys.argv[sys.argv.index("--preview") + 1])
    else:
        main()
