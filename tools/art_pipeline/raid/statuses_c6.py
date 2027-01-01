"""RW1: the new unit-status icon variants (burning, corrupted, disrupted, stunned) for every unit type.

The v4 icon grammar (concept `icons22.icon()`, tag art-concepts-r43) already draws BURNING (orange pip, `state_burning`) and
CORRUPTED (violet pip, `status_corrupted`): reused unchanged. DISRUPTED and STUNNED are new pips in the same grammar, a bold
white-ink glyph on a coloured disc riding the ring:
    DISRUPTED  a broken arc with a spark (a ring cut open, a bolt through the gap); acid (Palette.CELL_ACID)
    STUNNED    a sound ring: a dot, a ring and two outer ring arcs, no stars; gold (Palette.RESIST_GOLD)
No red. SLOWED / FROZEN and every existing file are untouched: this writes only `<corp>_<type>_<status>_hp<NNN>.png` for the
four new statuses, for the 4 old types (fast heavy special flying) and the RU1 types (walker walker_shield rover crawler swarm
swarm2 swarm1). `rover_hidden` has no ring, so no status.

Usage: extract the concept as bake_vehicle_icons.py describes, then
    python tools/art_pipeline/raid/statuses_c6.py --src <root> [--out <dir>]
Writes assets/raid/icons/*.png and manifest_c6.json.
"""

from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import icons_c5  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent.parent.parent
OUT = ROOT / "assets" / "raid" / "icons"
OLD_TYPES = ["fast", "heavy", "special", "flying"]
TYPES = OLD_TYPES + icons_c5.NEW_TYPES
# status file stem -> (icons22 STATUS key, pip RGB from the Palette (kit/palette.gd), pip glyph name)
NEW_STATUS = {
    "burning": ("BURNING", None, None),                  # existing icons22 entry, reused unchanged
    "corrupted": ("CORRUPTED", None, None),
    "disrupted": ("DISRUPTED", (212, 255, 0), "arc_broken"),    # Palette.CELL_ACID #D4FF00
    "stunned": ("STUNNED", (255, 210, 77), "sound_ring"),       # Palette.RESIST_GOLD #FFD24D
}


def pip_mask(name: str, px: int):
    """The two new pip glyphs, drawn on the same 256 grid as icons22's own (bold, >= 24/256 strokes)."""
    from PIL import Image, ImageDraw
    m = Image.new("L", (256, 256), 0)
    d = ImageDraw.Draw(m)
    c = 128
    if name == "arc_broken":
        d.arc([28, 28, 228, 228], 40, 320, fill=255, width=40)                       # a ring cut open on the right
        d.polygon([(168, 70), (118, 138), (146, 138), (112, 200), (190, 116), (158, 116), (196, 70)], fill=255)  # spark through the gap
    elif name == "sound_ring":
        d.ellipse([c - 30, c - 30, c + 30, c + 30], fill=255)                        # the source
        d.ellipse([c - 84, c - 84, c + 84, c + 84], outline=255, width=30)           # the ring
        for a0 in (-25, 155):                                                        # outer ring, two arcs
            d.arc([6, 6, 250, 250], a0, a0 + 50, fill=255, width=24)
    return m.resize((px, px), Image.LANCZOS)


def install(icons22) -> None:
    """Add the two new statuses to icons22's table and their pip masks to its glyph lookup (the old entries stay)."""
    orig = icons22.glyph_mask
    for stem, (key, rgb, glyph) in NEW_STATUS.items():
        if rgb is not None:
            icons22.STATUS[key] = (rgb, glyph)

    def glyph_mask(name, px):
        if name in ("arc_broken", "sound_ring"):
            return pip_mask(name, px)
        return orig(name, px)

    icons22.glyph_mask = glyph_mask


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", required=True, help="root holding round22_raid_world/ and round17_slice_system/")
    ap.add_argument("--out", default=str(OUT))
    args = ap.parse_args()
    sys.path.insert(0, str(Path(args.src) / "round22_raid_world" / "scripts"))
    import icons22  # noqa: E402
    icons_c5.install(icons22)
    install(icons22)
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    files = []
    for corp in icons_c5.CORPS:
        for t in TYPES:
            for stem, (key, _rgb, _g) in NEW_STATUS.items():
                for hp in icons_c5.HP:
                    name = "%s_%s_%s_hp%03d.png" % (corp, t, stem, round(hp * 100))
                    icons_c5.icon_c5(icons22, t, corp, hp=hp, statuses=(key,)).save(out / name)
                    files.append(name)
    manifest = {
        "schema": "rebel_cell.art_export/1",
        "asset": "raid_vehicle_icons_c6_statuses",
        "about": "RW1 unit status variants. Built by tools/art_pipeline/raid/statuses_c6.py on the v4 icon() grammar; do not edit by hand.",
        "types": TYPES, "statuses": list(NEW_STATUS), "hp": [round(h * 100) for h in icons_c5.HP],
        "pips": {"burning": "icons22 BURNING, unchanged", "corrupted": "icons22 CORRUPTED, unchanged",
                 "disrupted": "broken arc + spark, Palette.CELL_ACID", "stunned": "sound ring, Palette.RESIST_GOLD"},
        "files": files,
    }
    (out / "manifest_c6.json").write_text(json.dumps(manifest, indent=1), encoding="utf-8")
    print("baked %d icons into %s" % (len(files), out))
    return 0


if __name__ == "__main__":
    sys.exit(main())
