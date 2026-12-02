# CY8B — zoom road under the netrun section earth (finish CY8 item 3)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Base: worktree D:/rc_art/cy8, branch art/cy8-city-look (CY8 = d2b2c94ef; notes docs/handoff/art_cy8/CY8_NOTES.md, sheet
D:/rc_tmp/critic/cy8/cy8_sheet.png). Not merged; waits for the designer.
Lead from build (TR1, not yet verified by toggling): the jack-in road band is painted by the netrun SECTION earth, not
ZoomRoad. CityNetrunPlate.apply (scripts/city3d/city_netrun_plate.gd:66-80) calls rooms3d.show_section({}) and
city.show_outer_ground(false); CityStreetRooms (scripts/city3d/city_street_rooms.gd, _show_earth ~615, _show_earth_mesh 813-,
shaders/city/section_earth.gdshader, cut plane from BStreetStage.e_cut_plane at scripts/ui/b/b_street_view.gd:1488) lays an
earth block over the foreground; the street is flattened (set_flatten, b_street_view.gd:1672) and ZoomRoad's mesh sits at
ground_at below the curb grade, so the earth lids it.
Owns: the look side: earth vs road draw order / height / where the earth starts, ZoomRoad's asphalt look (CY8 config
zr_asphalt / paint / sheen). Not: traffic (build's TR1, port-b/tr1 c0cf4a95d, not merged), generators, rules.

Items:
1. Verify: toggle rooms3d._earth.visible in a capture; confirm the road band changes. If not, find the real painter.
2. Fix so the road reads at the jack-in zoom: the road surface sits on top of the earth lid (or the earth stops at the
   curb), keeping the section cut look elsewhere. Smallest seam; config numbers; no change to netrun rooms behaviour.
3. Road look target: luma ~25-35, lane marks, wet reflections of neon/windows, streets uncolored.
4. Re-run CEN3's zoom frames 025/070/200 (same cameras) and add a row to a new sheet D:/rc_tmp/critic/cy8/cy8b_sheet.png:
   d2b2c94ef | CY8B, luma labels; plus the street pose of one netrun room (prove the section earth still looks right).
5. Note for build: does TR1's lane traffic now show (if its branch can be merged locally in a scratch copy, try; else say how).

## Done when / Stop when
Sheet + CY8_NOTES update; QUICK `python tools/dev/check.py pre --base 8786c0ce7` green; test_city_plate_parity green;
`QUICK=1 git commit` on art/cy8-city-look. Windowed only via tools/run_windowed.py holding D:/rc_tmp/critic/godot_slot3.lock
(noclobber, own tag, remove only if yours). Never run python with cwd D:/rc_tmp. Stop at 90 min or 30 min without progress ->
HANDOFF. Report: RESULT block <= 10 lines.
