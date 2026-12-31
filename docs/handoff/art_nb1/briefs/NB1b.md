# Art slice NB1b: notebook art fixes after the designer's first look

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Worktree: D:/rc_art/notebook_nb1 (branch art/notebook-nb1, head d0319230f + this brief). Round tag: NB1b
Ruling (designer 2026-11-26, on D:/rc_tmp/critic/ui/nb1/nb1_sheet.png): "Yes, fix them" (the three faults below).
Owns / Not: as NB1.md (do not edit NotebookLook / NotebookPieces / screens; report API gaps).

## Items (one commit each)
- NB1b.1 Cover through the slot renders as a plain white rectangle (sheet bottom row, nb1_slots.png). Find why (bake
  output, import, alpha, how cover_art_path is drawn over the cover body) and fix on the art side. If only build can fix
  it, give the exact patch in the report. Proof: the real ROSTER / ARCHIVE screen with the slot set shows the sticker-bomb.
- NB1b.2 Cover is too sparse vs nb_ref_1 / nb_ref_2: make it a dense wall of overlapping neon tags (many sizes, angles,
  layered, little black showing), spray drips and splats, smaller die-cut stickers spread across the whole cover (not
  clustered at the bottom), label box still clear. Bake one cover per notebook (ROSTER, ARCHIVE seeds differ); the slot
  takes one path, so report the slot change needed for two.
- NB1b.3 Chip names are cut off ("BUFFERED C", "CHAIN REAC", "CLUSTER PA"): full names must fit (wrap to two lines or
  shrink to fit inside the post-it; no ellipsis). Test: the longest implant name in content fits.
- NB1b.4 Recapture (godot_slot3.lock, at most 2 headless Godot): new sheet D:/rc_tmp/critic/ui/nb1b/nb1b_sheet.png
  (reference | NB1 | NB1b) for cover, implant page and the slot row; DECISIONS line.

Done when: QUICK `python tools/dev/check.py pre --base 2317a9558` green; test_nb1_notebook_art and new tests green via
run_tests -j 2 --select; schema smoke + validate_content green; the sheet exists.
Stop when: 90 min, or 30 min without progress -> HANDOFF. Kill only processes you started.
Report: RESULT block, 12 lines or fewer, with the sheet path and any build patch.
