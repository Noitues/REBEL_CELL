extends GutTest
## v2 port S7 (rules tier fast): the v2 HQ step and the post rules of a v2 Solace campaign (GDD 3.3, 4.3, 5.3, 5.4, 7.1,
## 7.5): repair DOWN Sites / home, CLEAN, COOL, recruit; the story raid after the first netrun; on post until the next raid
## closes, +1 Rank on a clean defense, a wound when the post Site falls; the rank-up picks; carrying DOSEs into a netrun.
## A v1 campaign (combat_model empty) keeps the old rules.

const D := preload("res://tests/helpers/waves_netrun_driver.gd")

var _cfg: CampaignConfigData
var _corp: CorporationData
var _lookup: ContentLookup


func before_all() -> void:
	_cfg = CombatFixture.config()
	_corp = ContentRegistry.get_content(&"solace") as CorporationData
	_lookup = GridFixture.lookup()


func _v2(seed_value: int = 4) -> CampaignState:
	var c := D.campaign(seed_value)
	c.combat_model = NetrunWaves.MODEL_WAVES
	return c


## A claimed T1 Site with `node` installed (OK), next to home.
func _claimed(c: CampaignState, node: StringName = &"safehouse") -> StringName:
	var id := D.site_id(c)
	var n := _lookup.get_content(node) as NetworkNodeData
	var s := c.grid.site(id)
	s["status"] = GridState.SiteStatus.CLAIMED
	s["node_type"] = String(node)
	s["integrity"] = n.integrity
	s["max_integrity"] = n.integrity
	s["condition"] = GridState.Condition.OK
	return id


func test_a_new_v2_campaign_is_two_breakers_20_schematics_home_50() -> void:
	var c := _v2()
	assert_true(c.is_v2())
	assert_eq(c.roster.size(), 2)
	assert_eq(c.schematics, 20)
	assert_eq(c.grid.home_max_integrity, 50)
	assert_true(CampaignState.from_dict(c.to_dict()).is_v2(), "the model is saved")
	assert_false(D.campaign(4).is_v2(), "a campaign made without it is v1")


func test_the_hq_step_prices_repair_clean_cool_recruit() -> void:
	var c := _v2()
	c.schematics = 200
	var site := _claimed(c, &"relay")
	c.grid.site(site)["condition"] = GridState.Condition.DOWN
	assert_eq(CampaignRules.repair_cost(c, _cfg, _lookup, site), 10, "0.5 x the Relay's 20")
	CampaignRules.repair(c, _cfg, _lookup, site)
	assert_eq(c.schematics, 190)
	c.grid.home_integrity = 40
	CampaignRules.repair_home(c, _cfg)
	assert_eq(c.schematics, 180, "1 Schematic per home point")
	assert_eq(c.grid.home_integrity, 50)
	SolaceTideRules.add_infected(c.corp_theme.solace.tide, [site])
	SolaceTideCampaign.clean(c, _cfg)
	assert_eq(c.schematics, 170, "CLEAN is 10")
	assert_eq(SolaceTideCampaign.infected_count(c), 0)
	c.heat = 40
	assert_eq(CampaignRules.heat_purchase_price(c, _cfg), 25)
	CampaignRules.buy_heat_reduction(c, _cfg)
	assert_eq(CampaignRules.heat_purchase_price(c, _cfg), 25, "COOL is cut from v2 (P1, GDD 7.5): nothing is bought")
	assert_eq(c.heat, 40)
	assert_eq(c.schematics, 170)
	assert_eq(CampaignRules.rookie_price(c, _cfg), 15)
	for o in c.roster:
		o.wounded = true
	assert_eq(CampaignRules.rookie_price(c, _cfg), 0, "free when nobody can run (the campaign cannot stall)")


func test_the_story_raid_follows_the_first_netrun_in_a_v2_campaign_only() -> void:
	var c := _v2()
	c.runs_completed += 1
	var ev := SolaceTideCampaign.netrun_closed(c, _corp, _cfg, false)
	assert_eq(c.pending_raids.size(), 1, "a raid after netrun 1")
	assert_eq(int(c.pending_raids[0]["source"]), RC.RaidTriggerSource.STORY)
	assert_eq(String(c.pending_raids[0]["cadence"]), SolaceTideCampaign.REASON_STORY)
	assert_eq(SolaceTideCampaign.trigger_band(RC.RaidTriggerSource.STORY, _cfg), _cfg.solace_tide_story_band)
	assert_false(ev.is_empty())
	var raid := SolaceTideRaid.open(c, _corp, _cfg, c.pending_raids[0])
	assert_eq(raid.st.min_band, _cfg.solace_tide_story_band, "it hits at the story band")
	var v1 := D.campaign(4)
	v1.runs_completed += 1
	SolaceTideCampaign.netrun_closed(v1, _corp, _cfg, false)
	assert_true(v1.pending_raids.is_empty(), "a v1 campaign keeps the plain cadence")


func test_on_post_until_the_raid_closes_then_a_clean_defense_ranks_up() -> void:
	var c := _v2()
	var site := _claimed(c)
	var op := c.roster[1]
	CampaignRules.station(c, _lookup, op.id, site)
	assert_true(op.on_post)
	assert_ne(CampaignRules.recall_error(c, op.id), "")
	CampaignRules.recall(c, op.id)
	assert_eq(CampaignRules.stationed_site(c, op.id), site, "no recall while on post")
	var other := _claimed_other(c)
	assert_eq(CampaignRules.station(c, _lookup, op.id, other)[-1]["type"], "refused", "no move while on post")
	var err := CampaignRules.launch_error(c, _corp, _cfg, op, _lookup.get_content(op.class_id) as ClassData, CampaignRules.site_data(_corp, D.site_id(c)))
	assert_string_contains(err, "on post")
	assert_eq(CampaignRules.ready_operatives(c), [c.roster[0]] as Array[OperativeState])
	var rank := op.rank
	CampaignRules.close_posts(c, true)
	assert_eq(op.rank, rank + 1, "a clean defense on post: +1 Rank")
	assert_false(op.on_post, "the post ends with the raid")
	assert_eq(CampaignRules.stationed_site(c, op.id), site, "still stationed until moved")
	CampaignRules.recall(c, op.id)
	assert_eq(CampaignRules.stationed_site(c, op.id), &"", "now it can be recalled")
	CampaignRules.station(c, _lookup, op.id, site)
	CampaignRules.close_posts(c, false)
	assert_eq(op.rank, rank + 1, "no Rank on a raid that is not clean")


func _claimed_other(c: CampaignState) -> StringName:
	var first := D.site_id(c)
	for s in CampaignRules.launchable_sites(c, _corp, _cfg):
		if s.id != first and s.tier == 1:
			var st := c.grid.site(s.id)
			st["status"] = GridState.SiteStatus.CLAIMED
			st["node_type"] = "safehouse"
			st["integrity"] = 1
			st["max_integrity"] = 1
			st["condition"] = GridState.Condition.OK
			return s.id
	return &""


func test_a_post_left_down_falls_and_wounds_the_operative_who_sits_out_one_netrun() -> void:
	var c := _v2()
	var site := _claimed(c)
	var op := c.roster[1]
	CampaignRules.station(c, _lookup, op.id, site)
	c.grid.site(site)["condition"] = GridState.Condition.DOWN
	c.raids_lost = 1  # the next raid is not the first: its start runs the fall rule
	c.pending_raids.append({"raid_id": "", "source": RC.RaidTriggerSource.TERRITORY_CLAIM, "site_id": "", "model": "tide"})
	var raid := SolaceTideRaid.open(c, _corp, _cfg, c.pending_raids[0])
	var wounded := false
	for e in raid.open_events:
		wounded = wounded or e.get("type", "") == "wounded"
	assert_true(wounded, "the fall wounds the operative on post")
	assert_true(c.grid.is_taken(site))
	assert_true(op.wounded)
	assert_eq(CampaignRules.stationed_site(c, op.id), &"", "back to the reserves")
	assert_string_contains(CampaignRules.busy_error(c, op), "wounded")
	c.pending_raids.clear()
	c.runs_completed += 1
	SolaceTideCampaign.netrun_closed(c, _corp, _cfg, false)
	assert_false(op.wounded, "it sat out one netrun")


func test_a_down_post_keeps_its_operative_in_v2_and_recalls_in_v1() -> void:
	for v2 in [true, false]:
		var c := _v2() if v2 else D.campaign(4)
		var site := _claimed(c)
		var op := c.roster[1]
		CampaignRules.station(c, _lookup, op.id, site)
		var st := SolaceTideCampaign.load_state(c, _corp, _cfg)
		st.owned[site] = SolaceTideState.Cond.DOWN
		SolaceTideCampaign.store_state(c, st)
		assert_eq(CampaignRules.stationed_site(c, op.id) == site, v2, "v2: on post until the next raid (GDD 5.4)")


func test_rank_up_picks_at_ranks_2_and_3() -> void:
	var c := _v2()
	var op := c.roster[0]
	op.rank = 1
	assert_eq(CampaignRules.rank_picks_due(c, _cfg, op), 0)
	op.rank = 2
	assert_eq(CampaignRules.rank_picks_due(c, _cfg, op), 1)
	assert_eq(CampaignRules.rank_pick_operative(c, _cfg), op)
	assert_eq(CampaignRules.rank_pick_options(c, _cfg, op), CampaignRules.RANK_PICKS)
	CampaignRules.take_rank_pick(c, _cfg, op.id, CampaignRules.RANK_PICK_REFIT)
	assert_eq(op.waves_tower.count(&"bulwark"), 1, "SHIELD -> BULWARK")
	assert_eq(op.waves_tower.count(&"shield"), 1)
	assert_eq(CampaignRules.rank_picks_due(c, _cfg, op), 0)
	assert_eq(CampaignRules.take_rank_pick(c, _cfg, op.id, CampaignRules.RANK_PICK_SOCKET)[-1]["type"], "refused", "one pick per rank")
	op.rank = 3
	CampaignRules.take_rank_pick(c, _cfg, op.id, CampaignRules.RANK_PICK_GUARD)
	assert_false(CampaignRules.rank_pick_options(c, _cfg, op).has(CampaignRules.RANK_PICK_GUARD))
	var back := OperativeState.from_dict(op.to_dict())
	assert_eq(back.rank_picks, [&"refit", &"guard2"] as Array[StringName], "picks are saved")
	var v1 := D.campaign(4)
	v1.roster[0].rank = 3
	assert_eq(CampaignRules.rank_picks_due(v1, _cfg, v1.roster[0]), 0, "no picks in a v1 campaign")


func test_the_2_beam_station_card_shields_its_site_for_2_beams() -> void:
	var c := _v2()
	var site := _claimed(c)
	var op := c.roster[1]
	CampaignRules.station(c, _lookup, op.id, site)
	var plain := SolaceTideCampaign.load_state(c, _corp, _cfg)
	assert_true(plain.shield_beams.is_empty())
	op.rank = 2
	CampaignRules.take_rank_pick(c, _cfg, op.id, CampaignRules.RANK_PICK_GUARD)
	var st := SolaceTideCampaign.load_state(c, _corp, _cfg)
	var card := SolaceTideCampaign.CLASS_CARD_PREFIX + String(op.id)
	assert_eq(int(st.shield_beams.get(card, 0)), _cfg.rank_guard_shield_beams)
	# one Site, one D line blocked by the station card, then two more D beams: the plain card stops one, the upgrade two
	var board := SolaceTideCampaign.board_for(_corp, _cfg)
	for beams in [_cfg.solace_tide_sentry_shield_beams, _cfg.rank_guard_shield_beams]:
		var ctx := SolaceTideRules.Ctx.new()
		ctx.board = board
		ctx.cfg = _cfg
		ctx.cards[card] = ["D", "GUARD"]
		ctx.shield_beams = {card: beams}
		var sw := SolaceTideRules.Sweep.new()
		sw.owned = {site: SolaceTideState.Cond.OK}
		sw.sent = {site: card}
		for i in 3:
			SolaceTideRules.scan(ctx, sw, {"cells": [site], "type": "D", "home": false})
		assert_eq(int(sw.owned[site]), SolaceTideState.Cond.DOWN if beams == 1 else SolaceTideState.Cond.OK,
			"%d shield beam(s) after the block" % beams)


func test_doses_carried_into_a_netrun_leave_the_deck_and_the_unspent_return() -> void:
	for dies in [false, true]:
		var c := _v2()
		var tide := c.corp_theme.solace.tide
		for i in 3:
			SolaceTideRules.add_dose(tide)
		var corp := ContentRegistry.get_content(&"solace") as CorporationData
		var s := NetrunSession.start(CombatFixture.resolver(), c, c.roster[0].id, D.SITE_TIER, D.site_id(c), 77, corp, &"", NetrunWaves.MODEL_WAVES, 5)
		assert_eq(tide.dose_cards().size(), 1, "at most dose_carry_max (2) are carried")
		assert_eq(s.run.corp_theme.solace.doses_held, 2)
		var saved := NetrunSession.from_dict(CombatFixture.resolver(), c, s.to_dict(), corp)
		assert_eq((saved.run.v2.get("carried_doses", []) as Array).size(), 2, "carried DOSEs are saved with the run")
		s.run.corp_theme.solace.doses_held -= 1  # one spent on the Bloom
		if dies:
			s._die()
			assert_eq(tide.dose_cards().size(), 1, "a death loses the carried DOSEs")
		else:
			s._complete_run()
			assert_eq(tide.dose_cards().size(), 2, "the unspent DOSE returns")
	var v1 := D.campaign(4)
	SolaceTideRules.add_dose(v1.corp_theme.solace.tide)
	D.start(v1, 77, NetrunWaves.MODEL_WHEEL)
	assert_eq(v1.corp_theme.solace.tide.dose_cards().size(), 1, "a wheel run carries none")
