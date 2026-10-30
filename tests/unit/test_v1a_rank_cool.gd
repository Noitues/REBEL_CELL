extends GutTest
## V1a (rules tier fast): a completed netrun raises Rank only at the operative's highest open tier
## (GDD 5.3: Rank 0 / 1 / 2 / 3 -> T1 / T2 / T3 / T4), and COOL is cut (GDD 7.5, P1).
## v2 port S10: every campaign is a v2 campaign; the v1 branches of this script are gone.

const D := preload("res://tests/helpers/waves_netrun_driver.gd")

var _cfg: CampaignConfigData


func before_all() -> void:
	_cfg = CombatFixture.config()


func _clear(rank: int, tier: int) -> int:
	var c := D.campaign(6)
	c.roster[0].rank = rank
	var corp := ContentRegistry.get_content(&"solace") as CorporationData
	var s := NetrunSession.start(CombatFixture.resolver(), c, c.roster[0].id, tier, D.site_id(c), 3, corp)
	assert_eq(s.run.kind, "netrun")
	s._complete_run()
	return c.get_operative(c.roster[0].id).rank


func test_a_clear_at_the_highest_open_tier_ranks_up() -> void:
	assert_eq(_clear(0, 1), 1, "Rank 0 opens T1: a T1 clear counts")
	assert_eq(_clear(1, 2), 2, "Rank 1 opens T2")
	assert_eq(_clear(2, 3), 3, "Rank 2 opens T3")


func test_a_lower_tier_clear_does_not_rank_up() -> void:
	assert_eq(_clear(1, 1), 1, "Rank 1 opens T2: a T1 clear is no Rank")
	assert_eq(_clear(2, 2), 2)
	assert_eq(_clear(3, 1), 3)


func test_the_rank_rule_is_the_highest_open_tier() -> void:
	var c := D.campaign(6)
	var cls := ContentRegistry.get_content(&"breaker") as ClassData
	var op := c.roster[0]
	for rank in 4:
		op.rank = rank
		assert_eq(CampaignRules.max_tier_for(op, cls), rank + 1, "Rank %d opens T%d" % [rank, rank + 1])


func test_cool_is_cut() -> void:
	var v2 := D.campaign(6)
	v2.schematics = 100
	v2.heat = 40
	CampaignRules.buy_heat_reduction(v2, _cfg)
	assert_eq(v2.heat, 40, "COOL is cut (GDD 7.5): nothing is bought")
	assert_eq(v2.schematics, 100)
	assert_ne(CampaignRules.scrub_error(v2, _cfg), "", "the preview says why")
