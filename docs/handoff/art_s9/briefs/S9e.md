# Art slice S9e: fewer rooftop red beacons; random per-building corp tint

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Worktree: D:/rc_art/solace_s9 (branch art/solace-look-s9, head = the commit after 6dc926f9b). Round tag: S9e
Rulings (designer 2026-11-21, DECISIONS "Designer rulings after S9d"):
- "The city now has too many roof red lights." A-223 keeps beacons red and bright: keep them, use fewer.
- "would like the buildings to have some shading toward a corporation color but random still."
Owns: scripts/city3d/ beacon placement and building kit / material paths, shaders/city/city_building.gdshader,
content/config/city/*, content/city/corp_identity/*. Not: scripts/core, scripts/state, raid rules, DENSE5 lot/density files
(city_a2_corridors.gd, city_density.tres), the accepted Solace look (S9b grade_keep; S9d HQ).

## Items
- S9e.1 Beacons: find where rooftop red beacons are placed (A-223) and how many the solace:city pose shows today. Cut the
  share to about a third by a config share (seeded, deterministic, by building id; tallest buildings keep theirs first so
  the skyline still reads). Test: the share is honoured and the result is the same for the same seed.
- S9e.2 Corp tint: each building gets a seeded random amount (config min..max, default 0.10..0.45) of tint toward the
  colour of the corp whose territory it stands in. Use the existing corp colours (mast tips / territory colour), not new
  ones; no new red (a red corp colour stays as it is for beacons only: for a red-coloured corp, report it and skip the tint).
  Unowned / neutral lots: no tint. Solace keeps its accepted pale look: apply the tint on top only if it still reads pale
  grey-green (else skip Solace and say so). Deterministic by building id. Test: amount in range, same seed same tint,
  neutral = 0.
- S9e.3 Captures (hold D:/rc_tmp/critic/godot_slot3.lock; create, delete after): scene res://tools/city/city_lab.tscn,
  poses solace:city, solace:grid and `solace:hq --zoom 2200` at 1920x1080, to D:/rc_tmp/critic/world/facade/s9e/, with parity
  sheets against D:/rc_tmp/critic/world/facade/s9d/ (city_after.png, hq_z2200_after.png).
- S9e.4 DECISIONS entry (what was chosen, the config numbers).

Done when: one commit per item; QUICK `check.py pre --base 036c99f09` green; `python tools/run_tests.py -j 2 --select X` for
test_city3d_, test_solace_kits, test_art5_, test_s9c_hq_scale and any beacon test you touch, green; schema smoke and
validate_content green. New test scripts go into tests/test_manifest.json.
Stop when: 2 h, or 40 min without progress -> HANDOFF. Kill only processes you started.
Report: RESULT block, 12 lines or fewer, with image paths, beacon count before/after and the tint range.
