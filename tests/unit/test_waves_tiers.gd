extends GutTest
## S4 combat tiers (GDD 11.5): the tier rows load and validate, the lineup shape follows the tier at every node, the
## Adjuster's HP follows the tier, T1 equals the untiered rules, and a tier's lineup is a seeded replay.

const CLASS_PATH := "res://content/classes/breaker_v2.tres"


func _rules(tier: StringName) -> WavesRules:
	return WavesRules.load_default(CLASS_PATH, tier)


func _stream(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


func _lineup(rules: WavesRules, node: StringName, sd: int) -> Array:
	return WavesLineup.generate(node, rules, _stream(sd))["lineup"]


func _width(wave: Array) -> int:
	var w := 0
	for e in wave:
		w += int(e["width"])
	return w


func test_tier_rows_load_and_validate() -> void:
	var cfg: WavesConfigData = load(WavesRules.CONFIG_PATH)
	assert_eq(cfg.validate().size(), 0, "the shipped config validates: %s" % [cfg.validate()])
	for tid in WavesTierData.TIER_IDS:
		assert_not_null(cfg.tier(tid), "tier row %s" % tid)
	assert_null(cfg.tier(&"t9"))
	var t3 := cfg.tier(&"t3")
	assert_eq([t3.wave_units, t3.wave_width_cap, t3.router_climax_units, t3.router_climax_width, t3.adjuster_hp], [2, 5, 3, 6, 12])
	var t4 := cfg.tier(&"t4")
	assert_eq([t4.wave_units, t4.wave_width_cap, t4.adjuster_hp], [3, 5, 12])
	var br := cfg.tier(&"breach")
	assert_eq([br.wave_units, br.wave_width_cap, br.router_climax_units, br.adjuster_hp], [3, cfg.sectors, 3, 12], "the breach is T4 at the full ring")
	var bad := WavesTierData.new()
	bad.id = &"nope"
	assert_false(bad.validate().is_empty(), "an unknown tier id is flagged")
	bad.id = &"t2"
	bad.wave_units = -1
	assert_false(bad.validate().is_empty(), "a negative override is flagged")


func test_t1_is_the_untiered_rules() -> void:
	var base := WavesRules.make(load(WavesRules.CONFIG_PATH) as WavesConfigData, load(CLASS_PATH) as WavesClassData)
	var t1 := _rules(&"t1")
	for node in WavesConfigData.NODE_IDS:
		assert_eq(t1.node_row(node), base.config.node_row(node), "%s row" % node)
		for sd in [1, 2, 3, 40]:
			assert_eq(_lineup(t1, node, sd), _lineup(base, node, sd), "%s seed %d" % [node, sd])
	assert_eq(base.tier_id, &"t1", "the default tier")


func test_lineup_shape_per_tier() -> void:
	var cfg: WavesConfigData = load(WavesRules.CONFIG_PATH)
	var want := {&"t1": [2, 4, 2, 3], &"t2": [2, 4, 3, 6], &"t3": [2, 5, 3, 6], &"t4": [3, 5, 3, 6], &"breach": [3, 6, 3, 6]}
	for tid in want:
		var rules := _rules(tid)
		var w: Array = want[tid]
		var wave_units_seen := 0
		var climax_units_seen := 0
		for sd in range(1, 81):
			var lu := _lineup(rules, &"router", sd)
			assert_eq(lu.size(), cfg.normal_waves, "%s wave count" % tid)
			for i in lu.size():
				var wave: Array = lu[i]
				if i < lu.size() - 1:
					assert_lte(wave.size(), w[0], "%s wave units" % tid)
					assert_lte(_width(wave), w[1], "%s wave width" % tid)
					wave_units_seen = maxi(wave_units_seen, wave.size())
				else:
					assert_lte(wave.size(), w[2], "%s climax units" % tid)
					assert_lte(_width(wave), w[3], "%s climax width" % tid)
					for e in wave:
						assert_ne(e["kind"], cfg.halo_kind, "%s Router climax is never a Halo" % tid)
					climax_units_seen = maxi(climax_units_seen, wave.size())
		assert_eq(wave_units_seen, w[0], "%s: a wave reaches its unit count" % tid)
		assert_eq(climax_units_seen, w[2], "%s: the climax reaches its unit count" % tid)


func test_tier_waves_apply_to_every_node_and_climax_keeps_its_node_row() -> void:
	var cfg: WavesConfigData = load(WavesRules.CONFIG_PATH)
	var rules := _rules(&"t4")
	for node in [&"elite", &"rack", &"rack_l4"]:
		var row := cfg.node_row(node)
		assert_eq(rules.node_row(node)[WavesConfigData.NODE_CLIMAX_UNITS], row[WavesConfigData.NODE_CLIMAX_UNITS], "%s climax units kept" % node)
		assert_eq(rules.node_row(node)[WavesConfigData.NODE_CLIMAX_WIDTH], row[WavesConfigData.NODE_CLIMAX_WIDTH], "%s climax width kept" % node)
		var busiest := 0
		for sd in range(1, 41):
			var lu := _lineup(rules, node, sd)
			for i in lu.size() - 1:
				assert_lte(_width(lu[i]), 5, "%s T4 wave width" % node)
				busiest = maxi(busiest, lu[i].size())
		assert_eq(busiest, 3, "%s T4 waves reach 3 units" % node)


func test_adjuster_hp_follows_the_tier() -> void:
	var want := {&"t1": 10, &"t2": 10, &"t3": 12, &"t4": 12, &"breach": 12}
	for tid in want:
		var rules := _rules(tid)
		for node in WavesConfigData.NODE_IDS:
			var s := WavesResolver.create_fight(rules, node, true, 30, _stream(7))
			assert_eq([s.adjuster.hp, s.adjuster.max_hp], [want[tid], want[tid]], "%s %s Adjuster HP" % [tid, node])
			var s2 := WavesResolver.create_fight(rules, node, false, 30, _stream(7))
			assert_eq(s2.adjuster.hp, 0, "no Adjuster, no HP")


func test_a_tier_fight_is_a_seeded_replay() -> void:
	for tid in WavesTierData.TIER_IDS:
		var rules := _rules(tid)
		var a := WavesResolver.create_fight(rules, &"router", true, 30, _stream(11))
		var b := WavesResolver.create_fight(rules, &"router", true, 30, _stream(11))
		assert_eq(a.state_hash(), b.state_hash(), "%s: same seed, same fight" % tid)
	var h1 := WavesResolver.create_fight(_rules(&"t1"), &"router", true, 30, _stream(11)).state_hash()
	var h4 := WavesResolver.create_fight(_rules(&"t4"), &"router", true, 30, _stream(11)).state_hash()
	assert_ne(h1, h4, "another tier, another fight")
