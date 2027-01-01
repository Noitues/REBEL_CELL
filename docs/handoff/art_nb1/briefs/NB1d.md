# Art slice NB1d: notebook art, fourth round

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Worktree: D:/rc_art/notebook_nb1 (branch art/notebook-nb1, head a04416ee9 + this brief). Round tag: NB1d
Ruling (designer 2026-11-26, on D:/rc_tmp/critic/ui/nb1c/nb1c_sheet.png): "One more round" on the points below.
Earlier designer words on drips still stand: "thinner, more of them and match the outline color."
Owns / Not: as NB1c.md (no edits to NotebookLook / NotebookPieces / ClosedNotebook / screens; patches only).

## Items (one commit each where files allow)
- NB1d.1 Drips: MORE of them (NB1c has 5 on ROSTER, fewer than NB1b's 7). Target about 1.5-2 per letter, many short,
  some mid, a few long, roots spread along the letter bottoms (nb_ref_1 ROSTER title). Keep thin, tapered, beaded, in the
  outline colour. Test: drip count per letter in range, deterministic.
- NB1d.2 Cover titles fill the label box like the reference (title about 75-85 % of the label width, title sits in the
  upper part with the small text line below). If size is set by build code, give the patch (extend
  NB1c_graffiti_hook.patch or a new NB1d patch), and prove it in the in-place capture.
- NB1d.3 Cover wall fills edge to edge: no bare black at the sides or around the label (reference shows none). Fill the
  side strips and the band around the label glow with tags, splats and glitch blocks; the label's glow edge stays clear
  and readable. Test: empty-cell share on the cover (excluding the label) under the current bound or tighter.
- NB1d.4 Sheet D:/rc_tmp/critic/ui/nb1d/nb1d_sheet.png: reference | NB1c | NB1d for ROSTER cover, ARCHIVE cover, title
  close-up (in-place capture with the patches applied in a throwaway state, then reverted); DECISIONS line.

Done when: QUICK `python tools/dev/check.py pre --base 2317a9558` green; test_nb1_notebook_art green via run_tests -j 2
--select; schema smoke + validate_content green; the sheet exists; the tree is clean.
Stop when: 90 min, or 30 min without progress -> HANDOFF. One windowed Godot under godot_slot3.lock, at most 2 headless.
Report: RESULT block, 12 lines or fewer, with the sheet path, drip count per title, and the patches build must apply.
