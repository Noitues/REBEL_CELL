# DV6 — notebook doctrine wheel, round 2 (art-pass mock-up)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: worktree D:/rc_art/dv5, branch art/dv5 (round 1 = 94264b01a; code tools/b_capture/dv5/, notes
docs/handoff/art_dv5/DV5_NOTES.md). Round 1 sheet: D:/rc_tmp/critic/dv5/dv5_sheet.png.
Reference board (mood): D:/rc_art/art-pass/docs/handoff/art_dv5/ref/designer_gemini_doctrine_concepts.webp
("Ritual Sticker Bomb" bottom middle = paint style; "Concept 3" top right = paper cutouts).
Designer review 2026-12-01, verbatim, and the target states: art-pass docs/DECISIONS.md entry "Designer review of the
notebook doctrine wheel (DV5 -> DV6)". Every one of the 11 points + the /root point must land:

1. Paint: each wedge is layered splattered spray paint (3-5 layers: base mist, splatter dots, overspray), tones of one
   hue family or close / complementary hues per wedge, never a flat fill. Neon, loud. No red; avoid the exact talent fills.
2. Icons: stencil spray-painted (stencil bridges, soft overspray halo, slight speckle), not crisp vector lines.
   Our six doctrine motifs (HqStickerKit) as the stencil shapes.
3. Drip pass on the icons and on the bottom (gravity-down, screen-down) edge of every wedge; each drip
   samples the colour of the pixel it starts from. Reuse the game's existing drip look (scripts/ui/kit/drip_button.gd,
   graffiti_scrawl.gd; read them) as a pass/shader in capture code; do not edit the kits.
4. Clear divisions between wedges (gap showing the marble + torn paper edges).
5. Marble: much finer scale (as if round 1's cover were zoomed out); see scripts/ui/kit/closed_notebook.gd for the game's
   composition-notebook look.
6. No white title box on the notebook.
7. Wheel centred on the marbled area, not overlapping the black binding/spine.
8. Each wedge background is a torn piece of paper; some torn from a spiral notebook (perforation holes / ragged spiral edge).
9. No sub-wedge strips or segments: just the base wedge art. (Integrity display is reopened; do not draw it.)
10. No upgrade stickers (circle, stars).
11. Icons all black; no white anywhere on the icons.
12. Hub: "/root" in sprayed graffiti lettering with drips, like the board's DOCTRINE hub (not a clean font label).
Keep: 8 wedges (6 doctrines + 2 free = bare marble with a pencil outline), same slot position on the HQ screen.

## Deliver
Frames 1280x720: f1_wheel_full (on the HQ screen), f3_page_doctrine (three torn-paper doctrine pieces, pick 1 of 3),
c1_piece (one wedge 3x), c3_beside_talent; plus a 2x crop of the wheel. Sheet D:/rc_tmp/critic/dv6/dv6_sheet.png with
a top strip: board crop | round 1 | round 2. A checklist on the sheet: the 12 points, each with "done" and where to see it.
Notes docs/handoff/art_dv5/DV6_NOTES.md (NEEDS: what a game kit would need, e.g. drip shader, paint layering).

## Done when / Stop when
Windowed only via tools/run_windowed.py holding D:/rc_tmp/critic/godot_slot3.lock (noclobber, own tag, remove only if
yours). QUICK `python tools/dev/check.py pre --base 432a0c8f9` green; `QUICK=1 git commit`. Never run python with cwd
D:/rc_tmp. Stop at 2 h or 1 h without progress → HANDOFF. Report: RESULT block ≤ 10 lines.
