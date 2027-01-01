# RW1 — raid looks for the eight C6 weapons + new unit statuses (art-pass)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: 042cf4d91 (origin/port-campaign-b, RU1 merged)   Branch: art/rw1   Worktree: D:/rc_art/rw1
Ask: build 2026-12-01 (prototype game-v2 6bb08d3d0, weapons.json rows new_1201; port sync SY24 follows) under the standing
designer ruling "engage the art pass for any new art you need for those new items. We have a place for all things so new items
should slot right in". Machines only, no people. Numbers untuned.

## Weapons (id | name | look | what it does)
- EMP | Arc Disruptor | squat emitter dish on a tripod, crackling coils | stops robots / vehicles 3 ticks, empties shields
- WORMP | Worm Projector | bulky cable-fed projector, glowing port | corrupts: damage carried, passes on when the unit dies
- GAUSS | Gauss Railgun | long rail barrel between two capacitor banks | punches through shields, hits the unit behind
- SONIC | Sonic Resonator | ring of stacked speaker cones on a pole | aura, no aim; stuns ranged units
- CRYO | Cryo Projector | frosted coolant tank, wide nozzle | slows, a second hit freezes
- THERM | Thermite Trap | flat ground plate with a canister of powder | trap: units stepping on it burn
- TESLA | Tesla Coil | ribbed spire ringed with arcs | shots arc to the nearest other unit
- PRISM | Prism Laser | glass prism on a gimbal splitting a thin beam | ramps up on repeat hits

## How (extend the existing grammar; never redraw art the art pass already made)
1. Weapon glyphs: 256 px white-on-transparent silhouettes like assets/raid/glyphs/ (drawn in-game by RaidGlyphs with the dark
   outline). Source grammar: D:/rc_art/art-pass/docs/concepts/glyphs_hq/src/glyphs_hq.py (read-only; copy what you need).
   Write the 8 new glyphs from a committed generator (e.g. tools/art_pipeline/raid/glyphs_c6.py) into assets/raid/glyphs/
   (raid_emp, raid_wormp, raid_gauss, raid_sonic, raid_cryo, raid_therm, raid_tesla, raid_prism) and add them to the
   manifest. One bold silhouette each, readable at the shelf/board size; each must be told apart at 1x from the existing
   raid_rail, raid_coil, raid_pulse, raid_shock, raid_flamer, raid_jammer (show them side by side).
2. Weapon colours: if the shelf/board colours weapons per key (BRaidLook.weapon_color / raid_look.tres), give the 8 keys
   colours from existing Palette tokens. NO red anywhere for these (red is reserved by the designer). PRISM's beam colour is
   an open designer question: propose one non-red default and show 2 alternatives on the sheet.
3. Unit statuses: BURNING and CORRUPTED already exist in the concept icons22 STATUS table (tag art-concepts-r43): reuse their
   colour + pip glyph unchanged. DISRUPTED and STUNNED are new: a pip in the same grammar (DISRUPTED = broken arc / spark,
   STUNNED = sound ring / stars-free), colours from Palette, not red. SLOWED / FROZEN stay. Bake the new status variants for
   every unit type (the 4 old + RU1's 4) through tools/art_pipeline/raid/ (bake_vehicle_icons.py / icons_c5.py), existing
   files byte-identical; path_of must find them.
4. Data seam: weapon_glyphs in content/config/raid_look.tres for the 8 keys; status constants in RaidVehicle. Minimal; list
   every changed line of build-owned files. Which status a unit shows at run time is build's wiring: NEEDS.

## Must not change
Existing glyphs, icons, ring, sizes, colours; no people; no words on glyphs; never holo; rules/state code.

## Done when
- Sheet D:/rc_tmp/critic/rw1/rw1_sheet.png: the 8 glyphs at 1x (shelf sticker size and board size) and 3x beside the 6
  look-alikes above; the status pips on one unit of each type; PRISM beam colour default + 2 alternatives. Plus an in-raid
  capture with the new weapons on the shelf and placed on the board. Windowed only via tools/run_windowed.py holding
  D:/rc_tmp/critic/godot_slot3.lock (if the lock write fails, STOP and wait; never delete a lock you did not create).
- tests/unit/test_rw1_raid_weapon_looks.gd (fast, in the manifest): every raid weapon key in content has a glyph that exists;
  every status the view can ask for has a file for every type. Run it plus raid look tests via
  `python tools/run_tests.py -j 1 --select <name>`; `python tools/dev/check.py pre --base 042cf4d91` (QUICK) green.
- Handoff docs/handoff/art_rw1/RW1_HANDOFF.md (files, seam lines, NEEDS, the PRISM colour question). `QUICK=1 git commit`.

## Stop when
2 h, or 1 h without progress → report HANDOFF. Report: RESULT block of common.md, ≤ 15 lines, with the sheet path.
