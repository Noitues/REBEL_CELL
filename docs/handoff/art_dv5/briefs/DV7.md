# DV7 — notebook doctrine wheel, round 3 (two fixes on DV6)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: worktree D:/rc_art/dv5, branch art/dv5 (DV6 = f103a01ae; code tools/b_capture/dv5/dv6_sketch.gd,
dv6_sketch.tscn, make_sheet_dv6.py; notes docs/handoff/art_dv5/DV6_NOTES.md). DV6 sheet D:/rc_tmp/critic/dv6/dv6_sheet.png.
Ruling: art-pass docs/DECISIONS.md entry "Notebook doctrine wheel: hub letters and weak stencils (DV6 -> DV7)".
Owns: tools/b_capture/dv5/* (new dv7_* files or edits to dv6_*), docs/handoff/art_dv5/DV7_NOTES.md. Not: scripts/ui/kit/*.

Items:
1. Hub "/root" letters pure white (#FFFFFF core), keep the graffiti spray lettering, black splat, overspray and drips.
2. LEAK and HARDLINE: draw purpose-made stencil motifs (bold silhouettes, 2-3 stencil bridges, readable at 1x on the
   wheel) in place of the HqStickerKit-derived shapes. Same meaning as the kit motif. Black, spray edges + drips like the
   other four. No people, no red.
Everything else stays as DV6.

Deliver: same frames as DV6 (f1_wheel_full, f3_page_doctrine, c1_piece, c3_beside_talent, 2x wheel crop). Sheet
D:/rc_tmp/critic/dv7/dv7_sheet.png: top strip DV6 | DV7, plus a 1x and 3x row of all six stencils side by side.

## Done when / Stop when
Sheet exists, both items visible. Windowed only via tools/run_windowed.py holding D:/rc_tmp/critic/godot_slot3.lock
(noclobber, own tag, remove only if yours). QUICK `python tools/dev/check.py pre --base 432a0c8f9` green;
`QUICK=1 git commit`. Never run python with cwd D:/rc_tmp. Stop at 75 min or 40 min without progress -> HANDOFF.
Report: RESULT block <= 10 lines.
