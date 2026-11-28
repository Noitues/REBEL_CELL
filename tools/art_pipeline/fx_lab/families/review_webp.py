"""FX4 review media (ART-FX1): one clip per effect event as an animated WebP (<= 640 px wide, <= 3 s, real speed) plus a
poster PNG, from the capture scripts' own PIL frames (built from the lab's PNG / JPG frames, never re-read from a GIF).
ffmpeg is not on this machine, so no MP4: Pillow writes the WebP.

    from review_webp import emit
    emit(frames, family, event, fps)          # -> (webp path, png path) under REVIEW (or $FX_REVIEW_DIR)

The poster is the frame where the clip changes most from its first frame (the effect at its height), so a still reads.
"""
import os
from pathlib import Path

from PIL import Image, ImageChops, ImageStat

REVIEW = Path(os.environ.get("FX_REVIEW_DIR", "D:/rc_tmp/critic/fx/review"))
MAX_W = 640
MAX_S = 3.0
QUALITY = 70
# bigger clips are written again at these qualities, in turn, until one fits
TARGET_BYTES = 600_000
FALLBACK_Q = (55, 40, 28)


def _fit(im: Image.Image) -> Image.Image:
    im = im.convert("RGB")
    if im.width > MAX_W:
        im = im.resize((MAX_W, max(1, round(im.height * MAX_W / im.width))), Image.LANCZOS)
    return im


def poster_index(frames: list) -> int:
    """The frame furthest from the first (mean absolute difference), the effect at its height."""
    if len(frames) < 2:
        return 0
    base = frames[0].convert("L").resize((160, max(1, round(frames[0].height * 160 / frames[0].width))))
    best, best_i = -1.0, 0
    for i, f in enumerate(frames):
        g = f.convert("L").resize(base.size)
        d = sum(ImageStat.Stat(ImageChops.difference(base, g)).mean)
        if d > best:
            best, best_i = d, i
    return best_i


def emit(frames: list, family: str, event: str, fps: float, out: Path = None) -> tuple:
    """Writes <out>/<family>/<event>.webp and .png from `frames` (PIL images at `fps`); returns both paths."""
    root = Path(out) if out is not None else REVIEW
    dest = root / family
    dest.mkdir(parents=True, exist_ok=True)
    clip = [_fit(f) for f in frames[: max(1, int(MAX_S * fps))]]
    size = clip[0].size
    clip = [f if f.size == size else f.resize(size, Image.LANCZOS) for f in clip]
    webp = dest / ("%s.webp" % event)
    dur = max(1, int(round(1000.0 / fps)))
    for q in (QUALITY,) + FALLBACK_Q:
        clip[0].save(webp, save_all=True, append_images=clip[1:], duration=dur, loop=0, quality=q, method=4)
        if webp.stat().st_size <= TARGET_BYTES:
            break
    png = dest / ("%s.png" % event)
    clip[poster_index(clip)].save(png, optimize=True)
    return webp.as_posix(), png.as_posix()
