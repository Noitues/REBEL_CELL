# Art slice NB2: closed-notebook cover composition (title box)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Worktree: D:/rc_art/nb2 (branch art/nb2, base bea11f823 = port-campaign-b, NB1 + NB1W merged). Round tag: NB2
Designer 2026-11-28 (DECISIONS "2026-11-28 Designer review of the PZ1 zoom and the NB1W notebook sheet", items 2.2-2.4;
sheet D:/rc_tmp/port_b/nb1w/nb1w_sheet.png), verbatim:
"2.2 ARCHIVE cover: white title box higher; the word ARCHIVE nearer the top of the box. 2.3 ROSTER cover: same as
ARCHIVE. 2.4 SLAP STACK (and every closed notebook): parked at the bottom of the screen, the player sees a thin band of
black marble, then mostly the title box with the large title; never the bottom of the title box; the graffiti never
dominates the title." The ARCHIVE cover is "looking great" otherwise: change only the composition.
Owns: scripts/ui/kit/notebook_art/** (NotebookCover layout, label placement, title fit), its tests, the notebook lab.
Not: ClosedNotebook / NotebookPieces / screens (build's PNC1 owns the slide-up / park / flip motion): seam changes go out
as docs/handoff/art_nb2/NB2_seam.patch if needed.

## Items
- NB2.1 Title box higher: its top edge sits a thin marble band below the cover top (about 4-7 % of cover height);
  the title word sits in the upper part of the box. Keep box size and the label text line.
- NB2.2 Parked view: when a book is parked at the screen bottom (only its top strip shows; find the visible height in
  build's parked hosts: SLAP STACK in the fight and map, ROSTER dock, HQ ARCHIVE), the strip shows marble band + most
  of the title box with the large title; the box bottom is never visible there; no graffiti piece overlaps the title
  word or covers more than a sliver of the box edge. Give each host the visible height it should use if it differs.
- NB2.3 Tests: label top within the band; title word in the upper half of the box; no motif / tag rect intersects the
  title rect, for 8 seeds and both books.
- NB2.4 Sheet D:/rc_tmp/critic/ui/nb2/nb2_sheet.png: NB1W | NB2 for ROSTER, ARCHIVE, SLAP STACK, full cover and the
  parked strip at real screen size (in-place capture), looked at. DECISIONS line.

Done when: QUICK `python tools/dev/check.py pre --base bea11f823` green; test_nb1_notebook_art + new tests green
(-j 1, five FX agents share the machine); schema smoke + validate_content green; sheet exists; tree clean.
Stop when: 90 min, or 30 min without progress -> HANDOFF. Windowed Godot only under godot_slot3.lock.
Report: RESULT block, 10 lines or fewer, with the sheet path, parked heights, any seam patch.
