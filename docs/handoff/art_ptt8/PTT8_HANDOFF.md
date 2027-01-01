# PTT8 handoff: the approved PTT7 talent wheel in the game

Look: D:/rc_tmp/critic/ptt7/ptt7_sheet.png. In-game sheet: D:/rc_tmp/critic/ptt8/ptt8_sheet.png (tools/b_capture/ptt2b_capture.gd, real content tags).

## API
- `Palette.TALENT_TEAL`, `Palette.TALENT_GREEN`.
- `BTalentWheelConfigData.tag_colors` (tag -> Palette constant name), `color_of(tag)`, `token_color(name)`; `validate()` checks every tag has one.
  Shipped in content/config/b_talent_wheel_config.tres; written by tools/import_b/b_import_lib.gd (WHEEL_PORT_FIELDS, port-owned).
- `TalentStickerKit` (scripts/ui/kit/hq_stickers/talent_sticker_kit.gd): `tag_fill(tag, cfg?)`, `icon_ink(field)`, `contrast`, `dashed`, `die_shape`,
  `shadow`, `body`, `icon`, `core`, `bench_tag`, `bench_size`, `highlighter`; constants documented (DIE_PX, KISS_PX, LIP_PX, SHADOW_OFF, DASH_*, ...).
- `TalentPictograms.draw(ci, key, r, ink, hi, alpha = 1.0, px_scale = 1.0)`: bold silhouettes, same keys; `hi` is the knock-out colour. `HqStickerKit.motif` still routes to it.

## Schema change
`tag_colors` only (scripts/data/b_talent_wheel_config_data.gd); tools/schema_smoke_checks.gd `_ptt2a_talent_wheel` extended; DECISIONS entry "PTT8".

## talent_wheel_view.gd changed lines (build-owned)
Header doc (art paragraph); consts: SEAM_PX 13 -> 7, SEAM_A 0.8 -> 0.9, WOBBLE_PX/WAVES/PEN_PX/PEN_A/HELD_A removed, BULL_AT, BULL_PX, ICON_PX,
CORE_ICON_PX, ICON_CLEAR added; `_init` (texture_repeat on); `_tray_shape` (die-cut rounded); the whole drawing section from `_draw` down
(`_draw`, `_ghost`, new `_loose`, `_slot_shape`, `_sticker_shape`, `_core_shape`, `_short`, `_sticker`, `_face_room`, `_scale`, `_px`, `_area_mid`,
`_area_centroid`, `_motif`, `_fill` (was `_tint`), `_own`, `_core`, `_bench_on`). Untouched: modes, hit areas, `_hit_input`, drag, `_drop`, `targets`, tray layout, seams from TalentWheel.synergies.
Behaviour notes: the sticker in hand leaves a dashed guide (was a greyed sticker); the BENCH tag is the small paper tag of the sketch (was the amber plate).

## Tests
New tests/unit/test_ptt8_talent_wheel_art.gd (fast). Passing: ptt8, ptt3_talent_art, ptt2b_wheel_view, ptt2a_talent_wheel, ent1_entrench_motif,
hq1_circuit_router, ptt1_wheel_geom, import_b; schema smoke and validate_content PASS.

## NEEDS
- Real content tags make most stickers pink (pool tags); the sketch's mix came from capture overrides. Not a code issue.
- ECON read at 1x is the weakest icon (sketch note); unchanged.
