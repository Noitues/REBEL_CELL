# ENT1 — doctrine motif "entrench" (art-pass, overnight new item)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: f1a33a154 (origin/port-campaign-b)   Branch: art/entrench   Worktree: D:/rc_art/entrench
Why: designer 2026-11-29 (DECISIONS 19024b6d5): art-pass makes the art new items need, in the existing kits.
Item: new cell doctrine b_cell_doctrine_entrench (prototype V57), "dug-in defenses hit harder in raids". Its content is not on this
base yet; the kit keys motifs by string, so the motif works without it.

## Items
1. Add "entrench" to HqStickerKit.MOTIFS and draw its pictogram in `HqStickerKit.motif()` (scripts/ui/kit/hq_stickers/
   hq_sticker_kit.gd), same ink style, line width (LINE) and highlight as the other six motifs. Idea: a dug-in emplacement read
   (e.g. sandbag wall / trench line with a low parapet), distinct in silhouette from hardline, discipline and BLOCK's shield in
   TalentPictograms. No words, no letters, no people.
2. Check nothing assumes MOTIFS.size() == 6 (e.g. TalentWheelView fallback `% MOTIFS.size()`, tests); keep behaviour for existing ids.

## Rulings you must not touch
- Doctrine stickers on the HQ wheel are wedge-shaped, icon only, no words (designer 2026-11-29). Stickers never go holo; zine look.
- Change nothing else: no other motif, layout, size, tint or wheel geometry. Anything else missing → NEEDS in the report.

## Done when
- Test: extend or add tests/unit/test_ent1_entrench_motif.gd (in tests/test_manifest.json, fast): motif_key("b_cell_doctrine_entrench")
  == "entrench", it is in MOTIFS, motif() draws it without error. Passes with `python tools/run_tests.py -j 1 --select <name>`
  plus test_ptt3_talent_art; `python tools/dev/check.py pre --base f1a33a154` (QUICK) passes.
- Sheet D:/rc_tmp/critic/ent1/ent1_sheet.png: the 7 doctrine motifs in a row at wedge-icon size and 2x, names under them (sheet
  labels only), plus one doctrine_wedge with entrench. Headless/offscreen render if possible; windowed only via
  tools/run_windowed.py holding D:/rc_tmp/critic/godot_slot3.lock. Capture tool committed under tools/b_capture/.
- Commit with `QUICK=1 git commit`.

## Stop when
45 min or 1 h without progress → report HANDOFF. Report: RESULT block of common.md, ≤ 12 lines.
