# RW1 handoff: raid looks for the eight C6 weapons + new unit statuses

Sheet: D:/rc_tmp/critic/rw1/rw1_sheet.png (glyphs 1x / 3x beside the six look-alikes, status pips on every type, PRISM beam colours).
Regenerate: `python tools/art_pipeline/raid/rw1_sheet.py --out <png>`.

## Files
- Glyphs: `tools/art_pipeline/raid/glyphs_c6.py` writes `assets/raid/glyphs/raid_{emp,wormp,gauss,sonic,cryo,therm,tesla,prism}.png` (256 px white on transparent) and adds them to `assets/raid/glyphs/manifest.json`.
- Statuses: `tools/art_pipeline/raid/statuses_c6.py --src <concept root>` bakes `<corp>_<type>_<burning|corrupted|disrupted|stunned>_hp<NNN>.png` for 11 types x 5 corps x 5 hp (1100 files, 17 MB) and `manifest_c6.json`. Existing icons byte-identical (git shows no modified icon). BURNING / CORRUPTED reuse icons22 pips unchanged. New pips: DISRUPTED = broken arc + spark, Palette.CELL_ACID; STUNNED = sound ring, Palette.RESIST_GOLD. No red.
- Test: `tests/unit/test_rw1_raid_weapon_looks.gd` (fast, in manifest).

## Seam lines (build-owned files)
- `content/config/raid_look.tres`: +8 `weapon_glyphs` entries (CRYO, EMP, GAUSS, PRISM, SONIC, TESLA, THERM, WORMP).
- `scripts/ui/kit/raid_vehicle.gd`: +`STATUS_BURNING/CORRUPTED/DISRUPTED/STUNNED` and `STATUSES` (7 lines after STATUS_SLOWED). `path_of` unchanged: pass the status string.
- Weapon colours: the shelf/board colour is per ROLE (`BRaidLook.role_color`, Palette swatches), not per weapon key, so no colour change was needed; none is red.

## NEEDS
- `tests/unit/test_raid_look.gd::test_every_weapon_and_device_has_its_own_glyph` fails now: it requires every `weapon_glyphs` key to exist in content, and the eight C6 weapons are not in content until SY24. Fix: skip those keys there (one `continue` for the eight) or drop it once SY24 lands. I did not edit it (outside my files; the edit was refused).
- Which status a unit shows at run time is build's wiring (RaidVehicle.draw takes statuses[0]).
- In-raid capture NOT made: the eight weapons are not in game content yet, so they cannot be placed on the shelf or board. Re-run a capture after SY24.

## Open designer question: PRISM beam colour
Default proposed: TERMINAL_TEXT #CFF6FF (cool white, light before the split). Alternatives on the sheet: CELL_ACID #D4FF00, NEON_VIOLET #B04DFF. Not wired anywhere (no beam colour field exists yet).
