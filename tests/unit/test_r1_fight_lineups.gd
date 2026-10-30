extends GutTest
## R1 (designer 2026-10-30): Reclaim, the breach and the HQ ladder's crown play their intended Waves lineups. A Reclaim
## run's forced enemy gives its fight kind (a normal enemy a Router), the breach and the crown are the Genome Core (GDD 11.6:
## +25 % Adjuster HP per INFECTED card up to the Bug cap, one wave fewer with the Breach Exploit, units entering wounded
## with the Virus Exploit, the lineup printed by Intel before the fight). Preview == result, a seeded replay per fight kind.

const D := preload("res://tests/helpers/waves_netrun_driver.gd")

var _resolver: GameContext
var _cfg: CampaignConfigData
var _lookup: ContentLookup
var _solace: CorporationData


func before_all() -> void:
	_resolver = CombatFixture.resolver()
	_cfg = CombatFixture.config()
	_lookup = GridFixture.lookup()
	_solace = ContentRegistry.get_content(&"solace") as CorporationData


func _campaign() -> CampaignState:
	return CampaignRules.new_campaign(_solace, _cfg, _lookup, 1, ContentRegistry.get_content(&"breaker") as ClassData, GridFixture.home_node())


func _reclaim(c: CampaignState, enemy: StringName, seed_value: int = 9) -> NetrunSession:
	return NetrunSession.start_special(_resolver, c, c.roster[0].id, "reclaim", &"t1_a", 1, seed_value, enemy, {}, _solace)


func _breach(c: CampaignState, seed_value: int = 7) -> NetrunSession:
	return NetrunSession.start_special(_resolver, c, c.roster[0].id, "boss", &"the_genome_core", 4, seed_value, _solace.final_boss.id, {}, _solace)


func _ladder(c: CampaignState, seed_value: int = 5) -> NetrunSession:
	return NetrunSession.start_hq_ladder(_resolver, c, c.roster[0].id, &"t1_a", 4, seed_value, _solace)


## Moves the ladder run next to its crown (the Bloom held far back) and returns the crown's id.
func _crown(s: NetrunSession) -> StringName:
	var g := s.run.map
	s.run.corp_theme.solace.front_milli = -90000
	s.run.current_node_id = g.layers[g.layer_count() - 2][0]["id"]
	return g.layers[g.layer_count() - 1][0]["id"]


func _hold(c: CampaignState, flag: String) -> void:
	for ex in _solace.exploits:
		if ex != null and bool(ex.get(flag)):
			c.exploits.append(ex.exploit_type)


func _infect(c: CampaignState, n: int) -> void:
	var ids: Array = []
	for i in n:
		ids.append(&"t1_a")
	SolaceTideRules.add_infected(c.corp_theme.solace.tide, ids)


func _ring_hp(state: WavesState) -> int:
	var t := 0
	for r in state.rings:
		for u in r.units:
			t += u.hp
	return t


## Plays the live fight out and replays it from its seed and record: the same lineup, the same end.
func _assert_replays(s: NetrunSession, label: String) -> void:
	var w := s.waves
	var f: Dictionary = s.run.v2["fight"].duplicate()
	var rules := s.waves_rules
	var bugs := s.bug_cards()
	var mods := s.genome_core_mods() if StringName(f["kind"]) == NetrunWaves.KIND_GENOME_CORE else {}
	var hp0 := w.state.run_hp
	D.play_fight(s, WavesBot.Policy.GREEDY, 3)
	assert_gt(w.record.size(), 0, "%s: a turn was played" % label)
	var r := WavesSession.replay(rules, w.state.node, bool(f["adjuster"]), hp0, NetrunWaves.fight_stream(int(String(f["seed"]))), w.record, bugs, mods)
	assert_eq(r.state.lineup, w.state.lineup, "%s: the replay draws the same lineup" % label)
	assert_eq(r.state.state_hash(), w.state.state_hash(), "%s: and ends in the same state" % label)
	assert_eq(r.rewards, w.rewards, "%s: with the same stars" % label)


# --- the fight kind -------------------------------------------------------------------------------------------------

func test_a_forced_enemy_gives_its_fight_kind() -> void:
	var normal := _lookup.get_content(&"triage_unit") as EnemyData
	assert_eq(NetrunWaves.kind_for_enemy(normal), NetrunWaves.KIND_ROUTER)
	assert_eq(NetrunWaves.kind_for_enemy(null), NetrunWaves.KIND_ROUTER)
	assert_eq(NetrunWaves.kind_for_enemy(_solace.final_boss), NetrunWaves.KIND_GENOME_CORE)
	var elite := EnemyData.new()
	elite.is_elite = true
	assert_eq(NetrunWaves.kind_for_enemy(elite), NetrunWaves.KIND_ELITE)
	var mini := EnemyData.new()
	mini.is_mini_boss = true
	assert_eq(NetrunWaves.kind_for_enemy(mini), NetrunWaves.KIND_RACK_L4)
	assert_eq(NetrunWaves.node_for_kind(NetrunWaves.KIND_GENOME_CORE), NetrunWaves.KIND_RACK_L4, "the Genome Core draws the rack_l4 row (placeholder)")


func test_a_reclaim_plays_a_router_fight_its_enemy_shapes() -> void:
	var seen := {}
	for id in [&"triage_unit", &"collections_agent"]:
		var s := _reclaim(_campaign(), id)
		var n: StringName = s.available_nodes()[0]
		assert_false(s.node_has_adjuster(n), "a normal enemy's Reclaim has no Adjuster (preview)")
		s.enter_node(n)
		assert_true(s.in_combat())
		assert_eq(s.waves.state.node, &"router", "a normal forced enemy: the Router lineup")
		assert_eq(s.waves.state.has_adjuster, s.node_has_adjuster(n), "preview == result")
		assert_eq(StringName(s.run.v2["fight"]["kind"]), NetrunWaves.KIND_ROUTER)
		seen[id] = JSON.stringify(s.waves.state.lineup)
	assert_ne(seen[&"triage_unit"], seen[&"collections_agent"], "the forced enemy shapes the lineup")
	var again := _reclaim(_campaign(), &"triage_unit")
	again.enter_node(again.available_nodes()[0])
	assert_eq(JSON.stringify(again.waves.state.lineup), seen[&"triage_unit"], "same seed and enemy, same lineup")


func test_the_breach_and_the_crown_are_the_genome_core() -> void:
	var b := _breach(_campaign())
	var n: StringName = b.available_nodes()[0]
	assert_true(b.node_has_adjuster(n), "the breach has the Adjuster (preview)")
	b.run.corp_theme.solace.front_milli = -90000
	b.enter_node(n)
	assert_eq(StringName(b.run.v2["fight"]["kind"]), NetrunWaves.KIND_GENOME_CORE)
	assert_true(b.waves.state.has_adjuster)
	var l := _ladder(_campaign())
	var crown := _crown(l)
	assert_true(l.node_has_adjuster(crown))
	l.enter_node(crown)
	assert_eq(StringName(l.run.v2["fight"]["kind"]), NetrunWaves.KIND_GENOME_CORE)
	assert_eq(l.waves.state.node, &"rack_l4")
	var base_ahp: int = l.waves_rules.node_row(&"rack_l4")[WavesConfigData.NODE_ADJUSTER_HP]
	assert_eq(l.waves.state.adjuster.max_hp, base_ahp, "no INFECTED: the plain Adjuster HP")


# --- the Genome Core's mods (GDD 11.6) --------------------------------------------------------------------------------

func test_infected_cards_raise_the_adjuster_hp_up_to_the_bug_cap() -> void:
	var base := 0
	for n in [0, 1, 2, 3]:
		var c := _campaign()
		_infect(c, n)
		var s := _ladder(c)
		s.enter_node(_crown(s))
		var hp: int = s.waves.state.adjuster.max_hp
		if n == 0:
			base = hp
		var pct := mini(n, _cfg.bug_cap) * _cfg.solace_tide_boss_hp_pct_per_infected
		assert_eq(hp, (base * (100 + pct) + 99) / 100, "%d INFECTED: +%d %%, counting at most %d" % [n, pct, _cfg.bug_cap])
	assert_gt(base, 0)


func test_the_breach_exploit_plays_one_wave_fewer_and_the_virus_exploit_wounds_the_waves() -> void:
	var sp := _ladder(_campaign())
	sp.enter_node(_crown(sp))
	var waves_plain := sp.waves.state.lineup.size()
	assert_eq(sp.waves.state.entry_wound, 0)
	var c := _campaign()
	_hold(c, "bloom_setback")
	_hold(c, "bloom_pace_cut")
	assert_eq(c.exploits.size(), 2, "the Breach and Virus Exploits are held")
	var s := _ladder(c)
	s.enter_node(_crown(s))
	assert_eq(s.waves.state.lineup.size(), waves_plain - _cfg.genome_core_breach_waves_fewer, "one wave fewer")
	assert_eq(s.waves.state.entry_wound, _cfg.genome_core_virus_wound)
	var whole := WavesResolver.create_fight(s.waves_rules, &"rack_l4", true, 30, NetrunWaves.fight_stream(5), 0, {})
	var hurt := WavesResolver.create_fight(s.waves_rules, &"rack_l4", true, 30, NetrunWaves.fight_stream(5), 0, {WavesResolver.MOD_WOUND: 1})
	assert_lt(_ring_hp(hurt), _ring_hp(whole), "units enter 1 HP down")
	for r in hurt.rings:
		for u in r.units:
			assert_gte(u.hp, 1, "a wound never kills")
	assert_eq(WavesState.from_dict(hurt.to_dict()).entry_wound, 1, "the wound survives a save")
	assert_false(whole.to_dict().has("entry_wound"), "unwounded fights keep the golden dict")


func test_intel_prints_the_genome_cores_lineup_and_the_fight_draws_it() -> void:
	var none := _ladder(_campaign())
	assert_eq(none.genome_core_preview(), [], "without Intel nothing is shown")
	for fewer in [false, true]:
		var c := _campaign()
		_hold(c, "bloom_turn_cut")
		if fewer:
			_hold(c, "bloom_setback")
		var s := _ladder(c)
		var shown := s.genome_core_preview()
		assert_false(shown.is_empty(), "Intel reveals it")
		s.enter_node(_crown(s))
		assert_eq(s.waves.state.lineup, shown, "preview == result (Breach held: %s)" % fewer)
		var b := _breach(c)
		assert_eq(b.genome_core_preview().size(), shown.size(), "the breach run prints the same shape")


# --- a seeded replay per fight kind ---------------------------------------------------------------------------------

func test_each_fight_kind_replays_from_its_seed() -> void:
	var r := _reclaim(_campaign(), &"triage_unit")
	r.enter_node(r.available_nodes()[0])
	_assert_replays(r, "reclaim")
	var c := _campaign()
	_infect(c, 2)
	_hold(c, "bloom_setback")
	_hold(c, "bloom_pace_cut")
	var b := _breach(c)
	b.run.corp_theme.solace.front_milli = -90000
	b.enter_node(b.available_nodes()[0])
	_assert_replays(b, "breach")
	var l := _ladder(c)
	l.enter_node(_crown(l))
	_assert_replays(l, "crown")
	var twin := _ladder(c)
	twin.enter_node(_crown(twin))
	var again := _ladder(c)
	again.enter_node(_crown(again))
	assert_eq(twin.waves.state.state_hash(), again.waves.state.state_hash(), "same seed, same Genome Core fight")
