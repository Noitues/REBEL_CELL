# Art slice S9d: Solace HQ tower at 4x, a major landmark

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Worktree: D:/rc_art/solace_s9 (branch art/solace-look-s9, head 098b5088b). Round tag: S9d
Ruling: designer 2026-11-21: "double the size of the solace HQ again (4x total). It should be large, obvious, and a
significant landmark." S9c made `hq_scale_by_corp` {solace: 2.0} (CityConfig); this round sets it to 4.0.
The grey concrete base platform: the designer wants it changed ("revert"); what that means is being asked now.
Do NOT touch the platform in this round.
Owns: as S9c (scripts/city3d HQ placement, hq_compound_stage.gd, Solace content, content/config/city/*).
Not: scripts/core, scripts/state, raid rules, DENSE5 lot/density files (city_a2_corridors.gd, city_density.tres, the plan's
HQ_LOTS reserve): if the 4x tower needs a bigger reserve, report the exact change build must make.

## Items
- S9d.1 Set solace hq_scale to 4.0. Make every consumer hold at 4x: crown holo, layer slots, entry, central server,
  HQ-run camera (the page must still frame the whole tower), cleared-lot circle, raid view. Update test_s9c_hq_scale
  expectations. Check: no other building intersects the tower (list any that do, with lot ids), and the tower is not clipped
  by the camera far plane or fog in the city map views.
- S9d.2 Captures (hold D:/rc_tmp/critic/godot_slot3.lock): scene res://tools/city/city_lab.tscn, `--pose solace:hq
  --zoom 1100 --size 1920x1080` (compare with D:/rc_tmp/critic/world/facade/s9c/hq_z1100_after.png), `--pose solace:city`,
  raid and netrun poses as S9c, to D:/rc_tmp/critic/world/facade/s9d/, plus parity sheets vs s9c.
- S9d.3 DECISIONS entry citing the ruling.

Done when: one commit per item; QUICK `check.py pre --base 036c99f09` green; `python tools/run_tests.py -j 2 --select X` for
test_city3d_, test_solace_kits, test_art5_, test_s9c_hq_scale and any raid / hq test you touch, green; schema smoke and
validate_content green. A new test script goes into tests/test_manifest.json.
Stop when: 90 min, or 30 min without progress -> HANDOFF. Kill only processes you started.
Report: RESULT block, 12 lines or fewer, with image paths and the clip list.
