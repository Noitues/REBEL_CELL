"""Which game a playtest batch targets: `main` (the shipped wheel game, the default) or `v2` (Shifting Waves, Tide raids).

    --game v2   on roll_testers.py, run_batch.py and harness.py

A game profile changes four things and nothing else:
  1. the roster: personas.json "games.<game>" overlays tier coaching and close-ups, persona bios, focuses and quirks;
  2. the brief and the report template (the tester's vocabulary and checklist);
  3. the route names (`v2_new_campaign`, `v2_to_netrun`, ...; keyboard routes, `routes/_keys/`, see routes.py);
  4. the harness rules text (no wheels, no Perfects) and the extra Godot arguments (REBEL_PLAYTEST_GAME_ARGS).

The batch's game is written to batch.json, so `run_batch.py --resume` and the harness follow it. Black-box rule: the
vocabulary here is the names of things on the screen (for reports), never rules.

Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import copy
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
TEMPLATES = ROOT / "docs" / "process" / "templates"

# v2 port S10: on branch game-v2 the wheel game is deleted (its profile read deleted tools: tools/agent/replay_audit.gd,
# the wheel routes), so v2 is the only game here and the default. `V1_GAME` names the old game for the code paths that
# still tell them apart (main keeps its own copy of this file with both games).
V1_GAME = "main"
DEFAULT_GAME = "v2"
GAMES: dict[str, dict] = {
    "v2": {
        "label": "game v2 (Shifting Waves, Tide raids)",
        "build_name": "game-v2",
        "route_prefix": "v2_",
        "template": "CLAUDE_PLAYTEST_FEEDBACK_V2.md",
        # Extra Godot arguments for the v2 build. None while the shipped config launches wheel netruns until the S7
        # campaign path; if S7 adds a launch switch, put it here (or set REBEL_PLAYTEST_GAME_ARGS, which is added after).
        "game_args": [],
        # PB-V2-002: v2 testers learn their own playbook; the shared playbook.json was learned on the wheel game.
        "playbook": "playbook_v2.json",
        # Designer 2026-10-30: the v2 slice has no tutorial (PB-V2-004a's brief still sent a tester to look for one).
        "has_tutorial": False,
    },
}

# Lines of harness.RULES that talk about the wheel game, and what a v2 tester reads in their place.
RULES_V2 = (
    ("a spin or nudge, SEND IT,", "a card played, a turn ended,"),
    ("FIGHT won|lost turns=N hp_lost=N perfects=N (your own Perfects\n  you saw land), then anything else about the fight.",
     "FIGHT won|lost turns=N hp_lost=N perfects=0 (write perfects=0), then\n  anything else about the fight."),
)
# The fight's keys, for the --raw-input rules only (our own probes); GA1 testers play through game moves and read no keys.
KEYS_V2 = (
    "\n- In a fight the keys are: 1-9 pick a card, Tab moves between targets, Enter plays, Space ends the turn, Z undoes "
    "one play, Shift+Z or Backspace rewinds the turn, Esc puts a card back. Anything without a key (the SET step "
    "buttons, tapping a slice) needs the mouse.\n"
)


def playbook_path(game: str) -> Path:
    """The playbook a batch of `game` reads and the judge merges into (the wheel game keeps playbook.json)."""
    return ROOT / "docs" / "playtest" / "claude" / GAMES.get(game, {}).get("playbook", "playbook.json")


def check(game: str) -> str:
    if game not in GAMES:
        raise SystemExit("games: unknown game %r (have %s)" % (game, ", ".join(sorted(GAMES))))
    return game


def route_name(base: str, game: str) -> str:
    """`to_netrun` -> `v2_to_netrun` for v2; names that already carry the prefix are kept."""
    pre = GAMES[check(game)]["route_prefix"]
    return base if (not pre or base.startswith(pre)) else pre + base


def template_path(game: str) -> Path:
    return TEMPLATES / GAMES[check(game)]["template"]


def game_args(game: str) -> list[str]:
    return list(GAMES[check(game)]["game_args"]) + [a for a in os.environ.get("REBEL_PLAYTEST_GAME_ARGS", "").split() if a]


def apply_roster(roster: dict, game: str) -> dict:
    """The roster for `game`: a deep copy with the personas.json `games.<game>` overlay applied (main = unchanged)."""
    out = copy.deepcopy(roster)
    ov = roster.get("games", {}).get(check(game))
    if not ov:
        return out
    for tier, patch in ov.get("tiers", {}).items():
        out["tiers"][tier].update(patch)
    # GA1: `drop_personas` removes personas (keyboard_only: testers play through game moves, never keys).
    out["personas"] = [p for p in out["personas"] if p["id"] not in ov.get("drop_personas", [])]
    by_id = {p["id"]: p for p in out["personas"]}
    for pid, patch in ov.get("personas", {}).items():
        by_id[pid].update(patch)
    fo = ov.get("focuses", {})
    out["focuses"] = [f for f in out["focuses"] if f["id"] not in fo.get("drop", [])]
    for rep in fo.get("replace", []):
        out["focuses"] = [rep if f["id"] == rep["id"] else f for f in out["focuses"]]
    out["focuses"] += fo.get("add", [])
    swap = ov.get("quirks", {}).get("replace", {})
    out["quirks"] = [swap.get(q, q) for q in out["quirks"]]
    return out


def rules_text(rules: str, game: str) -> str:
    """The harness's system rules for `game`."""
    if check(game) != "v2":
        return rules
    for a, b in RULES_V2:
        if a not in rules:
            raise SystemExit("games: harness.RULES no longer contains %r; update RULES_V2" % a[:40])
        rules = rules.replace(a, b)
    marker = "- Cards cannot be dragged: click the card, then click its target.\n"
    return rules.replace(marker, marker.rstrip("\n") + KEYS_V2, 1) if marker in rules else rules


def vocabulary(roster: dict, game: str) -> list[str]:
    return list(roster.get("games", {}).get(check(game), {}).get("vocabulary", []))
