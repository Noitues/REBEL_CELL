# RW2 handoff: raid glyphs for POD and ORBIT

Files: assets/raid/glyphs/raid_pod.png, raid_orbit.png (256 px white on transparent, manifest entries added, existing glyphs untouched);
generator tools/art_pipeline/raid/glyphs_c6b.py (imports the RW1 helpers from glyphs_c6.py); sheet script rw2_sheet.py;
sheet D:/rc_tmp/critic/rw2/rw2_sheet.png (POD, ORBIT vs rail, gauss, emp, prism, beacon at 1x 24/18 px, 3x, 128 px);
test: tests/unit/test_rw1_raid_weapon_looks.gd (files and manifest).

## Lines for build (content/config/raid_look.tres, weapon_glyphs dict, keep alphabetical)
    "ORBIT": "raid_orbit",
    "POD": "raid_pod",
Colours: no swap needed. BRaidLook.weapon_color is per ROLE (role_color of the weapon's first role), not per key, so there is
no per-key colour row; the new weapons take their role's colour. Nothing to pick from Palette.

## Notes
- POD: square box, three hex cells (triangle layout), a missile body and nose in each. ORBIT: dish on a pistol grip, emitter
  ball, diagonal dotted line to the upper right. Neither uses BEACON's lamp-with-rays shape.
- ORBIT's dish is the closest suspect to EMP at 1x (bowl); told apart by the grip/body and the dots instead of arcs and tripod.
- Grease-pen strike mark: no clash expected (the glyph has dots up and right; the pen mark sits on the cell, not on the glyph).

NEEDS: SY33 adds the content/raid_look rows.
