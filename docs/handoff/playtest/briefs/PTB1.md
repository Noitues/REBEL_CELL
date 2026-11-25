# PTB1: four bugs from the designer playtest 2026-11-24

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md (CB28) and screens.md (the rest)
Record: docs/handoff/playtest/DESIGNER_PT_2026-11-24.md (ids below). Base: port-campaign-b 12410be35.

Owns: the code each bug lives in (find it); tests for CB28 (rule-bearing) and one flow test per UI bug
Not: any other playtest item (the strip pass, nudge arrows CB25, forecast, cinematics come later; do not start them)

Items
1. CB23: after a NUDGE (its +/- click) the next drawn sticker sits under the cursor and only right-click / ESC spam frees it.
   Target: drawn stickers go to the sticker sheet, never to the cursor; the hand is empty after the nudge resolves.
2. CB24: ESC with nothing being dragged opens the menu (today it does nothing). ESC while dragging still cancels the drag.
3. CB28: a draw effect (e.g. FORTIFY) draws whenever the draw pile OR the discard pile has cards: empty draw pile =
   shuffle the discard pile into the draw pile (via the fight's RngService stream), then draw. No draw only if both are empty.
   Check whether the core already does this and the bug is elsewhere (preview vs real result must match: rule 6).
4. NR15: rain in the netrun street view falls as slanted lines (designer screenshot: long diagonal streaks over the
   DUMPLINGS sign). Target: rain reads as rain at the street camera (short near-vertical streaks). Find the cause (camera
   angle vs particle direction, streak stretch, the LIFE4 motion changes) and fix it.

Checks: QUICK=1 commits + your test scripts via run_tests --select; no check.py pre. One windowed Godot at a time.
Before handing back: godot_procs --kill-mine and no run_tests.py of yours left.
Done when: 1-4 fixed with tests (CB28 rule test; CB23 / CB24 flow test), a before/after crop of the rain at
D:/rc_tmp/port_b/ptb1/rain.png, commit on port-b/ptb1, DECISIONS entry "PTB1".
Stop when: 90 min -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
