# SY28d: sync G1c (game-v2 4d3724632) + the wheel2 raid form; SY28 finished

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: the SY28c branch tip (sha in the launch prompt; parts 1-3 of SY28: wheel, session, save, prices, bench, fight
hooks). Merge game-v2 @ 4d3724632 EXACTLY on top. Brief of record: docs/handoff/playtest/briefs/SY28.md; open items in
docs/handoff/STATE_rules.md. Spec: tools/proto_web/export/ENGINE_ORDER.md section AE (and AD fixes); g1_fixture.
Owns: as SY28 (rules only; the wheel VIEW PTT2 is the next slice).

G1c (prototype): the wheel is complete except bench assists. No golden changed; env unchanged.
- Raid lines (AE): QUICK DRAW = tick-0 pre-pass (kills carry tick 0, no burst frame); CHAIN RUNNER = one more shot per
  killing shot, the extra buys none; OVERRIDE = 3 raw on jam wear-off; FORTIFIER = barricade / wall weapon within 1
  stops at 1 integrity in round 1; TRAINER = +1 option on Resupply, the non-armory setup shop and level-up offers; EDGE;
  RELAY (+1 reach for SENTRY, DRONE, LURE, BEACON, MAST within 1); tag minors on the CORE signature's hits: STAR POWER =
  EXPOSED, ACID = SHRED, SPIKE = SLOW, TRACER = new MARKED state (next hit +1). Also the raid engine numbers part 2 left
  open (cqbN / cqbR / sAdd / farAdd / vsJamAdd / execAt) and BANKER / FAST LEARNER / TRAINER crew rules off for wheel2.
- New moves: holster:OPID:KEY (SECOND HOLSTER payload; default first deck payload by id); mend:W (MENDER repair wedge;
  pending K.mq when more than one wedge is cracked; bots lowest index). Bench majors pay after a netrun
  (cellAfterNetrun) and after a raid (cellBenchPay).
- Raid active list (AM.WH.g1.raidList) as a pure function; wheel2 text lines from talent_wheel2.json (12 CT_* rows with
  their own half-strength line per mode) imported for the view.
- Prototype fixes inside wheel2: TILL on weapons with their own pay; SKEET and TANK BUSTER stack.

Items:
1. Merge + import + check_import green; counts re-pinned naming SY28d.
2. Rules above behind wheel2; preview = result on raids (a subset of g1_fixture's random raids); save covers the two new
   moves and pending K.mq.
3. Parity: fights 65/65, raids 40/40, campaigns 7/7, layout 7/7, golden_port green; lever wheel2 0 identical.
4. DECISIONS: finish the "2026-12-01 SY28" entry (parts 1-4, what the view needs).
Done when: `check.py pre --base f3ab69765` green; test_pv1_golden_parity, test_import_b, test_raid_golden,
test_campaign_golden, test_takeover_golden_fights, test_b_campaign_save, test_sy28_wheel2, test_sy26_autoclave,
test_no_bare_id_sort and new tests pass (one --select per name).
Stop when: 2 h or 150k context -> commit, update STATE_rules.md, HANDOFF.
Report: the RESULT block of common.md, <= 15 lines, plus the full PTT2 view NEEDS.
OPUS-BECAUSE: raid-engine timing changes (tick-0 pre-pass, extra shots, wear-off triggers) must keep preview == result and every raid golden byte-exact at lever 0.
