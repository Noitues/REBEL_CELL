# PTT3 handoff: talent wheel stand-ins into the kit (art/ptt3 -> build)

Brief: `docs/handoff/art_ptt1/briefs/PTT3.md`. Closes PTT2 NEEDS 1, 4 and 6. Sheet: `D:/rc_tmp/critic/ptt3/ptt3_sheet.png` (row 1 the ten
tag pictograms + the neutral one at the inner ring's icon size, with a 2x copy; row 2 build's frames 2 and 4 before | after).
Capture tools: `tools/b_capture/ptt3_sheet.tscn` (row 1), `tools/b_capture/ptt2b_capture.tscn` (frames, unchanged).

## API
- `TalentPictograms` (`scripts/ui/kit/hq_stickers/talent_pictograms.gd`): `TAGS` (the config's ten), `NEUTRAL = "tal_neutral"`,
  `key_of(tag) -> String` ("SNIPE" -> "tal_SNIPE"; "" or an unknown tag -> NEUTRAL), `has_key(key)`, `draw(ci, key, rect, ink, hi, a)`.
  Same shape and ink style as `HqStickerKit.motif`. `HqStickerKit.motif` hands any "tal_..." key to it, so `doctrine_wedge` and
  `core_sticker` take a talent key wherever they took a doctrine one (`doctrine_wedge(..., "b_cell_doctrine_" + "tal_SNIPE", ...)` works:
  `motif_key` trims the prefix). Silhouettes: DAMAGE burst, SNIPE crosshair, BOMBARD shell and fuse, SHRED three slashes, SLOW hourglass,
  BLOCK shield, MEND plaster, SUPPORT mast and arcs, ECON two coins, KIT crate, neutral four-point spark. No words, letters or people.
- `HqStickerKit.core_sticker(ci, c, r, tint, die_col = STICKER_DIE_CUT, key = "", off = false)`: disc with the same die-cut edge, shadow,
  keyline, bevel as `doctrine_wedge`; pictogram `key` at `CORE_ICON` (1.15) of the radius. With `Palette.INK` it is pixel-identical to the
  view's old core.
- `HqStickerKit.bench_tag_rot(ci, at, deg, sz, words, font, fs)`: `bench_tag` centred on `at` at compass angle `deg`, upright on the lower half.
- `HqStickerKit.pen_loop(ci, poly, seed)`: the closed wobbled ink loop (`PEN_WOBBLE`, `PEN_WAVES`, `PEN_PX`, `PEN_A`, same values as before).

## The seam: every line changed in `scripts/ui/b/talent_wheel_view.gd` (build-owned; 9 added, 42 removed)
- 14-15 header comment (the NEEDS note is now a pointer to the kit).
- 393 `_pen_loop(...)` -> `HqStickerKit.pen_loop(self, ...)` in `_draw`.
- 437-441 `_motif(id)` body: the tag-index stand-in -> `TalentPictograms.key_of(TalentWheel.tag_of(id, content))`; doc comment.
- `_core` (now ~446-454): the local circle drawing -> `HqStickerKit.core_sticker(self, _c, CORE_R * _k, CELL_PINK, INK, _motif(id))`; the
  empty case -> `HqStickerKit.pen_loop(self, ..., 7)`.
- `_bench_on` tail (the `rot`, `draw_set_transform`, `bench_tag` lines) -> one `HqStickerKit.bench_tag_rot(...)` call.
- The local `_pen_loop` function is deleted. Constants `WOBBLE_PX`, `WAVES`, `PEN_PX`, `PEN_A`, `CORE_STEPS` are now unused in the view
  (left in place to keep the diff minimal; delete when convenient).
Layout, sizes, tints, modes and interaction are untouched.

## NEEDS (nothing built for these)
1. Pictograms were drawn per tag, not per talent: two talents with one tag wear the same icon (the 33 untagged share the spark). Per-talent
   icons, if wanted, need a decision.
2. Pictogram review by the designer (silhouettes are first pass; ECON and KIT are the closest pair).
3. Items 2, 3, 7 of PTT2 NEEDS (synergy rules, segment assignment, interaction) and 5 (implant home) are not art and still open.
