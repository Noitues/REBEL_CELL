extends GutTest
## Raid board, package 6 From above, and sites (CRUSH, ROADBLOCK FOR GOOD, FREIGHT, MARKET, MARKET DAY, HARBOR, RADIO).
## Its cue lists and numbers are in content/config/raid_shots/above.tres.

const SHOTS := preload("res://content/config/raid_shots/above.tres")
const DIR := "res://tools/raid_board_lab/fixtures/"

var _city: RaidBoardCity


func before_all() -> void:
	_city = RaidBoardCity.read(DIR + "city.json")


func test_its_lists_are_whole_and_on_the_board() -> void:
	assert_true(RaidBoardView.LOOK.shot_files.has(SHOTS), "the look knows the file")
	assert_eq(RaidBoardCues.faults(SHOTS.lists), [] as Array[String])
	for key: StringName in SHOTS.lists:
		assert_eq(RaidBoardView.LOOK.list(key), SHOTS.lists[key], "%s stands in no other file" % key)


func _model(raid: String) -> RaidBoardModel:
	return RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city)


func test_a_container_comes_down_where_its_victims_stand() -> void:
	var crush := _model("crush")
	assert_eq(RaidBoardDrops.end_of(crush, 11), 8, "three stand there, one at the other end")
	var at := RaidBoardDrops.spot(crush, 11, 14.0)
	assert_almost_eq(at.distance_to(crush.corners[8]), 14.0, 2.0)
	assert_eq(RaidBoardDrops.victims(crush, 11).size(), 4)
	assert_eq(RaidBoardDrops.under(crush, 11), [7, 8, 9] as Array[int])


func test_when_all_it_hits_are_streets_away_it_lies_at_the_end_towards_them() -> void:
	assert_eq(RaidBoardDrops.end_of(_model("drop"), 48), 34)


func test_a_container_that_hits_nobody_lies_in_the_middle() -> void:
	var wall := _model("wall")
	assert_eq(RaidBoardDrops.end_of(wall, 56), -1, "it came with the one of street 55")
	assert_eq(RaidBoardDrops.spot(wall, 56, 14.0), wall.middle(56)[0])


func _open(raid: String, at: int) -> RaidBoardView:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = Vector2(1280, 720)
	view.open(_model(raid), at)
	return view


func test_nobody_who_is_held_slides_under_the_container() -> void:
	var view := _open("crush", 7)
	view.event.off = true
	view.show_frame(8)
	assert_eq(view.marks._doomed.size(), 4)
	for q in view.marks._doomed:
		assert_eq(q["from"], q["to"])
		assert_eq(q["far"], int(q["unit"]["id"]) == 0, "the scout at the other end breaks after them")


func test_who_stands_streets_away_breaks_once_the_map_is_seen() -> void:
	var view := _open("drop", 3)
	view.show_frame(4)
	assert_eq(view._what["list"], &"CRUSH_FAR")
	assert_eq(view._what["place"], RaidBoardDrops.spot(view.model, 48, view.look.number(&"DROP_IN")))
	view.finish()
	assert_false(view.cues.running())
	assert_same(view.marks.frame(), view.model.frames[4])


func test_the_lights_run_from_the_stall_down_every_street_one_block_further() -> void:
	var market := _model("marketday")
	assert_eq(RaidBoardMarket.stall_of(market, market.frames[5], 54), 74)
	var way := RaidBoardMarket.star(market, 74, [54] as Array[int], [53] as Array[int])
	var ran := {}
	for q: Array in way["streets"]:
		ran[q[0]] = q[1]
	assert_eq(ran.size(), 3, "all three streets at the crossing: %s" % [ran])
	assert_eq(ran[74], 0.0, "it begins at the stall")
	assert_almost_eq(float(ran[72]), 61.0, 2.0)
	assert_almost_eq(float(way["far"][53]), 182.0, 3.0)


## MARKET DAY, however it is seen: the stall is a stall, the trap closes first, then the lights bring it to those one block further, and all of them
## have their beads before the name comes. It ends the same at a press and with reduced motion.
func test_market_day_ends_the_same_however_it_is_seen() -> void:
	var ends: Array = []
	for how: String in ["first", "later", "press", "reduced"]:
		Settings.reduce_motion = how == "reduced"
		var view := _open("marketday", 4)
		if how == "later":
			view.event.seen.append("MARKET DAY")
		view.show_frame(5)
		var market: RaidBoardMarket = null
		for p in view._parts:
			if p is RaidBoardMarket:
				market = p
		assert_eq((view.stage.props.walls.standing[74] as MeshInstance3D).mesh, market._mesh, "%s: a stall, no barrier" % how)
		assert_ne((view.stage.props.walls.standing[29] as MeshInstance3D).mesh, market._mesh, "the other is a roadblock")
		if how in ["first", "later"]:
			var took := 0.0
			var lights := INF
			var named := INF
			while view.at_event() and took < 9.0:
				simulate(view, 1, 0.02)
				took += 0.02
				if market._front > 0.0:
					lights = minf(lights, took)
				if view.marks.named() and view.marks._named.visible:
					named = minf(named, took)
			assert_lt(took, 5.4 if how == "first" else 3.9, how)
			assert_lt(lights, named, "the name comes after the lights")
			for id: int in market._due:
				assert_gt(float(market._due[id]), market._starts, "caught by the lights, not before them")
			assert_eq(market._due.size(), 3)
		elif how == "press":
			simulate(view, 10, 0.02)
			view.finish()
		simulate(view, 5, 0.02)
		assert_gt(market._front, 61.0 + 304.0, "%s: lit to the end of the longest street" % how)
		assert_not_null(market._lights, "%s: the lights stand" % how)
		var held: Array = []
		for u: Dictionary in view.marks.frame()["units"]:
			if (RaidBoardMarket.of(view.marks.frame())["us"] as Array).has(u["id"]):
				held.append([u["id"], u["hold"]])
		ends.append([held, market._piles, view.stage.props.jam.piles.keys()])
		assert_eq(ends[-1], ends[0], how)
		view.show_frame(6, true)
		assert_not_null(market._lights, "they are held still")
	Settings.reduce_motion = false
