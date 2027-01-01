# FWB3: four-wedge core sync to engine v16d (config levers + HAYWIRE order)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: branch port-fw @ 890e04483 (FWB2). Branch port-b/fwb3 from it.
Export: claude/four-wedge-proto-abf076 @ f0823bbdb (engine v16d; fetch from D:/Godot/rebel_cell). Goldens are byte-identical to
5310523c9; only data/config.json, data/export_info.json and the README changed. Re-copy tools/proto_web/export_fourwedge at f0823bbdb.
Items:
1. Re-import (tools/import_fw): FwConfigData gains every new cfg field: paint, bootstrap, overdrive, battery, haywire,
   haywireNeedle, firestorm, blackout, counter, shortCircuit, feedback, deadline, amplifier, spoils, lifeline, focus, follow,
   momentum, hot, probe, cascade, sterile, bootJam, bootJamNeedle (schema smoke check + DECISIONS line). check_import green.
2. FwPlay / FwResolver read those fields instead of named constants (none of those numbers left in code). Structure numbers
   the export calls structure (needle +1, base value / reach 1, STATUS x2 min 1, status-on-hit +1, mirror 1+value, SCRAMBLE 1,
   TIME BOMB x2, SALVO +1/buff, BLAST +1/target) stay named constants with a comment.
3. HAYWIRE: the count drops BEFORE the wedge's own take (engine doAct order) and only while above 0; never -1. Remove the
   "quirk kept on purpose" code + its DECISIONS line; add a test.
4. A lever test: changing two cfg values (e.g. hot, focus) changes the result and forecast = result still holds.
Done when: `check.py pre --base 890e04483` green; golden 502/502 + 28/28 from own state; forecast test green; DECISIONS "FWB3".
Stop when: 90 min or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 12 lines.
