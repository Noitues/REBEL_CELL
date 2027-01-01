# FWB3b: four-wedge lever scaling, per the engine source (four-wedge session, v16d f0823bbdb)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-fw @ 54acbab97. Branch port-b/fwb3b. Owns: scripts/core/four_wedge/, tests/unit/test_fwb3_levers.gd, DECISIONS "FWB3" lines.
Engine truth (four-wedge.html doAct / info at f0823bbdb):
1. hot is ADDITIVE: n = 0-based index of the wedge's real actions this turn (skips do not count); bonus = (n > 0 ? n + hot : 0).
   hot=2 -> +3, +4, +5. (Port has hot*(n+1): wrong off default.)
2. probe: player wedges only. ATTACK: draw += probe x hit records of that action on wedges other than itself (CASCADE carry-on
   hits included). DEFEND / HEAL (also a drained HEAL): += probe once per action. STATUS: no number (reveals the next spin).
3. cascade: part of the wedge's value bonus in info: amp += cascade once if the wedge holds any CASCADE (not per copy), on
   every action of that wedge; the carried overkill is the raw overkill, no bonus. Check the port matches.
4. firestorm SPILLS per corp wedge: b = min(block, firestorm); block -= b; if firestorm > b: hp -= firestorm - b (take at 0).
5. sterile: on each target of a corp HEAL action (enemy power STERILE): VIRUS, JAM, MARK each = max(0, n - sterile); HAYWIRE untouched.
Items: fix each in code; a lever test per item at a non-default value with the expected number worked by hand from the rule
above; fix the DECISIONS "FWB3" scaling lines to these; forecast = result still holds.
Done when: `check.py pre --base 54acbab97` green; golden 502/502 + 28/28. Stop when: 60 min -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines.
