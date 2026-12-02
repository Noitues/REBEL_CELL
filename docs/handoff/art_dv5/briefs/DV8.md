# DV8 — notebook doctrine wheel, round 4 (two fixes on DV7)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: worktree D:/rc_art/dv5, branch art/dv5 (DV7 = 415267e54; code tools/b_capture/dv5/dv7_sketch.gd, dv7_sketch.tscn,
make_sheet_dv7.py). DV7 sheet D:/rc_tmp/critic/dv7/dv7_sheet.png.
Ruling: art-pass docs/DECISIONS.md entry "Notebook doctrine wheel round 3 review (DV7 -> DV8)".
Owns: tools/b_capture/dv5/* (new dv8_* files), docs/handoff/art_dv5/DV8_NOTES.md. Not: scripts/ui/kit/*.

Items:
1. LEAK stencil = the drop only: remove the pipe/flange bars. Make the drop big (fill ~60 % of the piece height),
   keep stencil bridge + splash ticks + spray edge + drips. Must not read as a face.
2. Remove every spiral-notebook edge (perforation holes, ruled spiral strip): all pieces plain torn paper.
Everything else stays as DV7.

Deliver: same frames as DV7. Sheet D:/rc_tmp/critic/dv8/dv8_sheet.png: top strip DV7 | DV8 (2x), f1 at 1x, and a
1x + 3x row of all six stencils.

## Done when / Stop when
Sheet exists, both items visible. Windowed only via tools/run_windowed.py holding D:/rc_tmp/critic/godot_slot3.lock
(noclobber, own tag, remove only if yours). QUICK `python tools/dev/check.py pre --base 432a0c8f9` green;
`QUICK=1 git commit`. Never run python with cwd D:/rc_tmp. Stop at 60 min or 30 min without progress -> HANDOFF.
Report: RESULT block <= 10 lines.
