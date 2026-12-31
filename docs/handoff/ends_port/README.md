# The end pictures on the port's campaign (slice 5 of JOIN_PLAN.md)

Written against `port-campaign-b` f5b1b990b and tested in that tree. Hidden from Godot here, because this branch has not got the port's classes. What it means: `../raid_reintegration/PORT_ENDS.md`.

| Here | In the joined tree |
|---|---|
| `end_campaign.gd` | `scripts/ui/hq_edge/` |
| `b_crew_book.gd` | `scripts/state/` |
| `b_campaign_session.patch` | two places in `scripts/core/b_campaign_session.gd`: the variable, and one sweep after each move beside `archive.sweep` |
| `test_end_campaign.gd` | `tests/unit/`, and into the manifest |
| `record_port_ends.gd` | only to record `tools/transition_lab/port_ends.txt` again |

Needs city's `CityCampaign` and `port_places.json` (for which place a site is, and what is ours) and our plain `HqFacts` and `DossierFacts`.

**How it was tested:** in the port's tree with those files copied in, `DossierFacts` without its `build` (as the merge has it), and a stand-in for `CityViewGround` that holds only
`MOST := 32`. 10 of 10. The port's own `campaign_golden`, `b_campaign_save`, `sy34_boss_camp`, `prs2_bench_sell` and `b7_end_screen` stay green with the patch. The port's full suite was not run.

**Calls for `BStage`:** after a move, `EndCampaign.at(gs)` says which picture is due; `hq(gs, places)` and `file(gs, places)` fill it. `places` is `TitleCity.places(...)`.
