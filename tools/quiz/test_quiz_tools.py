"""Unit tests for the RQ1 quiz grader and cost cap (no API, no game).

    python tools/quiz/test_quiz_tools.py

Run by tests/unit/test_quiz_tools.gd. Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import quiz_lib as q  # noqa: E402

CHOICE = {"id": "x", "kind": "choice", "question": "Q?", "options": [{"letter": "A", "text": "one"}, {"letter": "B", "text": "two"}], "truth": ["B"]}
NUMBER = {"id": "y", "kind": "number", "question": "How many?", "truth": 3, "tolerance": 1}


class Grading(unittest.TestCase):
    def test_choice_letter(self) -> None:
        self.assertTrue(q.grade(CHOICE, {"answer": "B"}))
        self.assertTrue(q.grade(CHOICE, {"answer": "b) two"}))
        self.assertFalse(q.grade(CHOICE, {"answer": "A"}))
        self.assertFalse(q.grade(CHOICE, {}))

    def test_choice_several_correct(self) -> None:
        item = dict(CHOICE, truth=["A", "B"])
        self.assertTrue(q.grade(item, {"answer": "A"}) and q.grade(item, {"answer": "B"}))

    def test_number_tolerance(self) -> None:
        self.assertTrue(q.grade(NUMBER, {"answer": 3}))
        self.assertTrue(q.grade(NUMBER, {"answer": "4"}))
        self.assertFalse(q.grade(NUMBER, {"answer": 5}))
        self.assertFalse(q.grade(NUMBER, {"answer": "none"}))

    def test_parse_reply(self) -> None:
        r = q.parse_reply('Sure.\n```json\n{"answer": "B", "confidence": 4, "what_on_screen_told_you": "x"}\n```')
        self.assertEqual(r["answer"], "B")
        self.assertEqual(q.parse_reply("no json"), {})
        self.assertEqual(q.parse_reply("{broken"), {})

    def test_user_text_lists_options(self) -> None:
        t = q.user_text(CHOICE)
        self.assertIn("A) one", t)
        self.assertIn("B) two", t)
        self.assertIn("letter", q.user_text(CHOICE))
        self.assertIn("whole number", q.user_text(NUMBER))


class Cost(unittest.TestCase):
    def test_cap_refuses_above(self) -> None:
        est = {"sonnet": q.estimate_usd(100000, "sonnet")}
        with self.assertRaises(SystemExit):
            q.check_cap(est, 0.0, 15.0)

    def test_cap_counts_earlier_spend(self) -> None:
        est = {"haiku": q.estimate_usd(100, "haiku")}
        self.assertLess(q.check_cap(est, 1.0, 15.0), 15.0)
        with self.assertRaises(SystemExit):
            q.check_cap(est, 14.99, 15.0)

    def test_estimate_scales_with_price(self) -> None:
        self.assertLess(q.estimate_usd(10, "haiku"), q.estimate_usd(10, "sonnet"))
        self.assertLess(q.estimate_usd(10, "sonnet"), q.estimate_usd(10, "opus"))

    def test_request_cost(self) -> None:
        c = q.request_cost({"input_tokens": 1000000, "output_tokens": 0}, "haiku")
        self.assertAlmostEqual(c, 0.5)


if __name__ == "__main__":
    unittest.main()
