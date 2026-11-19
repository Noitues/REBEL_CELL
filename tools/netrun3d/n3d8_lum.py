"""N3D spike 8: mean luminance of rooms-layer dumps (the overview brightness check against spike 6).

    python tools/netrun3d/n3d8_lum.py <layer_rooms.png> [<layer_rooms.png> ...]

Prints each image's mean luminance (Rec. 709, sRGB 0..255) over its non-black pixels (the rooms; the layer's empty
background is black) and over the whole frame. Written as a file on purpose: never run Python from stdin on this machine.
"""
import sys
from pathlib import Path

from PIL import Image


def lum_stats(path: Path) -> tuple[float, float, int]:
    im = Image.open(path).convert("RGB")
    raw = im.tobytes()
    tot = 0.0
    on = 0.0
    n_on = 0
    for i in range(0, len(raw), 3):
        r, g, b = raw[i], raw[i + 1], raw[i + 2]
        y = 0.2126 * r + 0.7152 * g + 0.0722 * b
        tot += y
        if r + g + b > 6:
            on += y
            n_on += 1
    n = im.width * im.height
    return (on / max(n_on, 1), tot / max(n, 1), n_on)


def main() -> None:
    for a in sys.argv[1:]:
        m_on, m_all, n_on = lum_stats(Path(a))
        print(f"{a}: rooms mean {m_on:.1f}  frame mean {m_all:.1f}  room px {n_on}")


if __name__ == "__main__":
    main()
