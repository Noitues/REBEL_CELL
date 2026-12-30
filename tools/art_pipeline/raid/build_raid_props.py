"""What the raid puts into the streets, after docs/art_reference/raid/gemini_target/effects.jpg: a battered container, concrete barriers
with their paint worn off, a car, and the lumps that foam, rubble and dust are made of.

    python tools/art_pipeline/raid/build_raid_props.py assets/raid/props [name ...]      (python with bpy)

1 = the height of the container and of the roadblock, the length of the car, the radius of a lump. Vertex data as in raid_kit.py;
here alpha .25 (a sign) is the car's hazard lights.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from raid_kit import *  # noqa: E402,F403

STEEL = (0.50, 0.60, 0.68)
FRAME = (0.55, 0.52, 0.49)
CONCRETE = (0.62, 0.61, 0.58)
YELLOW = (0.80, 0.68, 0.16)
BLACK = (0.13, 0.13, 0.13)
RUST = (0.42, 0.25, 0.16)
SIGN = 0.25


def dented(v):
    """It has come down on its corner before: the roof is caved in, the near side buckled."""
    p = v.copy()
    d = math.exp(-(((v.x + .42) / .24) ** 2 + ((v.z - .22) / .42) ** 2)) * max(0.0, v.y - .1)
    p.y -= .30 * d
    p.z -= .10 * d * (1 if v.z > 0 else -.3)
    p.x += .05 * math.exp(-((v.x + .42) / .3) ** 2) * v.y
    b = math.exp(-(((v.x - .55) / .2) ** 2 + ((v.y - .55) / .3) ** 2)) * max(0.0, v.z)
    p.z -= .16 * b
    return p


def sheet(m, long, wide, waves, put, rows=6, deep=.035):
    """A corrugated steel wall `long` by `wide`."""
    prof = []
    for i in range(waves):
        x = -long / 2 + long * i / waves
        w = long / waves
        prof += [(x, 0), (x + w * .3, 0), (x + w * .5, deep), (x + w * .8, deep)]
    prof.append((long / 2, 0))
    bm = bmesh.new()
    vs = [[bm.verts.new((x, -wide / 2 + wide * r / rows, z)) for x, z in prof] for r in range(rows + 1)]
    for a, b in zip(vs, vs[1:]):
        for i in range(len(prof) - 1):
            bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
    m.add(bm, STEEL, put=put, shape=dented, ink=9, grit=.09, facing=(0, 0, 1))


def container():
    m = Model("container")
    L, W = 2.3, 1.0
    m.add(box(L - .08, .9, W - .1), BLACK, put=at(0, .49, 0), shape=lambda v: Vector((v.x, v.y - (.34 if v.y > .5 else 0), v.z * .9)))
    for s in (-1, 1):
        sheet(m, L - .12, .86, 15, at(0, .5, s * (W / 2 - .05), ry=0 if s > 0 else 180))
    sheet(m, L - .12, W - .1, 15, at(0, .945, 0, rx=-90), rows=8)
    sheet(m, W - .1, .86, 7, at(L / 2 - .05, .5, 0, ry=90))
    bar = lambda a, b: m.add(cutbar(a, b, .075), FRAME, bevel=.012, shape=dented)
    for s in (-1, 1):
        for y in (.04, .96):
            bar((-L / 2, y, s * W / 2), (L / 2, y, s * W / 2))
        for x in (-1, 1):
            bar((x * L / 2, 0, s * W / 2), (x * L / 2, 1, s * W / 2))
    for x in (-1, 1):
        for y in (.04, .96):
            bar((x * L / 2, y, -W / 2), (x * L / 2, y, W / 2))
        for s in (-1, 1):
            for y in (.05, .95):
                m.add(box(.13, .12, .13), IRON, put=at(x * L / 2, y, s * W / 2), bevel=.02, shape=dented)
    for s in (-1, 1):                                                                                       # doors, with their bars
        m.add(box(.05, .84, .42), STEEL, put=at(-L / 2 + .02, .5, s * .22), bevel=.016, shape=dented)
        for z in (.1, .32):
            m.add(limb((-L / 2 - .03, .1, s * z), (-L / 2 - .03, .9, s * z), .018, .018), FRAME, shape=dented)
            m.add(box(.05, .05, .12), IRON, put=at(-L / 2 - .04, .42, s * z), bevel=.01, shape=dented)
    m.add(loft([[(-.52, .80, .30), (-.34, .80, .20), (-.36, .80, .38)], [(-.47, .86, .42), (-.40, .9, .30), (-.33, .84, .44)]]), BLACK)     # where it is torn
    return m


def cutbar(a, b, w):
    """A square bar from `a` to `b`, in pieces, so it can bend."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    u = Vector((0, 1, 0)) if abs(d.y) < .5 else Vector((1, 0, 0))
    v = d.cross(u)
    q = w / 2
    return loft([[tuple(a.lerp(b, i / 8) + u * x * q + v * y * q) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for i in range(9)])


PROFILE = [(.30, 0), (.30, .16), (.15, .36), (.11, .92), (.08, 1.0)]


def barrier(m, long, put, stripes=True):
    """A concrete barrier `long` along x, chipped, with what is left of its hazard paint."""
    prof = [(z, y) for z, y in PROFILE] + [(-z, y) for z, y in reversed(PROFILE)]
    ring = lambda x: [(x, y, z) for z, y in prof]
    def chip(v):
        n = noise.noise(v * 5.0 + put.translation * 3)
        return v + Vector((0, -.09 * max(0, n - .15) if (put.inverted() @ v).y > .8 else 0, .02 * n))
    m.add(loft([ring(-long / 2 + long * i / 5) for i in range(6)]), CONCRETE, put=put, bevel=.02, shape=chip, grit=.08)
    if stripes:
        for s in (1, -1):
            face = put @ at(0, .655, s * .134, ry=0 if s > 0 else 180, rx=-4)
            n = 5
            for i in range(n):
                w = long * .94 / n
                x = -long * .47 + w * i
                poly = [(x, -.17), (x + w * .5, -.17), (x + w * .95, .17), (x + w * .45, .17)]
                m.add(slab(poly, 0, .012), YELLOW, put=face, grit=.12, ink=9)
                m.add(slab([(px + w * .5, py) for px, py in poly] if i < n - 1 else [(x + w * .5, -.17), (x + w * .9, -.17), (x + w * .97, .0), (x + w * .95, .17)], 0, .011), BLACK, put=face, grit=.12, ink=9)
    for x in (-.3, .3):
        m.add(limb((x * long, .97, 0), (x * long + .02, 1.03, .0), .012, .012, 4), IRON, put=put)


def roadblock():
    m = Model("roadblock")
    for x, z, r in ((-.92, .05, 4), (.04, -.04, -3), (.97, .07, 5)):
        barrier(m, .92, at(x, 0, z, ry=r))
    for x in (-1.25, 1.3):
        m.add(box(.09, .06, .09), DARK, put=at(x, 1.02, .05), bevel=.01)
        m.add(slab(ngon(8, .055), 0, .09, .8), (1.0, .69, 0.0), LAMP, put=at(x, 1.05, .05, rx=-90))
    for i, (x, z) in enumerate(((-.45, .42), (.52, .40), (-.62, .36), (.35, .46))):                            # stones at its foot
        m.add(lump(i + 3, 1, .5, .7), CONCRETE, put=at(x, .05, z, ry=i * 70, s=.09 - i * .012), grit=.12)
    return m


def broken():
    """What is left of a barrier: three lengths of it, torn off, with their steel."""
    out = []
    for n, long in enumerate((.62, .48, .36)):
        m = Model(f"broken{n}", ground=False)
        barrier(m, long, at(0, -.45, 0))
        for s in (1, -1):                                                                                 # rough where it tore
            m.add(lump(n * 2 + s + 4, 1, .5, .85), CONCRETE, put=at(s * long * .5, -.22, 0, s=.2), grit=.12)
            m.add(lump(n * 2 + s + 9, 1, .5, .85), CONCRETE, put=at(s * long * .5, .1, 0, s=.13), grit=.12)
            a = Vector((s * long * .5, .1 - .2 * (n % 2), .03))
            m.add(limb(a, a + Vector((s * .24, .1, .02)), .018, .016, 4), (.40, .27, .19))
            m.add(limb(a + Vector((s * .24, .1, .02)), a + Vector((s * .33, -.06, .1)), .016, .012, 4), (.40, .27, .19))
        out.append(m)
    return out


def dead():
    """A street walled up for good: rough blocks in courses, some knocked in, steel through them, a lit coping that is ours."""
    m = Model("dead")
    for row in range(4):
        y, n = 0, 5
        for i in range(n):
            k = row * 5 + i
            w = .43 + .05 * noise.noise(Vector((k * 1.7, 0, 0)))
            x = (i - 2) * .45 + (.11 if row % 2 else -.11)
            deep = .36 + .07 * noise.noise(Vector((0, k * 2.3, 0)))
            if row == 3 and i in (1, 4):
                continue
            tone = .82 + .22 * noise.noise(Vector((k * .9, 5, 0)))
            def chip(v, k=k):
                return v + Vector((.03, .03, .035)) * noise.noise(v * 6 + Vector((k * 3, 0, 0)))
            m.add(box(w, .235, deep, .97), tuple(c * tone for c in CONCRETE), put=at(x, .12 + row * .25, .03 * noise.noise(Vector((k, k, 0))), ry=4 * noise.noise(Vector((k * .7, 1, 1)))), bevel=.022, shape=chip, grit=.12)
    for x, h in ((-.62, 1.16), (-.3, 1.08), (.86, 1.14), (.98, 1.05)):
        m.add(limb((x, .8, .02), (x + .03, h, .05), .016, .014, 4), (.40, .27, .19))
    for s in (1, -1):                                                                                      # two steel beams across it
        m.add(cutbar((-1.14, .34, s * .24), (1.14, .42, s * .24), .085), IRON, bevel=.012)
    for i in range(6):
        x = -.92 + i * .3
        m.add(slab([(x, -.05), (x + .13, -.05), (x + .19, .05), (x + .06, .05)], 0, .012), YELLOW, put=at(0, .405, .285), grit=.12, ink=9)
    m.add(box(.5, .06, .1), (1, 1, 1), SIGN, put=at(.12, 1.07, .06), bevel=.01)
    for i, (x, z) in enumerate(((-.8, .42), (-.35, .46), (.5, .4), (.95, .44), (-.6, -.4), (.3, -.44))):
        m.add(lump(i + 5, 1, .5, .7), CONCRETE, put=at(x, .06, z, ry=i * 70, s=.13 - i * .012), grit=.12)
    return m


def gate():
    """A steel gate of ours: two posts of cut concrete with lamps, and a leaf of patched plate."""
    frame = Model("gate_frame")
    for s in (-1, 1):
        frame.add(box(.22, 1.16, .3, .82), CONCRETE, put=at(s * .84, .58, -.06), bevel=.03, grit=.1)
        frame.add(box(.26, .12, .34), DARK, put=at(s * .84, .1, -.06), bevel=.015)
        frame.add(slab(ngon(8, .07), 0, .12, .8), (.75, 1.0, .1), LAMP, put=at(s * .84, 1.16, -.06, rx=-90))
    leaf = Model("gate_leaf")
    leaf.add(box(.75, .9, .07), STEEL, put=at(0, .5, 0), bevel=.012, grit=.12)
    for x in (-.35, .35):
        leaf.add(box(.055, .94, .12), FRAME, put=at(x, .5, 0), bevel=.01)
    for y in (.08, .5, .93):
        leaf.add(box(.75, .055, .12), FRAME, put=at(0, y, 0), bevel=.01)
    leaf.add(cutbar((-.32, .1, .05), (.32, .48, .05), .045), FRAME, bevel=.008)
    leaf.add(box(.26, .2, .02), RUST, put=at(-.14, .3, .045, rz=6), bevel=.006, grit=.14)
    leaf.add(box(.6, .1, .03), (1, 1, 1), SIGN, put=at(0, .72, .05), bevel=.008)
    for s in (1, -1):
        for i in range(4):
            x = -.32 + i * .17
            leaf.add(slab([(x, -.05), (x + .08, -.05), (x + .13, .05), (x + .05, .05)], 0, .01), YELLOW, put=at(0, .58, s * .04, ry=0 if s > 0 else 180), grit=.12, ink=9)
    return [frame, leaf]


def slabs():
    """What a barrier breaks into: three pieces, their steel hanging out."""
    out = []
    for n in range(3):
        m = Model(f"slab{n}", ground=False)
        poly = [(math.cos(a) * r, math.sin(a) * r) for a, r in zip([.2, 1.3, 2.2, 3.4, 4.3, 5.5], [[.5, .42, .5, .46, .4, .52], [.3, .5, .34, .52, .3, .48], [.44, .3, .4, .3, .46, .3]][n])]
        m.add(slab(poly, -.13, .13, .86), CONCRETE, bevel=.03, grit=.1, shape=lambda v: v + Vector((0, 0, .06 * noise.noise(v * 4 + Vector((n, 0, 0))))))
        for i in range(2 if n < 2 else 0):
            a = Vector((.35 * (1 if i else -1), .1, 0))
            m.add(limb(a, a + Vector((.3 * (1 if i else -1), .1 + .1 * i, .05)), .014, .014, 4), (.40, .27, .19))
            m.add(limb(a + Vector((.3 * (1 if i else -1), .1 + .1 * i, .05)), a + Vector((.42 * (1 if i else -1), -.04, .16)), .014, .012, 4), (.40, .27, .19))
        out.append(m)
    return out


def car():
    m = Model("car")
    sec = lambda z, w, lo, belt, hi: [(-w * .92, lo, z), (-w, belt, z), (-w * .9, hi, z), (w * .9, hi, z), (w, belt, z), (w * .92, lo, z)]
    m.add(loft([sec(-.49, .17, .10, .17, .215), sec(-.44, .20, .07, .18, .245), sec(-.20, .21, .06, .185, .255), sec(.16, .21, .06, .185, .25), sec(.42, .195, .07, .165, .215), sec(.49, .165, .09, .15, .185)]), WHITE, bevel=.01)
    top = lambda z, w, y: [(-w, y, z), (w, y, z)]
    roof = [[(-.185, .245, -.33), (.185, .245, -.33), (.185, .245, .19), (-.185, .245, .19)], [(-.145, .365, -.21), (.145, .365, -.21), (.145, .365, .04), (-.145, .365, .04)]]
    m.add(loft(roof), WHITE, bevel=.01)
    m.add(loft([[(-.125, .262, .182), (.125, .262, .182), (.12, .262, .16), (-.12, .262, .16)], [(-.105, .352, .064), (.105, .352, .064), (.10, .352, .04), (-.10, .352, .04)]]), GLASS)
    m.add(loft([[(-.125, .262, -.326), (.125, .262, -.326), (.12, .262, -.30), (-.12, .262, -.30)], [(-.105, .352, -.232), (.105, .352, -.232), (.10, .352, -.2), (-.10, .352, -.2)]]), GLASS)
    for s in (-1, 1):
        for a, b, c, d in ((-.27, -.08, -.2, -.08), (-.06, .13, -.06, .035)):
            m.add(loft([[(s * .181, .262, a), (s * .181, .262, b), (s * .165, .262, b), (s * .165, .262, a)], [(s * .152, .35, c), (s * .152, .35, d), (s * .14, .35, d), (s * .14, .35, c)]]), GLASS)
        for z in (-.30, .30):
            m.add(slab(ngon(10, .078), -.03, .03), RUBBER, put=at(s * .19, .078, z, ry=90), bevel=.01)
            m.add(slab(ngon(8, .042), -.04, .04), IRON, put=at(s * .19, .078, z, ry=90), bevel=.006)
        m.add(box(.08, .035, .03), (1.0, .93, .72), LAMP, put=at(s * .12, .155, .485, rx=-10))
        m.add(box(.08, .035, .03), (1.0, .2, .14), LAMP, put=at(s * .125, .18, -.485))
        for z in (.46, -.47):
            m.add(box(.035, .03, .04), WHITE, 0.25, put=at(s * .182, .165, z))
    m.add(box(.13, .035, .03), DARK, put=at(0, .145, .488, rx=-10), bevel=.004)
    m.add(box(.36, .035, .04), IRON, put=at(0, .095, .485), bevel=.008)
    m.add(box(.36, .035, .04), IRON, put=at(0, .105, -.485), bevel=.008)
    return m


def traffic():
    """What stands about and jams: the car, and what makes a van, a taxi or a car with lit sills of it. Those parts are built 2, 4 and 6
    higher than they stand: raid_car.gdshader takes them down for the cars that have them and drops them for the others."""
    m = car()
    m.name = "traffic"
    sec = lambda z, w, lo, hi: [(-w, lo, z), (-w, hi - .03, z), (-w * .9, hi, z), (w * .9, hi, z), (w, hi - .03, z), (w, lo, z)]
    m.add(loft([sec(-.5, .205, 2.09, 2.50), sec(.12, .212, 2.09, 2.50), sec(.27, .205, 2.09, 2.27)]), WHITE, bevel=.012)
    m.add(loft([[(-.165, 2.30, .262), (.165, 2.30, .262), (.165, 2.30, .235), (-.165, 2.30, .235)], [(-.165, 2.46, .165), (.165, 2.46, .165), (.165, 2.46, .13), (-.165, 2.46, .13)]]), GLASS)
    for s in (-1, 1):
        m.add(box(.02, .11, .13), GLASS, put=at(s * .206, 2.37, .06))
        m.add(box(.02, .025, .60), DARK, put=at(s * .209, 2.21, -.19))
        m.add(box(.02, .30, .012), DARK, put=at(s * .209, 2.31, -.10))
        m.add(box(.02, .022, .62), (.3, 1.0, .95), LAMP, put=at(s * .205, 6.075, 0))
    m.add(box(.30, .04, .16), IRON, put=at(0, 2.515, -.25), bevel=.008)
    m.add(box(.20, .05, .07), (1.0, .78, .2), LAMP, put=at(0, 4.392, -.09))
    return m


def framed(m, w, h, y, z):
    """A panel of lit glass in a steel frame, bolted at its corners."""
    m.add(box(w, h, .10), DARK, put=at(0, y, z), bevel=.02)
    for s in (-1, 1):
        m.add(box(.05, h + .06, .16), FRAME, put=at(s * w / 2, y, z + .01), bevel=.012)
        m.add(box(w + .06, .05, .16), FRAME, put=at(0, y + s * h / 2, z + .01), bevel=.012)
    m.add(box(w + .10, .03, .30), FRAME, put=at(0, y + h / 2 + .05, z + .09, rx=8), bevel=.008)                     # its hood


def lit(m, polys, scale, y, z):
    for poly in polys:
        m.add(slab([(px * scale, py * scale) for px, py in poly], -.02, .02), WHITE, 0.25, at(0, y, z))
        m.lamps += [Vector((px * scale, y + py * scale, z + .03)) for px, py in poly[::3]]


def arc(cx, cy, r, a, b, n):
    return [(cx + math.cos(a + (b - a) * i / n) * r, cy + math.sin(a + (b - a) * i / n) * r) for i in range(n + 1)]


def signs():
    """What a sprung trap has got hold of: a traffic light that shows red all over, a road board that lies, a transformer that is dead."""
    jam = Model("sign_jam")
    jam.add(slab(ngon(8, .16), 0, .06, .8), CONCRETE, put=at(0, 0, 0, rx=-90), bevel=.01)
    jam.add(limb((0, .05, 0), (0, .62, 0), .035, .03, 7), FRAME)
    jam.add(box(.46, 1.0, .05), DARK, put=at(0, 1.03, -.09), bevel=.02)
    for i in range(3):
        y = .72 + i * .31
        jam.add(box(.34, .29, .24), YELLOW, put=at(0, y, 0), bevel=.02, grit=.09)
        jam.add(slab(ngon(10, .118), 0, .05), BLACK, put=at(0, y, .10))
        jam.add(slab(ngon(12, .098), 0, .02), WHITE, 0.25, at(0, y, .145))
        jam.lamps += [Vector((px, y + py, .17)) for px, py in ngon(12, .1)]
        for a in range(5):                                                                              # its hood, open below
            t0, t1 = math.radians(a * 36), math.radians(a * 36 + 36)
            q = lambda t, r: (math.cos(t) * r, y + math.sin(t) * r)
            jam.add(loft([[(*q(t0, .115), .12), (*q(t1, .115), .12), (*q(t1, .135), .12), (*q(t0, .135), .12)], [(*q(t0, .115), .27), (*q(t1, .115), .27), (*q(t1, .135), .27), (*q(t0, .135), .27)]]), BLACK)
    orders = Model("sign_orders")
    orders.add(box(.82, .10, .42), YELLOW, put=at(0, .20, 0), bevel=.02, grit=.1)
    for s in (-1, 1):
        orders.add(slab(ngon(10, .12), -.04, .04), RUBBER, put=at(s * .44, .12, 0, ry=90), bevel=.012)
        orders.add(limb((s * .30, .24, -.02), (s * .22, .62, -.02), .03, .03, 6), FRAME)
        orders.add(limb((s * .34, .2, .16), (s * .38, .0, .26), .018, .018, 4), FRAME)
    orders.add(box(.34, .20, .26), DARK, put=at(0, .34, -.02), bevel=.02)
    framed(orders, .92, .84, 1.02, 0)
    turn = [(.78, -.9)] + arc(0, .2, .78, 0, math.pi, 10) + [(-.78, -.2), (-1.05, -.2), (-.56, -.95), (-.07, -.2), (-.34, -.2)] + arc(0, .2, .34, math.pi, 0, 8) + [(.34, -.9)]
    lit(orders, [turn], .34, 1.02, .07)
    dark = Model("sign_dark")
    dark.add(box(1.0, .10, .62), CONCRETE, put=at(0, .05, -.04), bevel=.02)
    dark.add(box(.84, 1.06, .44), (0.40, 0.45, 0.42), put=at(0, .62, -.06), bevel=.03, grit=.07)
    for s in (-1, 1):
        for i in range(5):                                                                              # its cooling ribs
            dark.add(box(.05, .8, .035), (0.33, 0.37, 0.35), put=at(s * .44, .62, -.22 + i * .08), bevel=.006)
        dark.add(limb((s * .22, 1.15, -.08), (s * .22, 1.34, -.08), .06, .04, 7), CONCRETE)
        dark.add(limb((s * .22, 1.34, -.08), (s * .22, 1.42, -.08), .02, .02, 5), IRON)
        dark.add(limb((s * .22, 1.40, -.08), (s * .46, 1.28, -.02), .012, .012, 4), BLACK)
        dark.add(limb((s * .46, 1.28, -.02), (s * .52, .92, .06), .012, .010, 4), BLACK)              # torn cables
    framed(dark, .66, .72, .66, .17)
    moon = arc(0, 0, 1, math.pi * .32, math.pi * 1.68, 14) + [(.42 + math.cos(math.pi * (1.6 - 1.2 * i / 10)) * .82, math.sin(math.pi * (1.6 - 1.2 * i / 10)) * .82) for i in range(1, 10)]
    lit(dark, [moon], .27, .66, .24)
    return [jam, orders, dark]


def shed():
    """Our hideout on its lot: tin walls, a flat roof, fire behind its door and window. 1 = a wall's height."""
    m = Model("shed")
    L, W, fire = 2.2, 1.5, (1.0, .5, .12)
    m.add(box(L - .1, .94, W - .1), BLACK, put=at(0, .48, 0))
    for s in (-1, 1):
        sheet(m, L - .06, .94, 11, at(0, .48, s * (W / 2 - .02), ry=0 if s > 0 else 180))
        sheet(m, W - .06, .94, 8, at(s * (L / 2 - .02), .48, 0, ry=90 if s > 0 else -90))
    m.add(box(L + .2, .09, W + .2), FRAME, put=at(0, 1.0, 0), bevel=.02, shape=dented)
    for x, z in ((-.6, .3), (.1, -.35)):
        m.add(box(.4, .16, .3), IRON, put=at(x, 1.12, z), bevel=.02)
    for s in (-1, 1):                                                                                       # a door and a window to either side
        m.add(box(.46, .74, .06), IRON, put=at(-.5, .40, s * W / 2), bevel=.01)
        m.add(box(.34, .62, .03), fire, LAMP, put=at(-.5, .38, s * (W / 2 + .035)))
        m.add(box(.68, .40, .06), IRON, put=at(.42, .58, s * W / 2), bevel=.01)
        m.add(box(.56, .28, .03), fire, LAMP, put=at(.42, .58, s * (W / 2 + .035)))
    return m


def mast():
    """The mast on it, on its foot: it falls over as one piece. 1 = its height."""
    m = Model("mast")
    legs = [(-.07, -.05), (.07, -.05), (0, .07)]
    for x, z in legs:
        m.add(limb((x, 0, z), (x * .5, .92, z * .5), .013, .011, 5), IRON)
    for i in range(7):
        a, b = i / 7 * .92, (i + 1) / 7 * .92
        for k in range(3):
            (x0, z0), (x1, z1) = legs[k], legs[(k + 1) % 3]
            f, g = 1 - .5 * a / .92, 1 - .5 * b / .92
            m.add(limb((x0 * f, a, z0 * f), (x1 * g, b, z1 * g), .008, .008, 4), IRON)
    m.add(box(.34, .02, .02), IRON, put=at(0, .92, 0))
    for x in (-.15, 0, .15):
        m.add(limb((x, .9, 0), (x, 1.06, 0), .01, .008, 5), IRON)
    m.add(loft([[(math.cos(t) * r, math.sin(t) * r, z) for t in (i / 10 * math.tau for i in range(10))] for r, z in ((.02, 0), (.09, .03), (.12, .07))]), SHELL_2, put=at(0, .72, .07, rx=-12))
    m.add(box(.03, .03, .03), (1.0, .15, .1), LAMP, put=at(0, 1.07, 0))
    return m


def lumps():
    out = []
    for n in range(3):
        m = Model(f"lump{n}", ground=False)
        m.add(lump(n + 1, 2, .26, .9), WHITE, grit=.09, ink=.62)
        out.append(m)
    return out


if __name__ == "__main__":
    OUT, only = sys.argv[1], sys.argv[2:]
    os.makedirs(OUT, exist_ok=True)
    for m in [container(), roadblock(), *broken(), dead(), *gate(), car(), traffic(), shed(), mast(), *signs(), *slabs(), *lumps()]:
        if not only or m.name in only:
            export(m, OUT)
