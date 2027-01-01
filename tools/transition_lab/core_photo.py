"""Makes the print of the Genome Core for the campaign's file from a picture of `core_photo.tscn`: cropped, black and white, grainy, a little faded.

    python3 tools/transition_lab/core_photo.py <core.png> assets/ui/menus/file/core_photo.png
"""
import sys

import numpy as np
from PIL import Image, ImageFilter

CROP = (480, 30, 1560, 1056)  # of 1920 x 1080: both strands and their bend, so that it is seen to be the tower
SIZE = (760, 722)
SEED = 30
INK, PAPER = np.array([30, 28, 34.0]), np.array([232, 226, 212.0])  # no black, no white: a copy that has been handled


def main(source: str, target: str) -> None:
    grey = Image.open(source).convert("L").crop(CROP).resize(SIZE, Image.LANCZOS)
    a = np.asarray(grey, dtype=float) / 255.0
    a = np.clip((a - 0.05) / 0.62, 0.0, 1.0) ** 0.72
    rng = np.random.default_rng(SEED)
    coarse = Image.fromarray((rng.random((SIZE[1] // 2, SIZE[0] // 2)) * 255).astype("uint8")).resize(SIZE, Image.BICUBIC).filter(ImageFilter.GaussianBlur(0.6))
    a += (np.asarray(coarse, dtype=float) / 255.0 - 0.5) * 0.22 + rng.normal(0.0, 0.035, a.shape)
    y, x = np.mgrid[0:SIZE[1], 0:SIZE[0]]
    far = np.hypot(x / SIZE[0] - 0.5, y / SIZE[1] - 0.5)
    a = np.clip(a * (1.08 - 0.5 * far ** 2), 0.0, 1.0)[..., None]
    Image.fromarray((INK + (PAPER - INK) * a).astype("uint8")).convert("L").save(target, optimize=True)


if __name__ == "__main__":
    main(*sys.argv[1:3])
