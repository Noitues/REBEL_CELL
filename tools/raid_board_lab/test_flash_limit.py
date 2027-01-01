"""The measure in flash_limit.py: detail that a moving camera drags by is no flash, a surface that flashes is one.
    python3 tools/raid_board_lab/test_flash_limit.py
"""
import sys
import unittest
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import flash_limit as limit  # noqa: E402

RATE, LONG = 24, 48
LIGHT = np.array([0.2126, 0.7152, 0.0722])
ACROSS, DOWN = int(limit.WIDE * limit.WINDOW_WIDE), int(limit.HIGH * limit.WINDOW_HIGH)
FINE = (np.random.default_rng(1).random((limit.HIGH, limit.WIDE * 2)) > 0.5) * 0.6 + 0.05


def share(picture) -> float:
    film = np.stack([np.repeat(picture(t)[..., None], 3, 2) for t in range(LONG)]).astype(np.float32)
    return limit.worst(limit.turns(limit.soften(film, limit.SOFT) @ LIGHT, 0.1, 0.8), RATE)[0]


def flashing(hertz: float, across: int, down: int, low: float = 0.1, high: float = 0.5):
    def picture(t: int) -> np.ndarray:
        out = np.full((limit.HIGH, limit.WIDE), low)
        out[30:30 + down, 60:60 + across] = high if int(t * hertz * 2 / RATE) % 2 else low
        return out
    return picture


class Measure(unittest.TestCase):
    def test_detail_dragged_by_is_no_flash(self) -> None:
        self.assertLess(share(lambda t: FINE[:, 3 * t:3 * t + limit.WIDE]), limit.MOST / 2)

    def test_a_surface_that_flashes_is_one(self) -> None:
        self.assertGreater(share(flashing(4, ACROSS, DOWN)), 90)
        self.assertGreater(share(flashing(4, int(ACROSS * 0.52), DOWN // 2)), limit.MOST, "just over the limit")
        self.assertGreater(share(flashing(4, ACROSS, DOWN, 0.1, 0.21)), limit.MOST, "a weak one")

    def test_a_flashing_surface_full_of_detail_is_one(self) -> None:
        self.assertGreater(share(lambda t: FINE[:, :limit.WIDE] * (0.9 if int(t * 8 / RATE) % 2 else 0.3)), 90)

    def test_two_a_second_are_allowed(self) -> None:
        self.assertEqual(share(flashing(2, ACROSS, DOWN)), 0)


if __name__ == "__main__":
    unittest.main()
