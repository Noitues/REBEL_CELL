# RU1 — raid unit looks for the four new Solace units (art-pass)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: 1712efece (origin/port-campaign-b, SY23)   Branch: art/ru1   Worktree: D:/rc_art/ru1
Ask: build 2026-12-01, designer-approved ("A" = route now; standing ruling: "engage the art pass for any new art you need for
those new items. We have a place for all things so new items should slot right in"). Machines only, no people.
Today A/Z/K/N are missing from content/config/raid_look.tres `unit_types`, so they fall back to the HEAVY icon.

## Units (content/b/enemy/b_enemy_{a,z,k,n}.tres; numbers not final)
- A Aegis Walker: ROBOT, shield pool 5, hp 10. Read: a walker behind a projected shield.
- Z Shade Rover: VEHICLE, STEALTH (hidden until within 3 cells of a defense), hp 8. Needs a HIDDEN and a REVEALED state.
- K Crawler: VEHICLE, SLOW, armor 1, hp 16. Read: heavy, slow, armored.
- N Scrap Swarm: ROBOT, SWARM of 3 small bodies, 3 hp each. Read: three small drones moving as one.

## How (extend the approved v4 icon pipeline; do not redraw existing art)
The raid unit icons are baked PNGs (RaidVehicle, scripts/ui/kit/raid_vehicle.gd) from the concept `icons22.py` on tag
art-concepts-r43 by tools/art_pipeline/raid/bake_vehicle_icons.py into assets/raid/icons/ (read its docstring).
1. Four new icon types in the same v4 grammar (shape = type silhouette, fill = Solace corp colour draining from the top with
   hp 100/75/50/25/0, ink outline, rim, dashed corp ring with its status pip, UPGRADED variant): `walker`, `rover`,
   `crawler`, `swarm`. Draw the new shapes in a committed script beside the bake tool (e.g.
   tools/art_pipeline/raid/icons_c5.py) that reuses icons22's `icon()` grammar (ring, fill drain, statuses) unchanged and only
   adds the shapes; the existing 4 types and their PNGs must come out byte-identical.
2. State reads, as extra baked variants (name them in the manifest):
   - walker: shield UP = a projected shield arc in front of the silhouette (Solace-tinted, translucent); shield DOWN = none.
   - rover: REVEALED = normal icon; HIDDEN = the same silhouette as a faint dashed outline, no fill, no ring (reads as
     "something is there, unseen"). Must still read on the dark city.
   - crawler: low, wide, tracked, with a visible armor plate edge; reads heavier than HEAVY.
   - swarm: three small drone bodies in a tight triangle inside one ring; variants for 3 / 2 / 1 bodies left.
3. Data seam: add A→walker, Z→rover, K→crawler, N→swarm to `unit_types` in content/config/raid_look.tres, the new type
   constants in RaidVehicle, and whatever path_of needs for the variants. Minimal; list every changed line of build-owned files.
   Who decides hidden / shield up / bodies left at run time is build's wiring: list it under NEEDS, don't touch rules/state.

## Must not change
Existing icons, ring, colours, sizes (SIZE 56, 1x shape radius 11 px); no people, no words on icons, no holo; rules/state code.

## Done when
- Baked PNGs + manifest via the bake tool; bake reruns reproduce them.
- Sheet D:/rc_tmp/critic/ru1/ru1_sheet.png: the 4 new types at 1x and 3x, every state variant, beside the existing
  fast/heavy/special/flying for scale; plus an in-raid capture (tools/b_capture raid capture, real city) with all four on the
  board (Z in both states). Windowed only via tools/run_windowed.py holding D:/rc_tmp/critic/godot_slot3.lock.
- tests/unit/test_ru1_raid_unit_icons.gd (fast, in the manifest): every unit kind in content has a unit_types entry; every
  type/state/hp file the view can ask for exists. Run it plus tests touching RaidVehicle via
  `python tools/run_tests.py -j 1 --select <name>`; `python tools/dev/check.py pre --base 1712efece` (QUICK) passes;
  schema smoke + validate_content pass.
- Handoff docs/handoff/art_ru1/RU1_HANDOFF.md (files, seam lines, variant names, NEEDS). Commits with `QUICK=1 git commit`.

## Stop when
2 h, or 1 h without progress → report HANDOFF. Report: RESULT block of common.md, ≤ 15 lines, with the sheet path.
