# Art slice NB1l: merge check, poster header fix, combined category sheet

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Worktree: D:/rc_art/notebook_nb1 (branch art/notebook-nb1, head 439c7e89e = NB1k-a..d merged + this brief). Round tag: NB1l
Owns: motifs/rebel.gd (header fix only), scripts/ui/kit/notebook_art/ fixes needed for the merged tree to pass, lab /
capture tools under tools/art_pipeline/notebook_lab/. Not: other motif art, NotebookLook / NotebookPieces / ClosedNotebook /
screens (patches only). Do not change the corporate seal (designer decision pending).

## Items
- NB1l.1 The merged tree passes: QUICK check, test_nb1_notebook_art (12 categories), schema smoke, validate_content.
- NB1l.2 rebel wanted_poster: the header word renders as garbled glyph boxes (D:/rc_tmp/critic/ui/nb1k/a_board.png, the
  "WANTED"-style strip). Make it read as a clean word (WANTED or a game word): the Sedgwick / title face needs a warmed
  font (NbFontWarm) or draw it with a face that is always ready. Check at hero and mid.
- NB1l.3 Combined sheet D:/rc_tmp/critic/ui/nb1l/nb1l_sheet.png: one board per category for all 12 (every type at its
  biggest tier and small, category name and its words listed), then 12 ROSTER covers, one led by each category, WITH
  the titles (apply the four build patches NB1b..NB1e in a throwaway state for the capture, then revert). Also the
  hero skull teeth at 2x. Split into 2-3 PNGs if one gets too tall (nb1l_sheet_1.png ...).
- NB1l.4 DECISIONS line.

Done when: the checks above green; sheet(s) exist; tree clean.
Stop when: 90 min, or 30 min without progress -> HANDOFF. One windowed Godot under godot_slot3.lock, at most 2 headless.
Report: RESULT block, 10 lines or fewer, with sheet paths and type count per category.
