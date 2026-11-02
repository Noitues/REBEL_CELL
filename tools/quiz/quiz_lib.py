"""RQ1 readability quizzes: shared pieces (prompt, request building, cost estimate, grading). Pure functions; no API here.

A quiz item (quiz_items.jsonl, one per line, written by tools/quiz/capture_quiz.gd):
  {id, seed, screen, qid, image, question, truth_source, kind: "choice"|"number",
   options: [{letter, text}] (choice), truth: [letters] (choice) | int (number), tolerance (number)}

Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import base64
import io
import json
import re
from pathlib import Path

SYSTEM_TEXT = (
    "You are a new player looking at this game screen for the first time. Answer from what the screen shows. "
    "Reply with JSON {answer, confidence 1-5, what_on_screen_told_you}."
)
MODELS = {"haiku": "claude-haiku-5-5", "sonnet": "claude-sonnet-5-5", "opus": "claude-opus-5-5"}
PRICE = {"haiku": (0.5, 2.5), "sonnet": (1.5, 7.5), "opus": (2.5, 12.5)}  # $/MTok, Batch API (50 % off)
IMAGE_TOKENS = 1230  # 1280x720 / 750
TEXT_TOKENS = 330  # system + question + options (generous)
OUT_TOKENS = 400  # a short JSON answer (generous)
MAX_TOKENS = 1500  # (a first pass at 400 cut 77 of 466 answers off mid-JSON)
SAFETY = 1.25  # estimate multiplier
CAP_USD = 15.0


def user_text(item: dict) -> str:
    lines = [item["question"]]
    if item["kind"] == "choice":
        lines.append("")
        for o in item["options"]:
            lines.append(f"{o['letter']}) {o['text']}")
        lines.append("")
        lines.append('Reply with JSON only, in one line. "answer" is the single option letter. Keep what_on_screen_told_you to one or two sentences.')
    else:
        lines.append("")
        lines.append('Reply with JSON only, in one line. "answer" is a whole number. Keep what_on_screen_told_you to one or two sentences.')
    return "\n".join(lines)


def encode_image(path: Path) -> tuple[str, str]:
    """(media_type, base64). PNG is re-encoded as JPEG q90 to keep a batch of hundreds of requests under the payload limit."""
    from PIL import Image

    im = Image.open(path).convert("RGB")
    buf = io.BytesIO()
    im.save(buf, "JPEG", quality=90)
    return "image/jpeg", base64.standard_b64encode(buf.getvalue()).decode()


def build_request(item: dict, model_key: str, image_dir: Path) -> dict:
    media, data = encode_image(image_dir / item["image"])
    return {
        "custom_id": f"{model_key}__{item['id']}",
        "params": {
            "model": MODELS[model_key],
            "max_tokens": MAX_TOKENS,
            "system": [{"type": "text", "text": SYSTEM_TEXT, "cache_control": {"type": "ephemeral"}}],
            "messages": [{"role": "user", "content": [
                {"type": "image", "source": {"type": "base64", "media_type": media, "data": data}},
                {"type": "text", "text": user_text(item)},
            ]}],
        },
    }


def estimate_usd(n_requests: int, model_key: str) -> float:
    pin, pout = PRICE[model_key]
    return n_requests * ((IMAGE_TOKENS + TEXT_TOKENS) * pin + OUT_TOKENS * pout) / 1e6 * SAFETY


def check_cap(estimates: dict[str, float], spent: float = 0.0, cap: float = CAP_USD) -> float:
    """Total estimate plus what is already spent; raises SystemExit above the cap."""
    total = spent + sum(estimates.values())
    if total > cap:
        raise SystemExit(f"quiz: estimated ${total:.2f} (spent ${spent:.2f} + {estimates}) is above the ${cap:.2f} cap; refusing to submit")
    return total


def request_cost(usage: dict, model_key: str) -> float:
    pin, pout = PRICE[model_key]
    return ((usage.get("input_tokens") or 0) * pin + (usage.get("cache_creation_input_tokens") or 0) * pin * 1.25
            + (usage.get("cache_read_input_tokens") or 0) * pin * 0.1 + (usage.get("output_tokens") or 0) * pout) / 1e6


def parse_reply(text: str) -> dict:
    """The JSON object in a reply ({} when none parses)."""
    m = re.search(r"\{.*\}", text, re.S)
    if not m:
        return {}
    try:
        obj = json.loads(m.group(0))
    except ValueError:
        return {}
    return obj if isinstance(obj, dict) else {}


def grade(item: dict, reply: dict) -> bool:
    """True when the reply's answer is right: the option letter is one of the truth letters, or the number is within tolerance."""
    ans = reply.get("answer")
    if ans is None:
        return False
    if item["kind"] == "choice":
        m = re.match(r"\s*([A-Za-z])\b", str(ans))
        return bool(m) and m.group(1).upper() in item["truth"]
    m = re.search(r"-?\d+(?:\.\d+)?", str(ans))
    if not m:
        return False
    return abs(float(m.group(0)) - float(item["truth"])) <= float(item.get("tolerance", 0))


def truth_text(item: dict) -> str:
    if item["kind"] == "choice":
        by = {o["letter"]: o["text"] for o in item["options"]}
        return " / ".join(f"{l}) {by[l]}" for l in item["truth"])
    return str(item["truth"])


def answer_text(item: dict, reply: dict) -> str:
    ans = reply.get("answer")
    if ans is None:
        return "(no parsable answer)"
    if item["kind"] == "choice":
        m = re.match(r"\s*([A-Za-z])\b", str(ans))
        if m:
            by = {o["letter"]: o["text"] for o in item["options"]}
            l = m.group(1).upper()
            return f"{l}) {by.get(l, '?')}"
    return str(ans)
