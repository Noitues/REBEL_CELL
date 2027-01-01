# PTD1: reward + stash look (RW14-RW16, ST2; designer review 2026-11-25)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Record: docs/handoff/playtest/DESIGNER_PT_2026-11-24.md rows RW14, RW15, RW16, ST2 (read them word for word); DECISIONS "Designer
review 2026-11-25", "PTU1". Standing look: no black circles, no black grease pen; credits in red pen "$N" (BCostPen); stickers for
things, grease pen for marks. Kit first: scripts/ui/kit, BCostPen, GreasePencilMark, ImplantChipDress, KraftTag.
Base: port-campaign-b (sha in the prompt).

Owns: scripts/ui/b_reward/* (reward screen, hacker's log, stash), their look knobs, captures under tools/b_capture, the tests they move.
Not:  rules (scripts/core, scripts/state: PTU1 just set the stash's UPGRADE rule; use its moves as they are); mainframe (batch E); city.

Items
1. RW14: reward post-its sized to their text, fewer words (keywords + tags), slightly tilted; the "IMPLANT" line loses " - TAKE 1 OF 2";
   an "OR" in grease pen between the implant options.
2. RW15 / RW16: the hacker's log has no CHALLENGES line and no SEGMENTS HELD line (check first; some may already be gone).
3. ST2: the stash is NOT on the notebook. Looking down into an open cardboard box (flaps showing, slightly angled), the front barely
   seen with big black "STASH" partly legible (printed box lettering, not pen); floor tile around it. Inside: a pile of implants,
   randomly rotated and stacked (seeded, deterministic), the offered one on top with its post-it; a torn composition page leaning on
   the pile with ONE UPGRADE sticker (PTU1's option: picking it opens the deck picker as now); a tilted first-aid kit lower left
   (heal Integrity). Hover any option: grease-pen circle + words ("Implant", "Upgrade", "Heal Integrity"), removed on unhover.
   Options that can't be taken show why (existing whys). Keep the existing moves and TAKE IT flow; mouse and keyboard both work.
4. Textures: build the box, floor tile, torn page and kit from Godot (shader / drawn / existing art-pass pieces). No painted plate.
Values in look resources / config; no magic numbers. DECISIONS entry "PTD1".

Checks: QUICK=1 commits + run_tests --select (repeat the flag) over every test you touch plus test_sc3_reward_screens,
test_ptu1_upgrade_sticker, test_ptc1_hover_zoom, test_b_screens_flow, test_js1_jump_starts; no check.py pre, no full suite.
Captures via tools/run_windowed.py, one windowed Godot at a time. Before handing back: godot_procs --kill-mine AND no run_tests.py of
yours left.
Done when: 1-4 hold; sheet D:/rc_tmp/port_b/ptd1/ptd1_sheet.png (reward before / after; stash before / after; stash hover on each of the
three options; the UPGRADE pick from the stash); commit(s) on port-b/ptd1.
Stop when: 2.5 h -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
