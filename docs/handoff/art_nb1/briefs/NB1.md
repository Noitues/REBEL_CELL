# Art slice NB1: ROSTER / ARCHIVE notebook look kit

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Worktree: D:/rc_art/notebook_nb1 (branch art/notebook-nb1, base 017f18c08). Round tag: NB1
Request: docs/handoff/playtest/briefs/ART_NB1.md (read it all). References: docs/art_review/notebook_refs/nb_ref_1..6.
Current Godot: D:/rc_tmp/port_b/pna1/pna1_sheet.png. Target rows: docs/handoff/playtest/DESIGNER_PT_2026-11-24.md NB1-NB6.
Rulings (designer 2026-11-25, art-pass A-225): title letters = Sedgwick Ave Display (OFL, already in assets/fonts with
OFL_SedgwickAveDisplay.txt); fill, outline and drips are Godot effects. References are a general look, not gospel.
Owns: new files under scripts/ui/kit/notebook_art/, shaders/kit/notebook_*, assets/ui/notebook/, a lab under
tools/art_pipeline/notebook_lab/, the font's .import, assets/fonts/README.md, tests for the new pieces.
Not: screens (scripts/ui/screens/*), scripts/core, scripts/state, existing kit classes (closed_notebook, graffiti_scrawl,
drip_button, GreasePencilMark): build wires the swap slots. If a slot needs an API, write it in the report.

## Items (one commit each)
- NB1.1 Title: the font imported MSDF like the others (assets/fonts/README.md, test_art_w1_tokens); a GraffitiTitle
  piece: pink -> cyan gradient fill, white outline + dark outer outline, a few controlled drips (seeded, deterministic,
  same text same drips), readable at title size. Test: deterministic drips, no global RNG.
- NB1.2 Cover layer for ROSTER and ARCHIVE: generated sticker-bomb on black (neon tags at several sizes/angles,
  spray drips, a few big die-cut stickers), portrait book with cloth spine, label box (white, rounded, neon glow) left
  clear. Tags use game words only (corp names, slang already in content); no placeholder words (UNIT_734), no figures.
- NB1.3 Page pieces: lined paper, cloth spine, tape strips, post-its (4-5 colors), instant-photo frame, highlighter
  swipe. Pen arrows/circles: say if GreasePencilMark already covers them; add only what it does not.
- NB1.4 Implant chip art (pins, 3-4 colorways, readable at ~120 px, ref 4) and pen-circuit pieces (chip nodes with pins,
  hand-drawn traces, ref 6).
- NB1.5 Lab + capture (one windowed Godot: hold D:/rc_tmp/critic/godot_slot3.lock, create then delete; at most 2
  headless Godot processes while build runs its own): cover, sticker page, implant page, talent page in place at
  1920x1080 to D:/rc_tmp/critic/ui/nb1/, plus one sheet: reference | current Godot | new art.
- NB1.6 DECISIONS entry (pieces, swap-slot each fills, font licence).
Everything is drawn by Godot code or shaders (A-202): no PIL / external images.

Done when: QUICK `python tools/dev/check.py pre --base 017f18c08` green; new tests in tests/test_manifest.json and green
via `python tools/run_tests.py -j 2 --select <name>`; schema smoke + validate_content green; the sheet exists.
Stop when: 3 h, or 40 min without progress -> HANDOFF. Kill only processes you started.
Report: RESULT block, 15 lines or fewer, with the sheet path and the slot API each piece offers.
