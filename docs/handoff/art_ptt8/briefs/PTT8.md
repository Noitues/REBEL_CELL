# PTT8 — port the approved talent wheel (PTT7) into the game (art-pass)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: e3818a36a (origin/port-campaign-b)   Branch: art/ptt8   Worktree: D:/rc_art/ptt8
Designer 2026-11-30: "Ship it" for PTT7. Approved look = D:/rc_tmp/critic/ptt7/ptt7_sheet.png and ptt7_icons.png.
Source sketch (read-only, other worktree): D:/rc_art/ptt4d/tools/b_capture/ptt4/d4/ (bold_icons.gd, kit, wheel view) and
D:/rc_art/ptt4d/docs/handoff/art_ptt4/PTT7_NOTES.md. Note 821bd5585 (PK1, fixed talent stickers) changed the game view after
the sketch's base: port onto the CURRENT view and keep its behaviour.

## Items
1. Palette: add `talent_teal` #00B3A4 and `talent_green` #19C43A to scripts/ui/kit/palette.gd (pink = cell_pink, purple =
   neon_violet, black = ink already exist).
2. Tag colours, no magic numbers: the tag -> colour map (DAMAGE SHRED pink; SNIPE BOMBARD purple; SLOW SUPPORT teal; MEND ECON
   green; BLOCK KIT and untagged black) as data in content/config/b_talent_wheel_config.tres (minimal schema change in
   scripts/data/b_talent_wheel_config_data.gd, e.g. `tag_colors: Dictionary` of tag -> palette token name, validated against
   `tags`), with tools/schema_smoke_test.gd updated and an entry in docs/DECISIONS.md. Icon colour per fill by contrast (ink on
   pink/purple/teal/green, paper on black) in the kit.
3. Kit: the D sticker (raised face, 2 px lip, (2,3) 25% shadow, black die-cut + paper kiss-cut line, halftone on class-own,
   4% grain), the round core sticker (pink, ink bullseye), the acid seam with 1.5 px ink edge, and the dashed slot guide
   (ink 70%, 2 px, dash 8/gap 5) go into HqStickerKit (or a new kit file beside it, `class_name` per file). Bold icons replace
   the drawings in TalentPictograms (same keys, so doctrine/other callers keep working; check every caller of
   TalentPictograms and HqStickerKit.motif still draws). Tuning numbers as kit constants with `##` docs, as the kit does today.
4. View seam: scripts/ui/b/talent_wheel_view.gd draws with the kit: no white card or fill, the wheel straight on the notebook
   page; empty slots as dashed guides; icon boxes 36/40/44 by ring, core 40, at the polar centroid. Keep modes, hit areas,
   drag, tray, BENCH beside the icon, seams = TalentWheel.synergies. List every changed line of this build-owned file in the
   handoff. The tray (PLACE) uses the same sticker look.

## Must not change
Geometry and size; core + 3 rings of 3, 60° turn; black die-cut; icon only; BENCH beside the icon; highlighter seam, no
arrow/label/glow; no shine, never holo; no people; rules/state code (view only, Signal Up Call Down).

## Done when
- Tests: update test_ptt2a_talent_wheel / test_ptt2b_wheel_view / test_ptt3_talent_art if they assert old drawing details; new
  tests/unit/test_ptt8_talent_wheel_art.gd (fast, in the manifest): every config tag has a colour; untagged -> black; icon
  colour rule; dashed guide and stickers draw without error. Run them plus any test touching HqStickerKit/TalentPictograms via
  `python tools/run_tests.py -j 1 --select <name>`; `python tools/dev/check.py pre --base e3818a36a` (QUICK) passes;
  `godot --headless --path . -s tools/schema_smoke_test.gd` and tools/validate_content.gd pass.
- In-game captures with the game's own capture (tools/b_capture/ptt2b_capture.gd, frames empty / signature picked / placing /
  full / HQ move) into D:/rc_tmp/critic/ptt8/ptt8_sheet.png, real content tags (no overrides), compared side by side with
  D:/rc_tmp/critic/ptt7/ptt7_full.png. Windowed only via tools/run_windowed.py holding D:/rc_tmp/critic/godot_slot3.lock.
- Handoff docs/handoff/art_ptt8/PTT8_HANDOFF.md (API, schema change, seam lines, NEEDS). Commits with `QUICK=1 git commit`.

## Stop when
2 h or 1 h without progress → report HANDOFF. Report: RESULT block of common.md, ≤ 15 lines.
