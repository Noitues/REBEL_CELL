extends GutTest
## S1a Waves core rules (GDD 2.2-2.8): END TURN order, the SET step, seeded lineup replay, the damage order,
## state round trips and hashes, END TURN preview == resolve, and card payment. Golden parity is test_waves_golden.

var _rules: WavesRules


func before_all() -> void:
	_rules = WavesRules.load_default()


func _stream(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


func _fight(seed_value: int, node: StringName = &"router", adj: bool = true) -> WavesState:
	return WavesResolver.create_fight(_rules, node, adj, _rules.class_data.run_hp, _stream(seed_value))


## A fight with an empty board, the Adjuster absent, rotation 0, step 0 everywhere (a clean bench for one rule).
func _bench() -> WavesState:
	var s := _fight(1, &"router", false)
	for r in s.rings:
		r.units.clear()
		r.wave = -1
	s.steps.fill(0)
	WavesResolver.begin_turn(s, _rules, _stream(2))
	return s


func _put(s: WavesState, ring: int, kind: StringName, width: int, sector: int) -> WavesUnitState:
	var u := WavesResolver.make_unit(s.next_uid, kind, width, sector, _rules)
	s.next_uid += 1
	s.rings[ring].units.append(u)
	return u


func _types(events: Array[Dictionary]) -> Array[String]:
	var out: Array[String] = []
	for e in events:
		if out.is_empty() or out[-1] != e["type"]:
			out.append(e["type"])
	return out


# --- lineup -------------------------------------------------------------------------------------------------------

func test_lineup_is_a_seeded_replay() -> void:
	for node in WavesConfigData.NODE_IDS:
		for sd in [3, 17, 4242]:
			var a := _fight(sd, node)
			var b := _fight(sd, node)
			assert_eq(a.state_hash(), b.state_hash(), "%s seed %d: same seed, same fight" % [node, sd])
	assert_ne(_fight(3).state_hash(), _fight(4).state_hash(), "another seed, another lineup")


func test_lineup_shape_follows_the_node_rows() -> void:
	var cfg := _rules.config
	var halos := 0
	for node in WavesConfigData.NODE_IDS:
		var row := cfg.node_row(node)
		for sd in range(1, 121):
			var lu: Array = WavesLineup.generate(node, _rules, _stream(sd))["lineup"]
			assert_eq(lu.size(), cfg.normal_waves + row[WavesConfigData.NODE_EXTRA_WAVES], "%s wave count" % node)
			for i in lu.size():
				var climax: bool = i == lu.size() - 1
				var wave: Array = lu[i]
				var used := {}
				var width := 0
				var has_payload := false
				for e in wave:
					width += int(e["width"])
					has_payload = has_payload or e["kind"] == cfg.climax_kind
					for k in int(e["width"]):
						var sec := (int(e["sector"]) + k) % cfg.sectors
						assert_false(used.has(sec), "units of a wave never overlap")
						used[sec] = true
				var is_halo: bool = wave.size() == 1 and wave[0]["kind"] == cfg.halo_kind
				if is_halo:
					halos += 1
					assert_true(climax and row[WavesConfigData.NODE_HALO_PCT] > 0, "a Halo only as an Elite / Rack climax")
					continue
				var cap: int = row[WavesConfigData.NODE_CLIMAX_WIDTH] if climax else cfg.wave_width_cap
				assert_true(width <= cap, "%s wave %d width %d within %d" % [node, i, width, cap])
				if climax:
					assert_true(has_payload, "a climax holds a Payload")
				for e in wave:
					assert_ne(e["kind"], cfg.halo_kind, "no Halo outside a Halo climax")
	assert_gt(halos, 0, "Elite / Rack climaxes draw Halos")


func test_a_whole_fight_replays_from_its_seed() -> void:
	for sd in [5, 6, 7]:
		var hashes: Array = []
		for _run in 2:
			var s := _fight(sd, &"elite")
			var stream := _stream(sd * 31)
			var seq: Array[String] = []
			for _t in 20:
				if WavesResolver.status(s) != WavesResolver.Status.ONGOING:
					break
				WavesResolver.begin_turn(s, _rules, stream)
				var opts := WavesResolver.end_options(s, _rules)
				var o: Dictionary = opts[stream.randi_range(0, opts.size() - 1)]
				WavesResolver.end_turn(s, _rules, o["soak"], int(o["set"]))
				seq.append(s.state_hash())
			hashes.append(seq)
		assert_eq(hashes[0], hashes[1], "seed %d: two runs, same states turn by turn" % sd)


# --- END TURN order -----------------------------------------------------------------------------------------------

func test_end_turn_runs_the_gdd_order() -> void:
	var s := _bench()
	s.tower[0].hp = 1                              # cracked BURST: REPAIR mends it before the landing
	var lander := _put(s, 0, &"glitch", 1, 2)      # lands on the TURRET (slice 2); its barrier keeps it alive through the gun
	var mover := _put(s, 1, &"packet", 1, 3)       # faces a SHIELD: no gun reaches it
	s.scorch[3] = 1                                 # the packet steps into a scorched sector
	var events := WavesResolver.end_turn(s, _rules, PackedInt32Array(), -1)
	assert_eq(_types(events), ["fire", "repair", "land", "scorch"] as Array[String], "guns, REPAIR, landing, Scorch")
	assert_eq(s.tower[0].hp, 2, "REPAIR mended the BURST")
	assert_eq(s.tower[2].glitched, 1, "Glitched on landing, ticked once the same END TURN")
	assert_true(s.rings[0].find(mover.id) != null, "ring +1 stepped into ring NOW")
	assert_eq(mover.growth, _rules.config.growth_per_ring, "unhit on its step, so it grew")
	assert_eq(mover.hp, _rules.unit(&"packet").hp - _rules.config.scorch_damage, "then Scorch burned it")
	assert_eq([lander.barrier, lander.hp], [0, 2], "the Glitch's barrier ate the TURRET shot")
	assert_eq(s.turn, 2)
	assert_true(s.done)


func test_growth_then_scorch_and_the_next_wave_last() -> void:
	var s := _bench()
	s.tower[0].glitched = 1; s.tower[2].glitched = 1; s.tower[4].glitched = 1   # silence the guns
	var u := _put(s, 2, &"packet", 1, 1)
	s.scorch[1] = 1
	s.lineup = [[{"kind": &"worm", "width": 2, "sector": 3}]]
	s.next_wave = 0
	WavesResolver.end_turn(s, _rules, PackedInt32Array(), -1)
	assert_eq(u.growth, _rules.config.growth_per_ring, "it traveled unhit, so it grew (before the burn)")
	assert_eq(u.hp, _rules.unit(&"packet").hp - _rules.config.scorch_damage, "then Scorch burned it")
	assert_eq(s.rings[1].find(u.id), u, "ring +2 stepped to ring +1")
	assert_eq(s.rings[2].wave, 0, "the next wave entered ring +2")
	assert_eq(s.rings[2].units[0].growth, 0, "a new wave enters ungrown")


func test_soak_moves_landing_pips_from_run_hp_to_the_slice() -> void:
	var s := _bench()
	_put(s, 0, &"payload", 2, 0)          # hit 3 on BURST (slice 0) and SHIELD (slice 1)
	var plain := s.duplicate_state()
	WavesResolver.end_turn(plain, _rules, PackedInt32Array(), -1)
	var soaked := s.duplicate_state()
	WavesResolver.end_turn(soaked, _rules, PackedInt32Array([0]), -1)
	assert_eq(plain.run_hp - soaked.run_hp, -1, "the BURST soaked the pip that got past its block")
	assert_eq(soaked.tower[0].hp, 0, "chipped 1, soaked 1: broken")
	assert_eq(plain.tower[1].hp, soaked.tower[1].hp, "the unmarked SHIELD is unchanged")


# --- SET ----------------------------------------------------------------------------------------------------------

func test_set_never_changes_this_end_turn_and_sets_next_step() -> void:
	var checked := 0
	for sd in range(1, 31):
		var s := _fight(sd, &"router")
		WavesResolver.begin_turn(s, _rules, _stream(sd))
		var xs := WavesResolver.set_choices(s, _rules)
		assert_false(xs.has(s.steps[s.turn]), "SET never offers the printed step")
		for x in xs:
			var a := s.duplicate_state()
			var b := s.duplicate_state()
			var ea := WavesResolver.end_turn(a, _rules, PackedInt32Array(), -1)
			var eb := WavesResolver.end_turn(b, _rules, PackedInt32Array(), x)
			assert_eq(eb, ea, "same END TURN log")
			assert_eq(b.steps[b.turn - 1], x, "next turn's step is the set value")
			assert_eq(b.steps[b.turn], a.steps[a.turn], "the turn after keeps its printed step")
			b.steps[b.turn - 1] = a.steps[a.turn - 1]
			b.set_step = -1
			assert_eq(b.state_hash(), a.state_hash(), "nothing else differs")
			checked += 1
	assert_gt(checked, 30)


func test_ring_plus_two_lands_at_sector_plus_step_plus_set() -> void:
	var s := _bench()
	var u := _put(s, 2, &"packet", 1, 1)
	s.steps[0] = 1
	s.tower[0].glitched = 1; s.tower[2].glitched = 1; s.tower[4].glitched = 1
	WavesResolver.end_turn(s, _rules, PackedInt32Array(), 2)
	WavesResolver.begin_turn(s, _rules, _stream(3))
	assert_eq(WavesGeometry.arrival_sector(s, 1, u.sector, _rules), (1 + 1 + 2) % 6, "sector + this step + the set step")


func test_no_set_when_nothing_is_left_to_land() -> void:
	var s := _bench()
	s.lineup = [[{"kind": &"packet", "width": 1, "sector": 0}]]
	s.next_wave = 1
	_put(s, 0, &"packet", 1, 0)
	assert_eq(WavesResolver.set_choices(s, _rules).size(), 0, "only ring NOW is left")


# --- damage order -------------------------------------------------------------------------------------------------

func test_armor_and_ward_then_barrier_then_hp() -> void:
	var s := _fight(9, &"elite")
	for r in s.rings:
		r.units.clear()
	var adj_sector := WavesGeometry.adj_sector(s)
	var pay := _put(s, 1, &"payload", 2, adj_sector)
	var gl := _put(s, 2, &"glitch", 1, (adj_sector + 3) % 6)
	var D := WavesDamage.Source
	assert_eq(WavesDamage.hurt(s, pay, 1, D.GUN, _rules), 0, "a gun shot bounces off armor")
	assert_eq(WavesDamage.hurt(s, pay, 2, D.STRIKE, _rules), 0, "Strike 2 - ward 1 - armor 1 = 0")
	assert_eq(WavesDamage.hurt(s, pay, 2, D.TRIGGER, _rules), 1, "a Trigger hit ignores the ward, armor takes 1")
	assert_eq(WavesDamage.hurt(s, gl, 2, D.GUN, _rules), 2, "barrier first, then HP")
	assert_eq([gl.barrier, gl.hp], [0, 1], "the Glitch lost its barrier pip and 1 HP")
	assert_eq(WavesDamage.absorb(WavesUnitData.Defense.ARMOR, 1, 3, 1, _rules), Vector2i(1, 0), "armor and ward first")


func test_landing_block_chip_and_brace() -> void:
	var s := _bench()
	var pkt := _put(s, 0, &"packet", 1, 1)       # hit 2 onto SHIELD (slice 1)
	pkt.growth = 2                                # hit min(4, hp 3) = 3
	var ev := WavesDamage.land_on_slice(s, pkt, 1, WavesDamage.unit_hit(pkt, _rules), 0, PackedInt32Array(), _rules)
	assert_eq([ev["hit"], ev["blocked"], ev["to_hp"], ev["slice_hp_after"]], [3, 2, 1, 1], "SHIELD blocks 2, chipped 1")
	s.brace[3] = 1
	var hp := s.run_hp
	var ev2 := WavesDamage.land_on_slice(s, pkt, 3, 3, 0, PackedInt32Array(), _rules)
	assert_true(ev2["braced"])
	assert_eq([s.run_hp, s.tower[3].hp, s.brace[3]], [hp, 2, 0], "Brace: no HP, no chip, used up")


# --- state ----------------------------------------------------------------------------------------------------------

func test_round_trip_and_hash_are_stable() -> void:
	var s := _fight(11, &"rack")
	WavesResolver.begin_turn(s, _rules, _stream(11))
	WavesResolver.end_turn(s, _rules, PackedInt32Array(), -1)
	var h := s.state_hash()
	var back := WavesState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(back.state_hash(), h, "to_dict -> JSON -> from_dict keeps the hash")
	var copy := s.duplicate_state()
	copy.tower[0].hp -= 1
	copy.steps[0] += 1
	copy.discard.append(&"nudge")
	assert_eq(s.state_hash(), h, "a duplicate shares nothing with its source")
	assert_ne(copy.state_hash(), h, "the hash sees the change")


func test_end_turn_preview_equals_result() -> void:
	var n := 0
	for sd in range(1, 61):
		var s := _fight(sd, [&"router", &"elite", &"rack"][sd % 3], sd % 4 != 0)
		var stream := _stream(sd + 1000)
		for _t in 3:
			if WavesResolver.status(s) != WavesResolver.Status.ONGOING:
				break
			WavesResolver.begin_turn(s, _rules, stream)
			var opts := WavesResolver.end_options(s, _rules)
			for o in opts:
				var p := s.duplicate_state()
				var pe := WavesResolver.end_turn(p, _rules, o["soak"], int(o["set"]))
				var r := s.duplicate_state()
				var re := WavesResolver.end_turn(r, _rules, o["soak"], int(o["set"]))
				assert_eq(p.state_hash(), r.state_hash())
				assert_eq(pe, re)
				n += 1
			var pick: Dictionary = opts[stream.randi_range(0, opts.size() - 1)]
			WavesResolver.end_turn(s, _rules, pick["soak"], int(pick["set"]))
	assert_gt(n, 180, "END TURN options checked")


func test_pay_card_is_the_bookkeeping_only() -> void:
	var s := _bench()
	s.hand = [&"scorch", &"trigger"] as Array[StringName]
	s.ram = 2
	assert_true(WavesResolver.pay_card(s, _rules, &"trigger"))
	assert_eq([s.ram, s.hand, s.discard.has(&"trigger")], [1, [&"scorch"] as Array[StringName], true])
	assert_false(WavesResolver.pay_card(s, _rules, &"scorch"), "Scorch costs 2, 1 RAM left")
	assert_false(WavesResolver.pay_card(s, _rules, &"brace"), "not in hand")
	assert_eq(s.hand.size(), 1)


# --- hygiene (rules 1, 2, 5) ---------------------------------------------------------------------------------------

func test_core_has_no_literals_nodes_or_global_rng() -> void:
	var num := RegEx.create_from_string("(?<![A-Za-z_0-9.])([2-9]|[1-9][0-9]+)(\\.[0-9]+)?(?![A-Za-z_0-9])")
	var banned := ["extends Node", "get_tree", "SignalBus", "RngService", "randomize(", " randi(", " randf(", "Engine."]
	for f in ["waves_geometry.gd", "waves_damage.gd", "waves_resolver.gd", "waves_lineup.gd", "waves_rules.gd",
			"waves_action.gd", "waves_build.gd", "waves_forecast.gd", "waves_session.gd", "waves_stars.gd"]:
		var lines := FileAccess.get_file_as_string("res://scripts/core/" + f).split("\n")
		for i in lines.size():
			var code := lines[i].split("#")[0]
			if code.strip_edges() == "":
				continue
			code = code.replace("Int32", "").replace("Vector2i", "").replace("sha256", "")
			assert_null(num.search(code), "%s:%d has no number literal (%s)" % [f, i + 1, lines[i].strip_edges()])
			for b in banned:
				assert_false(code.contains(b), "%s:%d has no %s" % [f, i + 1, b])
