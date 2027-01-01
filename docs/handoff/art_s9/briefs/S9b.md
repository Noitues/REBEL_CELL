# Art slice S9b: Solace palette pushes through the night grade

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Worktree: D:/rc_art/solace_s9 (branch art/solace-look-s9, head b5ed29f65). Round tag: S9b
Ruling: designer 2026-11-21 "Yes push through": the Solace corp palette may push through the night grade
(build DECISIONS 036c99f09, morning sheet item 4).
Problem (S9.3 captures, D:/rc_tmp/critic/world/facade/s9/): the S9.1 pale green-grey facades / leaf-green glass / porthole
rows are near-invisible because CityGradeLook (post material in city_view_3d.gd:631) flattens them to the city grade.
Owns: scripts/city3d/ Solace look paths, the grade shader / CityGradeLook, content/city/corp_identity/solace.tres,
content/config/city/*. Not: scripts/core, scripts/state, raid rules, city_a2_corridors.gd, city_density.tres and other
DENSE5 lot/density files (a build agent is editing them now).

## Items
- S9b.0 Merge port-campaign-b into the branch first: `git fetch D:/Godot/rebel_cell port-campaign-b` then merge
  FETCH_HEAD (expected at or after 036c99f09). Resolve conflicts on your own files only; anything else -> HANDOFF.
- S9b.1 Make the Solace identity read under the grade. Simplest way that holds: e.g. a corp-identity strength in
  solace.tres that the grade honours (a mask/channel the building shader writes, or a per-corp grade bypass amount).
  The number lives in config. Other corps: unchanged pixels. No new red. Add a test that the strength reaches the shader.
- S9b.2 Captures: after-shots at the S9.3 poses (city, district, raid, netrun, hq) to D:/rc_tmp/critic/world/facade/s9b/,
  via `python tools/dev/lab_server.py capture`, plus a parity sheet (S9.3 after vs S9b) via `python tools/dev/parity_sheet.py`.
  Windowed: hold D:/rc_tmp/critic/godot_slot3.lock for every windowed run; if it is held, wait (wait_for.py, max 20 min).
- S9b.3 DECISIONS entry citing the ruling.

Done when: one commit per item; `python tools/dev/check.py pre --base <merged port-campaign-b sha>` green; city focus tests
(test_city3d_*, test_solace_kits, test_art5_*); schema smoke + validate_content green; sheet PNG path in the report.
Stop when: 2 h, or 40 min without progress -> HANDOFF.
Report: RESULT block, 12 lines or fewer.
