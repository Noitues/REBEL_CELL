"""Raid unit icons for the four C5 Solace units (RU1): walker, rover, crawler, swarm.

Extends the approved v4 icon grammar WITHOUT touching it: the concept's `icons22.icon()` (ring, fill drain from the top,
status pips, UPGRADED crown, glow) is called unchanged; this module only supplies new SHAPES for it (by wrapping
`icons22.shape` / `glyph_for` / `glyph_mask` for the new type names) and, per type, a small detail layer drawn on top
(visor, tracks, armor plate, shield arc, body outlines). The four existing types are delegated to the originals, so their
PNGs (bake_vehicle_icons.py) are not touched and never change.

Types (file stem `<corp>_<type>_<status>_hp<NNN>.png`, same grammar as v4, `_up_hp100` = upgraded):
    walker, walker_shield   ROBOT (Aegis Walker). `walker_shield` = shield UP: a translucent corp-tinted arc in front
                            (top). Shield DOWN = `walker`.
    rover                   VEHICLE, stealth (Shade Rover): REVEALED = this icon.
    rover_hidden            HIDDEN = the same silhouette as a faint dashed outline: no fill, no ring.
                            One file per corp: `<corp>_rover_hidden.png`.
    crawler                 VEHICLE, slow + armored: low, wide, tracked, an armor plate edge on the top.
    swarm, swarm2, swarm1   ROBOT swarm (Scrap Swarm): 3 / 2 / 1 small bodies in one ring.

Usage: extract the concept as bake_vehicle_icons.py describes, then
    python tools/art_pipeline/raid/icons_c5.py --src <root>
Writes assets/raid/icons/*.png and manifest_c5.json.
"""

from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent.parent
OUT = ROOT / "assets" / "raid" / "icons"
SIZE = 56
SS = 4
CORPS = ["meridian", "solace", "halcyon", "orbital", "rebel_cell"]
CORP_KEY = {"meridian": "MERIDIAN", "solace": "SOLACE", "halcyon": "HALCYON", "orbital": "ORBITAL", "rebel_cell": "REBEL_CELL"}
NEW_TYPES = ["walker", "walker_shield", "rover", "crawler", "swarm", "swarm2", "swarm1"]
STATUSES = {"none": (), "slowed": ("SLOWED",), "frozen": ("FROZEN",)}
HP = [1.0, 0.75, 0.5, 0.25, 0.0]

WALKER = [(-0.38, -1.0), (0.38, -1.0), (0.5, -0.55), (0.95, -0.45), (0.95, 0.05), (0.62, 0.1), (0.78, 0.95), (0.3, 0.95),
          (0.18, 0.3), (-0.18, 0.3), (-0.3, 0.95), (-0.78, 0.95), (-0.62, 0.1), (-0.95, 0.05), (-0.95, -0.45), (-0.5, -0.55)]
ROVER = [(0.0, -1.0), (0.45, -0.7), (0.5, -0.6), (0.95, -0.6), (0.95, -0.15), (0.6, -0.1), (0.6, 0.3), (0.95, 0.35),
         (0.95, 0.85), (0.5, 0.85), (0.4, 0.65), (-0.4, 0.65), (-0.5, 0.85), (-0.95, 0.85), (-0.95, 0.35), (-0.6, 0.3),
         (-0.6, -0.1), (-0.95, -0.15), (-0.95, -0.6), (-0.5, -0.6), (-0.45, -0.7)]
CRAWLER = [(-0.75, -0.65), (0.75, -0.65), (1.05, -0.25), (1.05, 0.6), (0.85, 0.8), (-0.85, 0.8), (-1.05, 0.6), (-1.05, -0.25)]
BODY_R = 0.62
BODIES = {"SWARM": [(0.0, -0.5), (-0.5, 0.38), (0.5, 0.38)], "SWARM2": [(-0.42, 0.1), (0.42, 0.1)], "SWARM1": [(0.0, 0.0)]}
SHIELD_R = 1.45
SHIELD_BAND = 0.22


def _swarm_outline(c, r, bodies):
    """Union of the body discs, sampled radially from their centroid (every disc holds it, so the union is star-shaped)."""
    gx = sum(b[0] for b in bodies) / len(bodies)
    gy = sum(b[1] for b in bodies) / len(bodies)
    pts = []
    n = 144
    for i in range(n):
        a = 2.0 * math.pi * i / n
        dx, dy = math.cos(a), math.sin(a)
        best = 0.0
        for bx, by in bodies:
            ox, oy = gx - bx, gy - by
            b = ox * dx + oy * dy
            disc = b * b - (ox * ox + oy * oy - BODY_R * BODY_R)
            if disc >= 0.0:
                best = max(best, -b + math.sqrt(disc))
        pts.append((c[0] + (gx + dx * best) * r, c[1] + (gy + dy * best) * r))
    return pts


def new_shape(t, c, r):
    """Outline of a new type at centre c, shape radius r (the same call icons22.icon() makes)."""
    unit = {"WALKER": WALKER, "WALKER_SHIELD": WALKER, "ROVER": ROVER, "ROVER_HIDDEN": ROVER, "CRAWLER": CRAWLER}.get(t)
    if unit is not None:
        return [(c[0] + x * r, c[1] + y * r) for x, y in unit]
    return _swarm_outline(c, r, BODIES[t])


def install(icons22):
    """Wrap icons22's shape/glyph lookups for the new type names; the old ones go to the originals."""
    from PIL import Image
    orig_shape, orig_glyph_for, orig_glyph_mask = icons22.shape, icons22.glyph_for, icons22.glyph_mask
    new = {"WALKER", "WALKER_SHIELD", "ROVER", "ROVER_HIDDEN", "CRAWLER", "SWARM", "SWARM2", "SWARM1"}

    def shape(t, c, r):
        return new_shape(t, c, r) if t in new else orig_shape(t, c, r)

    def glyph_for(t, corp):
        return "BLANK" if t in new else orig_glyph_for(t, corp)

    def glyph_mask(name, px):
        return Image.new("L", (px, px), 0) if name == "BLANK" else orig_glyph_mask(name, px)

    icons22.shape, icons22.glyph_for, icons22.glyph_mask = shape, glyph_for, glyph_mask


def _details(icons22, t, corp_key, size):
    """The per-type detail layer (RGBA, final size) drawn over the icon."""
    from PIL import Image, ImageDraw
    ink = icons22.INK + (255,)
    rim = icons22.RIM + (255,)
    final = int(size * SS * 2.5) // SS
    W = final * SS
    im = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = (W / 2, W / 2)
    r = size * SS * 0.4
    lw = max(2, int(size * SS * 0.04))

    def P(x, y):
        return (c[0] + x * r, c[1] + y * r)

    if t in ("WALKER", "WALKER_SHIELD"):
        d.rectangle([P(-0.2, -0.8), P(0.2, -0.68)], fill=ink)                 # visor slit
        d.line([P(-0.62, 0.1), P(-0.3, 0.1)], fill=ink, width=lw)             # hip joints
        d.line([P(0.62, 0.1), P(0.3, 0.1)], fill=ink, width=lw)
    if t == "WALKER_SHIELD":
        # a bold translucent crescent in front (top) of the walker, 140 deg, over its upper half: corp tint ~45 %,
        # ink edge, brighter rim; inside the ring (1.78 r)
        col = icons22.CORP_RGB[corp_key]
        lo, hi = 0.8 * r, 1.45 * r
        a0, a1 = 200, 340
        edge = lw * 2                       # the 2 px ink edge at game size (the bake is 2x, drawn 4x)
        tint = tuple(int(v * 0.6 + 255 * 0.4) for v in col)
        shield = Image.new("RGBA", (W, W), (0, 0, 0, 0))
        sd = ImageDraw.Draw(shield)

        def band(rad, width, fill):
            sd.arc([c[0] - rad, c[1] - rad, c[0] + rad, c[1] + rad], a0, a1, fill=fill, width=int(width))

        band(hi, hi - lo, tint + (115,))
        band(hi, lw, (235, 255, 225, 255))                 # the brighter rim
        band(hi + edge, edge, ink)                         # ink edge outside
        for ang in (a0, a1):
            x0, y0 = c[0] + lo * math.cos(math.radians(ang)), c[1] + lo * math.sin(math.radians(ang))
            x1, y1 = c[0] + hi * math.cos(math.radians(ang)), c[1] + hi * math.sin(math.radians(ang))
            sd.line([(x0, y0), (x1, y1)], fill=ink, width=edge)
        im.alpha_composite(shield)
    if t == "ROVER":
        d.polygon([P(-0.18, -0.5), P(0.18, -0.5), P(0.12, -0.2), P(-0.12, -0.2)], fill=ink)   # canopy slit
    if t == "CRAWLER":
        d.rounded_rectangle([P(-0.95, 0.32), P(0.95, 0.74)], radius=int(r * 0.2), fill=ink)  # track
        for i in range(5):
            x = -0.72 + i * 0.36
            d.ellipse([P(x - 0.11, 0.53 - 0.11), P(x + 0.11, 0.53 + 0.11)], fill=rim)
        d.line([P(-0.72, -0.5), P(0.72, -0.5)], fill=rim, width=lw)                          # armor plate edge
        d.line([P(-0.72, -0.4), P(0.72, -0.4)], fill=ink, width=lw)
        for x in (-0.55, 0.55):
            d.ellipse([P(x - 0.06, -0.45 - 0.06), P(x + 0.06, -0.45 + 0.06)], fill=ink)
    if t in BODIES:
        for bx, by in BODIES[t]:
            d.ellipse([P(bx - BODY_R, by - BODY_R), P(bx + BODY_R, by + BODY_R)], outline=ink, width=lw)
            d.ellipse([P(bx - 0.12, by - 0.12), P(bx + 0.12, by + 0.12)], fill=ink)
    return im.resize((final, final), Image.LANCZOS)


def _hidden(icons22, corp_key, size):
    """HIDDEN rover: the silhouette as a faint dashed outline (no fill, no ring)."""
    from PIL import Image, ImageDraw
    final = int(size * SS * 2.5) // SS
    W = final * SS
    c = (W / 2, W / 2)
    r = size * SS * 0.4
    pts = new_shape("ROVER", c, r)
    col = icons22.CORP_RGB[corp_key]
    im = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    dash, gap = r * 0.22, r * 0.16
    segs = []
    for i in range(len(pts)):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        ln = math.hypot(b[0] - a[0], b[1] - a[1])
        pos = 0.0
        while pos < ln:
            e = min(pos + dash, ln)
            segs.append(((a[0] + (b[0] - a[0]) * pos / ln, a[1] + (b[1] - a[1]) * pos / ln),
                         (a[0] + (b[0] - a[0]) * e / ln, a[1] + (b[1] - a[1]) * e / ln)))
            pos += dash + gap
    backing = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    bd = ImageDraw.Draw(backing)
    for s, e in segs:
        bd.line([s, e], fill=icons22.INK + (150,), width=max(4, int(size * SS * 0.075)))
        d.line([s, e], fill=col + (200,), width=max(3, int(size * SS * 0.04)))
    backing.alpha_composite(im)
    return backing.resize((final, final), Image.LANCZOS)


def icon_c5(icons22, t, corp, **kw):
    """One new-type icon through the unchanged v4 `icon()` plus the detail layer."""
    key = CORP_KEY[corp]
    ut = t.upper()
    base = icons22.icon(ut, key, size=SIZE, **kw)
    base.alpha_composite(_details(icons22, ut, key, SIZE))
    return base


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", required=True, help="root holding round22_raid_world/ and round17_slice_system/")
    ap.add_argument("--out", default=str(OUT))
    ap.add_argument("--only", default="", help="re-bake just this type (the manifest is left alone)")
    args = ap.parse_args()
    sys.path.insert(0, str(Path(args.src) / "round22_raid_world" / "scripts"))
    import icons22  # noqa: E402
    install(icons22)
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    files = []
    for corp in CORPS:
        for t in [x for x in NEW_TYPES if not args.only or x == args.only]:
            for st, sts in STATUSES.items():
                for hp in HP:
                    name = "%s_%s_%s_hp%03d.png" % (corp, t, st, round(hp * 100))
                    icon_c5(icons22, t, corp, hp=hp, statuses=sts).save(out / name)
                    files.append(name)
            name = "%s_%s_up_hp100.png" % (corp, t)
            icon_c5(icons22, t, corp, up=True).save(out / name)
            files.append(name)
        if args.only:
            continue
        name = "%s_rover_hidden.png" % corp
        _hidden(icons22, CORP_KEY[corp], SIZE).save(out / name)
        files.append(name)
    if args.only:
        print("re-baked %d %s icons" % (len(files), args.only))
        return 0
    manifest = {
        "schema": "rebel_cell.art_export/1",
        "asset": "raid_vehicle_icons_c5",
        "about": "RU1 raid unit icons for the C5 Solace units. Built by tools/art_pipeline/raid/icons_c5.py on the v4 icon() grammar; do not edit by hand.",
        "size": SIZE, "types": NEW_TYPES + ["rover_hidden"], "statuses": list(STATUSES), "hp": [round(h * 100) for h in HP],
        "variants": {"walker_shield": "shield UP (walker = shield down)", "rover_hidden": "HIDDEN stealth rover, file <corp>_rover_hidden.png",
                     "swarm2": "2 bodies left", "swarm1": "1 body left"},
        "files": files,
    }
    (out / "manifest_c5.json").write_text(json.dumps(manifest, indent=1), encoding="utf-8")
    print("baked %d icons into %s" % (len(files), out))
    return 0


if __name__ == "__main__":
    sys.exit(main())
