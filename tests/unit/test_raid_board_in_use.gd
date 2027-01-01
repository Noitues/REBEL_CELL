extends GutTest
## Which streets of a raid somebody uses, how far the units are behind one another, and how the crew stands to the raid.

const DIR := "res://tools/raid_board_lab/fixtures/"
const TURNING := 0.4
const OURS := 0.6
const WAY := 0.75
const RAIDS: Array[String] = ["late", "turn", "wall", "busy", "panic"]


var _city: RaidBoardCity


func before_all() -> void:
	_city = RaidBoardCity.read(DIR + "city.json")


func _model(raid: String) -> RaidBoardModel:
	return RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city, RaidBoardBook.read(DIR + "book.json"))


func _seen(m: RaidBoardModel, f: Dictionary) -> RaidBoardInUse:
	var u := RaidBoardInUse.new(m)
	u.see(f, WAY, TURNING, OURS)
	return u


## All light has the street somebody walks in the next step; the rest of their way so much less.
func test_the_next_street_of_each_shines_and_the_rest_of_the_way_less() -> void:
	var bright := 0
	var half := 0
	for raid in RAIDS:
		var m := _model(raid)
		for f: Dictionary in m.frames:
			var u := _seen(m, f)
			var next := {}
			for q: Dictionary in f["units"]:
				if not q["out"] and int(q["corner"]) >= 0 and int(q["hold"]) <= 0:
					next[u._next_street(q, u._goals(f), f)] = true
			for e in u.light.size():
				assert_eq(u.light[e] == 1.0, next.has(e), "%s: street %d" % [raid, e])
				bright += int(u.light[e] == 1.0)
			for way: Array in f["routes"]:
				for k in range(1, way.size()):
					var e := m.street_between(int(way[k - 1]), int(way[k]))
					if e >= 0:
						assert_gte(u.light[e], WAY, "%s: a street on their way" % raid)
						half += int(u.light[e] < 1.0)
	assert_gt(bright, 50)
	assert_gt(half, 50)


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


## Two people and one post: there is no START and no card to take before one of them was put there. Who is free says so, until somebody is in hand.
func test_who_the_board_waits_for_carries_the_sign_of_a_choice() -> void:
	var m := _model("late")
	var f: Dictionary = m.frames[6].duplicate(true)
	f["phase"] = "crew"
	assert_true(RaidBoardCrew.awaited(m, f, "RELAY", -1, ""))
	assert_false(RaidBoardCrew.awaited(m, f, "RELAY", 0, ""), "who has a post")
	assert_false(RaidBoardCrew.awaited(m, f, "RELAY", -1, "RELAY"), "in hand: now it is the sites' turn")
	m.data["bound"] = {"RELAY": "holds another"}
	assert_false(RaidBoardCrew.awaited(m, f, "RELAY", -1, ""), "who is bound cannot be sent")
	m.data["bound"] = {}
	f["phase"] = "plan"
	assert_false(RaidBoardCrew.awaited(m, f, "RELAY", -1, ""), "the posts are settled")


func test_a_container_on_a_bend_lies_across_its_street_too() -> void:
	var m := _model("late")
	for e in m.data["streets"].size():
		for inside: float in [14.0, 60.0, 200.0]:
			assert_almost_eq(RaidBoardDrops.way(m, e, inside).length(), 1.0, 0.01, "street %d has a way at %d m" % [e, int(inside)])


## The red line is the brightest on the map: a street under it has no more light than it is given, however soon it is walked.
func test_a_street_under_the_red_line_is_dimmer() -> void:
	var model := _model("late")
	var use := RaidBoardInUse.new(model)
	var seen := 0
	for f: Dictionary in model.frames:
		use.see(f, 0.5, 0.0, 0.3, 0.1)
		for way: Array in f["routes"]:
			for i in range(1, way.size()):
				var e := model.street_between(int(way[i - 1]), int(way[i]))
				if e >= 0:
					seen += 1
					assert_lte(use.light[e], 0.1001)
	assert_gt(seen, 0)
