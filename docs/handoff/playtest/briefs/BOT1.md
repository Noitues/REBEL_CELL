# BOT1: the port's campaign bots play the G1-G4 moves (doctrines, MENDER, SECOND HOLSTER, netrun assists)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-campaign-b (sha in the launch prompt). Records: DECISIONS SY28 (wheel2, holster / mend moves), SY29 (doctrines,
SUPPLY LINES page), SY30 / SY31 (assists netrun-only). Page bot rules for reference: the prototype page's bot (tools/proto_web
on the base): botAssistFight, the MENDER bot (lowest index), SECOND HOLSTER default, doctrine milestone picks.
Owns: the port's campaign bot / jump driver (BJumpDriver and whatever drives campaigns in tests and tools), their tests.
Not: rules (read only), views, goldens (no golden may change: bots are not in the recorded games).

Items:
1. Find every pending choice the port's bot cannot answer today with wheel2 / scope2 / assist2 on: doctrine milestone pick,
   SUPPLY LINES page (card:K / card:skip / reroll), MENDER (mend:W when c.mend_q > 0: lowest wedge), SECOND HOLSTER
   (holster:OPID:KEY: keep the default unless the page bot picks otherwise), netrun bench assists (assist:OID@WEDGE as the
   page's botAssistFight does), the wheel2 sticker sheets (place / skip as the page bot).
2. Teach the bot each, mirroring the page bot's rule (same tie breaks: IdSort). A campaign at the shipped levers then runs
   from start to an end screen without stalling.
3. Tests: a seeded bot campaign at the shipped levers reaches an end (win or loss) with no stall; each choice is taken at
   least once in the seed set; lever 0 bots unchanged.
Done when: `check.py pre --base <launch sha>` green; test_campaign_golden, test_pv1_golden_parity, test_sy28d_moves,
test_sy29_g2, test_sy31_g4 and the new tests pass (one --select per name).
Stop when: 2 h or 150k context -> commit, HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines, with how many seeded campaigns finished and how.
