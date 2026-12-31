extends GutTest
## Each place has its own traps in the last raid: what the board lights for a trap in hand is what the rules take. And the short way to ask whether a
## roadblock would seal the map answers as the long one does.

const RAID := "res://tests/fixtures/raid_b/raids/campaign_5_3.json"
const RULES := preload("res://content/config/raid_b.tres")

var _raid: RaidB


func before_each() -> void:
	var judge := RaidBJudge.new()
	_raid = RaidB.open(judge.order_of(JSON.parse_string(FileAccess.get_file_as_string(RAID))), judge.ground, RULES)
	var s := _raid.state
	var i := 0
	for q in s.crew:  # one of them to each place
		RaidBInput.act(_raid, {"do": "post", "sign": q.sign, "site": i}, [] as Array[Dictionary])
		i += 1


func test_the_corners_told_are_those_the_rules_take() -> void:
	assert_true(_raid.state.is_last())
	_asks("each place has its own")


func test_with_the_radio_mast_too_when_nothing_is_left_in_hand() -> void:
	var s := _raid.state
	s.radio = 2
	_asks("the mast on top")
	s.hand_traps = 0
	for kind: String in s.kit:
		s.kit[kind] = 0
	var found := _asks("only the mast's")
	assert_gt(found, 0, "the mast gives what nobody has in hand")


## Every kind on every empty corner, tried on a copy; how many go.
func _asks(what: String) -> int:
	var s := _raid.state
	var told := RaidBLaying.corners_by_kind(s)
	var goes := 0
	for kind: String in told:
		for n in s.map.zone.size():
			if RaidBTraps.at(s, n) != null:
				continue
			var taken := RaidBLaying.trap(s.copy(), n, kind) == ""
			goes += 1 if taken else 0
			if taken != (told[kind] as Array).has(n):
				fail_test("%s: %s on %d" % [what, kind, n])
	assert_gt(told.size(), 0)
	return goes


func test_a_roadblock_seals_or_not_whichever_way_it_is_asked() -> void:
	var s := _raid.state
	var sealing := 0
	for round_ in 4:
		var free := PackedInt32Array()
		for e in s.map.ends.size():
			if s.blocks.has(e):
				continue
			var was := s.blocks
			var blocks := was.duplicate()
			blocks.append(e)
			blocks.sort()
			s.blocks = blocks
			var long := RaidBPlacing.sealed(s)
			s.blocks = was
			assert_eq(RaidBPlacing._sealed_with(s, PackedInt32Array([e])), long, "street %d" % e)
			sealing += 1 if long != null else 0
			if long == null and s.map.kinds[e] >= 0:
				free.append(e)
		for k in 6:  # fewer ways are left every time
			var e: int = free[(k * 37 + round_ * 11) % free.size()]
			var more := s.blocks.duplicate()
			if not more.has(e) and RaidBPlacing._sealed_with(s, PackedInt32Array([e])) == null:
				more.append(e)
				more.sort()
				s.blocks = more
	assert_gt(sealing, 0, "some of them do seal it")
