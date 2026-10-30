extends GutTest
## Inner Ring segment swaps (GDD 6.4; v2 port S10: the wheel fights are gone, so only the campaign side stays):
## the Rank 3 segment swap flow (CampaignRules.swap_ring_segment, its options and the save round trip).


func test_rank_3_swap_flow() -> void:
	var cfg := CombatFixture.config()
	var lookup := GridFixture.lookup()
	var corp := ContentRegistry.get_content(&"solace") as CorporationData
	var breaker := ContentRegistry.get_content(&"breaker") as ClassData
	var c := CampaignRules.new_campaign(corp, cfg, lookup, 1, breaker, GridFixture.home_node())
	var op := c.roster[0]
	assert_eq(CampaignRules.swap_ring_segment(c, lookup, op.id, 2, &"seg_echo")[0]["type"], "refused", "Rank 0 has no swaps")
	op.rank = 3
	assert_eq(CampaignRules.ring_segment_options(op, breaker), [&"seg_corrupt", &"seg_anchor", &"seg_accelerator", &"seg_echo"])
	assert_eq(CampaignRules.swap_ring_segment(c, lookup, op.id, 2, &"seg_x2")[0]["type"], "refused", "not an option")
	assert_eq(CampaignRules.swap_ring_segment(c, lookup, op.id, 2, &"seg_echo")[0]["type"], "segment_swapped")
	assert_eq(op.ring_segment_ids, [&"", &"", &"seg_echo"])
	# Back to the default.
	CampaignRules.swap_ring_segment(c, lookup, op.id, 2, &"")
	assert_eq(op.ring_segment_ids, [&"", &"", &""])
	var again := CampaignState.from_dict(c.to_dict())
	assert_eq(again.get_operative(op.id).ring_segment_ids.size(), 3, "swaps survive save/load")
