extends GutTest
## v2 port S5, S10 (rules tier fast): netruns on Shifting Waves (the only fight model since v2 port S10). Waves
## fights on every run, run HP carried fight to fight, the Adjuster flag by the Heat band,
## the final Rack fixed from launch, jack out, the Bloom's turn pace, Bug cards at launch, the rewards (Cycles 40:1,
## the 3-card offer, MEND once, the guaranteed defense card), the Waves Mainframe, and save / resume mid-fight.

const D := preload("res://tests/helpers/waves_netrun_driver.gd")
const BOT_SEED := 11

var _cfg: CampaignConfigData


func before_all() -> void:
	_cfg = CombatFixture.config()


func _first_fight(s: NetrunSession) -> void:
	for n in s.available_nodes():
		s.enter_node(n)
		if s.in_combat():
			return


func _node_in_layer(s: NetrunSession, layer: int) -> StringName:
	return s.run.map.nodes_in_layer(layer)[0]["id"]


func test_waves_runs_fight_on_waves() -> void:
	var w := D.start(D.campaign(), 5)
	assert_true(w.is_waves(), "a Waves run")
	assert_eq(w.run.operative.hp, _cfg.run_hp, "run HP starts full at config run_hp")
	assert_eq(w.run.operative.max_hp, _cfg.run_hp)
	assert_false(w.run.operative.waves_deck.is_empty(), "the operative's Waves build")
	_first_fight(w)
	assert_true(w.in_combat())
	assert_not_null(w.waves, "the fight is a WavesSession")
	assert_eq(w.waves.state.run_hp, _cfg.run_hp)
	assert_eq(w.waves.rules.tier_id, &"t1", "the netrun's tier")


func test_run_hp_carries_fight_to_fight_and_rest_heals_30_percent() -> void:
	var s := D.start(D.campaign(), 5)
	_first_fight(s)
	D.play_fight(s, WavesBot.Policy.GREEDY, BOT_SEED)
	assert_false(s.in_combat())
	var after_one := s.run.operative.hp
	assert_lt(after_one, _cfg.run_hp + 1)
	for r in s.run.pending_rewards.size():
		s.skip_reward(0)
	_first_fight(s)
	assert_eq(s.waves.state.run_hp_start, after_one, "the next fight starts on the HP the last one left")
	s.run.operative.hp = 10
	s._open_rest()
	assert_eq(int(s.rest_patch_preview()["heal"]), 9, "REST heals 30 % of 30")


func test_the_adjuster_flag_follows_the_heat_band_share() -> void:
	var cool := D.campaign()
	var a := D.start(cool, 9)
	var b := D.start(D.campaign(), 9)
	assert_eq(a.run.v2["adjuster_nodes"], b.run.v2["adjuster_nodes"], "the flags are seeded")
	var share_cool: int = _cfg.adjuster_router_share_by_band[0]
	var hunted := D.campaign()
	hunted.heat = 80
	var h := D.start_at_tier(hunted, 9, _cfg.adjuster_free_max_tier + 1)  # not Tier 1 (the gentle first fight is its own test)
	var routers := 0
	for node in h.run.map.all_nodes():
		if int(node["type"]) == RC.InfilNodeType.ROUTER and not bool(node["elite"]):
			routers += 1
			assert_true(h.node_has_adjuster(node["id"]), "HUNTED: the Adjuster runs every Router")
		elif int(node["type"]) == RC.InfilNodeType.SERVER_RACK or bool(node["elite"]):
			assert_true(h.node_has_adjuster(node["id"]), "every Elite and Rack has it")
	assert_eq((h.run.v2["adjuster_nodes"] as Array).size(), routers)
	if share_cool == 0:
		assert_eq((a.run.v2["adjuster_nodes"] as Array).size(), 0, "COOL share 0: no flagged Router")
	assert_eq(D.start_at_tier(D.campaign(), 9, _cfg.adjuster_free_max_tier + 1).run.map.to_dict(), h.run.map.to_dict(), "the flags never change the map's own draws")
	var flagged: StringName = &""
	for id in h.available_nodes():
		if h.node_has_adjuster(id):
			flagged = id
	h.enter_node(flagged)
	assert_true(h.waves.state.has_adjuster, "a flagged Router's fight runs the Adjuster")


func test_every_tier_one_netruns_layer_one_routers_never_run_the_adjuster() -> void:
	# R1 (designer 2026-10-30, GDD 2.5): HUNTED would flag every Router; a Tier 1 netrun's layer-1 Routers are spared,
	# nothing else is, and a Tier 2 netrun spares none. Not the campaign's first netrun only: the tier decides.
	var first := D.campaign()
	first.heat = 80
	first.runs_started = 5  # the 6th netrun of the campaign is still gentle at Tier 1
	var f := D.start(first, 9)
	var later := D.campaign()
	later.heat = 80
	var l := D.start_at_tier(later, 9, 2)
	var m1 := {}
	var m2 := {}
	NetrunWaves.mark_map(m1, f.run.map, _cfg, 4, NetrunWaves.fight_stream(3), 1)
	NetrunWaves.mark_map(m2, f.run.map, _cfg, 4, NetrunWaves.fight_stream(3), 2)
	assert_eq(m1["final_seed"], m2["final_seed"], "the gentle rule never changes the draws (one per Router)")
	assert_lt((m1["adjuster_nodes"] as Array).size(), (m2["adjuster_nodes"] as Array).size(), "Tier 1 drops the layer-1 flags, Tier 2 keeps them")
	var spared := 0
	for node in f.run.map.all_nodes():
		if int(node["type"]) != RC.InfilNodeType.ROUTER or bool(node["elite"]):
			continue
		var in_free_layer: bool = int(node["layer"]) <= _cfg.adjuster_free_first_layers
		assert_eq(f.node_has_adjuster(node["id"]), not in_free_layer, "first netrun: only the free layers lose the Adjuster")
		assert_true(l.node_has_adjuster(node["id"]), "a Tier 2 netrun at HUNTED: every Router has it")
		if in_free_layer:
			spared += 1
	assert_gt(spared, 0, "the map has layer-1 Routers")
	for n in f.available_nodes():
		f.enter_node(n)
		if f.in_combat():
			assert_false(f.waves.state.has_adjuster, "the first fight of a Tier 1 netrun has no Adjuster")
			break


func test_a_met_dose_star_is_banked_and_reported_for_the_loot_sheet() -> void:
	# V1f item 2: the DOSE a met challenge names is banked (run.v2 doses) and the step's events say so (the sheet reads them).
	var s := D.start(D.campaign(), 5)
	s.last_events = []
	s._waves_star_reward(&"broken_slices", &"dose", NetrunWaves.fight_stream(1))
	assert_eq(int(s.run.v2["doses"]), 1, "banked")
	var types := []
	for e in s.last_events:
		types.append(String(e["type"]))
	assert_true(types.has("star_dose"), "reported")


func test_fight_words_have_no_ids_or_double_minus() -> void:
	for id in _cfg_waves().star_challenges:
		var t := WavesHud.challenge_text(id, _cfg_waves())
		assert_false(t.contains("_"), "no internal id in: " + t)
	for r in _cfg_waves().star_reward_types:
		assert_eq(WavesHud.reward_word(r), WavesHud.reward_word(r).strip_edges())
		assert_ne(WavesHud.reward_word(r), String(r))
	assert_eq(WavesFight.lost_text(3), "-3")
	assert_eq(WavesFight.lost_text(0), "0")
	assert_eq(WavesFight.lost_text(-1), "+1", "a gain is not '--1'")


func _cfg_waves() -> WavesConfigData:
	return load(WavesRules.CONFIG_PATH) as WavesConfigData


func test_the_final_rack_is_printed_from_launch_and_fought_as_printed() -> void:
	var s := D.start(D.campaign(), 13)
	var printed := s.final_rack_lineup()
	assert_false(printed.is_empty())
	assert_between(s.final_rack_danger(), 0, NetrunWaves.DANGER_KEYS.size() - 1)
	assert_eq(str(D.start(D.campaign(), 13).final_rack_lineup()), str(printed), "fixed by the seed")
	var final_id := s.run.map.final_node_id()
	s.run.current_node_id = final_id
	s._start_combat(true)
	assert_eq(s.waves.state.node, NetrunWaves.KIND_RACK)
	assert_eq(str(s.waves.state.lineup), str(printed), "preview == result: the fight plays the printed lineup")
	var l4 := D.start(D.campaign(), 13)
	for node in l4.run.map.nodes_in_layer(4):
		if int(node["type"]) == RC.InfilNodeType.SERVER_RACK:
			l4.run.current_node_id = node["id"]
			l4._start_combat(true)
			assert_eq(l4.waves.state.node, NetrunWaves.KIND_RACK_L4, "the layer-4 Rack plays the Elite lineup")
			assert_eq(l4.node_heat(node["id"]), 0, "the layer-4 Rack adds no Heat")
	assert_gt(l4.node_heat(final_id), 0, "Rack Heat at the final Rack")


func test_jack_out_after_layer_6_below_the_threshold_keeps_the_build() -> void:
	var c := D.campaign()
	var s := D.start(c, 7)
	s.run.current_node_id = _node_in_layer(s, 6)
	s.run.phase = RunState.Phase.MAP
	var t6: int = _cfg.jack_out_hp_thresholds[_cfg.jack_out_layers.find(6)]
	s.run.operative.hp = t6
	assert_false(s.can_jack_out(), "not at the threshold")
	s.run.operative.hp = t6 - 1
	assert_true(s.can_jack_out())
	s.run.current_node_id = _node_in_layer(s, 5)
	assert_false(s.can_jack_out(), "no jack-out point after layer 5")
	s.run.current_node_id = _node_in_layer(s, 6)
	s.run.banked_schematics = 16
	s.run.cycles = 90
	s.run.operative.waves_deck.append(&"trigger")
	var pv := s.jack_out_preview()
	var heat := c.heat
	var schem := c.schematics
	var rank := c.roster[0].rank
	s.jack_out()
	assert_eq(s.run.outcome, RunState.Outcome.JACKED_OUT)
	assert_true(s.run.is_over())
	assert_eq(c.schematics - schem, 16, "banked kept; the Cycles stay behind")
	assert_eq(int(pv["schematics_kept"]), c.schematics - schem, "preview == result")
	assert_eq(c.heat - heat, int(pv["heat"]))
	assert_eq(c.heat, heat, "no death Heat")
	assert_true(c.roster[0].alive)
	assert_eq(c.roster[0].rank, rank, "no Rank")
	assert_eq(c.roster[0].waves_deck.count(&"trigger"), s.run.operative.waves_deck.count(&"trigger"), "the build is kept")


func test_the_jack_out_points_are_layers_4_and_6_with_their_own_thresholds() -> void:
	# R2 (M11 PK_j12_Y, m11_bots.py compose11 any4): after ANY layer-4 node below 12 HP; layer 6 below 9.
	assert_eq(Array(_cfg.jack_out_layers), [4, 6])
	assert_eq(Array(_cfg.jack_out_hp_thresholds), [12, 9])
	assert_true(_cfg.validate().is_empty(), "the shipped config validates")
	var s := D.start(D.campaign(), 7)
	s.run.phase = RunState.Phase.MAP
	var l4_nodes := 0
	for node in s.run.map.all_nodes():
		if int(node["layer"]) != 4:
			continue
		l4_nodes += 1
		s.run.current_node_id = node["id"]
		s.run.operative.hp = 12
		assert_false(s.can_jack_out(), "layer 4 at 12 HP: not below the threshold (%s)" % node["id"])
		s.run.operative.hp = 11
		assert_true(s.can_jack_out(), "layer 4 at 11 HP: offered after any node (%s)" % node["id"])
	assert_gt(l4_nodes, 0)
	s.run.current_node_id = _node_in_layer(s, 6)
	s.run.operative.hp = 10
	assert_false(s.can_jack_out(), "layer 6 keeps its own threshold (9): 10 HP is not offered")
	for layer in [1, 2, 3, 5]:
		s.run.current_node_id = _node_in_layer(s, layer)
		s.run.operative.hp = 1
		assert_false(s.can_jack_out(), "no jack-out point at layer %d" % layer)


func test_a_layer_4_jack_out_keeps_the_build_preview_equals_result_and_replays() -> void:
	var outcomes: Array = []
	for pass_i in 2:
		var c := D.campaign()
		var s := D.start(c, 7)
		s.run.current_node_id = _node_in_layer(s, 4)
		s.run.phase = RunState.Phase.MAP
		s.run.operative.hp = 11
		s.run.banked_schematics = 12
		s.run.cycles = 40
		var triggers := s.run.operative.waves_deck.count(&"trigger")  # the starting deck may already hold some
		s.run.operative.waves_deck.append(&"trigger")
		var pv := s.jack_out_preview()
		var heat := c.heat
		var schem := c.schematics
		var rank := c.roster[0].rank
		s.jack_out()
		assert_eq(s.run.outcome, RunState.Outcome.JACKED_OUT)
		assert_eq(c.schematics - schem, 12, "banked kept; the Cycles stay behind")
		assert_eq(int(pv["schematics_kept"]), c.schematics - schem, "preview == result")
		assert_eq(c.heat - heat, int(pv["heat"]))
		assert_eq(c.heat, heat, "no death Heat")
		assert_true(c.roster[0].alive)
		assert_eq(c.roster[0].rank, rank, "no Rank")
		assert_eq(c.roster[0].waves_deck.count(&"trigger"), triggers + 1, "the build is kept")
		outcomes.append([c.schematics, c.heat, c.roster[0].waves_deck.size()])
	assert_eq(outcomes[0], outcomes[1], "a seeded replay gives the same jack-out result")


func test_the_bloom_moves_by_the_fight_turns_when_a_fight_ends() -> void:
	var s := D.start(D.campaign(), 5)
	_first_fight(s)
	var b := s.run.corp_theme.solace
	assert_true(b.enabled)
	var front := b.front_milli
	var bot := WavesBot.make(s.waves_rules, WavesBot.Policy.GREEDY, NetrunWaves.fight_stream(BOT_SEED))
	bot.play_turn(s.waves)
	s.waves_after_change()
	if s.waves != null:
		assert_eq(b.front_milli, front, "never inside a fight")
	while s.waves != null:
		bot.play_turn(s.waves)
		var turns := s.waves.record.size()
		var expect := front + BloomRules.fight_pace(b, _cfg, turns)
		s.waves_after_change()
		if s.waves == null and not s.run.is_over():
			assert_eq(b.front_milli, expect, "the turn pace: config pace per fight turn, at the fight's end")


func test_bug_cards_ride_in_from_infected_capped() -> void:
	var c := D.campaign()
	var tide := c.corp_theme.solace.tide
	SolaceTideRules.add_infected(tide, [&"a", &"b", &"c"])
	var s := D.start(c, 5)
	assert_eq(s.bug_cards(), _cfg.bug_cap, "one per INFECTED, at most bug_cap")
	_first_fight(s)
	var st := s.waves.state
	var drawn: Array = s.waves.record[0]["draws"]
	var bugs := st.hand.count(&"bug") + st.draw_pile.count(&"bug") + st.discard.count(&"bug") + drawn.count("bug")
	assert_eq(bugs, _cfg.bug_cap, "the fight's deck holds the Bug cards from launch")
	var none := D.start(D.campaign(), 5)
	assert_eq(none.bug_cards(), 0)


func test_rewards_cycles_cards_mend_and_the_guaranteed_defense_card() -> void:
	var c := D.campaign()
	var s := D.start(c, 5)
	_first_fight(s)
	D.play_fight(s, WavesBot.Policy.GREEDY, BOT_SEED)
	assert_false(s.run.is_over())
	var cards: Dictionary = {}
	for r in s.run.pending_rewards:
		if r["kind"] == "card":
			cards = r
	assert_eq((cards["options"] as Array).size(), _cfg.card_reward_choices, "a 3-card offer")
	for o in cards["options"]:
		assert_true(NetrunWaves.card_pool(s._wclass()).has(StringName(o)), "from the Waves cards")
	var deck := s.run.operative.waves_deck.size()
	s.choose_reward(0, -1, s.run.pending_rewards.find(cards))
	assert_eq(s.run.operative.waves_deck.size(), deck + 1)
	# MEND: +2 run HP once a fight, then the "other" reward is a card offer
	s.run.operative.hp = 20
	s.run.v2["mend_used"] = 0
	var offers := s.run.pending_rewards.size()
	s._waves_star_reward(&"clean", &"other", NetrunWaves.fight_stream(1))
	assert_eq(s.run.operative.hp, 20 + _cfg.star_mend_run_hp)
	s._waves_star_reward(&"clean", &"other", NetrunWaves.fight_stream(1))
	assert_eq(s.run.operative.hp, 20 + _cfg.star_mend_run_hp, "at most one MEND a fight")
	assert_eq(s.run.pending_rewards.size(), offers + 1)
	# the Elite / layer-4 Rack choice: the defense card joins the defense deck (P1 / M10: no longer dealt first)
	s._offer_defense_card()
	s.run.phase = RunState.Phase.REWARD
	var last := s.run.pending_rewards.size() - 1
	assert_eq(String(s.run.pending_rewards[last]["kind"]), "defense_card")
	s.choose_reward(1, -1, last)
	var before := c.corp_theme.solace.tide.next_hand.size()
	s._bank_assets_to_armory()
	assert_eq(c.corp_theme.solace.tide.next_hand.size(), before, "a v2 campaign deals it like any card")
	# a star DOSE banked at a Rack joins the defense deck
	s.run.v2["doses"] = 1
	s._capture_rack()
	var doses := 0
	for card in c.corp_theme.solace.tide.deck:
		if card[2] == SolaceTideState.VERB_DOSE:
			doses += 1
	s._bank_assets_to_armory()
	var after := 0
	for card in c.corp_theme.solace.tide.deck:
		if card[2] == SolaceTideState.VERB_DOSE:
			after += 1
	assert_eq(after, doses + 1)
	# Cycles at close, 40:1
	s.run.cycles = 85
	s.run.banked_schematics = 0
	var schem := c.schematics
	s._complete_run()
	assert_eq(c.schematics - schem, 2, "85 Cycles -> 2 Schematics")


func test_the_waves_mainframe_sells_waves_cards_slices_and_removal() -> void:
	var s := D.start(D.campaign(), 5)
	s.run.cycles = 1000
	s._open_shop()
	assert_true(s.run.shop["firmware"].is_empty() and s.run.shop["daemons"].is_empty(), "no chips yet, no DOSE")
	for k in s.run.shop["cards"]:
		assert_true(NetrunWaves.card_pool(s._wclass()).has(StringName(k)))
	var pool := NetrunWaves.slice_pool(s._wclass(), load(WavesRules.CONFIG_PATH))
	for k in [&"bulwark", &"thorn", &"railgun"]:
		assert_true(pool.has(k), "the reward slices are sold")
	var slice := StringName(s.run.shop["slices"][0])
	s.overwrite_slice(2, 0)
	assert_eq(s.run.operative.waves_tower[2], slice)
	var n := s.run.operative.waves_deck.size()
	s.remove_card(0)
	assert_eq(s.run.operative.waves_deck.size(), n - 1)
	s.buy("cards", 0)
	assert_eq(s.run.operative.waves_deck.size(), n)
	s.leave_shop()
	_first_fight(s)
	assert_eq(s.waves.state.tower[2].kind, slice, "the fight plays the bought slice")


func test_save_and_resume_mid_fight_never_redraws() -> void:
	var c := D.campaign()
	var s := D.start(c, 5)
	_first_fight(s)
	var plays := s.waves.legal_plays()
	if not plays.is_empty():
		s.waves_act(plays[0])
	var saved := s.to_dict()
	var r := NetrunSession.from_dict(CombatFixture.resolver(), c, saved, s.corporation)
	assert_not_null(r.waves, "the fight resumes")
	assert_eq(r.waves.state.state_hash(), s.waves.state.state_hash(), "mid-fight, the same state")
	assert_eq(r.waves.checkpoint.state_hash(), s.waves.checkpoint.state_hash(), "the same draw checkpoint")
	assert_true(r.waves.can_rewind() == s.waves.can_rewind())
	for i in 3:
		var a: WavesAction = s.waves.end_options()[0]
		s.waves_act(a)
		r.waves_act(r.waves.end_options()[0])
		if s.waves == null:
			break
		assert_eq(r.waves.state.state_hash(), s.waves.state.state_hash(), "the next draws match (the stream resumed)")
	assert_eq(r.state_hash(), s.state_hash())
