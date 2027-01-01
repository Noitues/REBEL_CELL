# Area: rules (deterministic core, state, resolvers, save, content)

Owns: `scripts/core/`, `scripts/state/`, `scripts/data/` (minimal; every schema change gets a
`tools/schema_smoke_checks.gd` check and a DECISIONS entry), `content/`, the rule tests
(`test_rng_service`, `test_campaign_golden`, `test_raid_golden`, `test_street_golden`,
`test_takeover_golden_fights`, `test_b_campaign_rules`, `test_b_campaign_save`, `test_save_service`).
Reference: GDD (source of truth), TECH_SPEC 4–8, DECISIONS "Locked design decisions" and the
designer rulings by date (grep).
Rules specific here: no Node, scene, autoload or `SignalBus` reference in core; every input that can
vary is a parameter; RNG streams by name from `RngService`; every rule change comes with a test
that shows preview == result and that a seeded replay still matches; ties by content id then node
id; a number that tunes behaviour goes in `content/config/campaign_config.tres` with a
`CampaignConfigData` field, never inline. Save compatibility is not required (ruling 2026-10-05)
but say in the report when a save format changes.
**But a change of a rule or a number of the raid or the fight must not close the saves of the batches before** (orchestrator, 2026-12-31: batch 32
nearly went out refusing every campaign with a raid behind it). A save replays its moves, so old ones need the old rule or number (`BCampaignSession.raids_from`
is the pattern). `test_saves_go_on` opens every save under `tests/fixtures` and plays on; add one of your own code:
`godot --headless --path . -s tools/raid_b/record_save.gd -- saved_in_batch_<n>` (two raids behind it) and
`godot --headless --path . -s tools/raid_b/record_middle.gd -- batch_<n>` (in the middle of a run, a fight and a raid, and the fight at their HQ).
Mechanics the GDD lacks are not built: log them under "Open questions for the designer".
