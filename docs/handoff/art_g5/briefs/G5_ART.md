# G5 art: retire the legacy netrun_art street derive (RET1 "With the switch")

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Base: 7fba35560 (port-campaign-b, G5A merged) on branch art/g5-netrun-art-retire, worktree D:/rc_art/g5_retire. Round tag: G5ART
List: D:/rc_art/art-pass/docs/concepts/HANDOFF_PACKAGE/G5_NETRUN_ART_FILES.md. DECISIONS "G5A" says what build already removed.
State at hand-off: the art-owned files are already `git rm`-ed in the index (scripts/netrun_art legacy set + street_r2_*,
scripts/city3d dress_frontage / street_dressing / street_light_rig, tools/netrun_art rig.py, derive/, r2/,
gen_street_r2_config.py, dump_game_worlds, the street-twin Python tests and fixtures). Nothing is committed yet.
Owns: everything that still names those files. Not: scripts/core, scripts/state, raid, DENSE4 files.

## Items
- G5ART.1 Fix what still names a deleted class or module (found with git grep at 7fba35560):
  delete tests/unit/test_aaa_street_look.gd and test_na24_dressing.gd (derive + StreetDressing) and their
  tests/test_manifest.json lines; in test_rc_look_street.gd drop the asserts that compare against RevealTiers (the ramp
  stays, its other pins stay); delete tools/city/na22_lab.gd (+ .tscn, .uid) (NetrunPose / NetrunFrustum);
  tools/netrun_art/tests/test_na03_determinism.py and test_na04_followups.py import the deleted producer / gen_fixtures:
  remove those tests or the parts that need them; addons/rc_look/README.md:48,122 prose. Check tools/batch/build_na21_ports.py,
  build_w1_briefs.py and tools/netrun_art/parity_sheet.py / poses.py: change them only if they import a deleted module.
  KEEP street_r2.tres, street_r2_render.tres and their data classes: addons/rc_look/scripts/rc_look_street.gd:54 and
  test_rc_look_slots read them (log it in the report).
- G5ART.2 CityZoomMotion.beat (scripts/city3d/city_zoom_motion.gd:80) asks Motion.live:
  `return e.duration if (e != null and Motion.live(id)) else 0.0` (1x meaning kept). Take the 15 entry_* ids out of
  test_motion_lab_demos AWAITING_FIX; fix any test that relied on non-zero beats headless.
- G5ART.3 One DECISIONS entry (G5ART: files removed, kept and why; the beat change).

Godot: headless only (build's "suite done" came 2026-11-21). NO windowed Godot: build's G3 capture pack runs; nothing here needs a window. One Godot at a time, tests -j 2 at most.
Done when: one commit per item; `python tools/dev/check.py pre --base 7fba35560` green; `git grep` for every deleted
class name returns only comments; schema smoke + validate green.
Stop when: 90 min, or 30 min without progress -> HANDOFF.
Report: RESULT block, 12 lines or fewer.
