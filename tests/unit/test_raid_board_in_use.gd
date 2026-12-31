extends GutTest
## Which streets of a raid somebody uses, how far the units are behind one another, where a turn ends on their way, and how the crew stands to the raid.

const DIR := "res://tools/raid_board_lab/fixtures/"
const TURNING := 0.4
const OURS := 0.6
const SITE := 1.7
const RAIDS: Array[String] = ["late", "turn", "wall", "busy", "panic"]


var _city: RaidBoardCity


func before_all() -> void:
	_city = RaidBoardCity.read(DIR + "city.json")


func _model(raid: String) -> RaidBoardModel:
	return RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city, RaidBoardBook.read(DIR + "book.json"))


func _seen(m: RaidBoardModel, f: Dictionary) -> RaidBoardInUse:
	var u := RaidBoardInUse.new(m)
	u.see(f, TURNING, OURS, SITE)
	return u


func test_the_way_shines_and_its_last_street_most() -> void:
	for raid in RAIDS:
		var m := _model(raid)
		for f: Dictionary in m.frames:
			var u := _seen(m, f)
			for way: Array in f["routes"]:
				for k in range(1, way.size()):
					var e := m.street_between(int(way[k - 1]), int(way[k]))
					if e >= 0:
						assert_gte(u.light[e], 1.0, "%s: a street they walk" % raid)
				var last := m.street_between(int(way[-2]), int(way[-1])) if way.size() > 1 else -1
				if last >= 0 and u._goals(f).has(int(way[-1])):
					assert_almost_eq(u.light[last], SITE, 0.001, "%s: the last before the site" % raid)


func test_a_street_nobody_uses_stays_dim() -> void:
	var m := _model("late")
	var u := _seen(m, m.frames[6])
	var dim := 0
	for v in u.light:
		dim += int(v == 0.0)
	assert_gt(dim, u.light.size() / 5, "the rest of the grid is there")
	assert_lt(dim, u.light.size())


func test_what_is_shut_is_no_way() -> void:
	var m := _model("late")
	for f: Dictionary in m.frames:
		var u := _seen(m, f)
		var shut := RaidBoardShutWays.of(f)
		for q: Dictionary in f["units"]:
			var way := u._way(int(q["corner"]), u._goals(f), f) if not q["out"] and int(q["corner"]) >= 0 else []
			for k in range(1, way.size()):
				assert_false(shut.has(m.street_between(int(way[k - 1]), int(way[k]))), "nobody is said to walk through what is shut")


func test_the_first_is_not_behind_and_nobody_more_than_all() -> void:
	var m := _model("late")
	var u := _seen(m, m.frames[38])
	assert_gt(u.far.size(), 3)
	var first: int = u.far.keys()[0]
	for id: int in u.far:
		if u.far[id] < u.far[first]:
			first = id
	assert_eq(u.lag(first, first), 0.0)
	var most := 0.0
	for id: int in u.far:
		assert_between(u.lag(id, first), 0.0, 1.0)
		most = maxf(most, u.lag(id, first))
	assert_gt(most, 0.5, "the tail is far behind")
	assert_eq(u.lag(-7, first), 1.0, "who has no way is last")


func test_a_turn_ends_on_the_way_where_the_clock_does() -> void:
	var m := _model("late")
	var f: Dictionary = m.frames[6]
	var u := _seen(m, f)
	var way: Array = f["routes"][0]
	var ends := u.turns_on(way, f)
	assert_lte(ends.size(), (m.data["joins"] as Array).size() - int(f["round"]), "none in the last turn")
	for i in ends.size():
		assert_between(ends[i], 1, way.size() - 2, "on the way, not at its end")
		assert_gt(ends[i], ends[i - 1] if i > 0 else 0)
	var last := f.duplicate()
	last["round"] = (m.data["joins"] as Array).size()
	assert_eq(u.turns_on(way, last).size(), 0)


func test_the_same_frame_gives_the_same_light() -> void:
	var m := _model("late")
	assert_eq(_seen(m, m.frames[38]).light, _seen(m, m.frames[38]).light)


func test_how_the_crew_stands_to_the_raid() -> void:
	var m := _model("late")
	var f: Dictionary = m.frames[6].duplicate(true)
	f["result"] = {}
	f["phase"] = "plan"
	var here := -1
	var other := -1
	for i in (m.data["sites"] as Array).size():
		if m.data["sites"][i]["name"] == m.data["targets"][0]["name"]:
			here = i
		elif (m.data["targets"] as Array).size() == 1:
			other = i
	assert_eq(RaidBoardCrew.stands(m, f, "RELAY", here), RaidBoardCrew.Is.HERE)
	assert_eq(RaidBoardCrew.stands(m, f, "RELAY", other), RaidBoardCrew.Is.AWAY)
	assert_eq(RaidBoardCrew.stands(m, f, "RELAY", -1), RaidBoardCrew.Is.FREE)
	f["phase"] = "crew"
	assert_eq(RaidBoardCrew.stands(m, f, "RELAY", other), RaidBoardCrew.Is.FREE, "they may still be sent")
	f["result"] = {"who": "", "gone": false, "stayed": false, "people": [{"who": "RELAY", "gone": true}]}
	assert_eq(RaidBoardCrew.stands(m, f, "RELAY", here), RaidBoardCrew.Is.DOWN)


func test_a_container_on_a_bend_lies_across_its_street_too() -> void:
	var m := _model("late")
	for e in m.data["streets"].size():
		for inside: float in [14.0, 60.0, 200.0]:
			assert_almost_eq(RaidBoardDrops.way(m, e, inside).length(), 1.0, 0.01, "street %d has a way at %d m" % [e, int(inside)])
