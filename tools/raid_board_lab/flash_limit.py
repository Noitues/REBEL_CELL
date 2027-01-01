#!/usr/bin/env python3
"""Measures a film against the usual flash limit (WCAG 2.3.1), the same way for every raid sequence.

    python3 tools/raid_board_lab/flash_limit.py FILM [FILM ...] [--steps]

A flash is a pair of opposing changes: of relative luminance by 0.1 or more with the darker one under 0.8, or of saturated red by 20 or more. A film
passes when nowhere more than three of them in one second cover 25 % of a 10-degree window (341x256 of a 1024x768 picture; here the same share of the
width and height of the film). Prints the worst window for light and for red; exit code 1 when one is over the limit. `--steps` also lists the frames
in which over 5 % of the picture changes. Needs ffmpeg, ffprobe and numpy.
"""
import argparse
import subprocess
import sys
from fractions import Fraction

import numpy as np

WIDE, HIGH = 256, 144
WINDOW_WIDE, WINDOW_HIGH = 341 / 1024, 256 / 768
MOST = 25.0
SOFT = 40.0


def read(film: str) -> tuple[np.ndarray, float]:
    rate = subprocess.run(
        ["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=r_frame_rate", "-of", "csv=p=0", film],
        capture_output=True, text=True, check=True).stdout.strip().strip(",")
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", film, "-vf", f"scale={WIDE}:{HIGH}:flags=area", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
        capture_output=True, check=True).stdout
    srgb = np.frombuffer(raw, np.uint8).reshape(-1, HIGH, WIDE, 3) / 255.0
    return np.where(srgb <= 0.04045, srgb / 12.92, ((srgb + 0.055) / 1.055) ** 2.4), float(Fraction(rate))


def turns(value: np.ndarray, least: float, dark_under: float) -> np.ndarray:
    """1 / -1 where a point has gone up / down by `least` since it last turned, 0 elsewhere."""
    ref, going, out = value[0].copy(), np.zeros(value[0].shape, int), np.zeros(value.shape, np.int8)
    for t in range(1, len(value)):
        now = value[t]
        counts = np.minimum(ref, now) < dark_under
        up, down = (now - ref >= least) & counts, (now - ref <= -least) & counts
        out[t][up & (going != 1)] = 1
        out[t][down & (going != -1)] = -1
        going = np.where(up, 1, np.where(down, -1, going))
        # while it goes on the same way the reference goes with it
        ref = np.where(up | down, now, np.where(going == 1, np.maximum(ref, now), np.where(going == -1, np.minimum(ref, now), ref)))
    return out


def soften(linear: np.ndarray, share: float) -> np.ndarray:
    """The picture as means over squares 1/`share` of its width wide, round every point (0: as it is). Light is averaged as light."""
    if share <= 0.0:
        return linear
    half = max(1, round(WIDE / share / 2.0))
    for axis in (1, 2):
        long = linear.shape[axis]
        edge = [(0, 0)] * linear.ndim
        edge[axis] = (half + 1, half)
        total = np.cumsum(np.pad(linear, edge, mode="edge"), axis, dtype=np.float64)
        ends = np.arange(long) + 2 * half + 1
        linear = ((np.take(total, ends, axis) - np.take(total, ends - 2 * half - 1, axis)) / (2 * half + 1)).astype(np.float32)
    return linear


def worst(turned: np.ndarray, rate: float) -> tuple[float, float]:
    """The largest share (%) of a window with more than three flashes in one second, and the second it starts at."""
    span, high, wide = max(1, round(rate)), round(HIGH * WINDOW_HIGH), round(WIDE * WINDOW_WIDE)
    total = np.cumsum(np.concatenate([np.zeros((1, HIGH, WIDE), int), (turned != 0).astype(int)]), 0)
    most, when = 0.0, 0.0
    for t in range(max(1, len(turned) - span + 1)):
        over = (total[min(t + span, len(turned))] - total[t] >= 8).astype(float)  # a flash is two turns
        area = np.pad(over.cumsum(0).cumsum(1), ((1, 0), (1, 0)))
        share = 100.0 * (area[high:, wide:] - area[:-high, wide:] - area[high:, :-wide] + area[:-high, :-wide]).max() / (high * wide)
        if share > most:
            most, when = float(share), t / rate
    return most, when


def main() -> int:
    args = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    args.add_argument("films", nargs="+")
    args.add_argument("--soft", type=float, default=SOFT, help="soften the picture to 1/N of its width before counting: detail that a moving camera drags by falls away, a surface that flashes stays (0: count it as it is)")
    args.add_argument("--since", type=float, default=0.0, help="count only from this second on")
    args.add_argument("--steps", action="store_true", help="list the frames in which over 5 %% of the picture changes")
    given = args.parse_args()
    failed = False
    for film in given.films:
        linear, rate = read(film)
        linear = soften(linear[round(given.since * rate):], given.soft)
        light = linear @ np.array([0.2126, 0.7152, 0.0722])
        saturated = linear[..., 0] / np.maximum(linear.sum(-1), 1e-6) >= 0.8
        red = np.maximum(0.0, (linear[..., 0] - linear[..., 1] - linear[..., 2]) * 320.0) * saturated
        changes = turns(light, 0.1, 0.8)
        for name, turned in (("light", changes), ("red", turns(red, 20.0, np.inf))):
            share, when = worst(turned, rate)
            failed |= share >= MOST
            print(f"{film}: {name} {share:.1f} % of the worst window (from {when:.2f} s), limit {MOST:.0f} %: {'OVER' if share >= MOST else 'ok'}")
        if given.steps:
            for t in range(len(changes)):
                if (changes[t] != 0).mean() > 0.05:
                    print(f"  {t / rate:6.2f} s  brighter {100 * (changes[t] > 0).mean():5.1f} %  darker {100 * (changes[t] < 0).mean():5.1f} %")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
