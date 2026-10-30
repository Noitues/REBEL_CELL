extends GutTest
## V1a (rules tier fast): on a v2 campaign a completed netrun raises Rank only at the operative's highest open tier
## (GDD 5.3: Rank 0 / 1 / 2 / 3 -> T1 / T2 / T3 / T4), and COOL removes 10 Heat (GDD 4.4 / 11.4, config v2_cool_heat).
## v1 campaigns keep their behavior (every netrun clear is a Rank, COOL is heat_purchase_amount).

const D := preload("res://tests/helpers/waves_netrun_driver.gd")

var _cfg: CampaignConfigData


func before_all() -> void:
	_cfg = CombatFixture.config()


func _clear(v2: bool, rank: int, tier: int) -> int:
	var c := D.campaign(6)
	if v2:
		c.combat_model = NetrunWaves.MODEL_WAVES
	c.roster[0].rank = rank
	var corp := ContentRegistry.get_content(&"solace") as CorporationData
	var s := NetrunSession.start(CombatFixture.resolver(), c, c.roster[0].id, tier, D.site_id(c), 3, corp, &"", NetrunWaves.MODEL_WAVES if v2 else NetrunWaves.MODEL_WHEEL)
	assert_eq(s.run.kind, "netrun")
	s._complete_run()
	return c.get_operative(c.roster[0].id).rank


func test_a_v2_clear_at_the_highest_open_tier_ranks_up() -> void:
	assert_eq(_clear(true, 0, 1), 1, "Rank 0 opens T1: a T1 clear counts")
	assert_eq(_clear(true, 1, 2), 2, "Rank 1 opens T2")
	assert_eq(_clear(true, 2, 3), 3, "Rank 2 opens T3")


func test_a_v2_lower_tier_clear_does_not_rank_up() -> void:
	assert_eq(_clear(true, 1, 1), 1, "Rank 1 opens T2: a T1 clear is no Rank")
	assert_eq(_clear(true, 2, 2), 2)
	assert_eq(_clear(true, 3, 1), 3)


func test_a_v1_campaign_ranks_up_on_every_netrun_clear() -> void:
	assert_eq(_clear(false, 1, 1), 2)


func test_the_rank_rule_is_the_highest_open_tier() -> void:
	var c := D.campaign(6)
	c.combat_model = NetrunWaves.MODEL_WAVES
	var cls := ContentRegistry.get_content(&"breaker") as ClassData
	var op := c.roster[0]
	for rank in 4:
		op.rank = rank
		assert_eq(CampaignRules.max_tier_for(op, cls), rank + 1, "Rank %d opens T%d" % [rank, rank + 1])


func test_cool_is_minus_10_heat_on_v2_and_the_v1_amount_on_v1() -> void:
	assert_eq(_cfg.v2_cool_heat, -10)
	var v2 := D.campaign(6)
	v2.combat_model = NetrunWaves.MODEL_WAVES
	v2.schematics = 100
	v2.heat = 40
	CampaignRules.buy_heat_reduction(v2, _cfg)
	assert_eq(v2.heat, 30, "COOL: -10 Heat on a v2 campaign")
	var v1 := D.campaign(6)
	v1.schematics = 100
	v1.heat = 40
	CampaignRules.buy_heat_reduction(v1, _cfg)
	assert_eq(v1.heat, 40 - _cfg.heat_purchase_amount, "v1 keeps heat_purchase_amount")
	assert_eq(CampaignRules.cool_heat_delta(v2, _cfg), -10, "the preview reads the same delta")
