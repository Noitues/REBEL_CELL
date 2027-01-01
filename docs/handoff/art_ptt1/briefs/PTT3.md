# PTT3 — talent wheel stand-ins into the kit (art-pass)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: 19024b6d5 (origin/port-campaign-b)   Branch: art/ptt3   Worktree: D:/rc_art/ptt3
Why: designer 2026-11-29 (DECISIONS 19024b6d5): art-pass makes the art new items need, in the existing kits, so new items slot in.
Read first: docs/handoff/art_ptt1/PTT2_HANDOFF.md (NEEDS 1, 4, 6), scripts/ui/b/talent_wheel_view.gd (the stand-ins: `_motif`,
the core drawing, the local rotated-tag and pen-polygon code), scripts/ui/kit/hq_stickers/hq_sticker_kit.gd (`motif`, `doctrine_wedge`).

## Items
1. Talent pictograms, one per talent tag: the 10 tags in content/config/b_talent_wheel_config.tres (DAMAGE, SNIPE, BOMBARD, SHRED,
   SLOW, BLOCK, MEND, SUPPORT, ECON, KIT). New kit file (e.g. scripts/ui/kit/hq_stickers/talent_pictograms.gd,
   `class_name TalentPictograms`), same API shape and ink style as `HqStickerKit.motif` (ink strokes + paper highlight, square rect).
   Each reads at the inner ring's size. Distinct silhouettes; no words, no letters, no people (no hands, faces, figures).
   A talent with no tag (33 of them today) gets one neutral "talent" pictogram, not a doctrine one.
2. Round core sticker in HqStickerKit: `core_sticker(ci, c, r, tint, die_col, ...)`, a disc sticker with the same die-cut edge,
   shadow and paper as `doctrine_wedge`, the icon on it. Replace the view's own core drawing with it.
3. Helpers in the kit: `bench_tag_rot` (bench_tag drawn at an angle, the view's draw_set_transform code) and `pen_loop(ci, poly, ...)`
   (a closed, wobbled ink loop round any polygon, the view's pen-polygon code). Move them; keep the look identical.
4. Swap the view to the kit (minimal seam in scripts/ui/b/talent_wheel_view.gd: `_motif` → tag pictogram, core and helpers → kit
   calls). List every line you change in that build-owned file in the handoff note.

## Rulings you must not touch (designer, earlier; a later note never overrides these)
- Wheel: core + 3 rings of 3 segments, each ring turned 60°; segment-shaped stickers, black die-cut border; icon only, no words.
- BENCH tag beside the icon; synergy = highlighter seam between rings, no arrow, no label, no glow.
- Our zine look (sticker paper, ink pen, matte), NOT the reference's blue shininess. Stickers never go holo.
- Do not change layout, sizes, tints, modes or interaction of the view. "Stop inventing new things": anything else you think is
  missing goes in the handoff as NEEDS, not into code.

## Done when
- Tests: new tests/unit/test_ptt3_talent_art.gd (every config tag has a pictogram; untagged → neutral; core sticker and helpers
  draw without error), added to tests/test_manifest.json; test_ptt2a_talent_wheel and test_ptt3 pass via
  `python tools/run_tests.py -j 1 --select <name>`; `python tools/dev/check.py pre --base 19024b6d5` (QUICK) passes.
- Sheet D:/rc_tmp/critic/ptt3/ptt3_sheet.png: row 1 the 10 tag pictograms + the neutral one at ring size on sticker paper, tag name
  under each (sheet labels only); row 2 build's frames 2 and 4 (D:/rc_tmp/port_b/ptt2/ptt2_sheet.png) before | after, using
  build's capture tool. Windowed runs only via tools/run_windowed.py holding D:/rc_tmp/critic/godot_slot3.lock.
- Handoff docs/handoff/art_ptt1/PTT3_HANDOFF.md: API, the seam lines, NEEDS. Commits with `QUICK=1 git commit`.

## Stop when
90 min or 2 h without progress → report HANDOFF with what is left. Report: the RESULT block of common.md, ≤ 15 lines.
