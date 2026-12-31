"""The relief of the raid's riot foam as one picture that repeats: assets/raid/foam/heaps.png, read by raid_foam_body.gdshader.
R: great soft heaps, G: small ones, B: how its edge is torn, A: how high it swells. One picture is 208 m of street wide.
    python tools/art/raid_foam_heaps.py
"""
import numpy as np
from PIL import Image

SIZE = 512
rng = np.random.default_rng(7)
y, x = np.mgrid[0:SIZE, 0:SIZE] / SIZE


def noise(cells):
    grid = rng.random((cells, cells))
    px, py = x * cells, y * cells
    ix, iy = px.astype(int), py.astype(int)
    fx, fy = px - ix, py - iy
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    at = lambda a, b: grid[(iy + b) % cells, (ix + a) % cells]
    return (at(0, 0) * (1 - fx) + at(1, 0) * fx) * (1 - fy) + (at(0, 1) * (1 - fx) + at(1, 1) * fx) * fy


def cloud(cells):
    return noise(cells) * 0.5 + noise(cells * 2) * 0.27 + noise(cells * 4) * 0.15 + noise(cells * 8) * 0.08


def heaps(cells, bent, least, most):
    """Round heaps that run into one another: each a soft hill of its own size, the greatest there counts, with soft folds."""
    spots = rng.random((cells, cells, 2)) * 0.8 + 0.1
    sizes = least + (most - least) * rng.random((cells, cells)) ** 1.5
    px = x * cells + (noise(cells * 2) - 0.5) * bent
    py = y * cells + (noise(cells * 2) - 0.5) * bent
    ix, iy = np.floor(px).astype(int), np.floor(py).astype(int)
    total = np.zeros_like(px)
    for a in (-2, -1, 0, 1, 2):
        for b in (-2, -1, 0, 1, 2):
            cx, cy = (ix + a) % cells, (iy + b) % cells
            ox, oy = px - ix - a - spots[cy, cx, 0], py - iy - b - spots[cy, cx, 1]
            r = sizes[cy, cx]
            hill = np.sqrt(np.clip(1 - (ox * ox + oy * oy) / (r * r), 0, 1)) * r / most
            total += hill ** 6
    return total ** (1 / 6)


def full(a):
    return (a - a.min()) / (a.max() - a.min())


torn = 0.9 * (cloud(10) - 0.5) + 0.24 * (noise(48) - 0.5)
sheets = [full(heaps(15, 0.5, 0.55, 1.15)), full(heaps(38, 0.4, 0.45, 1.0)), np.clip(torn + 0.5, 0, 1), full(cloud(6))]
Image.fromarray((np.stack(sheets, -1) * 255 + 0.5).astype("uint8"), "RGBA").save("assets/raid/foam/heaps.png")
