# Art slice NB1c: notebook art, third round

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Worktree: D:/rc_art/notebook_nb1 (branch art/notebook-nb1, head 74f345297 + this brief). Round tag: NB1c
Ruling (designer 2026-11-26, on D:/rc_tmp/critic/ui/nb1b/nb1b_sheet.png): "One more round" on the weak points below.
Owns / Not: as NB1.md / NB1b.md (no edits to NotebookLook / NotebookPieces / ClosedNotebook / screens; patches only).

## Items (one commit each)
- NB1c.1 Cover = graffiti TAG wall, not an icon wall (nb_ref_1 / nb_ref_2): most of the area is overlapping tag words and
  throw-ups in the graffiti face (GraffitiPaint, many sizes / angles / colours, some outlined, some flat spray), with
  spray splats, drips and a few circuit / glitch blocks; icon die-cut stickers become a minority accent (about 10-15 %).
  Game words only. Label box clear.
- NB1c.2 ROSTER and ARCHIVE covers clearly different at a glance (different seed, a different lead hue mix / layout).
- NB1c.3 Drips read as running paint: tapered from a wider root at the letter, varied lengths, a rounded bead at the
  end, some short, a few long; still thin and in the outline colour. Same in GraffitiPaint and GraffitiTitle.
- NB1c.4 GraffitiTitle node gets the wildstyle-lite form GraffitiPaint has (same look either path).
- NB1c.5 In-place proof: for the capture only, apply NB1b_cover_slot.patch and a draw_graffiti -> GraffitiPaint hook
  patch in a throwaway state, capture the real ROSTER and ARCHIVE covers and the real implant page, then revert. Commit
  the hook patch as docs/handoff/art_nb1/NB1c_graffiti_hook.patch. Roster-book chips (die 44): report the smallest die /
  post-it size build should use so names read (no art fix needed if the answer is a build size change).
- NB1c.6 Sheet D:/rc_tmp/critic/ui/nb1c/nb1c_sheet.png: reference | NB1b | NB1c for ROSTER cover, ARCHIVE cover, title
  close-up, implant page; DECISIONS line.

Done when: QUICK `python tools/dev/check.py pre --base 2317a9558` green; test_nb1_notebook_art green via run_tests -j 2
--select; schema smoke + validate_content green; the sheet exists; the tree is clean (no probe files, patches reverted).
Stop when: 2 h, or 30 min without progress -> HANDOFF. One windowed Godot under godot_slot3.lock, at most 2 headless.
Report: RESULT block, 12 lines or fewer, with the sheet path and the patches build must apply.
