"""Lays the pictures of two folders over each other: how many pixels differ, and by how much.
  python3 tools/dev/same_picture.py <folder> <other> [--out <folder for the differences, ten times as bright>]
Exit 0 only when none differs."""
import os
import sys

import numpy as np
from PIL import Image


def main() -> int:
    a, b = sys.argv[1:3]
    out = sys.argv[4] if len(sys.argv) > 4 else ""
    bad = 0
    for name in sorted(os.listdir(a)):
        if not name.endswith(".png"):
            continue
        if not os.path.exists(os.path.join(b, name)):
            print(name, "is only in", a)
            bad += 1
            continue
        p, q = (np.asarray(Image.open(os.path.join(d, name)).convert("RGB")).astype(int) for d in (a, b))
        if p.shape != q.shape:
            print(name, "has another size")
            bad += 1
            continue
        off = np.abs(p - q).max(axis=2)
        n = int((off > 0).sum())
        bad += n > 0
        ys, xs = np.nonzero(off)
        box = f"in x {xs.min()}..{xs.max()}, y {ys.min()}..{ys.max()}" if n else ""
        print(f"{name}: {n} of {off.size} pixels differ, by {int(off.max())} at most ({int((off > 8).sum())} by more than 8) {box}")
        if n and out:
            os.makedirs(out, exist_ok=True)
            Image.fromarray(np.clip(off * 10, 0, 255).astype("uint8")).save(os.path.join(out, name))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
