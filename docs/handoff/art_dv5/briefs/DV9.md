# DV9 — HQ cohesion test: the doctrine-wheel paint look on the other notebooks (mock-up)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: worktree D:/rc_art/dv5, branch art/dv5 (DV8 = eddf14e0f; painter code tools/b_capture/dv5/dv8_sketch.gd).
DV8 sheet D:/rc_tmp/critic/dv8/dv8_sheet.png (f1 = wheel on the HQ screen).
Ruling: art-pass docs/DECISIONS.md entry "Notebook doctrine wheel round 4 accepted for a cohesion test (DV8 -> DV9)".
Owns: tools/b_capture/dv5/dv9_* (new files), docs/handoff/art_dv5/DV9_NOTES.md. Not: scripts/ui/kit/*, any game scene.

Question the sheet must answer: does the HQ screen hold together if the spray-paint / drip / torn-paper look is the
"cell's own notebooks" material, or is it too loud?

Items:
1. Find the HQ notebooks in the game (the doctrine wheel cover, ARCHIVE, ROSTER, the sticker-stack notebook; grep
   closed_notebook.gd / NotebookCover users). If one does not exist as a notebook, say so in the notes, do not invent it.
2. Paint them in the DV8 language, one shared density: torn-paper labels/patches with layered spray, black stencil
   marks, drips sampling their start colour, fine marble covers. Titles in the same sprayed graffiti hand as "/root"
   (white core). Keep their content and placement.
3. Keep unchanged: neon UI chrome (panels, buttons, credits, tabs), crew card, stickers (stickers sit on top of paint,
   never painted, never holo). No people, no red except existing price text, no talent fills.
4. If an opened notebook page exists (archive / roster / sticker stack page), show one opened page with the same
   treatment on its torn-paper items.

Deliver: frames 1280x720 rendered in Godot. Sheet D:/rc_tmp/critic/dv9/dv9_sheet.png:
row 1 HQ today (wheel only painted, = DV8 f1) | HQ with all notebooks painted; row 2 2x crops of each notebook
before | after; row 3 one opened page. Plus a greyscale copy of the row-1 right frame to judge loudness.
Notes: which notebooks exist, what would need a kit (NEEDS), and your honest read on cohesion (3 lines).

## Done when / Stop when
Sheet exists with all rows. Windowed only via tools/run_windowed.py holding D:/rc_tmp/critic/godot_slot3.lock
(noclobber, own tag, remove only if yours). QUICK `python tools/dev/check.py pre --base 432a0c8f9` green;
`QUICK=1 git commit`. Never run python with cwd D:/rc_tmp. Stop at 2 h or 45 min without progress -> HANDOFF.
Report: RESULT block <= 10 lines.
