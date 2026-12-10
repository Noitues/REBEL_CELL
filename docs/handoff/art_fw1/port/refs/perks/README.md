# refs/perks - NF13 placeholder perk stickers (24)

PLACEHOLDER (designer 2026-12-09, DECISIONS "v24 art" 2B): 15 talents + 9 implants of v24, names may still change.
Generated from one table (29 stickers: 24 v24 + the 5 older implants DEADMAN, FILTER, PLATED, ETCHING, SNAPNUDGE), `perks_v24.json` (fw1 `tools/art_pipeline/fourwedge/nf13_perks.py` + `perks_v24.json`; exporter `tools/art_pipeline/port_export/export_nf13.py`).
Redo after a rename: edit the row, rerun the exporter.

- Files: `svg/perk_<ID>.svg` (viewBox -64 -64 128 128), `png1x/` 64 px, `png2x/` 128 px, transparent; `layers.json` (id, name, kind, tier, rule, picto).
- Look: talent = round die-cut sticker, violet body; implant = square chip die with pins, green body; picto white fill + ink outline (CARD_LOCK style). No name on the sticker.
- Ids are the Campaign B ids (talents.json / implants.json, port-campaign-b), e.g. AFTER, BADW, CHAINB, WARM, TRANSF, REFIT, FRESH, FAR, REDLINE, STEADY, DEEP, RETOOL, SHORTF, NECRO, HANDOFF; I_BALLAST, I_BLOODBANK, I_LASTLINE, I_LEECH, I_QUICKCHANGE, I_RECLAIM, I_REMOTE, I_SPAREPARTS, I_STRAY.
- Where Godot places them: no art exists for any perk today. An implant is a letter chip die (NotebookPieces.implant -> NotebookChip, CHIP_DIE 62 px, post-it beside it); a talent is a wheel2 sticker slot (talent_wheel_view.gd, icon squares 48 / 34 px). Draw the implant sticker in the chip-die slot (64 px), the talent sticker in the sticker icon slot.
- FIELD REFIT reuses the NF12 FIELD_REFIT hourglass picto (redrawn at 0.75 inside the die).
