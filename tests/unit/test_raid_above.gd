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


func test_a_container_and_those_it_hits_streets_away_are_in_one_picture() -> void:
	var view := _open("drop", 3)
	view.show_frame(4)
	assert_eq(view._what["list"], &"CRUSH_FAR")
	assert_eq(view._what["place"], RaidBoardDrops.spot(view.model, 48, view.look.number(&"DROP_IN")))
	var shown := func(p: Vector2) -> bool: return Rect2(Vector2.ZERO, view.size).has_point(view.stage.pixel(p))
	for i in 60:
		_play(view, 0.05)
		if view.cues.is_so("landed"):
			break
	assert_true(view.cues.is_so("landed"))
	assert_gt(view.stage.near(), 0.5, "models, not signs")
	var all := RaidBoardDrops.all_of_it(view.model, 48, view.look.number(&"DROP_IN"))
	assert_eq(all.size(), 3, "the container and two crossings")
	for p in all:
		assert_true(shown.call(p), "%s is in the picture" % p)
	assert_false(view.marks.named() and view.marks.get_node("ComboName").visible, "first they break")
	_play(view, 0.55)
	assert_eq(view.marks._doomed.size(), 0, "they break in that picture, not on the map")
	assert_gt(view.stage.near(), 0.5)
	_play(view, 0.2)
	assert_true((view.marks.get_node("ComboName") as RaidSticker).visible)
	view.finish()
	assert_false(view.cues.running())
	assert_same(view.marks.frame(), view.model.frames[4])


func test_when_one_picture_cannot_hold_them_the_map_shows_it() -> void:
	var drop := _model("drop")
	assert_true(RaidBoardDrops.fits(drop, 48, 14.0, 300.0))
	assert_false(RaidBoardDrops.fits(drop, 48, 14.0, 200.0))


## All three stay in sight, half under it, the big one too, until the name has been read; then they go to digits.
func test_who_is_crushed_is_seen_until_the_name_was_read() -> void:
	for length: RaidBoardEvent.Length in [RaidBoardEvent.Length.FIRST, RaidBoardEvent.Length.LATER]:
		var view := RaidBoardView.new()
		add_child_autofree(view)
		view.join(RaidBoardForGood.new())
		view.size = Vector2(1280, 720)
		view.event.force = length
		view.open(_model("crush"), 7)
		view.show_frame(8)
		var figures := view.stage.figures
		for i in 100:
			_play(view, 0.05)
			if view.marks._named != null and view.marks._named.visible:
				break
		assert_eq(figures._pinned.size(), 3, "the name lands on them, nobody has vanished")
		for q in figures._pinned:
			assert_true((q["body"] as Node3D).visible)
			assert_true([7, 8, 9].has(q["id"]))
			var at := (q["body"] as Node3D).global_position / view.look.metre
			assert_lt(Vector2(at.x, at.z).distance_to(view.stage.props.boxes.spot(11)), view.look.box_size.x * view.look.low_bulk, "by the container")
		_play(view, view.look.number(&"DROP_LIES"))
		assert_eq(figures._pinned.size(), 0)
		assert_gt(view.stage.bits.flying(), 0)
		assert_true(view.at_event() or length == RaidBoardEvent.Length.LATER)


## It strikes with one end, stands steep on them so that both blows are seen, and only then falls over them.
func test_a_container_stands_steep_on_whom_it_strikes_and_then_falls_over_them() -> void:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = Vector2(1280, 720)
	view.event.force = RaidBoardEvent.Length.FIRST
	view.open(_model("crush"), 7)
	view.show_frame(8)
	var box: Dictionary = {}
	var steep := 0
	var stood := {}
	for i in 300:
		simulate(view, 1, 0.02)
		box = view.stage.props.boxes.down.get(11, {})
		if box.is_empty() or float(box["t"]) > 0.0 or view.stage.near() < 0.99:
			continue
		var up := (box["node"] as Node3D).basis.orthonormalized().y.dot(Vector3.UP)
		var late := -float(box["t"])
		if late < RaidBoardBoxes.FALLS_OVER.x:
			assert_lt(up, 0.86, "it stands steep on them")
			steep += 1
			for q in view.stage.figures._pinned:
				stood[q["id"]] = (q["body"] as Node3D).global_basis.y.length()
		elif late > RaidBoardBoxes.FALLS_OVER.y + 0.05:
			assert_gt(up, 0.9, "it lies on them")
			break
	assert_gt(steep, 10)
	assert_eq(stood.size(), 3)
	assert_eq(view.stage.figures.blows._dents.keys(), [8], "the big one beside it bears the mark of its end")
	assert_lt((view.stage.figures._pinned.filter(func(q: Dictionary) -> bool: return q["id"] == 8)[0]["body"] as Node3D).global_basis.y.length(), stood[8], "and is pressed down")


func test_a_press_leaves_nobody_under_the_container() -> void:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.join(RaidBoardForGood.new())
	view.size = Vector2(1280, 720)
	view.event.force = RaidBoardEvent.Length.FIRST
	view.open(_model("crush"), 7)
	view.show_frame(8)
	_play(view, 1.6)
	view.finish()
	assert_eq(view.stage.figures._pinned.size(), 0)
	assert_eq(view.stage.figures.pins.size(), 0)


# --- ROADBLOCK FOR GOOD --------------------------------------------------------------------

func _good(at: int) -> RaidBoardView:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.join(RaidBoardForGood.new())
	view.size = Vector2(1280, 720)
	view.event.force = RaidBoardEvent.Length.FIRST
	view.open(_model("good"), at)
	return view


func _play(view: RaidBoardView, seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		view._process(0.05)
		view.marks._process(0.05)
		view.stage._process(0.05)


func test_one_that_falls_on_a_truck_bars_its_street_from_kerb_to_kerb() -> void:
	var good := _model("good")
	assert_true(RaidBoardDrops.bars(good, 29))
	assert_false(RaidBoardDrops.bars(_model("crush"), 11), "a crowd: it lies on them")
	var view := _good(3)
	var boxes := view.stage.props.boxes
	var ends := boxes.ends(29)
	var way := RaidBoardDrops.way(good, 29, view.look.number(&"DROP_IN"))
	assert_gt(absf((ends[1] - ends[0]).dot(way.orthogonal())), view.look.road_half * 2.0, "no gap on either side")
	assert_lt(absf((ends[1] - ends[0]).normalized().dot(way)), 0.15, "square to the street")
	assert_true(boxes.down[29].has("wreck"), "what is shown at once has its wreck too")


func test_the_truck_stops_where_the_container_comes_down_and_its_wreck_stands_there() -> void:
	var view := _good(2)
	view.show_frame(3)
	_play(view, 0.7)
	assert_eq(view._what["list"], &"ROADBLOCK FOR GOOD")
	var boxes := view.stage.props.boxes
	assert_almost_eq(view.marks._doomed[0]["from"], boxes.truck_at(29), Vector2.ONE)
	_play(view, 0.8)
	var wreck: Node3D = boxes.down[29]["wreck"]
	assert_true(wreck.visible)
	assert_almost_eq(Vector2(wreck.position.x, wreck.position.z) / view.look.metre, boxes.truck_at(29), Vector2.ONE)


## Its tail is up first, and only as it comes half down the bonnet folds and the container is pushed the rest of the way; on the map it lies as it was meant to.
func test_the_truck_drives_into_the_container_and_pushes_it() -> void:
	assert_eq(RaidBoardWreck.tail(0.0), 0.0)
	assert_almost_eq(RaidBoardWreck.tail(RaidBoardWreck.REARS), RaidBoardWreck.TAIL, 0.001)
	assert_lt(RaidBoardWreck.folded(RaidBoardWreck.DROPS), 0.3)
	assert_almost_eq(RaidBoardWreck.tail(RaidBoardWreck.CRASHES + 1.0), RaidBoardWreck.TAIL * RaidBoardWreck.STAYS, 0.001, "it stays tilted: its nose is under the container")
	assert_eq(RaidBoardWreck.folded(RaidBoardWreck.CRASHES), 1.0)
	assert_gt(RaidBoardWreck.pushes(INF), RaidBoardWreck.pushes(RaidBoardWreck.DROPS))
	var view := _good(2)
	view.show_frame(3)
	var boxes := view.stage.props.boxes
	var lay := INF
	var pushed := 0.0
	for i in 150:
		_play(view, 0.05)
		if not boxes.down.has(29):
			continue
		var node: Node3D = boxes.down[29]["node"]
		var far := (Vector2(node.position.x, node.position.z) / view.look.metre).dot(boxes.down[29]["way"])
		var t := float(boxes.down[29]["t"])
		if view.stage.near() >= 0.999 and t <= 0.0 and t > -RaidBoardWreck.RAMS:
			lay = far
		elif pushed == 0.0 and view.stage.near() >= 0.999 and t < -RaidBoardWreck.CRASHES:  # the first look at it: later the camera is leaving
			pushed = far - lay
	assert_almost_eq(pushed, RaidBoardWreck.pushes(INF) * view.look.body_high * view.look.low_bulk, 1.0)
	assert_eq(view.stage.near(), 0.0)
	assert_false((boxes.down[29]["scrapes"] as Node3D).visible, "on the map nothing of it is seen")


func test_the_red_line_changes_once_the_map_is_seen() -> void:
	var view := _good(2)
	var was: Array = view.marks.route._lines[0]["way"]
	view.show_frame(3)
	_play(view, 2.4)
	assert_true(view.at_event())
	assert_eq(view.marks.route._lines[0]["way"], was, "they do not know yet")
	_play(view, 2.4)
	assert_eq(view.marks.route._lines[0]["way"].slice(0, 3), (view.model.frames[3]["routes"][0] as Array).slice(0, 3))
	assert_false(view.at_event())


func test_a_press_writes_the_red_line_at_once() -> void:
	var view := _good(2)
	view.show_frame(3)
	_play(view, 1.5)
	view.finish()
	assert_eq(view.marks.route._lines[0]["way"].slice(0, 3), (view.model.frames[3]["routes"][0] as Array).slice(0, 3))
	assert_false(view.marks.route.moving())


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


func test_the_shadow_of_a_container_lies_on_what_is_under_it_until_it_is_down() -> void:
	var view := _open("site_freight", 3)
	view.event.off = true
	var boxes := view.stage.props.boxes
	var road: ShaderMaterial = view.stage._mats["road"]
	view.show_frame(4)
	assert_true(boxes.down.has(38))
	boxes.advance(maxf(0.0, float(boxes.down[38]["t"]) - view.look.number(&"DROP_FALLS")))
	assert_gt((road.get_shader_parameter(&"drop_way") as PackedVector4Array)[0].z, 0.0)
	boxes.advance(1.0)
	assert_eq((road.get_shader_parameter(&"drop_way") as PackedVector4Array)[0].z, 0.0, "it stands")


## The market closes round whoever stands nearest to the stall: it is in the picture with it from the start, every stand has sprung open before the strings
## snap tight, that is seen before the name comes, and nothing of it stays on the map. A press ends it at once.
func test_the_market_closes_round_one_before_the_name_and_leaves_nothing() -> void:
	for how: String in ["first", "later", "press"]:
		var view := _open("marketday", 4)
		view.event.force = RaidBoardEvent.Length.LATER if how == "later" else RaidBoardEvent.Length.FIRST
		view.show_frame(5)
		var market: RaidBoardMarket = view._parts.filter(func(p: RaidBoardPart) -> bool: return p is RaidBoardMarket)[0]
		var snapped := INF
		var named := INF
		var least := INF
		var t := 0.0
		var together := false
		var early := 0
		var snared := false
		while view.at_event() and t < 9.0:
			simulate(view, 1, 0.02)
			t += 0.02
			if view.stage.near() > 0.99 and market._t < 0.1:
				var room := Rect2(Vector2.ZERO, view.size)
				together = room.has_point(view.stage.pixel(market._stall)) and room.has_point(view.stage.pixel(market._spot()))
			if market._bazaar != null:
				assert_lt(market._bazaar.opens(market._bazaar.sides.size() - 1), market._bazaar.snaps())
				for side in market._bazaar.sides:
					least = minf(least, (market._spot() + side * view.look.number(&"BAZAAR_ROUND")).distance_to(market._stall))
				if market._bazaar != null and market._t < market._starts and market._bazaar.visible:
					early += 1
				if market._bazaar != null and market._bazaar._tied != Vector3.INF:  # from the one leg to the other: both are in the snare
					assert_ne(market._bazaar._other, Vector3.INF)
					assert_gt(market._bazaar._tied.distance_to(market._bazaar._other), 1.0 * RaidBoardView.LOOK.metre)
					snared = true
				if market._bazaar != null and market._t < 0.2:
					for q: Dictionary in view.stage.props.jam.piles.values():
						var mm := (q["node"] as MultiMeshInstance3D).multimesh
						for i in mm.instance_count:
							if mm.get_instance_custom_data(i).a < 0.5:
								var place: Vector2 = q["spots"][i][0]
								for back: float in [0.0, 20.0, 40.0, 60.0, 80.0]:
									if (place - (q["spots"][i][1] as Vector2) * back).distance_to(market._stall) < view.look.number(&"STALL_ROOM"):
										fail_test("a car drives through the stall")
				if market._t < market._slams and view.at_event() and view.stage.figures._states.has(market._stuck):
					assert_eq(float(view.stage.figures._states[market._stuck]["hit"]), 0.0, "nothing strikes it before the market does")
				if how == "press" and market._t > market._starts:
					view.finish()
			if market._slammed:
				snapped = minf(snapped, t)
			if view.marks.named() and view.marks._word_wait <= 0.0:
				named = minf(named, t)
		assert_eq(early, 0, "%s: no stand is there before the stall springs open" % how)
		assert_true(together, "%s: the stall and who it will have are in one picture" % how)
		assert_gt(int(RaidBoardRams.unit_of(view.marks.frame(), market._stuck)["hold"]), 0, "it has one that is held")
		assert_gte(least, view.look.number(&"BAZAAR_CLEAR"), "no stand in the stall")
		if how == "press":
			assert_eq(snapped, INF, "a press ends it at once")
		else:
			assert_true(snared)
			assert_gt(named, snapped + 0.15, "%s: it is caught, then it is named" % how)
		simulate(view, 100, 0.05)
		assert_null(market._bazaar, "%s: the stands are away" % how)
		assert_eq(view.stage.figures.glow_at, Vector4.ZERO)
		assert_eq(view.stage.lamps.size(), 0, "no light of it stays on the map")


## A container comes, hangs over them on its hook, and is let go; from high up on the map and with less motion no hook is seen.
func test_a_container_hangs_before_it_falls() -> void:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = Vector2(1280, 720)
	view.event.force = RaidBoardEvent.Length.FIRST
	view.open(_model("crush"), 7)
	view.show_frame(8)
	var hung := 0
	var highest := 0.0
	for i in 200:
		simulate(view, 1, 0.02)
		for q: Dictionary in view.stage.props.boxes.down.values():
			var t: float = q["t"]
			var falls := view.look.number(&"DROP_FALLS")
			if t > falls and t < falls + view.look.number(&"DROP_HANGS") and view.stage.near() > 0.5:
				hung += 1
				highest = maxf(highest, (q["node"] as Node3D).position.y / view.look.metre)
				assert_true((q["hook"] as RaidBoardHook).visible)
	assert_gt(hung, 15, "long enough to be seen")
	var on := RaidBoardBoxes.CAUGHT.x * view.look.body_high * view.look.low_bulk - view.look.box_size.y * view.look.low_bulk * 0.5  # so high it strikes them
	assert_almost_eq(highest, view.look.number(&"DROP_OVER") + on, 6.0)
	for i in 100:
		_play(view, 0.05)
	for q: Dictionary in view.stage.props.boxes.down.values():
		assert_false((q["hook"] as RaidBoardHook).visible, "and it is gone")


func test_the_yard_answers_first_then_its_container_comes_down_on_the_map() -> void:
	for how: String in ["plays", "press", "reduce"]:
		Settings.reduce_motion = how == "reduce"
		var view := _open("site_freight", 3)
		var sites: RaidBoardSites = view._parts.filter(func(p: RaidBoardPart) -> bool: return p is RaidBoardSites)[0]
		var boxes := view.stage.props.boxes
		view.show_frame(4)
		assert_false(view.at_event(), "it stays on the map")
		assert_eq(RaidBoardSites.site_of(view.model, view.model.frames[4], "container", Vector2.ZERO), 3, "CRANE YARD")
		if how == "plays":
			assert_gt(view.marks.beat_of(3) + float(view.marks._beats.has(3)), 0.0)
			var took := 0.0
			var down := INF
			var broke := INF
			while view.cues.running() and took < 3.0:
				simulate(view, 1, 0.02)
				took += 0.02
				if float(boxes.down[38]["t"]) <= 0.0:
					down = minf(down, took)
				if view.marks._doomed.is_empty():
					broke = minf(broke, took)
				assert_eq(view.stage.near(), 0.0)
			assert_almost_eq(down, 0.7, 0.05)
			assert_almost_eq(broke, 0.7, 0.05, "who is under it breaks at the blow")
			assert_almost_eq(took, 1.3, 0.06)
		elif how == "press":
			simulate(view, 5, 0.02)
			assert_true(view._part_pressed(), "the press was for it")
			simulate(view, 1, 0.02)
			assert_false(view.cues.running())
			assert_lte(float(boxes.down[38]["t"]), 0.0, "it lies there")
			assert_true(view.marks._doomed.is_empty())
			assert_false(view._part_pressed(), "the next one is not")
		else:
			assert_lte(float(boxes.down[38]["t"]), 0.0, "it lies there")
			assert_true(sites._lit.has(3), "its marker is lit")
			simulate(view, 25, 0.02)
			assert_true(sites._lit.is_empty())
	Settings.reduce_motion = false


func test_a_container_from_an_overpass_has_the_overpass_as_its_marker() -> void:
	var view := _open("grid", 4)
	var model := view.model
	assert_eq(RaidBoardSites.overpass_of(model, model.frames[4], model.frames[5]), 7)
	assert_true(RaidBoardDrops.has_left(model, 47), "somebody is left at that corner")
	view.event.off = true
	view.show_frame(5)
	assert_eq(view.marks._beats.size(), 0, "no yard answers")
	var sites: RaidBoardSites = view._parts.filter(func(p: RaidBoardPart) -> bool: return p is RaidBoardSites)[0]
	assert_eq(sites._feature, 7)
	assert_gt(sites._place(47)[0].distance_to(view.stage.pixel(model.corners[RaidBoardDrops.end_of(model, 47)])), view.look.unit_px * view.marks.k(), "clear of them")
	assert_eq(RaidBoardSites.overpass_of(_model("site_freight"), _model("site_freight").frames[3], _model("site_freight").frames[4]), -1)


func test_the_boat_takes_its_evidence_when_the_new_group_stands() -> void:
	for how: String in ["plays", "press", "next", "reduce", "jump"]:
		Settings.reduce_motion = how == "reduce"
		var view := _open("site_harbor", 4)
		var boat: RaidBoardBoat = view._parts.filter(func(p: RaidBoardPart) -> bool: return p is RaidBoardBoat)[0]
		view.show_frame(5, how == "jump")
		if how in ["reduce", "jump"]:
			assert_eq(view.fuse._left, 29, "%s: it is gone at once" % how)
			assert_eq(boat._t, INF)
			continue
		assert_eq(view.fuse._left, 31, "one sheet burned with the step, two lie there still")
		var waited := 0.0
		while boat._t < 0.0 and waited < 5.0:
			simulate(view, 1, 0.02)
			waited += 0.02
		assert_false(view.cues.running(), "the end of the round has been told")
		assert_false(view.marks.walking(), "the new group stands")
		assert_true(view.go.visible, "nothing waits for the boat")
		assert_gt(PencilShapes.length_of(boat._way), 0.0)
		if how == "plays":
			var counted := INF
			var took := 0.0
			while boat._t != INF and took < 3.0:
				simulate(view, 1, 0.02)
				took += 0.02
				if view.fuse._left == 29:
					counted = minf(counted, took)
			assert_almost_eq(counted, 0.4, 0.05)
			assert_almost_eq(took, 1.1, 0.05)
		elif how == "press":
			assert_false(boat.pressed(), "the press was meant for something else")
		else:
			view.show_frame(6)
			assert_eq(boat._t, INF)
			continue
		assert_eq(view.fuse._left, 29, how)
	Settings.reduce_motion = false


func test_the_boat_goes_along_the_river_where_it_is_seen() -> void:
	var bend := RaidBoardBoat.middle_of(PackedVector2Array([Vector2(0, 0), Vector2(0, 100), Vector2(0, 200), Vector2(40, 200), Vector2(40, 100), Vector2(40, 0)]))
	for p in bend:
		assert_almost_eq(p.x, 20.0, 0.01)
	var line := PackedVector2Array([Vector2(0, 0), Vector2(600, 0)])
	var is_free := func(p: Vector2) -> bool: return p.x > 90.0 and p.x < 500.0
	var way := RaidBoardBoat.stretch(line, Vector2(200, 50), 100.0, 250.0, is_free)
	assert_almost_eq(way[0].x, 200.0, RaidBoardBoat.PIECE)
	assert_gt(way[-1].x, 400.0, "the longer way")
	assert_true(RaidBoardBoat.stretch(line, Vector2.ZERO, 450.0, 900.0, is_free).is_empty(), "too short")
	assert_true(RaidBoardBoat.stretch(line, Vector2.ZERO, 10.0, 900.0, func(_p: Vector2) -> bool: return false).is_empty())


func test_a_stall_stands_first_and_then_stops_the_nearest_first() -> void:
	for how: String in ["plays", "still"]:
		Settings.reduce_motion = how == "still"
		var view := _open("site_market", 3)
		var stall: RaidBoardStall = view.marks.parts.filter(func(p: RaidBoardPart) -> bool: return p is RaidBoardStall)[0]
		view.show_frame(4)
		var now: Dictionary = view.model.frames[4]
		assert_eq(RaidBoardStall.fresh(view.model.frames[3], now), [113] as Array[int])
		if how == "still":
			assert_eq(stall.met(now["units"][0]), INF, "all of it at once")
			continue
		assert_eq(view.marks._beats.size(), 1, "the MARKET answers")
		assert_eq(stall._us.size(), 4)
		var look := view.look
		var late: Array = stall._us.values()
		assert_almost_eq(float(late.min()), look.number(&"STALL_BEADS"), 0.001)
		assert_lt(float(late.max()) + look.number(&"HOLD_BEAD_COMES"), 0.9, "all of it in 0.9 s")
		for u: Dictionary in now["units"]:
			if stall._us.has(int(u["id"])):
				assert_lt(view.marks.since(u), 0.0, "no beads yet")
		simulate(view, 50, 0.02)
		for u: Dictionary in now["units"]:
			if stall._us.has(int(u["id"])):
				assert_gt(view.marks.since(u), 0.0)
	Settings.reduce_motion = false


func test_the_traps_of_a_mast_come_to_hand_as_a_planning_starts() -> void:
	var before := {"phase": "run", "round": 0, "extras": {"radio": {"left": 1}}}
	var now := {"phase": "plan", "round": 1, "extras": {"radio": {"left": 3}}}
	assert_true(RaidBoardRadio.starts(before, now))
	assert_false(RaidBoardRadio.starts(now, now), "a move in the same planning")
	assert_eq(RaidBoardRadio.left_in({"phase": "plan"}), 0, "a frame that says nothing of it")
	var view := _open("works", 0)
	var radio: RaidBoardRadio = view.marks.parts.filter(func(p: RaidBoardPart) -> bool: return p is RaidBoardRadio)[0]
	assert_eq(RaidBoardRadio.masts(view.model, view.model.frames[0]), [3] as Array[int], "FLINT is at one, nobody at the other")
	assert_eq(radio.cards.left, 2)
	assert_true(radio.cards.visible)
	var was: Dictionary = view.model.frames[0].duplicate(true)
	was["phase"] = "run"
	was["extras"]["radio"]["left"] = 0
	radio.shown(was, was, true)
	assert_false(radio.cards.visible)
	radio.shown(was, view.model.frames[0], false)
	assert_true(radio.cards.coming(), "they are on their way")
	var took := 0.0
	while radio.cards.coming() and took < 3.0:
		radio.advance(0.02)
		took += 0.02
	assert_lt(took, 0.8)
	radio.shown(was, view.model.frames[0], true)
	assert_false(radio.cards.coming(), "a jump: they lie there")


func test_whom_a_stall_brings_down_in_a_combo_is_left_to_its_scene() -> void:
	var model := _model("spill")
	assert_eq(RaidBoardStall.fresh(model.frames[7], model.frames[8]), [36] as Array[int])
	assert_false(RaidBoardStall.stopped(model, model.frames[7], model.frames[8], [36]).has(25), "the bike of SPILL")


## A coil of the cable stays round its limb, whichever way that lies, and goes on along it.
func test_the_cable_of_a_market_winds_round_a_limb() -> void:
	for up: Vector3 in [Vector3.UP, Vector3.RIGHT, Vector3.BACK, Vector3(1.0, 1.0, 1.0).normalized()]:
		for k in RaidBoardBazaar.PIECES * 2 + 1:
			var at := RaidBoardBazaar._on_coil(k, Vector3.ONE, up, 0.5, 2.0) - Vector3.ONE
			assert_almost_eq(at.dot(up), 0.5 * k / RaidBoardBazaar.PIECES, 0.001, "on along it")
			assert_almost_eq((at - up * at.dot(up)).length(), 2.0, 0.001, "round it")
