extends GutTest
## S1b Waves cards (GDD 2.7): every card of the 13-card Breaker deck on a bench board, Trigger reach both ways (ring +2;
## ring +1 only while the Adjuster lives; never the Halo), Trigger resolution (first unit per sector, else the facing
## slice; consumed), the kill refund cap, and illegal plays changing nothing. Golden parity is test_waves_golden.

var _rules: WavesRules


func before_all() -> void:
	_rules = WavesRules.load_default()


func _stream(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


## A clean bench: the board emptied, step 0 everywhere, rotation 0, `cards` in hand and full RAM. With `adj` the
## Adjuster is in the fight (turn 1: phase 0, out of range).
func _bench(cards: Array, adj: bool = false) -> WavesState:
	var s := WavesResolver.create_fight(_rules, &"router", adj, _rules.class_data.run_hp, _stream(5))
	for r in s.rings:
		r.units.clear()
		r.wave = -1
	s.steps.fill(0)
	WavesResolver.begin_turn(s, _rules, _stream(6))
	var hand: Array[StringName] = []
	for c in cards:
		hand.append(StringName(c))
	WavesState.sort_pile(hand)
	s.hand = hand
	s.ram = _rules.class_data.ram_per_turn
	return s


func _put(s: WavesState, ring: int, kind: StringName, width: int, sector: int) -> WavesUnitState:
	var u := WavesResolver.make_unit(s.next_uid, kind, width, sector, _rules)
	s.next_uid += 1
	s.rings[ring].units.append(u)
	return u


func _keys(acts: Array[WavesAction]) -> Array[String]:
	var out: Array[String] = []
	for a in acts:
		out.append(a.key())
	return out


func _play(card: StringName, target: int, dir: int = 0) -> WavesAction:
	return WavesAction.play(card, target, dir)


# --- tower turns ----------------------------------------------------------------------------------------------------

func test_nudge_spin2_spin3_turn_the_tower_and_set_the_rider() -> void:
	var s := _bench(["nudge", "spin2", "spin3"])
	assert_eq(_keys(WavesResolver.legal_plays(s, _rules)),
		["play:nudge:1:0", "play:nudge:-1:0", "play:spin2:2:0", "play:spin2:-2:0", "play:spin3:3:0"],
		"Nudge +-1, Spin2 +-2, Spin3 one half turn")
	WavesResolver.apply(s, _rules, _play(&"nudge", -1))
	assert_eq([s.rotation, s.ram, s.turn_rider], [5, 3, true], "Nudge -1: rotation 5, 1 RAM, the turn rider set")
	WavesResolver.apply(s, _rules, _play(&"spin2", 2))
	WavesResolver.apply(s, _rules, _play(&"spin3", 3))
	assert_eq(s.rotation, (5 + 2 + 3) % 6, "turns add up")
	assert_eq(s.discard.count(&"spin3"), 1, "played cards go to the discard")
	assert_eq(WavesGeometry.slice_at(s, 4, _rules), 0, "slice 0 now faces sector 4")


# --- Strike ---------------------------------------------------------------------------------------------------------

func test_strike_hits_any_ring_and_the_adjuster_only_in_range() -> void:
	var s := _bench(["strike"], true)
	var far := _put(s, 2, &"packet", 1, (WavesGeometry.adj_sector(s) + 3) % 6)
	assert_false(WavesGeometry.adj_in_range(s, _rules), "turn 1: the Adjuster is out of range")
	assert_eq(_keys(WavesResolver.legal_plays(s, _rules)), ["play:strike:%d:0" % far.id], "no Adjuster target")
	WavesResolver.apply(s, _rules, _play(&"strike", far.id))
	assert_eq(far.hp, 3 - _rules.config.strike_damage, "Strike deals 2 to a ring +2 unit")
	var t := _bench(["strike"], true)
	t.turn = 2
	assert_true(WavesGeometry.adj_in_range(t, _rules))
	assert_true(WavesResolver.is_legal(t, _rules, _play(&"strike", 0)), "the Adjuster in range is a target")
	var hp := t.adjuster.hp
	WavesResolver.apply(t, _rules, _play(&"strike", 0))
	assert_eq(t.adjuster.hp, hp - _rules.config.strike_damage, "plain outside its armor phase")


# --- Shove ----------------------------------------------------------------------------------------------------------

func test_shove_moves_one_sector_or_bumps_both() -> void:
	var s := _bench(["shove"])
	var a := _put(s, 0, &"packet", 1, 0)
	var b := _put(s, 0, &"packet", 2, 1)
	var far := _put(s, 2, &"packet", 1, 4)
	var halo := _put(s, 1, &"halo", 6, 0)
	var keys := _keys(WavesResolver.legal_plays(s, _rules))
	assert_true(keys.has("play:shove:%d:-1" % a.id), "ring NOW is shovable")
	assert_false(keys.has("play:shove:%d:1" % far.id), "ring +2 is not")
	assert_false(keys.has("play:shove:%d:1" % halo.id), "a Halo can't be shoved")
	WavesResolver.apply(s, _rules, _play(&"shove", a.id, -1))
	assert_eq(a.sector, 5, "into a free cell it moves")
	var t := _bench(["shove"])
	var c := _put(t, 1, &"packet", 1, 0)
	var d := _put(t, 1, &"glitch", 1, 1)
	WavesResolver.apply(t, _rules, _play(&"shove", c.id, 1))
	assert_eq([c.sector, c.hp, d.barrier, d.hp], [0, 2, 0, 2], "into an occupied cell both take 1 and stay put")
	assert_eq(b.hp, 6, "the bystander is untouched")


# --- Pull -----------------------------------------------------------------------------------------------------------

func test_pull_moves_a_unit_one_ring_in_into_free_cells() -> void:
	var s := _bench(["pull"])
	var u := _put(s, 2, &"worm", 2, 3)
	var blocked := _put(s, 1, &"packet", 1, 0)
	var under := _put(s, 0, &"packet", 1, 0)
	var keys := _keys(WavesResolver.legal_plays(s, _rules))
	assert_true(keys.has("play:pull:%d:0" % u.id), "ring +1 is free under the Worm")
	assert_false(keys.has("play:pull:%d:0" % blocked.id), "ring NOW is taken under the Packet")
	assert_false(keys.has("play:pull:%d:0" % under.id), "ring NOW can't be pulled")
	assert_eq(_rules.card(&"pull").ram, 0, "Pull costs 0 RAM")
	WavesResolver.apply(s, _rules, _play(&"pull", u.id))
	assert_not_null(s.rings[1].find(u.id), "the Worm is on ring +1")
	assert_null(s.rings[2].find(u.id))


func test_pull_drags_the_adjuster_into_range_on_its_out_turn_only() -> void:
	var s := _bench(["pull"], true)
	assert_false(WavesGeometry.adj_in_range(s, _rules))
	assert_true(WavesResolver.is_legal(s, _rules, _play(&"pull", 0)), "out of range: Pull can drag it")
	WavesResolver.apply(s, _rules, _play(&"pull", 0))
	assert_true(s.adjuster_pulled)
	assert_true(WavesGeometry.adj_in_range(s, _rules), "dragged into range this turn")
	var t := _bench(["pull"], true)
	t.turn = 2
	assert_false(WavesResolver.is_legal(t, _rules, _play(&"pull", 0)), "already in range: no drag")


# --- Twist ----------------------------------------------------------------------------------------------------------

func test_twist_adds_one_to_its_rings_step_once_per_turn() -> void:
	var s := _bench(["twist", "twist"])
	var u := _put(s, 1, &"packet", 1, 2)
	var v := _put(s, 2, &"packet", 1, 2)
	assert_eq(_keys(WavesResolver.legal_plays(s, _rules)),
		["play:twist:1:1", "play:twist:1:-1", "play:twist:2:1", "play:twist:2:-1"], "ring +1 or +2, +1 or -1")
	WavesResolver.apply(s, _rules, _play(&"twist", 1, -1))
	assert_eq([s.twist_ring, s.twist_amount], [1, -1])
	assert_eq(WavesResolver.legal_plays(s, _rules).size(), 0, "one Twist per turn")
	WavesResolver.end_turn(s, _rules, PackedInt32Array(), -1)
	assert_eq([u.sector, v.sector], [1, 2], "only the twisted ring turned (-1 on step 0)")
	assert_eq(Array(s.twisted_ids), [u.id])


# --- Scorch ---------------------------------------------------------------------------------------------------------

func test_scorch_marks_a_sector_a_unit_steps_into() -> void:
	var s := _bench(["scorch"])
	s.steps[0] = 1
	var u := _put(s, 1, &"packet", 2, 2)
	assert_eq(_keys(WavesResolver.legal_plays(s, _rules)), ["play:scorch:3:0", "play:scorch:4:0"],
		"the sectors the Packet steps into")
	WavesResolver.apply(s, _rules, _play(&"scorch", 4))
	assert_eq(s.scorch[4], _rules.config.scorch_units, "marked for the next 2 units")
	assert_eq(s.ram, _rules.class_data.ram_per_turn - _rules.card(&"scorch").ram, "Scorch costs 2")
	WavesResolver.end_turn(s, _rules, PackedInt32Array(), -1)
	assert_eq([u.hp, s.scorch[4]], [4, 1], "the TURRET shot took 1, the burn 1 more and used one mark")


# --- Brace ----------------------------------------------------------------------------------------------------------

func test_brace_blocks_the_next_landing_on_its_slice() -> void:
	var s := _bench(["brace"])
	_put(s, 0, &"payload", 2, 1)
	assert_eq(WavesResolver.legal_plays(s, _rules).size(), 6, "any slice")
	WavesResolver.apply(s, _rules, _play(&"brace", 1))
	assert_eq(s.brace[1], 1)
	var hp := s.run_hp
	var ev := WavesResolver.end_turn(s, _rules, PackedInt32Array(), -1)
	var braced := 0
	for e in ev:
		if e["type"] == "land" and e["braced"]:
			braced += 1
	assert_eq(braced, 1, "the landing on slice 1 is braced")
	assert_eq(s.tower[1].hp, 2, "no chip on the braced slice")
	assert_eq(s.run_hp, hp - 2, "only the unbraced landing (3 on the TURRET, block 1) costs HP")


# --- Trigger --------------------------------------------------------------------------------------------------------

func test_trigger_reach_is_ring_two_and_ring_one_only_while_the_adjuster_lives() -> void:
	var s := _bench(["trigger"])
	var r1 := _put(s, 1, &"packet", 1, 0)
	var r2 := _put(s, 2, &"packet", 1, 3)
	_put(s, 0, &"packet", 1, 5)
	assert_eq(Array(WavesResolver.trigger_rings(s, _rules)), [2], "no Adjuster: ring +2 only")
	assert_eq(_keys(WavesResolver.legal_plays(s, _rules)), ["play:trigger:%d:0" % r2.id])
	var t := _bench(["trigger"], true)
	var a1 := _put(t, 1, &"packet", 1, 0)
	var a2 := _put(t, 2, &"packet", 1, 3)
	assert_eq(Array(WavesResolver.trigger_rings(t, _rules)), [1, 2], "the Adjuster lives: ring +1 too")
	assert_eq(_keys(WavesResolver.legal_plays(t, _rules)), ["play:trigger:%d:0" % a1.id, "play:trigger:%d:0" % a2.id])
	t.adjuster.hp = 0
	assert_eq(Array(WavesResolver.trigger_rings(t, _rules)), [2], "the Adjuster dead: ring +2 only")
	assert_false(WavesResolver.is_legal(s, _rules, _play(&"trigger", r1.id)), "ring +1 without the Adjuster")
	var h := _bench(["trigger"], true)
	_put(h, 2, &"halo", 6, 0)
	assert_eq(WavesResolver.legal_plays(h, _rules).size(), 0, "the Halo is never a Trigger target")


func test_trigger_hits_the_first_unit_per_sector_else_the_facing_slice() -> void:
	var s := _bench(["trigger"])
	var worm := _put(s, 2, &"worm", 2, 0)          # hit 2 per sector, covers 0 and 1
	var pkt := _put(s, 0, &"packet", 1, 0)         # in sector 0, two rings in
	var hits := s.trigger_hits
	var ev := WavesResolver.apply(s, _rules, _play(&"trigger", worm.id))
	assert_null(s.rings[2].find(worm.id), "the triggered unit is consumed")
	assert_eq([ev[0]["type"], ev[0]["target_id"], ev[0]["ring"], ev[0]["pips"]], ["trigger_unit", pkt.id, 0, 2])
	assert_eq(pkt.hp, 1, "sector 0: the Packet takes the hit")
	assert_eq([ev[1]["type"], ev[1]["sector"], ev[1]["slice_index"]], ["trigger_tower", 1, 1], "sector 1: the slice")
	assert_eq(ev[1]["land"]["soaked"], 0, "a Trigger's tower hit never soaks")
	assert_eq(s.trigger_hits, hits + 1, "one hit on a unit")


func test_trigger_hits_ignore_the_ward() -> void:
	var s := _bench(["trigger"], true)
	var sec := WavesGeometry.adj_sector(s)
	var src := _put(s, 2, &"packet", 1, sec)
	var tgt := _put(s, 1, &"packet", 1, sec)
	assert_true(WavesGeometry.warded(s, tgt, _rules))
	WavesResolver.apply(s, _rules, _play(&"trigger", src.id))
	assert_eq(tgt.hp, 1, "the full hit of 2 lands through the ward")


func test_kill_refund_pays_once_per_turn() -> void:
	var s := _bench(["trigger", "trigger"])
	var a := _put(s, 2, &"packet", 2, 0)
	var k1 := _put(s, 1, &"packet", 1, 0)
	var k2 := _put(s, 0, &"packet", 1, 1)
	k1.hp = 1; k2.hp = 1
	var b := _put(s, 2, &"packet", 1, 3)
	var k3 := _put(s, 1, &"packet", 1, 3)
	k3.hp = 1
	var ram := s.ram
	var ev := WavesResolver.apply(s, _rules, _play(&"trigger", a.id))
	var refunds := ev.filter(func(e: Dictionary) -> bool: return e["type"] == "refund").size()
	assert_eq(refunds, 1, "two kills in one Trigger: one refund")
	assert_eq(s.ram, ram - 1 + _rules.config.refund_ram, "+1 RAM")
	WavesResolver.apply(s, _rules, _play(&"trigger", b.id))
	assert_null(s.rings[1].find(k3.id), "the second Trigger killed too")
	assert_eq([s.refunds, s.ram], [_rules.config.refund_cap, ram - 1 + 1 - 1], "no second refund this turn")
	assert_eq(Array(s.refund_kinds), [&"packet"])
	WavesResolver.end_turn(s, _rules, PackedInt32Array(), -1)
	WavesResolver.begin_turn(s, _rules, _stream(9))
	assert_eq(s.refunds, 0, "the cap resets at turn start")


# --- legality -------------------------------------------------------------------------------------------------------

func test_an_illegal_play_changes_nothing() -> void:
	var s := _bench(["scorch", "strike"])
	s.ram = 1
	var u := _put(s, 1, &"packet", 1, 0)
	var h := s.state_hash()
	assert_eq(WavesResolver.apply(s, _rules, _play(&"scorch", 0)).size(), 0)
	assert_eq(WavesResolver.apply(s, _rules, _play(&"brace", 0)).size(), 0, "not in hand")
	assert_eq(WavesResolver.apply(s, _rules, _play(&"strike", 999)).size(), 0, "no such unit")
	assert_eq(s.state_hash(), h, "RAM short, not in hand, no target: no change")
	WavesResolver.apply(s, _rules, _play(&"strike", u.id))
	assert_ne(s.state_hash(), h)
	s.done = true
	assert_eq(WavesResolver.legal_plays(s, _rules).size(), 0, "no plays once END TURN has resolved")


func test_deck_effects_cover_the_ten_cards() -> void:
	var seen := {}
	for c in _rules.class_data.starting_deck:
		seen[c.kind] = c.effect
	assert_eq(seen.size(), 10, "10 distinct cards, no Hold")
	assert_false(seen.has(&"hold"))
	assert_eq(_rules.class_data.starting_deck.size(), 13)
