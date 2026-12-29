"""The five raider units of the raid board as low-poly models (Solace Biosystems: white capsules, leaf-green glass, a
little pink), in the parts RaidBoardPoses moves.

    python tools/art_pipeline/raid/build_raid_units.py assets/raid/units      (python with bpy 5.2, or blender -b --python)

The rule of the set: the machine is its map symbol, and that symbol is the light it wears. TROOPER a riot shield cut as
an upturned trapezoid, BIKE two wheels in one crossed belt (the 8), SCOUT three legs (triangle), TRUCK a square ram,
COMMANDER five legs (star). The camera looks down at 58 degrees, so every symbol lies on a face turned up to it.

Axes while building: x right, y up, z to the viewer; 1 = the unit's height on the board (RaidBoardLookData.body_high).
Each part is its own object with its origin where it turns. Vertex data for shaders/raid_board/raid_body.gdshader:
COLOR = paint (sRGB numbers), its alpha what the part is (RaidBoardParts: 1 paint, 0 lamp, .25 / .5 / .75 the symbol's
rim, face and bright line); UV and UV2.x = the smooth way out, for the ink shell; UV2.y = on paint how much of the
symbol's light falls there, on a lamp when it flashes (0 = steady), on the bright line how far along it this is.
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

# Solace's kit (ART_BIBLE 2.4, 4.8): porcelain, leaf-green glass, pink as the second hue
SHELL = (0.90, 0.93, 0.94)
PLATE = (0.70, 0.78, 0.80)
STEEL = (0.30, 0.37, 0.41)
DARK = (0.08, 0.12, 0.14)
RUBBER = (0.07, 0.09, 0.10)
GREEN = (0.32, 0.82, 0.16)
LIME = (0.55, 1.0, 0.25)
PINK = (1.0, 0.27, 0.59)
PALE = (0.95, 1.0, 0.93)
SPILL = 0.2
GLASS = (0.03, 0.26, 0.17)
PALE = (0.70, 0.72, 0.82)


def tint(c, k):
    return tuple(max(0.0, min(1.0, v * k)) for v in c)


class Model:
    """Collects parts; every part keeps its own smooth normals, so its ink closes round it."""

    def __init__(self, name):
        self.name, self.tris, self.rng = name, [], random.Random(name)
        self.on, self.pivots = 'body', {'body': Vector()}
        self.lamps = []                                                                                    # points along the symbol

    def part(self, name, pivot=(0, 0, 0)):
        """What is added from here on belongs to the part `name`, which turns about `pivot`."""
        self.on = name
        self.pivots[name] = Vector(pivot)

    def add(self, bm, color, code=PAINT, put=None, bevel=0.0, edge=None, grit=0.05, extra=None):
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
        lum = edge or tint(color, 1.0 if min(color) > 0.6 else 1.6)
        for f in list(bm.faces):
            base = lum if f in worn else color
            for t in tri(f):
                k = 1.0 if code != PAINT else 1.0 + self.rng.uniform(-grit, grit)
                self.tris.append(([(v.co.copy(), way[v], extra[v] if isinstance(extra, dict) else extra) for v in t], self.on, tint(base, k), code))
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


def bright(m, path, a, b, z, put):
    """The tube's white-hot line along the closed `path` between the offsets `a` and `b`; it knows how far along it is."""
    n = len(path)
    p, q = (path, path) if a is None else (grown(path, a), grown(path, b))
    if a is None:
        p, q = [], []
        for i in range(n):
            d = (Vector(path[(i + 1) % n]) - Vector(path[i - 1])).normalized() * b
            p.append((path[i][0] - d.y, path[i][1] + d.x))
            q.append((path[i][0] + d.y, path[i][1] - d.x))
    long = [0.0]
    for i in range(n):
        long.append(long[-1] + (Vector(path[(i + 1) % n]) - Vector(path[i])).length)
    for i in range(n):
        j = (i + 1) % n
        bm = bmesh.new()
        v = [bm.verts.new((*c, z)) for c in (p[i], p[j], q[j], q[i])]
        bm.faces.new(v)
        t0, t1 = long[i] / long[-1], long[i + 1] / long[-1]
        m.add(bm, PALE, SIGN_CORE, put, extra={v[0]: t0, v[1]: t1, v[2]: t1, v[3]: t0})


def light(m, poly, put, housing=DARK, wide=0.05, face=True):
    """The symbol: a channel in the armour, its glowing face, the red tube round it and the tube's white-hot line."""
    strip(m, poly, -wide * 1.5, wide * 0.8, -0.02, 0.022, housing, PAINT, put)
    strip(m, poly, -wide * 1.15, wide * 0.35, -0.01, 0.036, PALE, SIGN, put)
    bright(m, poly, -wide * 0.65, -wide * 0.1, 0.05, put)
    if face:
        m.add(slab(grown(poly, -wide * 1.1), -0.01, 0.026), PALE, SIGN_DIM, put)
    glow(m, poly, put)


def glow(m, path, put):
    for p, q in zip(path, path[1:] + path[:1]):
        m.lamps += [put @ Vector((*Vector(p).lerp(Vector(q), t / 4), 0)) for t in range(4)]


# ------------------------------------------------------------------------------------------------ the units

def capsule(r, long, sides=8, squash=1.0):
    """A pill along y, `long` between its round ends."""
    ring = lambda q, y: [(math.cos(math.tau * (i + .5) / sides) * q, y, math.sin(math.tau * (i + .5) / sides) * q * squash) for i in range(sides)]
    h = long / 2
    return loft([ring(r * .45, -h - r * .9), ring(r * .85, -h - r * .5), ring(r, -h), ring(r, h), ring(r * .85, h + r * .5), ring(r * .45, h + r * .9)])


def helmet(m, put, wide=1.0):
    ring = lambda r, y, zc=0.0, dz=1.0: [(math.sin(math.tau * (i + .5) / 8) * r * wide, y, zc + math.cos(math.tau * (i + .5) / 8) * r * dz) for i in range(8)]
    m.add(loft([ring(.105, -.13), ring(.15, -.07), ring(.168, .03, -.005, 1.1), ring(.14, .12, -.02, 1.1), ring(.06, .17, -.03, 1.2)]), SHELL, put=put, bevel=.008)
    m.add(box(.07, .05, .33), GREEN, put=put @ at(0, .16, -.03, rx=8), bevel=.01)                         # stripe
    m.add(loft([[(-.15, -.06, .10), (.15, -.06, .10), (.155, .055, .10), (-.155, .055, .10)], [(-.10, -.05, .205), (.10, -.05, .205), (.105, .04, .20), (-.105, .04, .20)]]), DARK, put=put)
    m.add(loft([[(-.142, -.036, .14), (.142, -.036, .14), (.145, .036, .14), (-.145, .036, .14)], [(-.092, -.03, .22), (.092, -.03, .22), (.096, .03, .216), (-.096, .03, .216)]]), LIME, LAMP, put=put)
    m.add(box(.14, .07, .09, top=1.3), PLATE, put=put @ at(0, -.105, .12), bevel=.012)                    # jaw
    for s in (-1, 1):
        m.add(slab(ngon(8, .05), -.02, .02), PINK, put=put @ at(s * .162 * wide, 0, -.01, ry=90), bevel=.006)  # ear


def trooper():
    m = Model("trooper")
    for i, (s, z) in enumerate(((-1, .06), (1, -.05))):
        m.part(f"leg{i}", (s * .09, .46, 0))
        m.add(limb((s * .085, .46, 0), (s * .15, .25, z + .03), .085, .068), STEEL)
        m.add(limb((s * .15, .27, z + .02), (s * .165, .05, z), .066, .08), SHELL, bevel=.006)
        m.add(box(.12, .1, .07, top=.7), GREEN, put=at(s * .152, .265, z + .085, rx=-12), bevel=.012)     # knee
        m.add(box(.15, .075, .25, top=.8), DARK, put=at(s * .17, .037, z + .035, ry=s * 10), bevel=.012)
    m.part("body", (0, .46, 0))
    m.add(loft([[(-.13, .42, -.09), (.13, .42, -.09), (.13, .42, .09), (-.13, .42, .09)], [(-.15, .52, -.1), (.15, .52, -.1), (.15, .52, .1), (-.15, .52, .1)], [(-.235, .72, -.12), (.235, .72, -.12), (.21, .7, .15), (-.21, .7, .15)], [(-.16, .8, -.1), (.16, .8, -.1), (.13, .79, .08), (-.13, .79, .08)]]), SHELL, bevel=.012)
    for x in (-.085, .085):                                                                               # the doses on its back
        m.add(capsule(.07, .2), GREEN, put=at(x, .68, -.19), bevel=.0)
        m.add(slab(ngon(8, .05), 0, .03), LIME, LAMP, put=at(x, .835, -.19, rx=-90))
    for s in (-1, 1):
        dome = [[(math.cos(math.tau * i / 8) * r, y, math.sin(math.tau * i / 8) * r * 1.15) for i in range(8)] for r, y in ((.12, -.05), (.14, .0), (.105, .075), (.04, .11))]
        m.add(loft(dome), SHELL, put=at(s * .285, .735, 0, rz=-s * 24), bevel=.008)
        m.add(slab(ngon(8, .145), -.012, .012), GREEN, put=at(s * .3, .695, 0, rz=-s * 24) @ at(rx=90), bevel=.004)
    m.part("arm", (.29, .7, .02))                                                                         # the shock baton
    m.add(limb((.29, .7, .02), (.43, .56, .1), .062, .055), STEEL)
    m.add(limb((.43, .56, .1), (.46, .76, .22), .062, .054), SHELL, bevel=.006)
    m.add(box(.085, .085, .085), DARK, put=at(.465, .8, .235), bevel=.02)
    m.add(limb((.462, .74, .21), (.52, 1.12, .33), .021, .021), DARK)
    m.add(limb((.485, .9, .26), (.522, 1.13, .335), .036, .036), PINK, LAMP)
    m.part("head", (0, .84, 0))
    helmet(m, at(0, .935, .01))
    # the shield, held up to whoever looks down on it: broad at the top, narrow at the foot
    m.part("shield", (-.2, .6, .12))
    m.add(limb((-.28, .7, .02), (-.3, .52, .16), .062, .055), STEEL)
    put = at(-.06, .42, .3, rx=-30)
    cut = [(-.43, .31), (.43, .31), (.23, -.36), (-.23, -.36)]
    m.add(loft([[(x, y, z) for x, y in grown(cut, g)] for g, z in ((-.03, -.05), (.05, -.02), (.05, .008), (.025, .022))]), SHELL, put=put, bevel=.012)
    light(m, cut, put @ at(0, 0, .02), wide=.05)
    m.add(box(.46, .07, .035), GLASS, put=put @ at(0, .165, .056), bevel=.008)                            # view slit
    m.add(box(.4, .02, .02), LIME, LAMP, put=put @ at(0, .165, .075))
    m.add(capsule(.05, .1), GREEN, put=put @ at(0, -.07, .05, rz=-40), bevel=.0)                           # a dose, Solace's badge
    m.add(hoop(12, .115, .14, .035, .06), SHELL, put=put @ at(0, -.07, 0))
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
    for i, s in enumerate((-1, 1)):
        put = at(s * d, r, 0)
        m.part(f"wheel{i}", (s * d, r, 0))
        m.add(hoop(22, .235, r, -.085, .085, .03), RUBBER, put=put, bevel=.0)
        m.add(hoop(22, .2, .245, -.07, .075), SHELL, put=put)
        for k in range(11):                                                                               # tread blocks
            m.add(box(.08, .034, .17), STEEL, put=put @ at(rz=k * 360 / 11) @ at(0, r, 0), bevel=.006)
        for k in range(3):                                                                                # blades: they show the spin
            m.add(slab([(-.03, .05), (.03, .05), (.075, .21), (-.0, .21)], -.012, .012), GREEN if k else PINK, put=put @ at(rz=k * 120), bevel=.004)
        m.add(slab(ngon(8, .06), -.05, .06), PLATE, put=put, bevel=.012)
    m.part("body")
    path = belt(.305, d)                                                                                  # the lit belt: round one wheel, across, round the other
    front = at(0, r, .088)
    glow(m, path, front)
    tube(m, path, .058, -.012, .012, DARK, PAINT, front)
    tube(m, path, .044, .0, .026, PALE, SIGN, front)
    bright(m, path, None, .018, .036, front)
    # fairing: one white drop, nose to the right
    side = [(-.66, .8), (-.4, .7), (-.16, .62), (.08, .74), (.26, .8), (.52, .68), (.7, .5), (.5, .46), (.24, .5), (.1, .38), (-.12, .36), (-.24, .5), (-.48, .62)]
    m.add(slab(side, -.1, .06), SHELL, bevel=.02)
    m.add(slab([(-.64, .815), (-.4, .72), (-.36, .67), (-.6, .76)], .05, .08), GREEN)
    m.add(slab([(.1, .72), (.27, .785), (.52, .665), (.42, .615), (.24, .66)], .05, .085), GREEN, bevel=.006)
    m.add(slab([(.3, .8), (.4, .95), (.46, .92), (.52, .69)], -.07, .04), GLASS, edge=GREEN, bevel=.006)     # screen
    m.add(slab([(.54, .66), (.7, .505), (.58, .5), (.47, .61)], -.09, .09), LIME, LAMP)                     # head light
    m.add(box(.07, .055, .16), PINK, LAMP, put=at(-.655, .83, -.02))
    m.add(limb((.4, .62, -.02), (d, r + .02, -.05), .035, .03), PLATE)
    m.add(limb((-.4, .62, -.02), (-d, r + .02, -.05), .035, .03), PLATE)
    m.add(capsule(.075, .16), GREEN, put=at(0, .43, -.02, rz=90))
    # the rider, flat on the tank
    m.part("rider", (-.2, .72, 0))
    m.add(limb((-.2, .74, .0), (.02, .62, .05), .085, .07), STEEL)
    m.add(limb((.02, .62, .05), (-.13, .46, .05), .068, .05), SHELL, bevel=.006)
    m.add(box(.17, .06, .09), DARK, put=at(-.12, .43, .05), bevel=.012)
    body = lambda x, y, w, t: [(x - t * .55, y + t * .8, -w), (x + t * .55, y - t * .8, -w), (x + t * .55, y - t * .8, w), (x - t * .55, y + t * .8, w)]
    m.add(loft([body(-.25, .77, .095, .085), body(-.08, .88, .13, .1), body(.1, .97, .15, .1), body(.17, 1.0, .08, .07)]), SHELL, bevel=.012)
    m.add(loft([body(-.22, .9, .05, .03), body(-.08, .99, .07, .055), body(.06, 1.07, .045, .03)]), GREEN, bevel=.01)
    for z in (-.15, .14):
        m.add(limb((.1, .95, z), (.24, .78, z * 1.1), .055, .048), STEEL)
        m.add(limb((.24, .78, z * 1.1), (.4, .8, z * .9), .05, .04), SHELL)
    m.add(box(.075, .075, .4), DARK, put=at(.41, .8, 0), bevel=.012)
    helmet(m, at(.27, 1.07, 0, ry=52, rx=6, s=.86))
    return m


def truck():
    m = Model("truck")
    for i, (s, z) in enumerate(((-1, .2), (1, .2), (-1, -.52), (1, -.52))):
        m.part(f"wheel{i}", (s * .475, .2, z))
        put = at(s * .475, .2, z, ry=90)
        m.add(slab(ngon(12, .205, .2), -.095, .095), RUBBER, put=put, bevel=.022, edge=STEEL)
        m.add(slab(ngon(6, .1), -.105, .105), GREEN, put=put, bevel=.012)
        for k in range(6):
            m.add(box(.07, .03, .19), STEEL, put=put @ at(rz=k * 60) @ at(0, .2, 0), bevel=.006)
    m.part("body")
    x = .44
    hull = lambda w, z, lo, hi: [(-w, lo, z), (w, lo, z), (w * .9, hi, z), (-w * .9, hi, z)]
    m.add(loft([hull(x * .9, -.9, .22, .72), hull(x, -.8, .16, .88), hull(x, -.12, .14, .9), hull(x, .08, .13, .76)]), SHELL, bevel=.03)
    # cab: a visor of green glass, a light bar
    m.add(loft([[(-.38, .78, .06), (.38, .78, .06), (.38, .78, -.3), (-.38, .78, -.3)], [(-.33, .96, -.07), (.33, .96, -.07), (.33, .96, -.3), (-.33, .96, -.3)]]), GLASS, bevel=.012, edge=GREEN)
    m.add(loft([[(-.31, .81, .06), (.31, .81, .06), (.31, .81, 0), (-.31, .81, 0)], [(-.29, .885, .02), (.29, .885, .02), (.29, .885, -.04), (-.29, .885, -.04)]]), LIME, LAMP)
    m.add(box(.8, .06, .26), SHELL, put=at(0, .975, -.19), bevel=.02)
    for i, s in enumerate((-1, 1)):
        m.add(box(.26, .08, .11, top=.8), PINK if i else LIME, LAMP, put=at(s * .2, 1.035, -.16), extra=.25 + .5 * i)   # twin beacons
        m.add(loft([[(s * .42, .36, .44), (s * .56, .36, .4), (s * .56, .36, .0), (s * .42, .36, -.02)], [(s * .42, .47, .34), (s * .55, .45, .32), (s * .55, .45, .06), (s * .42, .47, .04)]]), SHELL, bevel=.012)
        m.add(box(.13, .08, .42, top=.85), SHELL, put=at(s * .485, .43, -.52), bevel=.014)
        m.add(box(.02, .06, .6), GREEN, put=at(s * .447, .62, -.42), bevel=.004)
        # the tanks it collects into: leaf-green glass, bubbles of light
        m.add(capsule(.15, .3), GREEN, put=at(s * .19, .97, -.58, rx=90), bevel=.0)
        for k in range(3):
            m.add(slab(ngon(6, (.045, .03, .038)[k]), 0, .014), LIME, LAMP, put=at(s * (.17 + .04 * (k % 2)), 1.118, -.44 - .12 * k, rx=-90))
        for z in (-.46, -.72):
            m.add(hoop(10, .15, .172, -.02, .02), SHELL, put=at(s * .19, .97, z))
    # the ram: a square it drives into walls
    m.part("ram", (0, .3, .1))
    slope = lambda t: (.1 + .7 * t, .62 - .57 * t)
    y0, z0 = slope(0)
    y1, z1 = slope(1)
    m.add(loft([[(-.5, .06, .16), (.5, .06, .16), (.5, .06, .58), (-.5, .06, .58)], [(-.5, .16, .1), (.5, .16, .1), (.5, y0 + .03, z0 - .02), (-.5, y0 + .03, z0 - .02)], [(-.42, y1, -.06), (.42, y1, -.06), (.42, y1, z1), (-.42, y1, z1)]]), STEEL, bevel=.018)
    tilt = -math.degrees(math.atan2(z0 - z1, y1 - y0))
    face = at(0, (y0 + y1) / 2 + .02, (z0 + z1) / 2 + .012, rx=tilt)
    m.add(slab([(-.46, -.42), (.46, -.42), (.46, .3), (.36, .43), (-.36, .43), (-.46, .3)], 0, .05), SHELL, put=face, bevel=.022)
    q = .32
    light(m, [(-q, -q * .95), (q, -q * .95), (q, q * .95), (-q, q * .95)], face @ at(0, 0, .05), wide=.056)
    for a in (45, -45):                                                                                    # its bracing
        m.add(box(.055, .66, .025), SHELL, put=face @ at(0, 0, .078, rz=a), bevel=.006)
    m.add(slab(ngon(8, .11), 0, .05, .75), GREEN, put=face @ at(0, 0, .08), bevel=.012)
    for i in range(6):                                                                                     # the teeth
        t = -.4 + i * .16
        m.add(loft([[(t - .07, .03, .55), (t + .07, .03, .55), (t + .07, .16, .55), (t - .07, .16, .55)], [(t - .02, .03, .72), (t + .02, .03, .72), (t + .02, .06, .72), (t - .02, .06, .72)]]), PLATE if i % 2 else GREEN, bevel=.008)
    return m


def leg(m, i, root, knee, foot, w=.06):
    m.part(f"leg{i}", root)
    m.add(limb(root, knee, w * .9, w), STEEL)
    m.add(limb(knee, foot, w * 1.3, w * .5), SHELL, bevel=.008)
    m.add(slab(ngon(8, w * 1.4), -w * 1.1, w * 1.1), GREEN, put=Matrix.Translation(Vector(knee)), bevel=.012)
    f = Vector(foot)
    m.add(slab(ngon(6, w * 1.3), 0, .045, .7), DARK, put=at(f.x, 0, f.z, rx=-90), bevel=.008)


def scout():
    m = Model("scout")
    up = at(0, .5, .05, rx=-58)                                                                            # its deck is turned up to the camera
    tip = ngon(3, .52)
    for i, (x, y) in enumerate(tip):
        leg(m, i, tuple(up @ Vector((x * .7, y * .7, -.1))), tuple(up @ Vector((x * 1.16, y * 1.16, .03))), (x * 1.5, .02, .05 - y * 1.05), .052)
    m.part("body", (0, .5, .05))
    cut = lambda r, c: sum(([tuple(Vector(p).lerp(Vector(tip[i - 1]), c) * r), tuple(Vector(p).lerp(Vector(tip[(i + 1) % 3]), c) * r)] for i, p in enumerate(tip)), [])
    ring = lambda r, z, c=.09: [(x, y, z) for x, y in cut(r, c)]
    m.add(loft([ring(.5, -.17), ring(.86, -.1), ring(1.08, -.03), ring(1.06, .02), ring(.9, .045)]), SHELL, put=up, bevel=.014)
    light(m, [(x * .9, y * .9) for x, y in tip], up @ at(0, 0, .045), wide=.056)
    for q in (-1, 1):                                                                                      # the chin: two floodlights
        m.add(slab(ngon(8, .066), -.05, .05, .85), SHELL, put=up @ at(q * .12, -.34, -.06, rx=58) @ at(0, -.02, .1), bevel=.01)
        m.add(slab(ngon(8, .048), 0, .012), LIME, LAMP, put=up @ at(q * .12, -.34, -.06, rx=58) @ at(0, -.02, .15))
    # its eye, a bubble of green glass
    c = up @ Vector((0, -.03, .05))
    m.part("eye", tuple(c))
    put = Matrix.Translation(c) @ at(rx=-58)
    ring = lambda r, z: [(x, y, z) for x, y in ngon(12, r)]
    m.add(loft([ring(.17, -.02), ring(.17, .03), ring(.14, .05)]), SHELL, put=put, bevel=.01)
    m.add(loft([ring(.13, .03), ring(.125, .08), ring(.085, .13), ring(.03, .15)]), GREEN, put=put, edge=GREEN)
    m.add(loft([ring(.075, .1), ring(.06, .16), ring(.025, .17)]), LIME, LAMP, put=put)
    m.add(slab(ngon(8, .03), .15, .185), DARK, put=put)
    m.part("aerial", (.1, .66, -.2))
    m.add(limb((.1, .66, -.2), (.2, 1.16, -.3), .018, .011), DARK)
    m.add(box(.055, .055, .055), PINK, LAMP, put=at(.2, 1.17, -.3), extra=.25)
    return m


def commander():
    m = Model("commander")
    up = at(0, .5, .02, rx=-66)
    R, r = .64, .64 * .477
    star = [(math.sin(math.pi * i / 5) * (R if i % 2 == 0 else r), math.cos(math.pi * i / 5) * (R if i % 2 == 0 else r)) for i in range(10)]
    for i in range(0, 10, 2):
        x, y = star[i]
        leg(m, i // 2, tuple(up @ Vector((x * .8, y * .8, -.04))), tuple(up @ Vector((x * 1.07, y * 1.07, 0))), (x * 1.22, .02, .02 - y * 1.05), .05)
    m.part("body", (0, .5, .02))
    # the star itself: five ridged arms, each side its own facet, like a badge
    bm = bmesh.new()
    top = bm.verts.new((0, 0, .15))
    rim = [bm.verts.new((x, y, .03)) for x, y in grown(star, .02)]
    low = [bm.verts.new((x * .97, y * .97, -.05)) for x, y in star]
    keel = bm.verts.new((0, 0, -.2))
    for i in range(10):
        j = (i + 1) % 10
        bm.faces.new((top, rim[j], rim[i]))
        bm.faces.new((rim[i], rim[j], low[j], low[i]))
        bm.faces.new((keel, low[i], low[j]))
    m.add(bm, SHELL, put=up, bevel=.01)
    light(m, [(x * .92, y * .92) for x, y in star], up @ at(0, 0, .065), wide=.05)
    ring = lambda q, z: [(x, y, z) for x, y in ngon(10, q)]
    m.add(loft([ring(.2, .06), ring(.22, .16), ring(.19, .23)]), SHELL, put=up, bevel=.014)
    m.add(hoop(10, .16, .21, .22, .255), GREEN, put=up)
    # the officer
    m.part("officer", (0, .72, .05))
    lay = lambda y, w, t, z=0: [(-w, y, z - t), (w, y, z - t), (w * .85, y, z + t), (-w * .85, y, z + t)]
    m.add(loft([lay(.7, .11, .08), lay(.86, .15, .09), lay(.97, .175, .085), lay(1.02, .09, .06)]), SHELL, bevel=.012)
    m.add(loft([[(-.03, .74, .1), (.03, .74, .1), (.075, 1.0, .085), (-.075, 1.0, .085)], [(-.02, .74, .115), (.02, .74, .115), (.05, .99, .1), (-.05, .99, .1)]]), DARK)
    m.add(loft([[(-.012, .76, .11), (.012, .76, .11), (.022, .98, .1), (-.022, .98, .1)], [(-.01, .76, .125), (.01, .76, .125), (.018, .97, .115), (-.018, .97, .115)]]), PINK)   # tie
    for s in (-1, 1):
        m.add(box(.14, .04, .16), GREEN, put=at(s * .175, .995, 0, rz=-s * 14), bevel=.008)                  # epaulettes
        m.add(box(.12, .03, .05), LIME, LAMP, put=at(s * .18, 1.015, .055, rz=-s * 14))
    m.add(limb((-.175, .96, 0), (-.22, .82, .1), .046, .042), SHELL)
    m.add(limb((-.22, .82, .1), (-.12, .79, .2), .042, .036), STEEL)
    face = lambda y, q, dz=0: [(math.sin(math.tau * (i + .5) / 8) * q, y, dz + math.cos(math.tau * (i + .5) / 8) * q) for i in range(8)]
    m.add(loft([face(1.02, .07), face(1.07, .1), face(1.15, .105), face(1.18, .1)]), STEEL)
    m.add(box(.18, .045, .05), LIME, LAMP, put=at(0, 1.105, .09))
    m.add(loft([face(1.16, .118), face(1.2, .125), face(1.27, .195, -.015), face(1.3, .165, -.03)]), SHELL, bevel=.01)
    m.add(loft([face(1.165, .124), face(1.205, .13)]), GREEN)
    m.add(box(.2, .022, .12, top=.8), DARK, put=at(0, 1.175, .15, rx=16), bevel=.006)                         # peak
    m.add(slab(ngon(5, .035), 0, .02), PINK, LAMP, put=at(0, 1.235, .165, rx=-14))
    m.part("arm", (.175, .96, 0))                                                                            # the arm that gives the orders
    m.add(limb((.175, .96, 0), (.27, .84, .06), .046, .042), SHELL)
    m.add(limb((.27, .84, .06), (.34, .97, .14), .042, .034), STEEL)
    m.add(box(.05, .09, .05), SHELL, put=at(.352, 1.01, .16), bevel=.012)
    for i, s in enumerate((-1, 1)):                                                                          # everybody hears it
        m.part("body", (0, .5, .02))
        m.add(limb((s * .2, .62, -.12), (s * .3, 1.18, -.2), .024, .02), STEEL)
        m.part(f"horn{i}", (s * .31, 1.2, -.18))
        ring8 = lambda q, z: [(x, y, z) for x, y in ngon(8, q)]
        put = at(s * .31, 1.2, -.18, ry=s * 24, rx=-24)
        m.add(loft([ring8(.035, -.08), ring8(.045, 0), ring8(.11, .1)]), SHELL, put=put, bevel=.006)
        m.add(slab(ngon(8, .07), 0, .012), LIME, LAMP, put=put @ at(0, 0, .095))
    return m


# --------------------------------------------------------------------------------------------------- export

def mesh_of(m, part):
    me = bpy.data.meshes.new(part)
    flip = lambda v: (v.x, -v.z, v.y)
    tris = [t for t in m.tris if t[1] == part]
    verts, faces = [], []
    for t, _, _, _ in tris:
        faces.append(tuple(range(len(verts), len(verts) + 3)))
        verts += [flip(v[0] - m.pivots[part]) for v in t]
    me.from_pydata(verts, [], faces)
    col = me.color_attributes.new("Col", 'FLOAT_COLOR', 'CORNER')
    uv, uv2 = me.uv_layers.new(name="UVMap"), me.uv_layers.new(name="UV2")
    i = 0
    for t, _, c, code in tris:
        for v, w, extra in t:
            col.data[i].color = (*c, code)
            uv.data[i].uv = (w.x, 1.0 - w.y)      # the exporter turns v over
            uv2.data[i].uv = (w.z, 1.0 - (spill(m, v) if code == PAINT else extra or 0.0))
            i += 1
    me.color_attributes.active_color = col
    ob = bpy.data.objects.new(part, me)
    ob.location = flip(m.pivots[part])
    bpy.context.scene.collection.objects.link(ob)
    ob.select_set(True)


def export(m):
    for part in m.pivots:
        mesh_of(m, part)
    path = os.path.join(OUT, m.name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True, export_vertex_color="ACTIVE", export_active_vertex_color_when_no_material=True, export_materials="NONE")
    print("BUILT", m.name, len(m.tris), "triangles", len(m.pivots), "parts", os.path.getsize(path), "bytes")
    clear()


def clear():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for me in list(bpy.data.meshes):
        bpy.data.meshes.remove(me)


clear()
os.makedirs(OUT, exist_ok=True)
for build in (trooper, bike, scout, truck, commander):
    export(build())
