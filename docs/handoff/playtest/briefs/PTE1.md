# PTE1: mainframe (shop) look (MF1-MF6; designer review 2026-11-25)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Record: docs/handoff/playtest/DESIGNER_PT_2026-11-24.md rows MF1-MF6 (read word for word); DECISIONS "Designer review 2026-11-25",
"PTU1", "PTD1". Standing look: no black circles, no black grease pen; credits in red pen "$N" via BCostPen ($0, never FREE); sticker RAM
cost = cobalt number. Kit first: scripts/ui/kit, BCostPen, KraftTag, ImplantChipDress, BStashLook (PTD1's cardboard box: reuse it).
Base: port-campaign-b (sha in the prompt).

Owns: scripts/ui/b/b_offer_view.gd and its look pieces, the shop's deck picker / notebook, captures under tools/b_capture, the tests
      they move.
Not:  rules (scripts/core, scripts/state; PTU1 set the UPGRADE sticker and removed the free move: use the moves as they are); the
      stash / reward (PTD1); city; HQ.

Items
1. MF1: no deck strip at the bottom. A closed composition notebook labelled "SLAP STACK" sits there; clicking it opens it to the deck
   pages (the existing deck picker / remove / transform flow, now inside the notebook). Closing returns to the pegboard.
2. MF2: the pegboard holds two rows of stickers for sale, smaller stickers (all the offer's stickers fit, no overlap).
3. MF5 (view): the UPGRADE sticker sits on the pegboard beside the two rows (where the implant is now). Clicking it arms it; picking
   a sticker in the SLAP STACK upgrades it (PTU1's move). Its price in red pen "$N".
4. MF6: implants move to a cardboard box of parts (BStashLook's box style) where the "1 FREE MOVE" panel was, each implant with its
   post-it and red "$N".
5. MF3 / MF4: sweep the mainframe for black circles and black pen; no pen loop around any price tag.
6. The clerk window / PAY AT THE WINDOW panel stays unless it collides; mouse and keyboard both still reach every move.
Values in look resources; no magic numbers. DECISIONS entry "PTE1".

Checks: QUICK=1 commits + run_tests --select (repeat the flag) over every test you touch plus test_b_shop_big_deck,
test_r5_shop_c2_art, test_ptu1_upgrade_sticker, test_ptc1_hover_zoom, test_b_screens_flow, test_js1_jump_starts,
test_visual_lint_static; no check.py pre, no full suite. Captures via tools/run_windowed.py, one windowed Godot at a time. Before
handing back: godot_procs --kill-mine AND no run_tests.py of yours left.
Done when: 1-6 hold; sheet D:/rc_tmp/port_b/pte1/pte1_sheet.png (mainframe before / after; SLAP STACK open; UPGRADE armed + picked;
implant box hover); commit(s) on port-b/pte1.
Stop when: 2.5 h -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
