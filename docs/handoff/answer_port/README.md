# The city's answer on the port's campaign

Written against `port-campaign-b` f5b1b990b. Hidden from Godot, because this branch has not got the port's classes. Needs city's `docs/handoff/city_port/`. Why and how:
`docs/handoff/raid_reintegration/PORT_ANSWER.md`.

| Here | In the joined tree |
|---|---|
| `b_levels.gd` | `scripts/core/` |
| `levels.patch` | `git apply`: 17 lines in `b_campaign_session.gd`, `b_campaign_state.gd`, `b_cell_config_data.gd`, `b_cell_config.tres` |
| `city_answer.gd` | `scripts/ui/city_view/` |
| `test_b_levels.gd`, `test_city_answer.gd` | `tests/unit/`, and into `tests/test_manifest.json` (tier fast) |
