extends GutTest
## The campaign told to the raid (`RaidBCampaign`): ground, people and HQ as they are, and what the raid before left is not forgotten.

const PLACES := "res://content/city/districts.json"

var _g: BCampaignSession
var _reads: RaidBCampaign


func before_each() -> void:
	_g = BCampaignSession.new_campaign(2)
	for i in _g.pick_n():
		assert_true(bool(_g.move("op:%s" % _g.c.cand[i].cls)["ok"]))
	assert_true(bool(_g.move("start")["ok"]))
	_reads = RaidBCampaign.new(func(id: String) -> int: return CityCampaign.place_of(id).x)


func _claim(id: String) -> int:
	var s := _g.c.site(id)
	_g.c.claim_seq += 1
	s["state"] = "claimed"
	s["claimedAt"] = _g.c.claim_seq
	return CityCampaign.place_of(id).x


func test_the_districts_of_both_cities_are_the_same() -> void:
	var check := RaidBNextCheck.new()
	var w := check.next.ground.the_city()
	var theirs := {}
	for s: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string(PLACES)) as Dictionary)["sites"]:
		theirs[int(s["id"])] = [s["kind"], Vector2(s["x"], s["y"])]
	for d in w.districts:
		assert_eq([d.kind, Vector2(d.x, d.y)], theirs.get(d.id), "district %d" % d.id)
	for s: Dictionary in _g.c.sites:
		if s["id"] != BCampaignState.HQ:
			assert_between(CityCampaign.place_of(String(s["id"])).x, 1, w.districts.size() - 1, String(s["id"]))


func test_our_ground_in_the_order_it_came() -> void:
	assert_eq(_reads.stand(_g.c).held, PackedInt32Array(), "nothing yet")
	var second := _claim("D1")
	var first := _claim("A1")
	assert_eq(_reads.stand(_g.c).held, PackedInt32Array([second, first]))
	_claim("C2")
	_g.c.site("C3")["state"] = "taken"
	assert_eq(_reads.stand(_g.c).held, PackedInt32Array([second, first]), "one of two sites lost: the district is")


func test_people_hq_and_who_is_where() -> void:
	var c := _g.c
	var d := _claim("B1")
	c.stn_at[c.crew[0].id] = "B1"
	c.crew[0].tal = PackedStringArray(["PACK", "W_GHOST"])
	c.hq_hp = 1
	var s := _reads.stand(c)
	assert_eq(s.crew.map(func(q: RaidBPerson) -> Array: return [q.sign, q.kind]), c.crew.map(func(o: BOperativeState) -> Array: return [o.cs, o.cls]))
	var kinds: Array = (load(RaidBData.CONFIG_PATH) as RaidBData).classes.map(func(k: Resource) -> String: return k.get("id"))
	for q in s.crew:
		assert_has(kinds, q.kind)
	assert_eq(s.locks, {c.crew[0].cs: d} as Dictionary[String, int], "whoever is at our HQ is free")
	assert_eq(s.talents[c.crew[0].cs], RaidBCampaign.talents_of(c.crew[0]))
	assert_true(Array(c.crew[0].tal).all(func(k: String) -> bool: return s.talents[c.crew[0].cs].has(k)))
	assert_true(s.pack)
	assert_gt(s.hq, 0, "as long as it stands, something is left")
	c.bench.append(c.crew[0].id)
	assert_eq(_reads.stand(c).crew.size(), c.crew.size() - 1, "the bench does not fight")


func test_the_signature_everybody_is_drafted_with_works_in_a_raid() -> void:
	var rules := load(RaidBData.CONFIG_PATH) as RaidBData
	var known := 0
	for number in range(1, 5):
		var c := BCampaignSession.new_campaign(number, null, null, BCitySource.maker()).c
		var s := _reads.stand(c)
		for o in c.crew + c.cand:
			var signature: String = o.wheel["core"]
			assert_ne(signature, "", o.cs)
			assert_eq(Array(o.tal).count(signature), 0, "only the wheel knows it")
			assert_eq(Array(RaidBCampaign.talents_of(o)).count(signature), 1, o.cs)
			var rule := rules.talent_of(signature)
			known += 1 if rule != null and rule.signature else 0
		for o in c.crew:
			assert_has(s.talents[o.cs], o.wheel["core"], o.cs)
	assert_gt(known, 0)
	var o := BOperativeState.new()
	o.wheel = {"core": "W_GHOST"}
	o.tal = PackedStringArray(["W_GHOST", "PACK"])
	assert_eq(RaidBCampaign.talents_of(o), o.tal, "taken by hand: once")


func test_what_the_last_raid_left_stays() -> void:
	var d := _claim("A1")
	var kept := RaidBStand.new()
	kept.raids = 2
	kept.wanted = d
	kept.open = PackedInt32Array([d, 7])
	kept.standing_blocks = PackedInt32Array([4])
	kept.lasting = [{"kind": "DEAD"}]
	var s := _reads.stand(_g.c, kept)
	assert_eq([s.raids, s.wanted, s.standing_blocks, s.lasting], [2, d, kept.standing_blocks, kept.lasting])
	assert_eq(s.open, PackedInt32Array([7]), "ground that is ours again does not lie open")
	assert_eq(kept.open.size(), 2, "the one it was made from is as it was")


func test_the_raid_that_comes_can_be_fought() -> void:
	_claim("A1")
	_claim("D1")
	var check := RaidBNextCheck.new()
	var ground := check.next.ground
	var o := RaidBNext.new(ground).order(ground.the_city(), _reads.stand(_g.c), 0, false)
	assert_not_null(o)
	assert_gt(RaidB.open(o, ground, load(RaidBData.CONFIG_PATH)).state.units.size(), 0)


## A raid that ended like this, on `s`.
func _after(s: RaidBStand, hq: int, lost: Array, people: Array) -> RaidBAftermath:
	var out := RaidBAftermath.new()
	out.result = RaidBResult.new()
	out.stand = s.copy()
	out.stand.hq = hq
	out.stand.raids += 1
	out.lost = PackedInt32Array(lost)
	out.people = PackedStringArray(people)
	return out


func test_what_a_raid_took_is_gone_in_the_campaign() -> void:
	var c := _g.c
	c.crew.append(_g.roll_op("GUNNER", {c.crew[0].cs: true}, 900))
	var lost := _claim("C2")
	_claim("C3")
	var ours := _claim("A1")
	c.stn_at[c.crew[1].id] = "C2"
	var who := c.crew[0].cs
	var n := c.crew.size()
	var heat := c.heat
	var before := _reads.stand(c, c.raid_b)
	var after := _after(before, before.hq - 25, [lost], [who])
	after.credits = 4
	var money := c.credits
	_reads.take(_g, before, after)
	assert_eq([c.site("C2")["state"], c.site("C3")["state"], c.site("A1")["state"]], ["taken", "taken", "claimed"], "both sites of the district")
	assert_eq(c.crew.size(), n - 1)
	assert_has(c.lost_ops, who)
	assert_eq(c.station_of(c.crew[0].id), BCampaignState.HQ, "whoever stood there falls back to our HQ")
	assert_eq(c.hq_hp, c.hq_max - roundi(c.hq_max * 0.25))
	assert_eq([c.credits, c.heat], [money + 4, heat])
	assert_ne(c.screen, BCampaignState.SCREEN_END)
	var next := _reads.stand(c, c.raid_b)
	assert_eq([next.held, next.raids], [PackedInt32Array([ours]), 1], "the next raid is told the same")


func test_an_untouched_hq_keeps_its_health_to_the_point() -> void:
	_g.c.hq_hp = 7
	var s := _reads.stand(_g.c)
	_reads.take(_g, s, _after(s, s.hq, [], []))
	assert_eq(_g.c.hq_hp, 7)


func test_hq_lost_or_nobody_left_ends_the_campaign() -> void:
	var s := _reads.stand(_g.c)
	_reads.take(_g, s, _after(s, 0, [], []))
	assert_eq([_g.c.screen, _g.c.end_kind, _g.c.hq_hp], [BCampaignState.SCREEN_END, "hq", 0])
	before_each()
	s = _reads.stand(_g.c)
	_reads.take(_g, s, _after(s, s.hq, [], _g.c.crew.map(func(o: BOperativeState) -> String: return o.cs)))
	assert_eq([_g.c.screen, _g.c.end_kind], [BCampaignState.SCREEN_END, "cell"])


func _kind(w: RaidBWaiting) -> int:
	return -1 if w == null else w.kind


func test_which_raid_waits_and_which_follows() -> void:
	var last := RaidBNextCheck.RULES.last_kind
	assert_null(_reads.waiting(_g, last), "none in a new campaign")
	assert_eq(_kind(_reads.following(_g, last)), 0, "the first Heat mark's comes next")
	_g.heat_add(60)
	assert_true(_g.maybe_raid())
	var w := _reads.waiting(_g, last)
	assert_eq([w.kind, w.hard, w.is_extra], [0, false, false], "two marks crossed: the first one first")
	assert_eq(w.stand.crew.size(), _g.c.crew.size())
	assert_eq(_kind(_reads.following(_g, last)), 1, "the other one is called already")
	_g.c.raid_q.clear()
	assert_eq(_kind(_reads.following(_g, last)), 2, "else the next mark's")
	_g.c.boss_retry = {"n": 1, "pend": true}
	assert_eq(_kind(_reads.following(_g, last)), last)


func test_after_a_lost_boss_the_last_kind_waits() -> void:
	_g.c.boss_retry = {"n": 1, "pend": true}
	assert_true(_g.maybe_raid())
	var w := _reads.waiting(_g, RaidBNextCheck.RULES.last_kind)
	assert_eq([w.kind, w.hard], [RaidBNextCheck.RULES.last_kind, true])


func test_the_sites_lie_where_the_city_shows_them() -> void:
	var there := RaidBCampaign.in_the_city()
	for s: Dictionary in _g.c.sites:
		if s["id"] != BCampaignState.HQ:
			assert_eq(there.district_of.call(String(s["id"])), CityCampaign.place_of(String(s["id"])).x, String(s["id"]))
