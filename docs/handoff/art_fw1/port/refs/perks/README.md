# refs/perks - NF13 placeholder perk stickers (24)

PLACEHOLDER (designer 2026-12-09, DECISIONS "v24 art" 2B): 15 talents + 9 implants of v24, names may still change.
Generated from one table (29 stickers: 24 v24 + the 5 older implants DEADMAN, FILTER, PLATED, ETCHING, SNAPNUDGE), `perks_v24.json` (fw1 `tools/art_pipeline/fourwedge/nf13_perks.py` + `perks_v24.json`; exporter `tools/art_pipeline/port_export/export_nf13.py`).
Redo after a rename: edit the row, rerun the exporter.

- Files: `svg/perk_<ID>.svg` (viewBox -64 -64 128 128), `png1x/` 64 px, `png2x/` 128 px, transparent; `layers.json` (id, name, kind, tier, rule, picto).
- Look: talent = round die-cut sticker, violet body; implant = square chip die with pins, green body; picto white fill + ink outline (CARD_LOCK style). No name on the sticker.
- Ids are the Campaign B ids (talents.json / implants.json, port-campaign-b), e.g. AFTER, BADW, CHAINB, WARM, TRANSF, REFIT, FRESH, FAR, REDLINE, STEADY, DEEP, RETOOL, SHORTF, NECRO, HANDOFF; I_BALLAST, I_BLOODBANK, I_LASTLINE, I_LEECH, I_QUICKCHANGE, I_RECLAIM, I_REMOTE, I_SPAREPARTS, I_STRAY.
- Where Godot places them: no art exists for any perk today. An implant is a letter chip die (NotebookPieces.implant -> NotebookChip, CHIP_DIE 62 px, post-it beside it); a talent is a wheel2 sticker slot (talent_wheel_view.gd, icon squares 48 / 34 px). Draw the implant sticker in the chip-die slot (64 px), the talent sticker in the sticker icon slot.
- FIELD REFIT reuses the NF12 FIELD_REFIT hourglass picto (redrawn at 0.75 inside the die).

## NF14 - talent wheel segments filled with the zoomed-in perk icon (designer 2026-12-10)

Each talent segment is filled edge to edge by its perk art (violet field + white picto), zoomed in and clipped to the segment shape.
Files: `talent_fill/talent_fill.json` (fit per talent x location), `talent_fill/svg/field_<ID>.svg`, `talent_fill/png/field_<ID>.png` (1536 px, 4 px per sticker unit = 2x the biggest in-game zoom at k=1.2; art spans +-192 units).
Tool: fw1 `tools/art_pipeline/fourwedge/nf14_fill.py` (geometry from talent_wheel_geom.gd + HqStickerKit.sector + b_talent_wheel_config.tres; rerun after a rename, a new talent or changed radii), exporter `tools/art_pipeline/port_export/export_nf14.py`.
Locations: `core`, then ring 0..2 x idx 0..2 (`r<ring>_<idx>`); layouts `w2` (thick MAJOR ring 54-150, thin rings 156-200 / 206-250) and `classic`. The json carries each segment's `poly_px`.

- Fit: biggest scale (px per sticker unit at ref size) at which the whole picto (white + ink outline) stays inside the segment with a 3 ref px margin; anchor = spot within 7 % of the best scale nearest the segment middle.
- Rotation rule: UPRIGHT on screen (rot_deg 0 everywhere). Pictos are read as pictures; turning them along the segment would lay half of them on their side on the wheel's left and bottom.
- How Godot clips it, per segment: a `Polygon2D` (or `draw_colored_polygon` with a texture) with `polygon` = `poly_px * k` + wheel centre (k = (min(w,h)/2 - 18)/250), `texture` = `field_<ID>.png`, texture repeat OFF and clamp (past the art edge the field is flat colour). UV (texture px) for each polygon vertex P: `uv = img_centre + (centre_uv + (P - wheel_centre - anchor_px*k) / (scale*k)) * ppu`, with `ppu` = png px per unit (4) and `img_centre` = (png_w/2, png_h/2). I.e. texture point `centre_uv` (the picto's bbox centre) lands on `anchor_px*k`, scaled by `scale*k` px per unit. Mask = the segment polygon itself (no separate mask). Draw the die-cut ink edge on top as today.
- Smallest zoom: the thin rings (key shape 25-42 px at k=1.2; the segment is only 44 ref px deep). The thick ring 0 / core read big.

### NF14 variant B - zoom and crop (designer 2026-12-10: "zoomed way into the icon, then cropped the wedge shape out")
A (whole picto inside, `fit`) stays in `talent_fill.json`; B is `fit_b` (same fields; same clip recipe; Godot picks one). B: key shape ~1.8x the segment depth on the thin rings, ~1.2x the inscribed diameter on ring 0 and the core; `anchor_px` = the segment middle; `centre_uv` = the talent's FOCUS (named in `focus`, e.g. hourglass waist, bomb top with its fuse, needle in the red arc); everything else crops off. `key_visible` = share of the picto inside the segment, `focus_visible` = share of a 12-unit disc round the focus (1.0 everywhere). Still upright. Sheet: D:/rc_tmp/critic/nf14/sheet_b.png.
