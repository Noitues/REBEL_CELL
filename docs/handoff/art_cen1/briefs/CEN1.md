# CEN1 — plate-parity census for the PTN1 / PTN2 city changes (verdict for the port)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Ask: build session (port coordinator): the city change from PTN1 (281d9f47e, "city lighter + no sprawl on mountains") and
PTN2 CY7 (2afc78f53 / merge e2688465b) was re-pinned in tests/unit/test_city_pg2.gd (hash) during RF1 (0a610e2c4) without an
element census against the approved plates. Rule: a city rules slice lands only when the census matches.
Worktree: D:/rc_art/cen1, detached at port-campaign-b 1253de009 (read-only verdict: do not commit there, do not fix the city).
Owns: D:/rc_tmp/critic/cen1/* and the report. Not: any repo file.

Items:
1. Run `tests/unit/test_city_plate_parity.gd` (CityPlateCensus, seeds 1/7/11, poses map/district/street; floors
   CityLookConfigData.floor_of) on 1253de009, headless, one test script:
   `godot --headless --path . -s addons/gut/gut_cmdln.gd -gtest=res://tests/unit/test_city_plate_parity.gd -gexit`
   (background + tools/dev/wait_for.py; logs via tools/dev/logsum.py; never cat a log).
2. Same on the commit before PTN1 (281d9f47e^) in a second detached worktree D:/rc_art/cen0 (create from D:/rc_art/godot_look,
   remove it after), so each element row has before / after counts.
3. Also run tests/unit/test_city_pg2.gd at 1253de009 and say what its re-pinned hash covers.
4. Table per element x pose x seed: stack-off, stack-on, floor, before (281d9f47e^) and after (1253de009); mark each MATCH /
   MISS (below floor) / DROP (fell > 10 % vs before even if above floor). Map PTN1/PTN2 changes (mountain sprawl removal,
   lighter grade, hills, zoom road) to the rows they move.
5. Verdict: MATCH (census holds) or MISSES (list rows, likely cause commit). Grade / lighting changes have no census row:
   say so; they need a visual plate check (APPROVED_PLATES city plate) which is a separate step.

Deliver: D:/rc_tmp/critic/cen1/CEN1_REPORT.md (table + verdict, <= 80 lines). No commits anywhere.

## Done when / Stop when
Report exists with a verdict line. Headless only (no window, no slot lock needed). Never run python with cwd D:/rc_tmp.
Stop at 90 min or 30 min without progress -> HANDOFF with what ran. Report: RESULT block <= 10 lines.
