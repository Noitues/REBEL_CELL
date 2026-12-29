"""The five raider units of the raid board as low-poly models (Halcyon Civic: police wedges, violet rim, amber bars).

    python tools/art_pipeline/raid/build_raid_units.py assets/raid/units      (python with bpy 5.2, or blender -b --python)

The rule of the set: a unit's map symbol is how many feet it stands on, and that symbol is the light it wears.
TROOPER one body behind a disc, BIKE two wheels (the 8), SCOUT three legs (triangle), TRUCK four wheels (square),
COMMANDER five legs (star). The camera looks down at 58 degrees, so every symbol lies on a face turned up to it.

Axes while building: x right, y up, z to the viewer; 1 = the unit's height on the board (RaidBoardLookData.body_high).
Vertex data for shaders/raid_board/raid_body.gdshader: COLOR = paint (sRGB numbers), its alpha what the part is
(RaidBoardParts: 1 paint, 0 lamp, .25 / .5 / .75 the symbol's rim, face and bright line); UV and UV2.x = the smooth
way out, for the ink shell; UV2.y = how much of the symbol's light falls there.
"""
import math
import os
import random
import sys

import bpy  # first: it brings bmesh and mathutils
import bmesh
from mathutils import Matrix, Vector

OUT = sys.argv[-1]
PAINT, LAMP, SIGN, SIGN_DIM, SIGN_CORE = 1.0, 0.0, 0.25, 0.5, 0.75

# Halcyon's kit (ART_BIBLE 2.4), greyed so the red symbol leads
STEEL = (0.17, 0.18, 0.26)
ARMOUR = (0.27, 0.29, 0.41)
PLATE = (0.42, 0.45, 0.58)
DARK = (0.10, 0.10, 0.16)
RUBBER = (0.075, 0.075, 0.11)
VIOLET = (0.45, 0.31, 0.72)
AMBER = (1.0, 0.68, 0.16)
SPILL = 0.2
GLASS = (0.07, 0.08, 0.14)
PALE = (0.70, 0.72, 0.82)


def tint(c, k):
    return tuple(max(0.0, min(1.0, v * k)) for v in c)


class Model:
    """Collects parts; every part keeps its own smooth normals, so its ink closes round it."""

    def __init__(self, name):
        self.name, self.tris, self.rng = name, [], random.Random(name)
        self.lamps = []                                                                                    # points along the symbol

    def add(self, bm, color, code=PAINT, put=None, bevel=0.0, edge=None, grit=0.07):
        """Adds bmesh `bm`: its hard edges bevelled by `bevel` and painted `edge` (worn, lighter), its faces cut into
        triangles of slightly different tone (the city's grit)."""
        bm.normal_update()
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        old = set(bm.faces)
        worn = set()
        if bevel:
            hard = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > 0.5]
            out = bmesh.ops.bevel(bm, geom=hard, offset=bevel, segments=1, affect='EDGES', clamp_overlap=True)
            worn = set(out['faces'])
        if put is not None:
            bm.transform(put)
            if put.determinant() < 0:
                bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bm.normal_update()
        way = {v: sum((f.normal for f in v.link_faces), Vector()).normalized() for v in bm.verts}
        lum = edge or tint(color, 1.6)
        for f in list(bm.faces):
            base = lum if f in worn else color
            for t in tri(f):
                k = 1.0 if code != PAINT else 1.0 + self.rng.uniform(-grit, grit)
                self.tris.append(([(v.co.copy(), way[v]) for v in t], f.normal.copy(), tint(base, k), code))
        bm.free()


def spill(m, p):
    """How much of the symbol's light falls on `p`: all of it beside the tube, none SPILL away."""
    return max(0.0, 1.0 - min((p - q).length for q in m.lamps) / SPILL) if m.lamps else 0.0


def tri(f):
    vs = list(f.verts)
    if len(vs) == 3:
        return [vs]
    if len(vs) == 4:
        return [[vs[0], vs[1], vs[2]], [vs[0], vs[2], vs[3]]]
    from mathutils.geometry import tessellate_polygon
    return [[vs[i] for i in t] for t in tessellate_polygon([[v.co for v in vs]])]


def at(x=0, y=0, z=0, rx=0, ry=0, rz=0, s=1):
    return Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(ry), 4, 'Y') @ Matrix.Rotation(math.radians(rx), 4, 'X') @ Matrix.Rotation(math.radians(rz), 4, 'Z') @ Matrix.Diagonal((s, s, s, 1))


MIRROR = Matrix.Diagonal((-1, 1, 1, 1))


def loft(rings, close=True):
    """Skin over rings of the same number of points [(x, y, z), ...]; closed at both ends."""
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in r] for r in rings]
    n = len(rings[0])
    for a, b in zip(vs, vs[1:]):
        for i in range(n):
            bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    if close:
        bm.faces.new(list(reversed(vs[0])))
        bm.faces.new(vs[-1])
    return bm


def slab(poly, z0, z1, shrink=1.0):
    """The outline `poly` (x, y) from z0 to z1; `shrink` scales the z1 end."""
    return loft([[(x, y, z0) for x, y in poly], [(x * shrink, y * shrink, z1) for x, y in poly]])


def box(sx, sy, sz, top=1.0, front=1.0):
    """A box; its top end `top` times as wide and deep, its front face `front` times as high and wide."""
    x, y, z = sx / 2, sy / 2, sz / 2
    return loft([[(-x, -y, -z), (x, -y, -z), (x, -y, z), (-x, -y, z)], [(-x * top, y, -z * top), (x * top, y, -z * top), (x * top * front, y * front, z * top), (-x * top * front, y * front, z * top)]])


def limb(a, b, ra, rb, sides=6, flat=1.0):
    """A tapered limb from `a` to `b`."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    u = d.cross(Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))).normalized()
    v = d.cross(u)
    ring = lambda c, r: [tuple(c + u * math.cos(math.tau * (i + 0.5) / sides) * r + v * math.sin(math.tau * (i + 0.5) / sides) * r * flat) for i in range(sides)]
    return loft([ring(a, ra), ring(a.lerp(b, 0.18), ra * 1.12), ring(b, rb)])


def ngon(n, r, turn=0.0):
    """n points on a circle, the first one up."""
    return [(math.sin(math.tau * i / n + turn) * r, math.cos(math.tau * i / n + turn) * r) for i in range(n)]


def hoop(n, r_in, r_out, z0, z1, cut=0.0):
    """A ring with a boxy section, its outer corners cut by `cut`."""
    bm = bmesh.new()
    sec = [(r_in, z0), (r_out - cut, z0), (r_out, z0 + cut), (r_out, z1 - cut), (r_out - cut, z1), (r_in, z1)]
    vs = [[bm.verts.new((math.sin(math.tau * i / n) * r, math.cos(math.tau * i / n) * r, z)) for r, z in sec] for i in range(n)]
    for i in range(n):
        a, b = vs[i], vs[(i + 1) % n]
        for k in range(len(sec)):
            bm.faces.new((a[k], b[k], b[(k + 1) % len(sec)], a[(k + 1) % len(sec)]))
    return bm


def grown(poly, by):
    """Closed outline `poly` moved out by `by`, corner by corner."""
    area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(poly, poly[1:] + poly[:1]))
    s, out = (1 if area > 0 else -1), []
    for i, p in enumerate(poly):
        a, b = Vector(poly[i - 1]), Vector(poly[(i + 1) % len(poly)])
        p = Vector(p)
        n1 = Vector(((p - a).y, -(p - a).x)).normalized() * s
        n2 = Vector(((b - p).y, -(b - p).x)).normalized() * s
        n = (n1 + n2).normalized()
        out.append(tuple(p + n * by / max(0.35, n.dot(n1))))
    return out


def strip(m, poly, inner, outer, z0, z1, color, code, put, closed=True):
    """A flat band along `poly` between the offsets `inner` and `outer`."""
    a, b = grown(poly, inner), grown(poly, outer)
    bm = bmesh.new()
    n = len(poly)
    v = [[bm.verts.new((x, y, z)) for x, y in ring] for ring, z in ((a, z1), (b, z1), (b, z0), (a, z0))]
    for i in range(n):
        j = (i + 1) % n
        for k in range(4):
            bm.faces.new((v[k][i], v[k][j], v[(k + 1) % 4][j], v[(k + 1) % 4][i]))
    m.add(bm, color, code, put)


def light(m, poly, put, housing=DARK, wide=0.05, face=True):
    """The symbol: a channel in the armour, its glowing face, the red tube round it and the tube's white-hot line."""
    strip(m, poly, -wide * 1.5, wide * 0.8, -0.02, 0.022, housing, PAINT, put)
    strip(m, poly, -wide * 1.15, wide * 0.35, -0.01, 0.036, PALE, SIGN, put)
    strip(m, poly, -wide * 0.6, -wide * 0.1, 0.0, 0.05, PALE, SIGN_CORE, put)
    if face:
        m.add(slab(grown(poly, -wide * 1.1), -0.01, 0.026), PALE, SIGN_DIM, put)
    glow(m, poly, put)


def glow(m, path, put):
    for p, q in zip(path, path[1:] + path[:1]):
        m.lamps += [put @ Vector((*Vector(p).lerp(Vector(q), t / 4), 0)) for t in range(4)]


# ------------------------------------------------------------------------------------------------ the units

def helmet(m, put, wide=1.0):
    ring = lambda r, y, zc=0.0, dz=1.0: [(math.sin(math.tau * (i + .5) / 8) * r * wide, y, zc + math.cos(math.tau * (i + .5) / 8) * r * dz) for i in range(8)]
    m.add(loft([ring(.105, -.13), ring(.15, -.07), ring(.165, .03, -.005, 1.1), ring(.135, .12, -.02, 1.1), ring(.06, .165, -.03, 1.2)]), ARMOUR, put=put, bevel=.008)
    m.add(box(.075, .05, .34), VIOLET, put=put @ at(0, .16, -.03, rx=8), bevel=.01)                       # crest
    m.add(loft([[(-.15, -.05, .10), (.15, -.05, .10), (.155, .045, .10), (-.155, .045, .10)], [(-.10, -.04, .205), (.10, -.04, .205), (.105, .03, .20), (-.105, .03, .20)]]), GLASS, put=put)
    m.add(loft([[(-.142, -.026, .14), (.142, -.026, .14), (.145, .026, .14), (-.145, .026, .14)], [(-.092, -.02, .218), (.092, -.02, .218), (.096, .02, .214), (-.096, .02, .214)]]), AMBER, LAMP, put=put)
    m.add(box(.34, .035, .12, front=.8), PLATE, put=put @ at(0, .062, .13, rx=14), bevel=.008)            # brow
    m.add(box(.14, .07, .09, top=1.3), STEEL, put=put @ at(0, -.105, .12), bevel=.012)                    # jaw


def trooper():
    m = Model("trooper")
    for s, z in ((-1, .06), (1, -.05)):
        m.add(limb((s * .085, .46, 0), (s * .15, .25, z + .03), .085, .068), STEEL)
        m.add(limb((s * .15, .27, z + .02), (s * .165, .05, z), .062, .075), ARMOUR, bevel=.006)
        m.add(box(.12, .1, .07, top=.7), PLATE, put=at(s * .152, .265, z + .085, rx=-12), bevel=.012)     # knee
        m.add(box(.15, .075, .25, top=.8), DARK, put=at(s * .17, .037, z + .035, ry=s * 10), bevel=.012)
    m.add(loft([[(-.13, .42, -.09), (.13, .42, -.09), (.13, .42, .09), (-.13, .42, .09)], [(-.15, .52, -.1), (.15, .52, -.1), (.15, .52, .1), (-.15, .52, .1)], [(-.235, .72, -.12), (.235, .72, -.12), (.21, .7, .15), (-.21, .7, .15)], [(-.16, .8, -.1), (.16, .8, -.1), (.13, .79, .08), (-.13, .79, .08)]]), ARMOUR, bevel=.012)
    m.add(box(.3, .26, .13, top=.8), STEEL, put=at(0, .62, -.17), bevel=.018)                             # pack
    for x in (-.08, .08):
        m.add(box(.06, .06, .05), AMBER, LAMP, put=at(x, .765, -.2))
    for s in (-1, 1):
        dome = [[(math.cos(math.tau * i / 7) * r, y, math.sin(math.tau * i / 7) * r * 1.15) for i in range(7)] for r, y in ((.12, -.05), (.135, .0), (.1, .07), (.04, .1))]
        m.add(loft(dome), PLATE, put=at(s * .285, .735, 0, rz=-s * 24), bevel=.008)
        m.add(box(.2, .022, .2), VIOLET, put=at(s * .3, .69, 0, rz=-s * 24), bevel=.006)
    # the arm with the shock baton, up and out
    m.add(limb((.29, .7, .02), (.43, .56, .1), .062, .055), STEEL)
    m.add(limb((.43, .56, .1), (.46, .76, .22), .058, .05), ARMOUR, bevel=.006)
    m.add(box(.085, .085, .085), DARK, put=at(.465, .8, .235), bevel=.02)
    m.add(limb((.462, .74, .21), (.52, 1.12, .33), .021, .021), DARK)
    m.add(limb((.492, .93, .27), (.522, 1.13, .335), .032, .032), AMBER, LAMP)
    m.add(limb((-.28, .7, .02), (-.3, .52, .16), .062, .055), STEEL)
    helmet(m, at(0, .935, .01))
    # the disc: a dished riot shield, held up to whoever looks down on it
    put = at(-.09, .43, .3, rx=-30)
    ring = lambda r, z: [(x, y, z) for x, y in ngon(20, r)]
    m.add(loft([ring(.33, -.045), ring(.375, -.015), ring(.375, .01), ring(.35, .02), ring(.25, .012), ring(.1, .012)]), ARMOUR, put=put, bevel=.004, grit=.1)
    light(m, ngon(20, .318), put @ at(0, 0, .012), wide=.046)
    m.add(box(.3, .055, .04), GLASS, put=put @ at(0, .13, .052, rx=-8), bevel=.008)                       # view slit
    m.add(slab(ngon(6, .085), 0, .05, .7), STEEL, put=put @ at(0, -.03, .055), bevel=.008)
    for a in (0, 120, 240):
        m.add(box(.045, .15, .03), STEEL, put=put @ at(0, -.03, .046) @ at(rz=a + 60) @ at(0, .15, 0), bevel=.006)
    return m


def belt(r, d, n=14):
    """The outline of a crossed belt round two wheels of radius `r`, `d` either side of the middle: the 8, as one line."""
    a = math.acos(r / d)
    pts = [(d + math.cos(t) * r, math.sin(t) * r) for t in (math.pi - a + (2 * a - math.tau) * i / n for i in range(n + 1))]
    return pts + [(-x, y) for x, y in pts]


def tube(m, path, half, z0, z1, color, code, put):
    """A flat ribbon along the closed, self-crossing `path`: piece by piece, so it may cross itself."""
    n = len(path)
    side = []
    for i in range(n):
        a, b, p = Vector(path[i - 1]), Vector(path[(i + 1) % n]), Vector(path[i])
        d = ((p - a).normalized() + (b - p).normalized()).normalized()
        side.append(Vector((-d.y, d.x)) * half)
    for i in range(n):
        j = (i + 1) % n
        p, q = Vector(path[i]), Vector(path[j])
        quad = [tuple(p + side[i]), tuple(q + side[j]), tuple(q - side[j]), tuple(p - side[i])]
        m.add(slab(quad, z0, z1), color, code, put)


def bike():
    m = Model("bike")
    r, d = .345, .35
    for s in (-1, 1):
        put = at(s * d, r, 0)
        m.add(hoop(22, .235, r, -.085, .085, .03), RUBBER, put=put, bevel=.0)
        m.add(hoop(22, .2, .235, -.07, .075), PLATE, put=put)
        for i in range(11):                                                                               # tread blocks
            m.add(box(.07, .03, .17), DARK, put=put @ at(rz=i * 360 / 11) @ at(0, r, 0), bevel=.006)
        m.add(box(.1, .13, .13), STEEL, put=put @ at(-s * .2, .06, -.01, rz=s * 20), bevel=.02)             # hub-less drive
    # the lit belt: round the front wheel, across, round the back one
    path = belt(.305, d)
    front = at(0, r, .088)
    glow(m, path, front)
    tube(m, path, .058, -.012, .012, DARK, PAINT, front)
    tube(m, path, .042, .0, .026, PALE, SIGN, front)
    tube(m, path, .016, .01, .036, PALE, SIGN_CORE, front)
    # fairing: a police wedge, nose to the right
    side = [(-.66, .8), (-.4, .7), (-.16, .62), (.08, .74), (.26, .8), (.52, .66), (.68, .5), (.5, .47), (.24, .5), (.1, .38), (-.12, .36), (-.24, .5), (-.48, .62)]
    m.add(slab(side, -.1, .06), ARMOUR, bevel=.016)
    m.add(slab([(-.64, .815), (-.4, .72), (-.36, .67), (-.6, .76)], .05, .075), VIOLET)
    m.add(slab([(.12, .735), (.27, .785), (.5, .655), (.42, .625)], .05, .08), PLATE, bevel=.006)
    m.add(slab([(.3, .8), (.4, .92), (.45, .9), (.5, .69)], -.07, .04), GLASS)                             # screen
    m.add(slab([(.52, .645), (.67, .505), (.57, .5), (.46, .6)], -.09, .085), AMBER, LAMP)                 # head light
    m.add(box(.06, .045, .16), AMBER, LAMP, put=at(-.655, .83, -.02))
    m.add(limb((.4, .62, -.02), (d, r + .02, -.05), .035, .03), PLATE)
    m.add(limb((-.4, .62, -.02), (-d, r + .02, -.05), .035, .03), PLATE)
    m.add(box(.26, .14, .15), STEEL, put=at(-.0, .42, -.02), bevel=.02)
    # the rider, flat on the tank
    m.add(limb((-.2, .74, .0), (.02, .62, .05), .085, .07), STEEL)
    m.add(limb((.02, .62, .05), (-.13, .46, .05), .066, .05), ARMOUR, bevel=.006)
    m.add(box(.17, .06, .09), DARK, put=at(-.12, .43, .05), bevel=.012)
    body = lambda x, y, w, t: [(x - t * .55, y + t * .8, -w), (x + t * .55, y - t * .8, -w), (x + t * .55, y - t * .8, w), (x - t * .55, y + t * .8, w)]
    m.add(loft([body(-.25, .77, .095, .085), body(-.08, .88, .13, .1), body(.1, .97, .15, .1), body(.17, 1.0, .08, .07)]), ARMOUR, bevel=.012)
    m.add(loft([body(-.22, .9, .06, .035), body(-.08, .99, .085, .06), body(.06, 1.07, .055, .035)]), VIOLET, bevel=.01)
    for z in (-.15, .14):
        m.add(limb((.1, .95, z), (.24, .78, z * 1.1), .055, .048), STEEL)
        m.add(limb((.24, .78, z * 1.1), (.4, .8, z * .9), .048, .04), ARMOUR)
    m.add(box(.075, .075, .4), DARK, put=at(.41, .8, 0), bevel=.012)
    helmet(m, at(.27, 1.07, 0, ry=52, rx=6, s=.86))
    return m


def truck():
    m = Model("truck")
    # four wheels
    for s in (-1, 1):
        for z in (.2, -.52):
            put = at(s * .475, .2, z, ry=90)
            m.add(slab(ngon(12, .205, .2), -.095, .095), RUBBER, put=put, bevel=.022, edge=tint(RUBBER, 1.9))
            m.add(slab(ngon(6, .1), -.105, .105), PLATE, put=put, bevel=.012)
    x = .44
    # hull: a wedge that ends in its ram
    hull = lambda w, z, lo, hi: [(-w, lo, z), (w, lo, z), (w * .9, hi, z), (-w * .9, hi, z)]
    m.add(loft([hull(x, -.86, .2, .78), hull(x, -.78, .16, .92), hull(x, -.12, .14, .94), hull(x, .08, .13, .76)]), ARMOUR, bevel=.02)
    slope = lambda t: (.1 + .7 * t, .62 - .57 * t)
    y0, z0 = slope(0)
    y1, z1 = slope(1)
    m.add(loft([[(-.5, .06, .16), (.5, .06, .16), (.5, .06, .58), (-.5, .06, .58)], [(-.5, .16, .1), (.5, .16, .1), (.5, y0 + .03, z0 - .02), (-.5, y0 + .03, z0 - .02)], [(-.42, y1, -.06), (.42, y1, -.06), (.42, y1, z1), (-.42, y1, z1)]]), STEEL, bevel=.018)
    tilt = -math.degrees(math.atan2(z0 - z1, y1 - y0))
    face = at(0, (y0 + y1) / 2 + .02, (z0 + z1) / 2 + .012, rx=tilt)
    plate = [(-.44, -.42), (.44, -.42), (.44, .28), (.36, .42), (-.36, .42), (-.44, .28)]
    m.add(slab(plate, 0, .05), ARMOUR, put=face, bevel=.018, grit=.1)
    q = .29
    light(m, [(-q, -q * .95), (q, -q * .95), (q, q * .95), (-q, q * .95)], face @ at(0, .0, .05), wide=.052)
    for a in (45, -45):                                                                                    # its bracing
        m.add(box(.05, .62, .025), STEEL, put=face @ at(0, 0, .078, rz=a), bevel=.006)
    m.add(slab(ngon(8, .11), 0, .05, .75), PLATE, put=face @ at(0, 0, .075), bevel=.012)
    for q in (-1, 1):
        for y in (-.36, .34):
            m.add(slab(ngon(6, .035), 0, .02), PLATE, put=face @ at(q * .385, y, .05), bevel=.006)
    for i in range(6):                                                                                     # the teeth
        t = -.4 + i * .16
        m.add(loft([[(t - .07, .03, .55), (t + .07, .03, .55), (t + .07, .16, .55), (t - .07, .16, .55)], [(t - .02, .03, .72), (t + .02, .03, .72), (t + .02, .06, .72), (t - .02, .06, .72)]]), PLATE if i % 2 else AMBER, bevel=.008)
    # cab: a slit, a light bar, then the box
    m.add(loft([[(-.38, .78, .06), (.38, .78, .06), (.38, .78, -.3), (-.38, .78, -.3)], [(-.33, .95, -.06), (.33, .95, -.06), (.33, .95, -.3), (-.33, .95, -.3)]]), GLASS, bevel=.012)
    m.add(loft([[(-.31, .82, .058), (.31, .82, .058), (.31, .82, 0), (-.31, .82, 0)], [(-.29, .875, .02), (.29, .875, .02), (.29, .875, -.04), (-.29, .875, -.04)]]), AMBER, LAMP)
    m.add(box(.8, .05, .3), PLATE, put=at(0, .965, -.2), bevel=.014)
    for s in (-1, 1):
        m.add(box(.24, .07, .1, top=.8), AMBER, LAMP, put=at(s * .2, 1.02, -.16))
        m.add(box(.07, .035, .74), VIOLET, put=at(s * .4, .95, -.5), bevel=.008)                             # rim
        m.add(loft([[(s * .42, .36, .44), (s * .56, .36, .4), (s * .56, .36, .0), (s * .42, .36, -.02)], [(s * .42, .46, .34), (s * .55, .44, .32), (s * .55, .44, .06), (s * .42, .46, .04)]]), PLATE, bevel=.01)
        m.add(box(.13, .07, .42, top=.85), PLATE, put=at(s * .485, .43, -.52), bevel=.012)
        m.add(limb((s * .36, .95, -.72), (s * .36, 1.2, -.76), .035, .03), DARK)                             # exhausts
    m.add(box(.5, .05, .34), STEEL, put=at(0, .955, -.6), bevel=.014)
    for i in range(3):
        m.add(box(.4, .03, .05), DARK, put=at(0, .985, -.7 + i * .1), bevel=.006)
    return m


def leg(m, root, knee, foot, w=.06):
    m.add(limb(root, knee, w * .9, w), STEEL)
    m.add(limb(knee, foot, w * 1.15, w * .45), ARMOUR, bevel=.008)
    k = Vector(knee)
    m.add(slab(ngon(6, w * 1.3), -w * 1.1, w * 1.1), PLATE, put=Matrix.Translation(k), bevel=.012)
    f = Vector(foot)
    m.add(slab(ngon(6, w * 1.25), 0, .045, .7), DARK, put=at(f.x, 0, f.z, rx=-90), bevel=.008)


def scout():
    m = Model("scout")
    up = at(0, .5, .05, rx=-58)                                                                            # its deck is turned up to the camera
    tip = ngon(3, .5)
    for x, y in tip:
        a = up @ Vector((x * .7, y * .7, -.1))
        k = up @ Vector((x * 1.16, y * 1.16, .03))
        leg(m, a, k, (x * 1.5, .02, .05 - y * 1.05), .052)
    cut = lambda r, c: sum(([tuple(Vector(p).lerp(Vector(tip[i - 1]), c) * r), tuple(Vector(p).lerp(Vector(tip[(i + 1) % 3]), c) * r)] for i, p in enumerate(tip)), [])
    ring = lambda r, z, c=.09: [(x, y, z) for x, y in cut(r, c)]
    m.add(loft([ring(.5, -.17), ring(.86, -.1), ring(1.06, -.03), ring(1.04, .02), ring(.9, .045)]), ARMOUR, put=up, bevel=.012, grit=.1)
    light(m, [(x * .9, y * .9) for x, y in tip], up @ at(0, 0, .045), wide=.05)
    # the eye that finds traps (Halcyon's crest)
    ring = lambda r, z: [(x, y, z) for x, y in ngon(12, r)]
    m.add(loft([ring(.19, .02), ring(.18, .08), ring(.12, .13)]), STEEL, put=up @ at(0, -.03, 0), bevel=.012)
    m.add(hoop(12, .1, .15, .1, .135), VIOLET, put=up @ at(0, -.03, 0))
    m.add(loft([ring(.1, .11), ring(.075, .155), ring(.03, .17)]), AMBER, LAMP, put=up @ at(0, -.03, 0))
    m.add(slab([(-.02, -.07), (.02, -.07), (.02, .07), (-.02, .07)], .15, .182), DARK, put=up @ at(0, -.03, 0))
    # the chin: two floodlights for looking into corners, an aerial behind
    for q in (-1, 1):
        m.add(slab(ngon(8, .06), -.05, .05, .85), STEEL, put=up @ at(q * .12, -.34, -.06, rx=58) @ at(0, -.02, .1), bevel=.01)
        m.add(slab(ngon(8, .042), 0, .012), AMBER, LAMP, put=up @ at(q * .12, -.34, -.06, rx=58) @ at(0, -.02, .15))
    m.add(limb((.1, .66, -.2), (.2, 1.16, -.3), .016, .01), DARK)
    m.add(box(.045, .045, .045), AMBER, LAMP, put=at(.2, 1.17, -.3))
    return m


def commander():
    m = Model("commander")
    up = at(0, .5, .02, rx=-66)
    R, r = .62, .62 * .477
    star = [(math.sin(math.pi * i / 5) * (R if i % 2 == 0 else r), math.cos(math.pi * i / 5) * (R if i % 2 == 0 else r)) for i in range(10)]
    for i in range(0, 10, 2):
        x, y = star[i]
        leg(m, up @ Vector((x * .8, y * .8, -.04)), up @ Vector((x * 1.07, y * 1.07, 0)), (x * 1.22, .02, .02 - y * 1.05), .05)
    # the star itself: five ridged arms, each side its own facet, like a badge
    bm = bmesh.new()
    top = bm.verts.new((0, 0, .15))
    rim = [bm.verts.new((x, y, .03)) for x, y in star]
    low = [bm.verts.new((x * .97, y * .97, -.04)) for x, y in star]
    keel = bm.verts.new((0, 0, -.2))
    for i in range(10):
        j = (i + 1) % 10
        bm.faces.new((top, rim[j], rim[i]))
        bm.faces.new((rim[i], rim[j], low[j], low[i]))
        bm.faces.new((keel, low[i], low[j]))
    m.add(bm, ARMOUR, put=up, bevel=.01, grit=.05)
    light(m, [(x * .9, y * .9) for x, y in star], up @ at(0, 0, .065), wide=.046)
    # the pulpit and its officer
    ring = lambda q, z: [(x, y, z) for x, y in ngon(10, q)]
    m.add(loft([ring(.2, .06), ring(.215, .16), ring(.19, .23)]), STEEL, put=up, bevel=.014)
    m.add(hoop(10, .16, .205, .22, .25), VIOLET, put=up)
    lay = lambda y, w, t, z=0: [(-w, y, z - t), (w, y, z - t), (w * .85, y, z + t), (-w * .85, y, z + t)]
    m.add(loft([lay(.7, .11, .08), lay(.86, .15, .09), lay(.97, .175, .085), lay(1.02, .09, .06)]), ARMOUR, bevel=.012)
    m.add(loft([[(-.03, .74, .1), (.03, .74, .1), (.075, 1.0, .085), (-.075, 1.0, .085)], [(-.02, .74, .115), (.02, .74, .115), (.05, .99, .1), (-.05, .99, .1)]]), PALE)
    for s in (-1, 1):
        m.add(box(.13, .035, .15), VIOLET, put=at(s * .175, .995, 0, rz=-s * 14), bevel=.008)                 # epaulettes
        m.add(box(.12, .03, .05), AMBER, put=at(s * .18, 1.012, .05, rz=-s * 14))
        m.add(limb((s * .175, .96, 0), (s * .22, .82, .1), .046, .042), ARMOUR)
        m.add(limb((s * .22, .82, .1), (s * .12, .79, .2), .042, .036), STEEL)
    face = lambda y, q, dz=0: [(math.sin(math.tau * (i + .5) / 8) * q, y, dz + math.cos(math.tau * (i + .5) / 8) * q) for i in range(8)]
    m.add(loft([face(1.02, .07), face(1.07, .1), face(1.15, .105), face(1.18, .1)]), STEEL)
    m.add(box(.17, .035, .05), AMBER, LAMP, put=at(0, 1.105, .09))
    m.add(loft([face(1.16, .118), face(1.2, .125), face(1.27, .185, -.015), face(1.3, .16, -.03)]), DARK, bevel=.01, edge=VIOLET)
    m.add(box(.2, .022, .12, top=.8), GLASS, put=at(0, 1.175, .15, rx=16), bevel=.006, edge=PLATE)               # peak
    m.add(slab(ngon(5, .035), 0, .02), AMBER, LAMP, put=at(0, 1.235, .15, rx=-14))
    # masts with horns: everybody hears it
    for s in (-1, 1):
        m.add(limb((s * .2, .62, -.12), (s * .27, 1.18, -.2), .022, .018), DARK)
        ring8 = lambda q, z: [(x, y, z) for x, y in ngon(8, q)]
        m.add(loft([ring8(.035, -.08), ring8(.045, 0), ring8(.1, .1)]), PLATE, put=at(s * .28, 1.2, -.18, ry=s * 24, rx=-24), bevel=.006)
        m.add(slab(ngon(8, .062), 0, .012), AMBER, LAMP, put=at(s * .28, 1.2, -.18, ry=s * 24, rx=-24) @ at(0, 0, .095))
    return m


# --------------------------------------------------------------------------------------------------- export

def export(m):
    me = bpy.data.meshes.new(m.name)
    flip = lambda v: (v.x, -v.z, v.y)
    verts, faces = [], []
    for t, _, _, _ in m.tris:
        faces.append(tuple(range(len(verts), len(verts) + 3)))
        verts += [flip(v) for v, _ in t]
    me.from_pydata(verts, [], faces)
    col = me.color_attributes.new("Col", 'FLOAT_COLOR', 'CORNER')
    uv, uv2 = me.uv_layers.new(name="UVMap"), me.uv_layers.new(name="UV2")
    i = 0
    for t, _, c, code in m.tris:
        for v, w in t:
            col.data[i].color = (*c, code)
            uv.data[i].uv = (w.x, 1.0 - w.y)      # the exporter turns v over
            uv2.data[i].uv = (w.z, 1.0 - (spill(m, v) if code == PAINT else 0.0))
            i += 1
    me.color_attributes.active_color = col
    ob = bpy.data.objects.new(m.name, me)
    bpy.context.scene.collection.objects.link(ob)
    for o in bpy.data.objects:
        o.select_set(o == ob)
    path = os.path.join(OUT, m.name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True, export_vertex_color="ACTIVE", export_active_vertex_color_when_no_material=True, export_materials="NONE")
    print("BUILT", m.name, len(m.tris), "triangles", os.path.getsize(path), "bytes")


for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
os.makedirs(OUT, exist_ok=True)
for build in (trooper, bike, scout, truck, commander):
    export(build())
