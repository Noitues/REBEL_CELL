extends GutTest
## R3 (rules tier fast; GDD 7.2, designer 2026-10-30, M12 payoff 3): each Elite fight won adds one GUARD card to the raid defense
## deck, its type drawn from the GUARD types already in the deck (weighted by how many of each it holds), at most
## `elite_guard_cap` (8) per campaign; the normal draw deals it. Tests: only an Elite win adds, the cap, the type, a seeded replay,
## a save round trip that continues the sequence, the raid forecast == the playout with added cards, the home table's first band 13.

const D := preload("res://tests/helpers/waves_netrun_driver.gd")

var _cfg: CampaignConfigData
var _lookup: ContentLookup
var _corp: CorporationData
var _breaker: ClassData


func before_all() -> void:
	_cfg = CombatFixture.config().duplicate() as CampaignConfigData
	_cfg.story_raid_after_netruns = 0
	_lookup = GridFixture.lookup()
	_corp = ContentRegistry.get_content(&"solace") as CorporationData
	_breaker = ContentRegistry.get_content(&"breaker") as ClassData


func _campaign(seed: int = 1) -> CampaignState:
	var c := CampaignRules.new_campaign(_corp, _cfg, _lookup, seed, _breaker, GridFixture.home_node())
	c.schematics = 1000
	return c


func _guards(st: SolaceTideState) -> Dictionary:
	var n := {"D": 0, "N": 0, "E": 0}
	for c in st.deck:
		if String(c[2]) == "GUARD":
			n[String(c[1])] += 1
	return n


func test_the_config_ships_the_cap_8_and_the_first_home_band_13() -> void:
	assert_eq(_cfg.elite_guard_cap, 8)
	assert_eq(Array(_cfg.solace_tide_home_hit_damage_by_band), [13, 20, 26, 44, 48])
	assert_eq(_cfg.validate().size(), 0, "the shipped config validates")
	var bad := _cfg.duplicate() as CampaignConfigData
	bad.elite_guard_cap = -1
	assert_gt(bad.validate().size(), 0, "a negative cap is refused")


func test_an_elite_win_adds_one_guard_card_not_dealt_first() -> void:
	var c := _campaign(3)
	var tide := c.corp_theme.solace.tide
	var before := tide.deck.size()
	var card := SolaceTideCampaign.elite_won(c, _cfg)
	assert_eq(card.size(), 3)
	assert_eq(card[2], "GUARD")
	assert_true(["D", "N", "E"].has(card[1]))
	assert_eq(tide.deck.size(), before + 1, "the card is in the defense deck")
	assert_true(tide.deck.has(card))
	assert_eq(tide.guard_cards_gained, 1)
	assert_true(tide.next_hand.is_empty(), "the normal draw deals it, not first")
	assert_eq(SolaceTideRules.hand_size(0, _cfg), _cfg.solace_tide_hand_base, "the hand does not grow")


func test_no_tide_no_card() -> void:
	assert_eq(SolaceTideCampaign.elite_won(null, _cfg), [])


func test_the_cap_is_8_per_campaign() -> void:
	var c := _campaign(5)
	var tide := c.corp_theme.solace.tide
	var before := tide.deck.size()
	for i in 8:
		assert_false(SolaceTideCampaign.elite_won(c, _cfg).is_empty(), "card %d" % (i + 1))
	assert_eq(SolaceTideCampaign.elite_won(c, _cfg), [], "the ninth adds nothing")
	assert_eq(tide.deck.size(), before + 8)
	assert_eq(tide.guard_cards_gained, 8)
	var off := _cfg.duplicate() as CampaignConfigData
	off.elite_guard_cap = 0
	assert_eq(SolaceTideCampaign.elite_won(_campaign(5), off), [], "cap 0 switches the rule off")


func test_the_type_comes_from_the_guard_types_already_in_the_deck() -> void:
	var st := SolaceTideState.start(_cfg, 50)
	st.deck = [["s0", "N", "GUARD"], ["s1", "D", "SHIFT"], ["s2", "E", "JAM"], ["w0", "D", "WOUND"]]
	for seed in 20:
		assert_eq(SolaceTideRules.elite_guard_type(st, seed), "N", "only N holds a GUARD card (seed %d)" % seed)
	st.deck = [["s1", "D", "SHIFT"]]
	assert_eq(SolaceTideRules.elite_guard_type(st, 1), "", "no GUARD card, no type")
	assert_eq(SolaceTideRules.add_elite_guard(st, _cfg, 1), [])
	assert_eq(st.deck.size(), 1)
	assert_eq(st.guard_cards_gained, 0)


func test_the_type_is_weighted_by_the_guard_cards_held() -> void:
	# start deck: D x2, N x2, E x1 -> over many seeds D and N each about twice E, all three appear
	var seen := {"D": 0, "N": 0, "E": 0}
	for seed in 600:
		var st := SolaceTideState.start(_cfg, 50)
		seen[SolaceTideRules.elite_guard_type(st, seed)] += 1
	assert_gt(seen["E"], 0)
	assert_gt(seen["D"], seen["E"])
	assert_gt(seen["N"], seen["E"])


func test_a_seeded_campaign_adds_the_same_cards() -> void:
	var a := _campaign(9)
	var b := _campaign(9)
	var other := _campaign(10)
	var seq_a: Array = []
	var seq_o: Array = []
	for i in 8:
		seq_a.append(SolaceTideCampaign.elite_won(a, _cfg)[1])
		SolaceTideCampaign.elite_won(b, _cfg)
		seq_o.append(SolaceTideCampaign.elite_won(other, _cfg)[1])
	assert_eq(a.corp_theme.solace.tide.deck, b.corp_theme.solace.tide.deck, "same seed, same cards")
	assert_eq(a.state_hash(), b.state_hash())
	assert_ne(seq_a, seq_o, "another seed draws another sequence")


func test_a_save_round_trip_continues_the_sequence() -> void:
	var a := _campaign(12)
	for i in 3:
		SolaceTideCampaign.elite_won(a, _cfg)
	var b := CampaignState.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	assert_eq(b.corp_theme.solace.tide.guard_cards_gained, 3, "the count is saved")
	assert_eq(b.state_hash(), a.state_hash())
	for i in 7:
		var ca := SolaceTideCampaign.elite_won(a, _cfg)
		var cb := SolaceTideCampaign.elite_won(b, _cfg)
		assert_eq(cb, ca, "card %d after the load" % (i + 4))
	assert_eq(a.corp_theme.solace.tide.guard_cards_gained, 8, "the cap holds across the load")
	assert_eq(b.corp_theme.solace.tide.block_dict(), a.corp_theme.solace.tide.block_dict())


func test_the_hud_deck_counts_the_new_card() -> void:
	var c := _campaign(2)
	var tide := c.corp_theme.solace.tide
	var healthy := tide.deck.size() - tide.wound_count()
	SolaceTideCampaign.elite_won(c, _cfg)
	assert_eq(tide.deck.size() - tide.wound_count(), healthy + 1, "the healthy count the HQ deck counter shows grows by one")


func test_the_raid_preview_equals_the_result_with_added_cards() -> void:
	var a := _campaign(7)
	for id in _ring(a).slice(0, 4):
		CampaignRules.on_run_completed(a, _corp, _cfg, _run(id))
		CampaignRules.claim(a, _corp, _cfg, _lookup, id, &"relay")
	for i in 5:
		SolaceTideCampaign.elite_won(a, _cfg)
	a.heat = 60
	var b := a.duplicate_state()
	a.pending_raids.append({"raid_id": "raid_claim", "source": RC.RaidTriggerSource.TERRITORY_CLAIM, "site_id": "", "corporation": "solace", "model": "tide"})
	b.pending_raids.append(a.pending_raids[0].duplicate())
	var pending: Dictionary = a.pending_raids[0]
	var pv := CampaignRules.project_tide_raid(a, _corp, _cfg, _lookup, pending)
	assert_false(pv.is_empty())
	var hash_before := a.state_hash()
	CampaignRules.fight_raid(a, _corp, _cfg, _lookup, pending)
	var res := a.last_raid.duplicate(true)
	pv.erase("events")
	assert_eq(pv, res, "preview == result with the added cards in the deck")
	CampaignRules.fight_raid(b, _corp, _cfg, _lookup, b.pending_raids[0])
	assert_eq(a.state_hash(), b.state_hash(), "a replay of the same campaign matches")
	assert_ne(hash_before, a.state_hash())


func _run(site_id: StringName) -> RunState:
	var r := RunState.new()
	r.site_id = site_id
	r.kind = "netrun"
	return r


func _ring(_c: CampaignState) -> Array[StringName]:
	var ids: Array[StringName] = []
	for l in _corp.city_grid.get_site(&"home").links:
		ids.append(l)
	return ids


## The session: a won Elite fight adds the card and says so; a won Router fight adds nothing.
func test_only_an_elite_win_in_a_netrun_adds_the_card() -> void:
	var elite_seen := false
	var router_seen := false
	for run_seed in range(1, 9):
		if elite_seen and router_seen:
			break
		var s := D.start(D.campaign(), run_seed)
		var tide := s.campaign.corp_theme.solace.tide
		var node_id := &""
		var want_elite := not elite_seen
		for n in s.run.map.all_nodes():
			if int(n["type"]) == RC.InfilNodeType.ROUTER and bool(n["elite"]) == want_elite and not bool(n.get("mini_boss", false)):
				node_id = n["id"]
				break
		if node_id == &"":
			continue
		s.run.current_node_id = node_id
		s.run.visited.append(node_id)
		var deck_before := tide.deck.size()
		s._start_combat(want_elite)
		s.run.operative.hp = s.run.operative.max_hp
		D.play_fight(s, WavesBot.Policy.GREEDY, run_seed)
		if s.run.outcome == RunState.Outcome.DIED:
			continue
		var added := tide.deck.size() - deck_before
		var types := []
		for e in s.last_events:
			types.append(String(e["type"]))
		if want_elite:
			elite_seen = true
			assert_eq(added, 1, "an Elite win adds one card")
			assert_true(types.has("guard_card_added"), "and says so (the loot sheet reads it)")
			assert_eq(tide.guard_cards_gained, 1)
		else:
			router_seen = true
			assert_eq(added, 0, "a Router win adds none")
			assert_false(types.has("guard_card_added"))
	assert_true(elite_seen, "an Elite fight was won")
