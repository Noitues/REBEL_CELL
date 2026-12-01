# RU1 handoff: raid unit icons for A / Z / K / N

Sheet: D:/rc_tmp/critic/ru1/ru1_sheet.png. In-raid capture (real city, all variants): D:/rc_tmp/critic/ru1/ru1_raid_capture.png.
In the capture the icons are drawn by an overlay with RaidVehicle (the golden raid does not spawn the four units; build's wiring
is not there yet), not by the board look's unit path.

## Files
- tools/art_pipeline/raid/icons_c5.py: draws the new shapes on icons22's `icon()` (unchanged; its shape / glyph lookups are wrapped for the
  new names, old types delegate to the originals). Rerun: `python tools/art_pipeline/raid/icons_c5.py --src <concept root>` (see bake_vehicle_icons.py).
  Existing 320 PNGs and manifest.json are untouched (git shows no change).
- assets/raid/icons/ + manifest_c5.json: 565 new PNGs (5 corps).
- tools/art_pipeline/raid/ru1_sheet.py (sheet), ru1_capture.gd/.tscn (in-raid capture).
- tests/unit/test_ru1_raid_unit_icons.gd (fast, in manifest).

## Variant names (type string -> `<corp>_<type>_<status>_hp<NNN>.png`, `_up_hp100` upgraded)
walker (shield down), walker_shield (up), rover (revealed), rover_hidden (`<corp>_rover_hidden.png`, no hp/status), crawler,
swarm (3 bodies), swarm2, swarm1.

## Seam lines (build-owned files)
- scripts/ui/kit/raid_vehicle.gd: constants WALKER, WALKER_SHIELD, ROVER, ROVER_HIDDEN, CRAWLER, SWARM; path_of: first line
  `if type == ROVER_HIDDEN: return DIR + "%s_rover_hidden.png"`.
- content/config/raid_look.tres unit_types: A walker, K crawler, N swarm, Z rover.
  Merge note: origin/port-campaign-b 2f81f81e5 put placeholder lines there (A special, K heavy, N fast, Z fast); take these four values.
- tests/unit/test_raid_look.gd: the allowed type list in test_every_unit_kind_has_a_v4_icon_and_status_ring gains the four new types.

## NEEDS (build wiring; no rules/state touched)
- Shield up/down: unit type `walker_shield` while shield > 0, else `walker`.
- Hidden/revealed: `rover_hidden` while the stealth rover is unrevealed, else `rover`.
- Bodies left: `swarm` / `swarm2` / `swarm1` from remaining bodies (hp fill drains per body group as the view chooses).
- RaidLookMarks.unit_type returns a base type from unit_types only; the board look must swap the state variant (RaidBoardLook units()).
