"""The beacons of the raid's four classes (GUNNER, SAPPER, HACKER, FIXER; roadmap L13), in the approved concept's own light.

The cone, the ring, the scanlines and the dark plate are `beacon()` of the art-concepts-r43 tag, as `bake_beacons.py` uses it. New
are the four emblems (`raid_signs.py`) and what each does in its idle loop: the pistol kicks, the fuse burns, the prompt blinks,
the spanner turns its nut.

    python tools/art_pipeline/raid/bake_crew_beacons.py --src <root>      # the tag's scripts, as bake_beacons.py says
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import bake_beacons as B
import raid_signs as signs

# Each class wears the colour of the class it takes over from (Palette.class_accent).
COLOR = {"gunner": "breaker", "sapper": "wrecker", "hacker": "ghost", "fixer": "rigger"}


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", required=True)
    src = Path(ap.parse_args().src)
    sys.path[:0] = [str(src / "round22_raid_world" / "scripts"), str(src / "round6_roster" / "scripts")]
    B._stand_ins()
    import screens21 as S21  # noqa: E402

    for cls, was in COLOR.items():
        S21.CRGB[cls] = S21.CRGB[was]
        strip = Image.new("RGBA", (B.W * B.FRAMES, B.H), (0, 0, 0, 0))
        for f in range(B.FRAMES):
            t = f / B.FRAMES
            S21.EMBLEM_OVERRIDE[cls] = signs.CLASSES[cls](t).mask(256)
            black, white = (S21.beacon(np.full((B.H, B.W, 3), v, np.float32), B.PAD[0], B.PAD[1], cls, t, scale=B.SCALE) for v in (0.0, 1.0))
            alpha = np.clip(np.maximum(1.0 - (white - black).mean(-1), black.max(-1)), 0.0, 1.0)
            rgb = np.clip(black / np.maximum(alpha[..., None], 1e-4), 0.0, 1.0)
            strip.paste(Image.fromarray((np.concatenate([rgb, alpha[..., None]], -1) * 255).astype(np.uint8), "RGBA"), (f * B.W, 0))
        strip.save(B.OUT / (cls + ".png"))
        print(cls, strip.size)
    return 0


if __name__ == "__main__":
    sys.exit(main())
