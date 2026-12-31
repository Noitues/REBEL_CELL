# Art slice NB1g: notebook art, seventh round (shader drips)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Worktree: D:/rc_art/notebook_nb1 (branch art/notebook-nb1, head f7925e5d1 + this brief). Round tag: NB1g
Ruling (designer 2026-11-26, on D:/rc_tmp/critic/ui/nb1f/nb1f_sheet.png), verbatim:
"Another round. Beside your fixes, ensure drips are attached to the letter, look at the drips under the A in ARCHIVE
and how they arent attached. Wondering if we just make the drip effect a shader pass instead so it can act on a per
pixel basis. Your call on best way to achieve the result. Also on the drips make the drops a little smaller still"
"Your fixes" = the two open points from NB1f: marble grain, big images.
Orchestrator's call on method: drips become a per-pixel shader pass (see NB1g.3). Everything stays procedural.
Owns / Not: as NB1f.md (no edits to NotebookLook / NotebookPieces / ClosedNotebook / screens; patches only).

## Items (one commit each where files allow)
- NB1g.1 Marble grain: real composition-notebook marble, a fine, tight black-and-white speckle / vein pattern
  (high-frequency, many small white flecks and thin veins on black, mostly black), not large grey camo blobs. Seeded,
  by code / shader.
- NB1g.2 Big images: every cover (every seed) gets 1-3 big painted anchors at 22-32 % of cover width (skull, robot head,
  mech mask class), like nb_ref_1/2. Test over 8 seeds: each has at least one >= 22 %.
- NB1g.3 Drips as a shader pass: render the title word (fill + outline) once to a texture (SubViewport or Image,
  cached per text/size/seed), then a canvas_item shader draws drips per pixel from the letter alpha: for each pixel,
  look up its column's seeded drip (clumps 2-4 + singles, varied length) and only draw it if the column has letter
  pixels directly above, starting from that column's lowest letter pixel. Drips are thus always attached (no floating
  roots, e.g. under the A's open counter / legs). Thin, outline colour, smaller bead than NB1f. Same pass for titles
  and cover tags that drip. Test: from the rendered title image, every drip pixel run connects upward to a letter pixel
  (ROSTER, ARCHIVE, 3 operative names); deterministic hash. If a SubViewport makes ClosedNotebook / screens need a
  change, put it in a patch.
- NB1g.4 Sheet D:/rc_tmp/critic/ui/nb1g/nb1g_sheet.png: reference | NB1f | NB1g for ROSTER and ARCHIVE covers, a title
  close-up of ARCHIVE (the A) at 2x, and a 4-seed ROSTER strip; in-place capture with patches in a throwaway state,
  then reverted; DECISIONS line.

Done when: QUICK `python tools/dev/check.py pre --base 2317a9558` green; test_nb1_notebook_art green via run_tests -j 2
--select; schema smoke + validate_content green; the sheet exists; the tree is clean.
Stop when: 2.5 h, or 30 min without progress -> HANDOFF. One windowed Godot under godot_slot3.lock, at most 2 headless.
Report: RESULT block, 12 lines or fewer, with the sheet path, how the drip shader is wired, and the patches in order.
