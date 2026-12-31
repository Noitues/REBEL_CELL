# PNA1: ROSTER and ARCHIVE notebooks (NB1-NB6; designer references 2026-11-25)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Record: docs/handoff/playtest/DESIGNER_PT_2026-11-24.md rows NB1-NB6 (target state + what not to do), CY8, HQ8; DECISIONS "Designer
notebook references", "PTN1" (ClosedNotebook ROSTER), "PTH1" (BDossierScreen). References: docs/art_review/notebook_refs/ (look at all six
before starting; "not gospel, a general look to mimic"). Standing look: stickers for things, grease pen for marks, no black circles, no
black grease pen, no walls of text. Kit first: scripts/ui/kit (ClosedNotebook, the sticker kit, KraftTag, ImplantChipDress, post-its,
tape), the operative portraits already in the game.
Base: port-campaign-b (sha in the prompt).

Owns: scripts/ui/kit/closed_notebook.gd (cover look), a shared open-notebook spread for these screens, the HQ dossier screen (renamed
      ARCHIVE), the roster screen the city map's ROSTER notebook opens (find it: the crew dock / MARKET path), their look knobs, captures,
      the tests they move.
Not:  rules (scripts/core, scripts/state); the mainframe SLAP STACK contents (it may reuse the new cover only if it is a pure look knob);
      the stash; city; combat.

Items
1. NB1 cover: ClosedNotebook gets a sticker-bombed cover style (black base, neon graffiti tags and small die-cut stickers drawn from the
   kit / sticker art, seeded and deterministic) with the glowing white label and graffiti title. ROSTER uses it on the city map.
2. NB2: DOSSIER becomes ARCHIVE everywhere (door, key hint, screen title, strings); the ARCHIVE cover in the same style.
3. A shared open-notebook spread: two lined white pages, black cloth spine, slight paper texture; tabs for the sections.
4. ARCHIVE pages from real content (the PTH1 tabs): stickers as die-cut stickers in a grid with a short pen note each (NB3); implants
   taped with tape strips and a colored post-it with the name (NB4); operatives (classes) as taped photos with graffiti names (NB5);
   weapons and talents in the same language (stickers / post-its, pen notes). Hover or select one: its short rule text on a post-it.
5. ROSTER: the crew as taped photos with graffiti names (NB5); selecting one opens their spread (NB6): left = big photo, name, pen notes
   (class, Integrity, station), circled tags; right = their talents as a pen-drawn circuit (chip nodes, colored traces, highlighter on
   taken talents), plus their implants and weapons. Keep the existing moves the current roster screen offers.
6. Text stays short and real: no placeholder or gibberish words; the notes are game data in pen.
Values in look resources; no magic numbers; strings exported. DECISIONS entry "PNA1".

Checks: QUICK=1 commits + run_tests --select (repeat the flag) over every test you touch plus test_pth1_hq_look, test_ptn1_map_pen,
test_s8b_hq_flow, test_sc1_hq_screens, test_b_screens_flow, test_js1_jump_starts, test_visual_lint_static, test_b_campaign_mouse;
no check.py pre, no full suite. Captures via tools/run_windowed.py, one windowed Godot at a time (`-- --jump=hq_ready`). Before handing
back: godot_procs --kill-mine AND no run_tests.py of yours left.
Done when: 1-6 hold; sheet D:/rc_tmp/port_b/pna1/pna1_sheet.png (each reference beside its Godot capture: ROSTER cover, ARCHIVE cover,
sticker pages, implant pages, operative pages, one operative's spread with the talent circuit); commit(s) on port-b/pna1.
Stop when: 3 h -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
