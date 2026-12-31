"""Reward A2 "one page at a time" (designer pick 2026-11-17; critic/alts/reward_n alt_A2*.png, ALTS.md A2): bakes the
loot notebook's material textures to assets/ui/notebook/. Every texture tiles (its noise is filtered in the frequency
domain, so it wraps), so the game repeats it at any size. The colours are the concept's (alt_d2nb.py: the black-and-
white marbled composition cover, the black cloth spine, kraft); the page itself (paper, blue rules, red margin, gutter,
lamp, vignette) is a shader (shaders/notebook/notebook_page.gdshader) over paper_grain.png. Run as a file:

    python tools/art_bake/notebook_bake.py

  marble.png        512 x 512  the cover board: black-and-white marble (white veins, grey edges, black ground)
  cloth.png         128 x 128  the spine: black book cloth (a fine warp / weft weave), greyscale
  kraft.png         256 x 256  the deck pocket's stock: kraft fibre and mottle, greyscale (tinted in the game)
  paper_grain.png   256 x 256  the page's tooth and cloud, greyscale around mid grey (the shader adds it signed)
  stamp_grunge.png  256 x 256  the hand stamps' ink breakup: white = ink, black = a dropout
"""
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets" / "ui" / "notebook"
SEED = 2026_11_17


def field(n: int, scale: float, rng: np.random.Generator, aniso: tuple[float, float] = (1.0, 1.0)) -> np.ndarray:
    """A tileable noise field n x n in 0..1: white noise low-passed by a gaussian of `scale` px (stretched by `aniso`)."""
    w = rng.standard_normal((n, n))
    fy = np.fft.fftfreq(n)[:, None] * aniso[1]
    fx = np.fft.fftfreq(n)[None, :] * aniso[0]
    g = np.exp(-(fx * fx + fy * fy) * (np.pi * scale) ** 2)
    f = np.real(np.fft.ifft2(np.fft.fft2(w) * g))
    f -= f.min()
    return f / max(1e-6, f.max())


def save_l(a: np.ndarray, name: str) -> None:
    Image.fromarray(np.clip(a * 255.0, 0, 255).astype(np.uint8), "L").save(OUT / name)


def marble(rng: np.random.Generator) -> None:
    n = 512
    big = field(n, 44.0, rng)
    fine = field(n, 10.0, rng)
    v = np.abs(np.sin((big * 3.2 + fine * 0.9) * np.pi * 1.7))
    # the concept's three levels (black ground, grey vein edge, white vein), softened a little
    lv = np.where(v > 0.8, 236.0, np.where(v > 0.68, 120.0, 16.0)) / 255.0
    soft = np.real(np.fft.ifft2(np.fft.fft2(lv) * np.exp(-(np.fft.fftfreq(n)[:, None] ** 2 + np.fft.fftfreq(n)[None, :] ** 2) * (np.pi * 1.2) ** 2)))
    rgb = np.repeat(np.clip(soft, 0, 1)[..., None], 3, axis=2)
    Image.fromarray((rgb * 255).astype(np.uint8), "RGB").save(OUT / "marble.png")


def cloth(rng: np.random.Generator) -> None:
    n = 128
    y, x = np.mgrid[0:n, 0:n]
    warp = 0.5 + 0.5 * np.sin(x * 2.0 * np.pi / 4.0)
    weft = 0.5 + 0.5 * np.sin(y * 2.0 * np.pi / 4.0)
    over = np.where(((x // 4) + (y // 4)) % 2 == 0, warp, weft)
    slub = field(n, 3.0, rng, (1.0, 0.15))
    a = 0.07 + 0.06 * over + 0.05 * slub
    save_l(a, "cloth.png")


def kraft(rng: np.random.Generator) -> None:
    n = 256
    mottle = field(n, 18.0, rng)
    fibre = field(n, 2.0, rng, (0.12, 1.0))
    tooth = field(n, 0.8, rng)
    a = 0.55 + 0.18 * (mottle - 0.5) + 0.9 * np.clip(fibre - 0.6, 0, 1) * -1.0 + 0.08 * (tooth - 0.5)
    save_l(a, "kraft.png")


def paper_grain(rng: np.random.Generator) -> None:
    n = 256
    cloud = field(n, 20.0, rng)
    tooth = field(n, 0.7, rng)
    a = 0.5 + 0.10 * (cloud - 0.5) + 0.07 * (tooth - 0.5)
    save_l(a, "paper_grain.png")


def stamp_grunge(rng: np.random.Generator) -> None:
    n = 256
    blotch = field(n, 9.0, rng)
    speck = field(n, 1.2, rng)
    ink = (blotch > 0.32).astype(np.float64) * (speck > 0.28)
    save_l(ink, "stamp_grunge.png")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(SEED)
    marble(rng)
    cloth(rng)
    kraft(rng)
    paper_grain(rng)
    stamp_grunge(rng)
    print("notebook_bake: wrote", sorted(p.name for p in OUT.glob("*.png")))


if __name__ == "__main__":
    main()
