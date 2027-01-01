# DOCK3 - index tabs v3: the tabs ride the book, black marbled edge, drop - turn - flip open (art/dock2 from 3ff9b5de7)

Designer, verbatim: "on the tags at the top, good with those, but when pulling down, the tags should come with the book. It should be a
fluid motion of tags turning with the incoming book and then flipping open. Let's keep a touch of black marbling edge of the notebook
above the tabs like we are seeing the edge of the actual notebook (maybe actually position the notebook there?)"

Target:
- Parked: keep the tabs exactly as they are. The parked dock IS the real closed comp notebook (NotebookCover / ClosedNotebook art), just
  off the top-right edge and turned sideways. Only a thin black-marbled book edge shows above the tabs; the tabs are attached to the book.
- Open is ONE fluid motion of the book with its tabs attached: (1) drop from the corner, (2) turn upright, tabs turning with it, (3) flip
  open into the open comp book spread at its rest rect. Close is the exact reverse. Ease each phase and blend the phases, no stops between.
- One kit call covering book + tabs + edge: a node (NbTabDock) with set_pose(t) / open(t), t in [0,1], phase boundaries in constants. The
  end state comes immediately when motion is off or headless. Build (PHB5) switches from book_pose to this call; keep book_pose working.
- Existing pieces only: NotebookCover marble, ClosedNotebook / NotebookBook spread, the tabs. The flip may reuse the page-turn /
  notebook_open FX if it fits; name what is used.
Done when:
- D:/rc_tmp/critic/hq/dock3/dock3_sheet.png on the map (plus one fight row), columns parked / mid-drop / mid-turn / flip / open.
- A short animated WebP of the full open on the map, made with Pillow from frames (no ffmpeg).
- Tests: tabs stay attached through t; t=0 matches parked; t=1 is the open rest rect at rot 0; the edge shows when parked.
- QUICK --base 3bc15d788, committed. Stop at 2 h. Report the RESULT block.
