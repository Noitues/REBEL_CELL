# DOCK1 — sketch sheet: four ways into the comp notebooks (art-pass A-227, item C)

Designer, 2026-11-29 (words kept): "The docked roster and archive look off. You matched my direction, just need a new
design. Love the comp notebook approach, but getting to it in a visual and thematic way is awkward. Open to ideas."
The open comp notebook stays. Only the parked dock (today: R ROSTER / A ARCHIVE books parked at the screen edge,
scripts/ui/b/b_hud_books.gd, scripts/ui/kit/notebook_stage.gd) gets a new design. SKETCHES ONLY: nothing goes into game code.

Base: adfc271da (port-campaign-b). Branch art/dock1, worktree D:/rc_art/dock1.
Rules: docs/process/agent_rules/common.md.

## The four options (same screen for all: the campaign map with the HUD, 1920x1080)
1. Index tabs: two colored index tabs (ROSTER, ARCHIVE; R / A key hint) stick out of the screen edge; the book itself
   sits off screen and slides in when opened.
2. Messenger bag: a canvas messenger bag at a screen corner with both comp books poking out of it.
3. Rubber-banded stack: the two books' spines stacked on the desk edge, held by a rubber band, spine labels readable.
4. Bulldog clip: a bulldog clip / clipboard at the edge, only the clip and the books' tabs showing.
For each: a "parked" frame and a "half out / hovered" frame. Key hints R and A visible. Zine look: stickers, grease pen,
real comp-book marbled covers (reuse NotebookCover.generate), no people or faces, no new red, US spelling.

## How
Build the sketches in Godot (A-202): a small sketch tool tools/b_capture/dock1_sketch.gd that composites a real map
capture with each option drawn procedurally (NotebookCover for the books; simple procedural bag / band / clip drawing is
fine — sketch fidelity, not final art). Capture via tools/run_windowed.py only (one windowed Godot, lock
D:/rc_tmp/critic/godot_slot3.lock).

## Owns / Not
Owns: tools/b_capture/dock1_sketch.gd (+ any helper under tools/b_capture/dock1/). Not: everything else (no game code).

## Done when
- D:/rc_tmp/critic/hq/dock1/dock1_sheet.png: one sheet, 4 rows (options 1-4) x 2 columns (parked | half out), each
  labelled with the number and a one-line plain description. Individual frames beside it.
- Committed on art/dock1. No QUICK needed beyond confirming the tool parses (it is a tool, not game code).

## Stop when
90 min, or 100k context, or 30 min without progress -> report HANDOFF.

Report: the RESULT block of common.md, <= 10 lines, with the sheet path and the sha.
