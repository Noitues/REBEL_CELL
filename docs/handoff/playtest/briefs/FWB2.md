# FWB2: four-wedge rules core, part 2: card plays + SEND IT to full golden parity (integration plan B1)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: branch port-fw @ e044bc793 (FWB1). Branch port-b/fwb2 from it. Handoff list: docs/handoff/STATE_fwb1.md.
Export: tools/proto_web/export_fourwedge (copied at four-wedge 5310523c9; ENGINE_ORDER.md + the engine FW block in
four_wedge.html at that sha are the source of truth for card effects: info / doAct / play are code, hand-port them).
Owns: scripts/core/four_wedge/, scripts/data/fw_* (minimal), tests/unit/test_fwb2_* + test_fwb1_golden.gd. Not: views,
Takeover code, Campaign B export, generated content (fix through tools/import_fw).
Items:
1. Card plays: every one of the 65 cards (buff / NOW / power, targets incl. TG_ANY_WEDGE, TG_WEAK_CORP_WEDGE, cost X),
   statuses (VIRUS, JAM, MARK, HAYWIRE; cap 9; per-wedge reading), the 16 named states, guard flags (REFLECTING, COUNTER,
   MIRROR, LEECH), PROBE / SPOILS / RECYCLE.
2. SEND IT: order, one action, a wedge changing sides, the late step, tick, outcome (ENGINE_ORDER C*), fight end.
3. Forecast = result: a forecast function returning the post-SEND-IT board + event list; test it equals the real result on
   every golden turn and on random fights.
4. Golden harness: replay every fight FROM ITS OWN STATE (not the golden's): 502/502 steps equal, 28/28 end states.
5. One unit test per card family / status reading (rule 6), DECISIONS "FWB2".
Done when: `check.py pre --base e044bc793` green; test_fwb1_golden 502/502 from own state; forecast = result test green.
Stop when: 2 h or 150k context -> commit, HANDOFF with the passing / pending counts and the list of what is left.
Report: the RESULT block of common.md, <= 15 lines.
