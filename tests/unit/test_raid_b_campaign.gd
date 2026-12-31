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
	assert_eq(s.talents[c.crew[0].cs], c.crew[0].tal)
	assert_true(s.pack)
	assert_gt(s.hq, 0, "as long as it stands, something is left")
	c.bench.append(c.crew[0].id)
	assert_eq(_reads.stand(c).crew.size(), c.crew.size() - 1, "the bench does not fight")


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
