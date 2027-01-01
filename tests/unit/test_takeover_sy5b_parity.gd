extends GutTest
## SY5b (v45 goldens 04 / 46 / 21): two engine parity rules, one test each (rule 6).
## 1. Your CORE fires a flat 1 at every corp segment: AUTOLOADER's fire_out bonus is for NODE / TURRET fire only
##    (page fire L1126; the CORE fire row carries no_fire_out).
## 2. U_ECHO doubles a POWER card's numbers on the take hook (FOOTHOLD integrity, SLIPSTREAM draws: page flip
##    L1072-1073) and CONVERGENCE's card-hit bonus (hitMods L759); AEGIS / CATALYST / TWIN stay x1.


func _fight() -> TakeoverState:
	var C := TakeoverContent.shared()
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/b_golden_fights/inputs.json"))
	var keys: Array = (j["fights"] as Dictionary).keys()
	keys.sort()
	var q := TakeoverFightRequest.from_fixture(j["fights"][keys[0]])
	var s := TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, C), q.seed, q.deck, C)
	s.cfg.imps = PackedStringArray()
	s.cfg.sap_first_hp = 0
	s.cfg.boss = false
	s.rs = {}
	s.cs = {}
	s.powers = {}
	s.ph = "play"
	s.walls = []
	s.sealed = []
	s.cm = {}
	s.guard = {}
	# one plain corp type: no protocol passive (FIREWALL, ICE shields) changes the hits measured here
	for g in s.segs:
		g.st = {}
		g.virus = 0
		if g.owner == TakeoverSegmentState.OWNER_CORP:
			g.type = "NODE"
	return s


func _corp_hp(s: TakeoverState) -> Dictionary:
	var out: Dictionary = {}
	for i in s.segs.size():
		if s.segs[i].owner == TakeoverSegmentState.OWNER_CORP:
			out[i] = s.segs[i].hp
	return out


func test_core_fire_hits_every_corp_segment_for_a_flat_1_even_with_autoloader() -> void:
	var C := TakeoverContent.shared()
	for imps in [PackedStringArray(), PackedStringArray(["AUTOLOADER"])]:
		var s := _fight()
		s.cfg.imps = imps
		s.segs[0].type = TakeoverHit.TYPE_CORE
		s.segs[0].owner = TakeoverSegmentState.OWNER_US
		for g in s.segs:
			if g.owner == TakeoverSegmentState.OWNER_CORP:
				g.hp = 10
		var before: Dictionary = _corp_hp(s)
		assert_gt(before.size(), 0, "the fight has corp segments")
		TakeoverHit.fire(s, 0, TakeoverOpContext.make(s, C))
		for i in before.keys():
			assert_eq(s.segs[i].hp, int(before[i]) - 1, "imps %s: corp segment %d takes 1 from the CORE" % [str(imps), i])


## Takes corp segment `i` during the play phase with a card hit; returns {hand: cards drawn, ours: our integrity gained
## beyond the taken segment's own flip integrity}.
func _take(s: TakeoverState, i: int) -> Dictionary:
	var C := TakeoverContent.shared()
	var ours0: int = 0
	for g in s.segs:
		if g.is_ours():
			ours0 += g.hp
	var h0: int = s.deck.hand.size()
	s.segs[i].hp = 1
	TakeoverHit.hit(s, i, 50, TakeoverOpContext.make(s, C), "")
	assert_true(s.segs[i].is_ours(), "segment %d is taken" % i)
	var ours1: int = 0
	for g in s.segs:
		if g.is_ours():
			ours1 += g.hp
	return {"hand": s.deck.hand.size() - h0, "ours": ours1 - ours0 - s.cfg.flip_hp}


func _first_corp(s: TakeoverState) -> int:
	for i in s.segs.size():
		if s.segs[i].owner == TakeoverSegmentState.OWNER_CORP:
			return i
	return -1


func test_echo_doubles_foothold_and_slipstream_on_a_take() -> void:
	var C := TakeoverContent.shared()
	var mul: int = C.lv("uEchoMul")
	assert_gt(mul, 1, "U_ECHO multiplies")
	for echo in [false, true]:
		var s := _fight()
		s.powers = {"FOOTHOLD": 1, "SLIPSTREAM": 1}
		if echo:
			s.powers["U_ECHO"] = 1
		while s.deck.hand.size() > 1:
			s.deck.discard.append(s.deck.hand.pop_back())
		assert_gt(s.deck.draw.size(), mul, "enough cards to draw")
		var m: int = mul if echo else 1
		var got: Dictionary = _take(s, _first_corp(s))
		assert_eq(int(got["hand"]), C.lv("powerSlipDraw") * m, "SLIPSTREAM draws x%d" % m)
		assert_eq(int(got["ours"]), C.lv("powerFoothold") * m, "FOOTHOLD integrity x%d" % m)


func test_echo_doubles_convergence_on_a_card_hit_but_not_a_unique_or_other_stage() -> void:
	var C := TakeoverContent.shared()
	var s := _fight()
	var i: int = _first_corp(s)
	var x := TakeoverOpContext.make(s, C)
	s.powers = {"CONVERGENCE": 1, "FOOTHOLD": 1}
	var plain: int = TakeoverHooks.damage(s, C, "hitmods_card", 3, i, "", true, x)
	s.powers["U_ECHO"] = 1
	var echoed: int = TakeoverHooks.damage(s, C, "hitmods_card", 3, i, "", true, x)
	var others: int = mini(C.lv("powerConvMax"), 2)
	assert_eq(plain - 3, C.lv("powerConvDmg") * mini(C.lv("powerConvMax"), 1), "CONVERGENCE x1 with one other power")
	assert_eq(echoed - 3, C.lv("powerConvDmg") * others * C.lv("uEchoMul"), "x echo with U_ECHO (two others)")
