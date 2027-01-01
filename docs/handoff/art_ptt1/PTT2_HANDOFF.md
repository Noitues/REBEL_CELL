# PTT2 handoff: the talent sticker wheel (designer-approved option b), art/ptt1 -> build

Designer 2026-11-29: wheel approved as the talent approach after PTT1d (no synergy arrow or label, BENCH beside the icon, black die-cut
border, highlighter seam kept). Sketch: `tools/b_capture/ptt1_sketch.gd` (run via `tools/run_windowed.py`), sheet
`D:/rc_tmp/critic/ptt1/ptt1_sheet.png`. The sketch is a picture, not game code; everything below is what build ports.

## Where things live
- `tools/b_capture/ptt1/wheel_geom.gd` (pure numbers): `COUNTS = [3,3,3]`, `OFFSETS = [0,60,0]` (each ring turned half a segment against
  the one inside it), `CORE_R = 46`, `RING_R0 / RING_R1` (px at reference size, outer edge 250), `GAP_DEG = 6`, `REF_K`. Functions:
  `pitch`, `mid_deg`, `overlaps(ring, idx)` (the inner segments a segment straddles, exactly 2 for rings 2 and up), `shared_arc`,
  `icon_size`, `tag_slot`. Move to `scripts/core` (or a view-side const class) with the constants into `content/config`
  (CLAUDE.md rule 5); angles are compass degrees, 0 = up, clockwise.
- `tools/b_capture/ptt1/wheel_view.gd`: the drawing (core, empty outlines, stickers, tags, seam). `tests/unit/test_ptt1_wheel_geom.gd`
  asserts exact-2 overlap, 3 per ring, the half-segment turn, ring radii and the tag rule.
- `scripts/ui/kit/hq_stickers/hq_sticker_kit.gd` (came from art/hq1 dfe68c9be; merges unchanged except the line below).

## The sticker call
`HqStickerKit.doctrine_wedge(ci, centre, r0, r1, deg_mid, span, "b_cell_doctrine_" + motif, tint, off, die_col)`; `span = pitch - GAP_DEG`.
New: optional last argument `die_col: Color = Palette.STICKER_DIE_CUT`. The wheel passes `Palette.INK`, so the die-cut edge is black at the
same width; the default is unchanged, so the HQ /root doctrine wedges do not change. A filled segment is one sticker with exactly the
empty outline's polygon (HqStickerKit.wedge_outer's radii and span, W_INSET). Colour: class talents `CRT_AMBER`, any-class `CELL_ACID`,
the core `CELL_PINK` (a round sticker, drawn in the view from the kit's constants; die-cut black). Icon only, no words on stickers.
Empty segment: one ink line (`Palette.INK`, 2.5 px) round the same polygon sampled every 2 degrees, a slow seeded sine wobble (0.5 px,
closes on itself) so it holds still and never kinks. The paper channels between segments and rings are the gaps between stickers.

## Tag placement rule (BENCH, and any later tag)
A tag lies ON the sticker, BESIDE the icon: centred on the segment's mid radius, turned `tag_slot().off_deg` clockwise from the mid-angle so
it clears the icon by `TAG_GAP` (4 px), its text running along the segment (rotated to the tag's own angle, +180 degrees on the lower half so
it is never upside down). It must lie inside the sticker's edge (`TAG_EDGE` of the depth) and be at most `TAG_H_MAX` of the depth tall;
the font shrinks (11 down to 7) until it fits (the inner ring needs 7). Nothing sticks out. Tag itself = `HqStickerKit.bench_tag`.

## Seam rule (synergy)
When an outer segment and an inner segment it overlaps both hold stickers, light the shared border between them: the arc at the radius
midway between the two rings, over `shared_arc(ring, idx, inner_idx)` pulled in by half a gap each end. A highlighter swipe
(`CELL_ACID`, a=0.8, 13 px at ref scale) with a `CELL_PINK` pen line (30% of it) down the middle. No arrow, no label, no glow.

## NEEDS (nothing below exists; the sketch fakes it)
1. Talent icons. The sketch hands out the kit's six doctrine pictograms in turn.
2. Synergy rules. No talent combo rule exists in content; which pairs light is hypothetical.
3. Segment-to-talent assignment: which talent goes in which segment, and tier / prerequisite data if rings are to mean something.
4. A round core sticker in HqStickerKit (the ultimate talent slot, and which talent it is).
5. A home for the operative's implants (the wheel takes the whole right page).
6. A rotated-tag helper (`draw_set_transform` around `bench_tag` today) and a pen-polygon helper (a closed, wobbled ink loop round any polygon).
7. Interaction: placing, picking up and moving stickers, the tray of unplaced ones (the sketch is static).
