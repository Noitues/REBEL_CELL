# HQB1: the Autoclave as the campaign's corp HQ fight (behind a new lever, default OFF)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md (and screens.md for the one view line)
Base: port-campaign-b (sha in the launch prompt). Records: DECISIONS SY26 (Autoclave rules), BV1 (view + dev entry),
"Designer: port the Autoclave boss now"; HQ boss rulings (memory / DECISIONS): 3+ bosses, one picked at random per
campaign; each tier 3 site the player holds switches off one boss ability; boss loss starts an extra-tough Heat 100
retry raid (NOT designed or built in the prototype yet: out of scope here).
Owns: scripts/core + scripts/state (the campaign's HQ fight request), content/config lever row (port-only, documented),
a test, DECISIONS. Not: the boss rules themselves (SY26, read only), the retry raid, other bosses, goldens.

OVERNIGHT default (designer to confirm): new campaign lever `bossHq` (0 / 1, default 0 = today: the HQ fight is the stub).
At 1 the campaign's corp HQ fight is the AUTOCLAVE: the request carries the boss1 spec with `held` = the tier 3 sites the
player holds at that moment (site -> ability mapping from boss_abilities.json), boss1Ruled as shipped; the boss pick is a
one-entry list read from content so a later random pick (BOSS POOL) slots in by data, drawn on a named RngService
stream at campaign start (not used while the pool has one entry, so no stream moves at bossHq 0 or 1 with one boss).
Winning = the fight's normal win; losing = whatever the HQ fight's loss does today (the retry raid comes later).

Items:
1. The lever (config, no magic numbers), the request wiring, the pool-of-one read; save records the lever (version /
   migration if the format changes; old saves at 0).
2. Tests: bossHq 0 identical (every golden); bossHq 1 the HQ fight request has the boss1 spec, held matches the held
   tier 3 sites, abilities_on matches; a seeded campaign with the bot (BCampaignBot) reaches the HQ fight at bossHq 1.
3. The HQ fight screen at bossHq 1 shows the BV1 boss look (it should already, since BV1 reads cfg.b1): confirm with a
   flow test.
4. DECISIONS entry "2026-12-02 HQB1 (OVERNIGHT default, designer to confirm)".
Done when: `check.py pre --base <launch sha>` green; test_pv1_golden_parity, test_campaign_golden, test_sy26_autoclave,
test_bv1_boss_view, test_b_campaign_save, test_bot1_campaign_bot and the new tests pass (one --select per name).
Stop when: 2 h or 150k context -> commit, HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
