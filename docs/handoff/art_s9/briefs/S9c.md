# Art slice S9c: Solace HQ landmark at least twice the size

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Worktree: D:/rc_art/solace_s9 (branch art/solace-look-s9, head 9fd986786). Round tag: S9c
Ruling: designer 2026-11-21 (in chat to art): "Solace HQ building is too small. Increase at least 100 percent."
Default taken: 2.0x linear (uniform) scale of the Solace HQ landmark (glb + its compound), so height and footprint both
double. The number goes in config (corp identity or hq compound data), not code. Only Solace.
Owns: scripts/city3d/ landmark / HQ compound placement, hq_compound_stage.gd, content/city/hq_compounds/solace.tres,
content/city/corp_identity/solace.tres, content/config/city/*, the landmark reservation (lots under the HQ).
Not: scripts/core, scripts/state, raid rules, city_a2_corridors.gd, city_density.tres and the DENSE5 lot/density files
(build's DENSE5 agent edits them now: if the HQ's reserved lots live there, STOP and report what change build must make).

## Items
- S9c.1 Find every place the Solace HQ's size comes from (glb scale, reserved lot box, `layer_slots` / `central_server` /
  `entry` positions, crown holo `landmark_slot`, HQ run ortho). Scale them together by one config factor
  (`hq_scale`, Solace 2.0, others 1.0) so slots, entry and crown stay on the building. Raid / HQ-run rooms must still
  sit on their floors; the HQ run camera may refit (hq_run_ortho_scale_by_corp) so the page still frames it.
  Tests: the factor reaches placement; slot points stay inside the scaled mesh bounds; other corps unchanged.
- S9c.2 Captures at the S9b poses (solace:city, solace:hq --zoom 440 at 1920x1080, raid, netrun, district) to
  D:/rc_tmp/critic/world/facade/s9c/, parity sheets vs D:/rc_tmp/critic/world/facade/s9b/k10/*_after.png.
  Hold D:/rc_tmp/critic/godot_slot3.lock for every windowed run.
- S9c.3 DECISIONS entry citing the ruling and the 2.0 default.

Done when: one commit per item; QUICK `check.py pre --base 036c99f09` green; city focus tests
(`python tools/run_tests.py -j 2 --select test_city3d_`, `--select test_solace_kits`, `--select test_art5_`, plus any raid / hq
test you touch) green; schema smoke + validate_content green; sheet paths in the report.
Stop when: 2 h, or 40 min without progress -> HANDOFF.
Report: RESULT block, 12 lines or fewer.
