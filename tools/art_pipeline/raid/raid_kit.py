"""What the raid's models are built with: bevelled low-poly armour, the light a unit's symbol is, baked shade, and the export.

Axes while building: x right, y up, z to the front of the thing. Vertex data for shaders/raid_board/raid_body.gdshader:
COLOR = paint (sRGB numbers) with the baked shade in it, its alpha what the part is (RaidBoardParts: 1 paint, 0 lamp, .5 / .75 the
symbol's face and bright line); UV and UV2.x = the smooth way out, for the ink shell; UV2.y = on paint how much of the symbol's light
falls there; CUSTOM0.xyz = how far the point is from each side of its triangle that is a hard edge (FAR when it is not), .w = 1.
"""
import math
import os
import random

import bpy  # first: it brings bmesh and mathutils
import bmesh
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

PAINT, LAMP, SIGN_DIM, SIGN_CORE = 1.0, 0.0, 0.5, 0.75
FAR = 9.0
SPILL = 0.075
RAYS = 20
SHADE_FAR = 0.35

SHELL = (0.80, 0.77, 0.69)
SHELL_2 = (0.66, 0.64, 0.58)
IRON = (0.33, 0.34, 0.36)
DARK = (0.17, 0.18, 0.20)
RUBBER = (0.11, 0.11, 0.12)
GREEN = (0.35, 1.0, 0.25)
PINK = (1.0, 0.27, 0.75)
GLASS = (0.13, 0.17, 0.21)
WHITE = (1.0, 1.0, 1.0)


def at(x=0, y=0, z=0, rx=0, ry=0, rz=0, s=1):
    return Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(ry), 4, 'Y') @ Matrix.Rotation(math.radians(rx), 4, 'X') @ Matrix.Rotation(math.radians(rz), 4, 'Z') @ Matrix.Diagonal((s, s, s, 1))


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
    return loft([[(x, y, z0) for x, y in poly], [(x * shrink, y * shrink, z1) for x, y in poly]])


def box(sx, sy, sz, top=1.0, deep=None):
    """A box; its top end `top` times as wide and `deep` times as deep."""
    x, y, z = sx / 2, sy / 2, sz / 2
    d = top if deep is None else deep
    return loft([[(-x, -y, -z), (x, -y, -z), (x, -y, z), (-x, -y, z)], [(-x * top, y, -z * d), (x * top, y, -z * d), (x * top, y, z * d), (-x * top, y, z * d)]])


def cut(w, d, y, z=0.0, c=0.3, front=None):
    """A ring at height `y`: a rectangle `w` by `d` round `z` with its corners cut by `c` (share of its half depth); `front` = how wide its front is (share)."""
    x, q = w / 2, d / 2
    k = min(x, q) * c
    f = 1.0 if front is None else front
    return [(-x + k, y, z - q), (x - k, y, z - q), (x, y, z - q + k), (x * f, y, z + q - k), ((x - k) * f, y, z + q), (-(x - k) * f, y, z + q), (-x * f, y, z + q - k), (-x, y, z - q + k)]


def limb(a, b, ra, rb, sides=6, flat=1.0):
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    u = d.cross(Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))).normalized()
    v = d.cross(u)
    ring = lambda c, r: [tuple(c + u * math.cos(math.tau * (i + 0.5) / sides) * r + v * math.sin(math.tau * (i + 0.5) / sides) * r * flat) for i in range(sides)]
    return loft([ring(a, ra), ring(b, rb)])


def plated(a, b, wa, wb, deep, toe=0.5):
    """An armoured limb from `a` to `b`: a cut box whose front face is narrower."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    side = Vector((1, 0, 0)) if abs(d.x) < 0.8 else Vector((0, 0, 1))
    f = side.cross(d).normalized()
    side = d.cross(f).normalized()
    rings = []
    for c, w, q in ((a, wa * 0.8, deep * 0.8), (a.lerp(b, 0.12), wa, deep), (a.lerp(b, 0.86), wb, deep * 0.85), (b, wb * 0.8, deep * 0.65)):
        rings.append([tuple(c + side * x * w / 2 + f * y * q / 2) for x, y in ((-1, -.6), (-.6, -1), (.6, -1), (1, -.6), (1, .6), (.6, 1), (-.6, 1), (-1, .6))])
    return loft(rings)


def ngon(n, r, turn=0.0):
    return [(math.sin(math.tau * i / n + turn) * r, math.cos(math.tau * i / n + turn) * r) for i in range(n)]


def hoop(n, r_in, r_out, z0, z1, chamfer=0.0):
    """A ring with a boxy section, its outer corners cut."""
    bm = bmesh.new()
    sec = [(r_in, z0), (r_out - chamfer, z0), (r_out, z0 + chamfer), (r_out, z1 - chamfer), (r_out - chamfer, z1), (r_in, z1)]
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


def lump(seed, detail=2, rough=0.35, flat=1.0):
    """A faceted lump about 1 in radius: foam, stone."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=detail, radius=1.0)
    for v in bm.verts:
        n = v.co.normalized()
        k = 1.0 + rough * noise.noise(n * 1.4 + Vector((seed * 7.1, 0, 0))) + rough * 0.5 * noise.noise(n * 3.1 + Vector((0, seed * 3.3, 0)))
        v.co = Vector((n.x * k, n.y * k * flat, n.z * k))
    return bm


class Model:
    def __init__(self, name, ground=True):
        self.name, self.tris, self.rng, self.ground = name, [], random.Random(name), ground
        self.on, self.pivots = 'body', {'body': Vector()}
        self.lamps = []

    def part(self, name, pivot=(0, 0, 0)):
        """What is added from here on belongs to the part `name`, which turns about `pivot`."""
        self.on = name
        self.pivots[name] = Vector(pivot)

    def add(self, bm, color, code=PAINT, put=None, bevel=0.0, grit=0.05, ink=0.5, shape=None, facing=None):
        """Adds bmesh `bm`: hard edges bevelled (worn, lighter) and inked, its triangles of slightly different tone. `shape` = f(Vector) -> Vector bends it.
        `facing` = the way out of what is open, a sheet."""
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if facing is not None and sum((f.normal * f.calc_area() for f in bm.faces), Vector()).dot(Vector(facing)) < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bm.normal_update()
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
        if shape is not None:
            for v in bm.verts:
                v.co = shape(v.co)
        bm.normal_update()
        way = {v: sum((f.normal for f in v.link_faces), Vector()).normalized() for v in bm.verts}
        lined = set()
        for e in bm.edges:
            fs = list(e.link_faces)
            if len(fs) < 2:
                lined.add(e)
                continue
            if fs[0].normal.angle(fs[1].normal, 0) < (ink if not bevel else 0.3):
                continue
            w = [f in worn for f in fs]
            if w[0] == w[1]:
                if not w[0]:
                    lined.add(e)
            else:  # the line runs along the lower side of the worn edge
                plain, edge = (fs[1], fs[0]) if w[0] else (fs[0], fs[1])
                if plain.normal.y <= edge.normal.y:
                    lined.add(e)
        for f in list(bm.faces):
            base = tuple(min(1.0, c * (1.13 if min(color) > 0.5 else 1.5)) for c in color) if f in worn and code == PAINT else color
            ls = list(f.loops)
            border = {frozenset((l.vert, l.link_loop_next.vert)) for l in ls if l.edge in lined}
            for t in tri(ls):
                k = 1.0 if code != PAINT else 1.0 + self.rng.uniform(-grit, grit)
                p = [v.co for v in t]
                far = []
                for i in range(3):
                    a, b = t[(i + 1) % 3], t[(i + 2) % 3]
                    if frozenset((a, b)) in border:
                        d = (b.co - a.co)
                        far.append(((p[i] - a.co) - d * ((p[i] - a.co).dot(d) / max(d.length_squared, 1e-12))).length)
                    else:
                        far.append(None)
                self.tris.append(([(v.co.copy(), way[v], tuple(FAR if h is None else (h if i == j else 0.0) for j, h in enumerate(far))) for i, v in enumerate(t)], self.on, tuple(min(1.0, c * k) for c in base), code, f.normal.copy()))
        bm.free()

    def panel(self, poly, put, rim=0.012, sink=0.012, code_put=True):
        """The symbol as a light built into the armour: a dark frame, its glowing face and a bright line inside the frame."""
        self.add(slab(grown(poly, rim), -0.02, sink), DARK, put=put)
        self.add(slab(poly, -0.01, sink + 0.004), WHITE, SIGN_DIM, put)
        a, b = grown(poly, -rim * 0.9), grown(poly, -rim * 1.9)
        for i in range(len(poly)):
            j = (i + 1) % len(poly)
            bm = bmesh.new()
            bm.faces.new([bm.verts.new((*c, sink + 0.008)) for c in (a[i], a[j], b[j], b[i])])
            self.add(bm, WHITE, SIGN_CORE, put)
        for p, q in zip(poly, poly[1:] + poly[:1]):
            self.lamps += [put @ Vector((*Vector(p).lerp(Vector(q), t / 5), 0.01)) for t in range(5)]


def tri(ls):
    vs = [l.vert for l in ls]
    if len(vs) == 3:
        return [vs]
    if len(vs) == 4:
        return [[vs[0], vs[1], vs[2]], [vs[0], vs[2], vs[3]]]
    from mathutils.geometry import tessellate_polygon
    return [[vs[i] for i in t] for t in tessellate_polygon([[v.co for v in vs]])]


def shade(m):
    """How open to the sky each corner of the model is (0 to 1): the shade that is baked into its paint."""
    verts, faces = [], []
    for t in m.tris:
        faces.append((len(verts), len(verts) + 1, len(verts) + 2))
        verts += [v[0] for v in t[0]]
    if m.ground:
        b = len(verts)
        verts += [Vector(p) for p in ((-9, 0, -9), (9, 0, -9), (9, 0, 9), (-9, 0, 9))]
        faces += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
    tree = BVHTree.FromPolygons(verts, faces, epsilon=0.0)
    rays = []
    for i in range(RAYS * 2):  # an even spread over a ball
        z = 1 - (2 * i + 1) / (RAYS * 2)
        r, a = math.sqrt(1 - z * z), i * 2.39996
        rays.append(Vector((math.cos(a) * r, z, math.sin(a) * r)))
    out = []
    for t in m.tris:
        mid = (t[0][0][0] + t[0][1][0] + t[0][2][0]) / 3
        row = []
        for v in t[0]:
            p = v[0].lerp(mid, 0.2) + t[4] * 0.004
            free = total = 0.0
            for r in rays:
                w = r.dot(t[4])
                if w > 0.05:
                    total += w
                    hit = tree.ray_cast(p, r, SHADE_FAR)
                    free += w * (1.0 if hit[0] is None else hit[3] / SHADE_FAR * 0.6)
            row.append(free / max(total, 1e-6))
        out.append(row)
    return out


def mesh_of(m, part, shades):
    me = bpy.data.meshes.new(part)
    flip = lambda v: (v.x, -v.z, v.y)
    verts, faces, rows = [], [], []
    for t, s in zip(m.tris, shades):
        if t[1] != part:
            continue
        faces.append(tuple(range(len(verts), len(verts) + 3)))
        verts += [flip(v[0] - m.pivots[part]) for v in t[0]]
        for v, k in zip(t[0], s):
            lit = 1.0 if t[3] != PAINT else 0.38 + 0.62 * k
            red = max(0.0, 1.0 - min((v[0] - q).length for q in m.lamps) / SPILL) if m.lamps and t[3] == PAINT else 0.0
            rows.append(((*(c * lit for c in t[2]), t[3]), (v[1].x, v[1].y), (v[1].z, red), (v[2][0], v[2][1]), (v[2][2], 1.0)))
    me.from_pydata(verts, [], faces)
    col = me.color_attributes.new("Col", 'FLOAT_COLOR', 'CORNER')
    uvs = [me.uv_layers.new(name=n) for n in ("UVMap", "UV2", "UV3", "UV4")]
    for i, r in enumerate(rows):
        col.data[i].color = r[0]
        for uv, q in zip(uvs, r[1:]):
            uv.data[i].uv = (q[0], 1.0 - q[1])  # the exporter turns v over
    me.color_attributes.active_color = col
    ob = bpy.data.objects.new(part, me)
    ob.location = flip(m.pivots[part])
    bpy.context.scene.collection.objects.link(ob)
    ob.select_set(True)


def export(m, out):
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for me in list(bpy.data.meshes):
        bpy.data.meshes.remove(me)
    shades = shade(m)
    for part in m.pivots:
        if any(t[1] == part for t in m.tris):
            mesh_of(m, part, shades)
    path = os.path.join(out, m.name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True, export_vertex_color="ACTIVE", export_active_vertex_color_when_no_material=True, export_materials="NONE")
    print("BUILT", m.name, len(m.tris), "triangles", len(m.pivots), "parts", os.path.getsize(path), "bytes")
