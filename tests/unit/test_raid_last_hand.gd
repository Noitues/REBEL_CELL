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


## Before anybody is posted, and after each one: what the board says would be in hand with somebody at a post is what is in hand once they are there. It is
## said only where something changes.
func test_what_a_post_would_change_in_hand_is_what_it_changes() -> void:
	var s := _fresh()
	var changes := 0
	for site: int in [0, 1, 2, 4, 5]:
		var f := RaidBPicture.new().frame(s)
		if f["phase"] != "crew":
			break
		for q in s.crew:
			for p in s.posts.size():
				var then := s.copy()
				if s.at.get(q.sign, -1) == s.posts[p].district or RaidBCrew.post(then, s.posts[p].district, q.sign) != "":
					continue
				var told: Dictionary = (f["would"].get(q.sign, {}) as Dictionary).get(str(_site(s, p)), f["stock"])
				assert_eq(told, RaidBPicture.new().frame(then)["stock"], "%s at %d" % [q.sign, p])
				changes += 1 if told != f["stock"] else 0
		var next: RaidBPerson = s.crew.filter(func(q: RaidBPerson) -> bool: return not s.at.has(q.sign))[0]
		assert_eq(RaidBCrew.post(s, s.posts[site].district, next.sign), "")
	assert_gt(changes, 0)


## Whoever is sent away from the three places takes their traps along at that moment, not when the last one is posted.
func test_who_goes_far_away_brings_nothing_from_then_on() -> void:
	var s := _fresh()
	for i in 3:
		RaidBCrew.post(s, s.posts[i].district, s.crew[i].sign)
	var had: Dictionary = RaidBPicture.new().frame(s)["stock"]
	RaidBCrew.post(s, s.posts[4].district, s.crew[3].sign)
	assert_eq(s.phase, RaidBState.Phase.CREW, "one is left")
	var has: Dictionary = RaidBPicture.new().frame(s)["stock"]
	for kind in RaidBState.TRAPS:
		assert_eq(int(has["traps"][kind]), int(had["traps"][kind]) - Array(s.crew[3].traps).count(kind), kind)
	assert_gt(s.crew[3].traps.size(), 0)


func _fresh() -> RaidBState:
	var judge := RaidBJudge.new()
	return RaidB.open(judge.order_of(JSON.parse_string(FileAccess.get_file_as_string(RAID))), judge.ground, RULES).state


## Which of our sites on the board post `p` is.
func _site(s: RaidBState, p: int) -> int:
	return ([s.order.world.home] + Array(s.order.held)).find(s.posts[p].district)
