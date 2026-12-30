"""The five raider units of the raid board, after docs/art_reference/raid/gemini_target/units.jpg: Solace Biosystems' machines in worn
ivory plate over dark metal, leaf-green lights, a pink aerial tip.

    python tools/art_pipeline/raid/build_raid_units.py assets/raid/units [name ...]      (python with bpy)

The rule of the set: every machine wears its map symbol as a red light built into its armour, where the camera sees it: SCOUT a
triangle on its back, TROOPER an upturned trapezoid on chest, back and shoulders, BIKE its two wheels, TRUCK a square on its roof,
COMMANDER a star. 1 = the height of a TROOPER (RaidBoardLookData.body_high). Parts and joints: RaidBoardRig.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from raid_kit import *  # noqa: E402,F403

HIP, KNEE = (.125, .65, -.01), (.165, .355, .035)
# What stands on a trooper's hips is built this much lower than it stands: long legs show under its rifle, seen from above.
LIFT = .12


def aerial(m, foot, tip):
    m.part("aerial", foot)
    m.add(limb(foot, tip, .011, .006, 4), DARK)
    v = Vector(tip)
    m.add(limb(v, v + (v - Vector(foot)).normalized() * .05, .011, .008, 4), PINK, LAMP)


def trooper():
    m = Model("trooper")
    trap = lambda w, h: [(-w * .5, h * .5), (w * .5, h * .5), (w * .25, -h * .5), (-w * .25, -h * .5)]
    for i, s in enumerate((-1, 1)):
        hip, knee = Vector((s * HIP[0], *HIP[1:])), Vector((s * KNEE[0], *KNEE[1:]))
        m.part(f"leg{i}", hip)
        m.add(limb(hip, knee, .052, .045), DARK)
        m.add(plated(hip.lerp(knee, .12) + Vector((s * .012, 0, .008)), hip.lerp(knee, .88) + Vector((s * .012, 0, .008)), .125, .105, .135), SHELL, bevel=.012)
        m.add(slab(ngon(8, .05), -.07, .07), IRON, put=at(*knee, ry=90), bevel=.008)
        m.part(f"shin{i}", knee)
        foot = Vector((s * .225, .075, -.02 + s * .06))
        m.add(limb(knee, foot, .04, .036), DARK)
        m.add(plated(knee + Vector((0, -.015, .015)), foot + Vector((0, .015, .008)), .15, .135, .165), SHELL, bevel=.012)
        m.add(box(.10, .07, .05, .8), SHELL_2, put=at(knee.x, knee.y + .005, knee.z + .065, rx=-12), bevel=.01)
        m.add(loft([cut(.155, .27, 0, .03), cut(.155, .27, .035, .03), cut(.11, .14, .085, -.01)]), SHELL, put=at(foot.x, 0, s * .06, ry=s * 16), bevel=.01)
    m.part("body", (0, .55, 0))
    m.add(loft([cut(.15, .14, .475), cut(.24, .18, .52), cut(.22, .16, .575)]), DARK, bevel=.01)
    m.add(box(.12, .11, .04, .8), SHELL, put=at(0, .515, .10, rx=8), bevel=.01)
    for s in (-1, 1):
        m.add(box(.05, .12, .15, .8), SHELL_2, put=at(s * .145, .545, 0, rz=s * 10), bevel=.01)
    m.add(limb((0, .56, 0), (0, .68, 0), .062, .07, 8), DARK)
    front = lambda y: .205 - (y - .71) * .8
    back = lambda y: -.16 + (y - .71) * .28
    ring = lambda w, y: cut(w, front(y) - back(y), y, (front(y) + back(y)) / 2, .42, .88)
    m.add(loft([cut(.19, .18, .645, .01, .4), ring(.36, .71), ring(.45, .83), ring(.37, .905), cut(.22, .16, .925, 0, .4)]), SHELL, bevel=.014)
    m.panel(trap(.32, .15), at(0, .805, front(.805) + .003, rx=-38.7), rim=.014)
    m.panel(trap(.29, .145), at(0, .80, back(.80) - .002, ry=180, rx=-15.6), rim=.013)
    m.add(box(.16, .035, .03), DARK, put=at(0, .672, .145), bevel=.006)
    for s in (-1, 1):
        m.add(box(.055, .10, .05, .8), IRON, put=at(s * .14, .915, -.09), bevel=.008)                       # the joints of the shoulders
        m.add(limb((s * .17, .83, 0), (s * .30, .815, 0), .06, .055, 8), DARK)
        pad = at(s * .30, .855, 0, rz=-s * 20)
        m.add(loft([cut(.07, .14, -.105, 0, .2), cut(.105, .205, -.045, 0, .2), cut(.105, .20, .055, 0, .2), cut(.06, .13, .085, 0, .2)]), SHELL, put=pad, bevel=.012)
        m.panel(trap(.2, .135), pad @ at(s * .0545, .005, 0, ry=s * 90), rim=.012)
        m.add(box(.03, .045, .12, .7), SHELL_2, put=at(s * .225, .925, -.02, rz=s * 14), bevel=.008)
    m.part("arm", (0, .74, .05))
    for s, hand in ((-1, (-.13, .60, .21)), (1, (.215, .635, .405))):
        elbow = Vector((s * .335, .60, .03))
        if s > 0:  # this one lets go of the rifle: RaidBoardActs bends it at the shoulder and the elbow
            m.part("upper", (s * .30, .81, 0))
        m.add(limb((s * .30, .81, 0), elbow, .055, .05), DARK)
        m.add(plated(Vector((s * .31, .745, .005)), elbow.lerp(Vector((s * .31, .745, .005)), .2), .1, .09, .11), SHELL_2, bevel=.008)
        if s > 0:
            m.part("fore", elbow)
        m.add(slab(ngon(8, .045), -.05, .05), IRON, put=at(*elbow, ry=90), bevel=.008)
        m.add(plated(elbow + Vector((0, 0, .01)), elbow.lerp(Vector(hand), .9), .105, .085, .11), SHELL, bevel=.012)
        m.add(box(.085, .085, .085), SHELL_2, put=at(*hand), bevel=.018)
    m.on = "arm"
    gun = at(.04, .60, .31, rz=7, ry=-32, s=1.18)
    m.add(box(.34, .07, .055), DARK, put=gun, bevel=.01)
    m.add(box(.17, .045, .07), IRON, put=gun @ at(-.02, .05, 0), bevel=.008)
    m.add(limb((.15, .005, 0), (.40, .005, 0), .022, .02), DARK, put=gun)
    m.add(box(.10, .05, .05), IRON, put=gun @ at(.24, 0, 0), bevel=.008)
    m.add(box(.045, .11, .045), DARK, put=gun @ at(.04, -.075, 0, rz=12), bevel=.006)
    m.add(box(.13, .085, .045), DARK, put=gun @ at(-.21, -.012, 0), bevel=.01)
    m.part("head", (0, .93, .02))
    skull = at(0, .118)
    m.add(limb((0, .89, .01), (0, 1.06, .015), .05, .045, 8), DARK)
    m.add(loft([cut(.12, .15, .925, .035, .5), cut(.165, .20, .955, .03, .5), cut(.17, .205, 1.01, .02, .5), cut(.12, .14, 1.065, .0, .5)]), SHELL, put=skull, bevel=.01)
    m.add(box(.045, .025, .17, .7), SHELL_2, put=skull @ at(0, 1.07, -.005, rx=6), bevel=.006)
    m.add(box(.16, .07, .055), DARK, put=skull @ at(0, .988, .115), bevel=.006)
    m.add(box(.135, .042, .034), GREEN, LAMP, put=skull @ at(0, .987, .132))
    m.add(box(.08, .04, .04), SHELL_2, put=skull @ at(0, .942, .118), bevel=.008)
    aerial(m, (-.14, .91, -.12), (-.18, 1.22, -.16))
    up = Vector((0, LIFT, 0))
    legs = ("leg", "shin")
    m.lamps = [p + up for p in m.lamps]
    m.tris = [t if t[1].startswith(legs) else ([(p + up, *rest) for p, *rest in t[0]], *t[1:]) for t in m.tris]
    for name in m.pivots:
        if not name.startswith(legs):
            m.pivots[name] = m.pivots[name] + up
    return m


def spider_leg(m, i, root, knee, foot, w):
    root, knee, foot = Vector(root), Vector(knee), Vector(foot)
    m.part(f"leg{i}", root)
    m.add(limb(root, knee, w * .55, w * .55), DARK)
    m.add(plated(root.lerp(knee, .3), root.lerp(knee, .85), w * 1.25, w * 1.1, w * 1.2), IRON, bevel=w * .12)
    out = Vector((knee.x - root.x, 0, knee.z - root.z)).normalized()
    turn = math.degrees(math.atan2(out.x, out.z))
    m.part(f"shin{i}", knee)
    m.add(slab(ngon(8, w * .85), -w * .75, w * .75), IRON, put=at(*knee, ry=turn + 90), bevel=w * .14)
    m.add(plated(knee + Vector((0, w * .35, 0)) + out * w * .3, knee.lerp(foot, .72) + out * w * .2, w * 1.7, w * 1.3, w * 1.5), SHELL, bevel=w * .2)
    m.add(limb(knee.lerp(foot, .6), foot, w * .5, w * .3), DARK)
    return foot, turn


def scout():
    m = Model("scout")
    for i, (sx, sz) in enumerate(((-1, 1), (1, 1), (1, -1), (-1, -1))):
        spider_leg(m, i, (sx * .13, .25, .02 + sz * .15), (sx * .34, .34, .02 + sz * .27), (sx * .46, 0, .02 + sz * .40), .052)
    m.part("body", (0, .27, 0))
    # a hull of flat facets, blunt behind, a beak in front
    r = lambda w, h, y, z: [(-w * .5, y, z), (-w * .3, y + h * .5, z), (w * .3, y + h * .5, z), (w * .5, y, z), (w * .3, y - h * .5, z), (-w * .3, y - h * .5, z)]
    m.add(loft([r(.22, .12, .29, -.36), r(.36, .20, .30, -.24), r(.40, .22, .29, .02), r(.355, .195, .28, .125)]), SHELL, bevel=.012)
    m.add(box(.20, .06, .5), DARK, put=at(0, .195, 0), bevel=.01)
    m.panel([(0, .165), (.15, -.115), (-.15, -.115)], at(0, .4065, -.10, rx=-90) @ at(rz=180), rim=.012)
    m.add(box(.12, .03, .03), GREEN, LAMP, put=at(0, .30, -.355))
    for s in (-1, 1):
        m.add(box(.02, .035, .14), DARK, put=at(s * .195, .29, -.12), bevel=.004)
    for s in (-1, 1):  # plates bolted on, and the seams between them
        m.add(box(.13, .018, .11, .85), SHELL_2, put=at(s * .125, .386, .065, rz=-s * 14, rx=5), bevel=.008)
        m.add(box(.10, .016, .12, .85), SHELL_2, put=at(s * .12, .372, -.27, rz=-s * 16, rx=-10), bevel=.008)
        m.add(box(.012, .02, .34), DARK, put=at(s * .165, .352, -.05, rz=-s * 40), bevel=.003)
    m.add(box(.26, .014, .014), DARK, put=at(0, .392, .055), bevel=.003)
    m.add(limb((0, .27, .10), (0, .265, .20), .085, .075, 8), DARK)
    m.part("head", (0, .275, .15))
    m.add(loft([r(.30, .165, .275, .165), r(.32, .175, .27, .21), r(.27, .15, .255, .33), r(.17, .085, .235, .43)]), SHELL, bevel=.012)
    m.add(box(.17, .034, .034), GREEN, LAMP, put=at(0, .238, .425))
    for s in (-1, 1):
        m.add(limb((s * .06, .19, .36), (s * .09, .10, .47), .02, .016), DARK)
        m.add(limb((s * .09, .10, .47), (s * .04, .06, .54), .016, .008), IRON)
        m.add(box(.085, .018, .13, .85), SHELL_2, put=at(s * .085, .345, .255, rz=-s * 14, rx=9), bevel=.008)
    aerial(m, (-.10, .38, -.27), (-.14, .60, -.33))
    return m


def bike():
    m = Model("bike")
    R = .245
    for name, z in (("wheel0", .46), ("wheel1", -.44)):
        m.part(name, (0, R, z))
        side = at(0, R, z, ry=90)
        m.add(hoop(20, R * .66, R, -.075, .075, .035), RUBBER, put=side, ink=.6, grit=.18)
        for i in range(20):
            a = math.tau * (i + .5) / 20
            m.add(box(.03, .02, .15), DARK, put=side @ at(math.sin(a) * R, math.cos(a) * R, 0, rz=-math.degrees(a)) , bevel=.004)
        for q in (-1, 1):
            m.add(hoop(20, R * .56, R * .72, q * .06 - .01, q * .06 + .01), WHITE, SIGN_DIM, put=side)
            m.add(hoop(20, R * .60, R * .67, q * .066 - .01, q * .066 + .01), WHITE, SIGN_CORE, put=side)
        m.add(slab(ngon(10, R * .5), -.05, .05), DARK, put=side, bevel=.012)
        m.add(slab(ngon(8, R * .2), -.085, .085), IRON, put=side, bevel=.01)
    m.part("body", (0, .3, 0))
    m.add(box(.13, .22, .34, .9), DARK, put=at(0, .30, -.03), bevel=.016)
    m.add(slab(ngon(8, .085), -.085, .085), IRON, put=at(0, .27, -.02, ry=90), bevel=.012)
    for s in (-1, 1):
        m.add(plated((s * .10, .27, -.12), (s * .10, .245, -.44), .045, .05, .09), SHELL_2, bevel=.01)       # swing arm
        m.add(plated((s * .105, .50, .28), (s * .105, .25, .46), .045, .055, .085), SHELL_2, bevel=.01)       # fork
        m.add(limb((s * .06, .60, .24), (s * .21, .62, .19), .016, .014), DARK)
        m.add(limb((s * .15, .612, .21), (s * .23, .622, .185), .021, .021), RUBBER)
    # tank and nose
    m.add(loft([cut(.17, .20, .34, .14, .5), cut(.30, .40, .44, .11, .5), cut(.27, .36, .57, .09, .5), cut(.13, .20, .63, .07, .5)]), SHELL, bevel=.014)
    m.add(loft([[(-.13, .40, .26), (.13, .40, .26), (.17, .52, .24), (.12, .63, .19), (-.12, .63, .19), (-.17, .52, .24)], [(-.05, .43, .50), (.05, .43, .50), (.07, .48, .50), (.045, .52, .47), (-.045, .52, .47), (-.07, .48, .50)]]), SHELL, bevel=.012)
    m.add(loft([[(-.07, .56, .33), (.07, .56, .33), (.05, .61, .28), (-.05, .61, .28)], [(-.055, .62, .24), (.055, .62, .24), (.045, .70, .17), (-.045, .70, .17)]]), GLASS, bevel=.006)
    for s in (-1, 1):
        m.add(box(.055, .02, .06), GREEN, LAMP, put=at(s * .05, .475, .50, ry=s * 22))
    m.add(box(.05, .015, .04), GREEN, LAMP, put=at(0, .628, .2))
    # seat and tail
    m.add(loft([cut(.13, .20, .47, -.13, .5), cut(.14, .22, .53, -.14, .5)]), RUBBER, bevel=.012)
    m.add(loft([[(-.07, .44, -.22), (.07, .44, -.22), (.08, .54, -.22), (-.08, .54, -.22)], [(-.045, .60, -.52), (.045, .60, -.52), (.055, .67, -.54), (-.055, .67, -.54)]]), SHELL, bevel=.012)
    m.add(box(.08, .035, .02), WHITE, SIGN_DIM, put=at(0, .637, -.54))
    aerial(m, (.05, .60, -.36), (.08, .84, -.42))
    return m


def truck():
    m = Model("truck")
    for i, (s, z) in enumerate(((-1, .50), (1, .50), (-1, -.22), (1, -.22), (-1, -.56), (1, -.56))):
        m.part(f"wheel{i}", (s * .29, .155, z))
        side = at(s * .29, .155, z, ry=90)
        m.add(hoop(14, .09, .155, -.06, .06, .02), RUBBER, put=side, ink=.6, grit=.15)
        m.add(slab(ngon(8, .095), -.05, .05), IRON, put=side, bevel=.012)
        m.add(slab(ngon(6, .035), -.07, .07), DARK, put=side, bevel=.008)
    m.part("body", (0, .3, 0))
    m.add(box(.46, .14, 1.45), DARK, put=at(0, .2, -.02), bevel=.02)
    sec = lambda z, w, lo, belt, hi, top: [(-w * .92, lo, z), (-w, belt, z), (-top, hi, z), (top, hi, z), (w, belt, z), (w * .92, lo, z)]
    m.add(loft([sec(-.78, .33, .24, .46, .74, .25), sec(-.70, .345, .22, .47, .80, .265), sec(.12, .345, .22, .47, .80, .265), sec(.20, .335, .24, .47, .76, .25)]), SHELL, bevel=.018)     # the box
    m.add(loft([sec(.16, .325, .24, .46, .74, .25), sec(.20, .325, .24, .46, .74, .25), sec(.40, .315, .24, .455, .50, .27), sec(.74, .27, .25, .40, .43, .23)]), SHELL, bevel=.016)         # cab and hood
    glass = at(0, .628, .312, rx=-50.2)
    for s in (-1, 1):
        m.add(box(.215, .20, .02), GLASS, put=glass @ at(s * .118, .005, .0), bevel=.006)
        m.add(box(.05, .34, .03), SHELL_2, put=glass @ at(s * .245, .0, .0), bevel=.006)
        wall = lambda z, y=.60: at(s * (.345 - (y - .47) * .242), y, z, rz=s * 13.6)
        for z in (-.60, -.38, -.16):
            m.add(box(.025, .10, .15), DARK, put=wall(z), bevel=.006)
            m.add(box(.03, .07, .12), GLASS, put=wall(z), bevel=.004)
        m.add(box(.02, .20, .18), SHELL_2, put=wall(.09, .56), bevel=.006)
        m.add(box(.024, .08, .12), GLASS, put=wall(.09, .60), bevel=.004)
        for z, l in ((.50, .36), (-.39, .72)):                                                              # wheel arches
            m.add(loft([[(s * .27, .28, z - l / 2 - .04), (s * .27, .36, z - l / 2 + .05), (s * .27, .36, z + l / 2 - .05), (s * .27, .28, z + l / 2 + .04)], [(s * .40, .26, z - l / 2 - .04), (s * .385, .345, z - l / 2 + .05), (s * .385, .345, z + l / 2 - .05), (s * .40, .26, z + l / 2 + .04)]]), SHELL_2, bevel=.01)
        m.add(box(.12, .05, .03), DARK, put=at(s * .17, .36, .755, rx=-8), bevel=.006)
        m.add(box(.09, .032, .03), GREEN, LAMP, put=at(s * .17, .36, .765, rx=-8))
        m.add(box(.035, .07, .02), GREEN, LAMP, put=at(s * .27, .40, -.785))
        m.add(limb((s * .30, .50, .30), (s * .40, .55, .34), .01, .01, 4), DARK)
        m.add(box(.035, .09, .05), DARK, put=at(s * .41, .57, .34), bevel=.008)
        m.add(box(.10, .02, .13), SHELL_2, put=at(s * .13, .475, .55, rx=8), bevel=.006)                    # hatches on the hood
        m.add(box(.20, .36, .02), SHELL_2, put=at(s * .105, .47, -.785), bevel=.008)                        # rear doors
        m.add(box(.10, .06, .025), GLASS, put=at(s * .105, .58, -.79), bevel=.006)
    for i in range(4):
        m.add(box(.18, .012, .03), DARK, put=at(0, .32 + i * .025, .757, rx=-8))
    q = .19
    m.add(box(.46, .025, .46), SHELL_2, put=at(0, .80, -.28), bevel=.01)
    m.panel([(-q, -q), (q, -q), (q, q), (-q, q)], at(0, .816, -.28, rx=-90), rim=.016)
    m.add(box(.15, .04, .15), SHELL_2, put=at(-.12, .81, .06), bevel=.01)
    m.part("ram", (0, .2, .8))
    for s in (-1, 1):
        m.add(limb((s * .15, .18, .70), (s * .15, .16, .88), .03, .03), DARK)
        for a, b, za, zb in ((.0, .17, 1.02, .97), (.17, .33, .97, .90), (.33, .45, .90, .80)):
            m.add(loft([[(s * a, .03, za + .045), (s * b, .03, zb + .045), (s * b, .03, zb), (s * a, .03, za)], [(s * a, .16, za - .015), (s * b, .16, zb - .015), (s * b, .16, zb - .05), (s * a, .16, za - .05)], [(s * a, .33 if a < .3 else .30, za + .03), (s * b, .31, zb + .03), (s * b, .31, zb), (s * a, .33 if a < .3 else .30, za)]]), IRON, bevel=.008)
            m.add(box(.03, .30, .05), DARK, put=at(s * b, .18, zb + .01), bevel=.006)
    aerial(m, (.20, .80, -.62), (.22, 1.06, -.68))
    return m


def commander():
    m = Model("commander")
    for i, a in enumerate((38, 90, 142, 218, 270, 322)):
        x, z = math.sin(math.radians(a)), math.cos(math.radians(a))
        foot, turn = spider_leg(m, i, (x * .27, .52, z * .36), (x * .58, .66, z * .62), (x * .74, .07, z * .82), .085)
        m.add(loft([cut(.15, .19, 0, .02, .5), cut(.15, .19, .04, .02, .5), cut(.08, .09, .10, 0, .5)]), SHELL_2, put=at(foot.x, 0, foot.z, ry=turn), bevel=.01)
    m.part("body", (0, .6, 0))
    m.add(loft([cut(.34, .62, .42, 0, .5), cut(.46, .84, .52, 0, .5), cut(.42, .80, .60, 0, .5)]), DARK, bevel=.014)
    ring = lambda w, d, y, z: cut(w, d, y, z, .62, .74)
    m.add(loft([ring(.56, .98, .55, .01), ring(.70, 1.10, .66, .01), ring(.66, 1.02, .74, -.02), ring(.50, .78, .83, -.06)]), SHELL, bevel=.018)
    for s in (-1, 1):
        m.add(loft([cut(.13, .36, .60, 0, .5), cut(.16, .40, .68, 0, .5), cut(.11, .30, .755, 0, .5)]), SHELL_2, put=at(s * .345, 0, -.05), bevel=.012)
        for i in range(3):
            m.add(box(.02, .016, .14), GREEN, LAMP, put=at(s * .424, .65 + i * .026, -.05))
        m.add(limb((s * .15, .47, .30), (s * .15, .43, .72), .045, .035, 8), DARK)
        m.add(box(.12, .11, .24), IRON, put=at(s * .15, .47, .40), bevel=.014)
        m.add(limb((s * .15, .435, .68), (s * .15, .43, .75), .046, .046, 8), IRON)
        for i in range(3):                                                                                  # vents behind
            m.add(box(.12, .012, .022), DARK, put=at(s * .15, .79, -.36 - i * .036, rx=-22))
    star = [(math.sin(math.pi * i / 5) * (.255 if i % 2 == 0 else .112), math.cos(math.pi * i / 5) * (.255 if i % 2 == 0 else .112)) for i in range(10)]
    m.panel(star, at(0, .838, -.05, rx=-90) @ at(rz=180), rim=.014)
    m.part("head", (0, .62, .5))
    m.add(loft([cut(.20, .14, .54, .55, .5), cut(.26, .22, .60, .54, .5), cut(.24, .20, .67, .53, .5), cut(.16, .12, .71, .51, .5)]), SHELL, bevel=.012)
    m.add(box(.17, .08, .03), DARK, put=at(0, .615, .65), bevel=.006)
    for i in range(6):
        m.add(slab(ngon(6, .014), 0, .012), GREEN, LAMP, put=at((i % 3 - 1) * .046, .60 + (i // 3) * .032, .664))
    aerial(m, (-.18, .80, -.36), (-.22, 1.14, -.42))
    return m


if __name__ == "__main__":
    OUT, only = sys.argv[1], sys.argv[2:]
    os.makedirs(OUT, exist_ok=True)
    for build in (trooper, bike, scout, truck, commander):
        if not only or build.__name__ in only:
            export(build(), OUT)
