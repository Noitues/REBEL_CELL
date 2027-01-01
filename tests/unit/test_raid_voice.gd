extends GutTest
## Raid board, package 5 Voice and dark (trap_orders, trap_dark, STAMPEDE, BOOMERANG, BLIND PANIC, MUTINY).
## Its cue lists and numbers are in content/config/raid_shots/voice.tres.

const SHOTS := preload("res://content/config/raid_shots/voice.tres")


func test_its_lists_are_whole_and_on_the_board() -> void:
	assert_true(RaidBoardView.LOOK.shot_files.has(SHOTS), "the look knows the file")
	assert_eq(RaidBoardCues.faults(SHOTS.lists), [] as Array[String])
	for key: StringName in SHOTS.lists:
		assert_eq(RaidBoardView.LOOK.list(key), SHOTS.lists[key], "%s stands in no other file" % key)


const DIR := "res://tools/raid_board_lab/fixtures/"

static var _city: RaidBoardCity


func before_all() -> void:
	_city = RaidBoardCity.read(DIR + "city.json")


func after_all() -> void:
	_city = null


func after_each() -> void:
	Settings.reduce_motion = false


## The board, which has this package's parts, at frame `at` of recorded raid `raid`.
func _view(raid: String, at: int) -> RaidBoardView:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = Vector2(1280, 720)
	view.open(RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city, RaidBoardBook.read(DIR + "book.json")), at)
	return view


func _voice(view: RaidBoardView) -> RaidBoardVoice:
	return view._parts.filter(func(p: RaidBoardPart) -> bool: return p is RaidBoardVoice)[0]


## Seconds until the frame has played out, 9 when it never does.
func _plays(view: RaidBoardView) -> float:
	var t := 0.0
	while get_signal_emit_count(view, "played_out") == 0 and t < 9.0:
		simulate(view, 1, 0.02)
		t += 0.02
	return t


func test_false_orders_reach_one_after_another_and_all_end_the_same() -> void:
	var ends: Array = []
	for how: String in ["first", "later", "map", "press", "reduced"]:
		Settings.reduce_motion = how == "reduced"
		var view := _view("found", 1)
		view.event.off = how == "map"
		view.event.force = RaidBoardEvent.Length.LATER if how == "later" else RaidBoardEvent.Length.FIRST
		watch_signals(view)
		view.show_frame(2)
		if how == "press":
			simulate(view, 50, 0.02)
			view.finish()
		var took := _plays(view)
		assert_lt(took, 3.3, how)
		if how == "first":
			assert_gt(took, 2.6)
		simulate(view, 150, 0.02)
		assert_eq(_voice(view)._t, INF, "%s: it is over" % how)
		assert_eq(view.stage.props.arrows.written, INF, "%s: every arrow is there" % how)
		ends.append([10, 20, 26].map(func(id: int) -> bool: return view.marks.turned_round(RaidBoardRams.unit_of(view.marks.frame(), id))))
	for e: Array in ends:
		assert_eq(e, [true, true, true])


func test_whoever_has_not_heard_it_yet_is_red_and_stands() -> void:
	var view := _view("found", 1)
	view.event.force = RaidBoardEvent.Length.FIRST
	view.show_frame(2)
	var hollow: Array[int] = []  # how many of the three, tick by tick
	for i in 130:
		simulate(view, 1, 0.02)
		if _voice(view)._t == INF:
			continue
		var n := 0
		for id: int in _voice(view)._hears:
			var u := RaidBoardRams.unit_of(view.marks.frame(), id)
			var heard: bool = _voice(view)._t >= float(_voice(view)._hears[id])
			if view.marks.turned_round(u):
				n += 1
			assert_false(view.stage.figures.knocks.has(id), "nobody spins")
			if not heard:
				assert_lt((view.stage.figures._states[id]["at"] as Vector2).distance_to(view.marks.spots()[id]), 1.0, "it stands until it hears")
		if hollow.is_empty() or hollow[-1] != n:
			hollow.append(n)
	assert_eq(hollow, [0, 1, 2, 3] as Array[int])


func test_on_the_map_they_turn_hollow_one_by_one_too() -> void:
	var view := _view("found", 1)
	view.event.off = true
	view.show_frame(2)
	var seen := {}
	for i in 60:
		simulate(view, 1, 0.02)
		seen[[10, 20, 26].filter(func(id: int) -> bool: return view.marks.turned_round(RaidBoardRams.unit_of(view.marks.frame(), id))).size()] = true
	assert_eq(seen.keys(), [0, 1, 2, 3])


func test_the_panel_key_holds_the_order() -> void:
	var view := _view("found", 1)
	view.event.force = RaidBoardEvent.Length.FIRST
	view.show_frame(2)
	simulate(view, 50, 0.02)
	var was := _voice(view)._t
	assert_lt(was, INF)
	view.hold(true)
	for i in 6:
		await get_tree().process_frame
	assert_eq(_voice(view)._t, was)
	view.hold(false)
	simulate(view, 1, 0.02)
	assert_gt(_voice(view)._t, was)


func test_arrows_say_where_to_and_no_more() -> void:
	var view := _view("found", 2)
	var mesh := view.stage.props.arrows._arrows.mesh
	var most := 0.0
	for uv: Vector2 in mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]:
		most = maxf(most, uv.x)
	assert_lt(most, view.look.arrow_step * RaidBoardArrows.MOST)


func _dark(view: RaidBoardView) -> RaidBoardDark:
	return view._parts.filter(func(p: RaidBoardPart) -> bool: return p is RaidBoardDark)[0]


func test_a_blackout_ends_the_same_however_it_is_seen() -> void:
	for how: String in ["first", "later", "map", "press", "reduced"]:
		Settings.reduce_motion = how == "reduced"
		var view := _view("dark", 0)
		view.event.off = how == "map"
		view.event.force = RaidBoardEvent.Length.LATER if how == "later" else RaidBoardEvent.Length.FIRST
		watch_signals(view)
		view.show_frame(1)
		if how == "press":
			simulate(view, 50, 0.02)
			view.finish()
		assert_lt(_plays(view), 3.3, how)
		simulate(view, 150, 0.02)
		assert_eq(_dark(view)._t, INF, "%s: it is over" % how)
		assert_true(view.stage.props.dark_told.is_empty(), how)
		var z: Dictionary = view.marks.frame()["dark"][0]
		assert_gte(view.stage.props.dark_front(int(z["at"])), view.stage.reach_of(z), "%s: all of it is dark" % how)


## Whether the dark that the street is drawn with only grows, to well after the board has played.
func _only_grows(view: RaidBoardView) -> bool:
	var last := Vector2.ZERO  # its reach, its strength
	var begun := false
	for i in 260:
		simulate(view, 1, 0.02)
		var spot := view.stage._spots(view.marks.frame()["dark"])[0]
		if not begun and _dark(view)._t == INF:
			continue
		begun = true
		if spot.z < last.x - 0.001 or spot.w < last.y:
			return false
		last = Vector2(spot.z, spot.w)
	return begun


## From close the lamps come on behind the running dark, so that the black picture is already searched; the one it is about is dazzled until last.
func test_first_the_dark_then_the_torches_behind_it_one_by_one() -> void:
	var view := _view("panic", 2)
	view.event.force = RaidBoardEvent.Length.FIRST
	view.show_frame(3)
	assert_true(view.at_event(), "its power box and those it gets are in one picture")
	var part := _dark(view)
	var torches: Array[int] = []
	var ran := -1.0
	assert_true(_only_grows(view), "close: no light comes back")
	view = _view("dark", 0)
	view.event.off = true
	view.show_frame(1)
	assert_true(_only_grows(view), "on the map: nor there")
	view = _view("panic", 2)
	view.event.force = RaidBoardEvent.Length.FIRST
	view.show_frame(3)
	part = _dark(view)
	for i in 170:
		simulate(view, 1, 0.02)
		if part._t == INF:
			continue
		var front := view.stage.props.dark_front(part._corner)
		assert_gte(front, ran, "the dark never draws back")
		ran = front
		var n := view.stage.figures.torches.size()
		for id: int in part._torches:
			if part._t >= float(part._torches[id]):
				assert_gte(front, view.marks.spots()[id].distance_to(view.model.corners[part._corner]), "no lamp where it is still light")
		if part._t > part._takes + part._n(&"BLACK"):
			assert_gt(n, 1, "the black picture is searched by two at least")
		if torches.is_empty() or n > torches[-1]:
			torches.append(n)
	torches = torches.filter(func(n: int) -> bool: return n > 0)
	assert_gt(torches.size(), 1)
	for i in torches.size():
		assert_eq(torches[i], i + 1, "one after another")


func test_a_lamp_sits_on_the_head_and_shines_where_it_looks() -> void:
	var view := _view("panic", 2)
	view.event.force = RaidBoardEvent.Length.FIRST
	view.show_frame(3)
	var part := _dark(view)
	while part._t == INF or part._t < part._takes + part._n(&"BLACK") + part._n(&"TORCH_ALL") + part._n(&"TORCH_ON"):
		simulate(view, 1, 0.02)
	var head := view.stage.figures.head_of(part._feels)
	var near := INF
	for lamp in part._lamps._lit:
		near = minf(near, lamp.position.distance_to(head.origin))
	assert_lt(near, view.look.body_high * view.stage.bulk * view.look.metre * 0.35, "no lamp beside it")
	assert_gt(part._lamps._lit.filter(func(l: MeshInstance3D) -> bool: return l.visible).size(), 1, "more than one searches")


func test_a_blackout_far_from_all_it_gets_is_told_on_the_map() -> void:
	var view := _view("dark", 0)
	view.event.force = RaidBoardEvent.Length.FIRST
	view.show_frame(1)
	assert_eq(view.what()["name"], &"DARK")
	assert_false(view.what()["dives"], "788 m: no picture has the power box and one of them")
	assert_false(view.at_event())
	simulate(view, 100, 0.02)
	assert_eq(view.stage.near(), 0.0)


func test_the_power_box_and_the_board_stand_large_where_it_is_about_them() -> void:
	for at: int in [3, 5]:
		var view := _view("panic", at - 1)
		view.event.force = RaidBoardEvent.Length.FIRST
		view.show_frame(at)
		simulate(view, 50, 0.02)
		var told: Dictionary = view.stage.props.told
		assert_eq(told.size(), 1)
		var called: String = told.keys()[0]
		assert_gt(float(told[called]["big"]), 1.5, called)
		assert_ne(view.stage.props.sign_at(called), Vector3.INF, "%s stands there" % called)
		view.finish()
		assert_eq(float(told[called].get("flash", 0.0)), 0.0)


## How far (metres) city point `at` is from the middle of the nearest street.
func _off_road(view: RaidBoardView, at: Vector2) -> float:
	var least := INF
	for i in (view.model.data["streets"] as Array).size():
		var line := view.model.course(i)
		for k in line.size() - 1:
			least = minf(least, Geometry2D.get_closest_point_to_segment(at, line[k], line[k + 1]).distance_to(at))
	return least


func _stampede(length: RaidBoardEvent.Length) -> RaidBoardView:
	var view := _view("stampede", 7)
	view.event.force = length
	view.show_frame(8)
	return view


func _body(view: RaidBoardView, id: int) -> Vector2:
	return view.stage.figures._states[id]["at"]


## Plays until `is_it` holds; false when it never did.
func _until(view: RaidBoardView, is_it: Callable) -> bool:
	for k in 400:
		simulate(view, 1, 0.02)
		if is_it.call():
			return true
	return false


func test_a_stampede_turns_from_the_light_and_all_of_them_run_down_the_street() -> void:
	var view := _stampede(RaidBoardEvent.Length.FIRST)
	watch_signals(view)
	var part := _voice(view)
	var order: Array[int] = []
	var named_at := INF
	var roofs := false
	var seen := 0
	while get_signal_emit_count(view, "played_out") == 0 and seen < 500:
		simulate(view, 1, 0.02)
		seen += 1
		if view.stage.near() < 1.0 or view._goal < 1.0:
			continue
		for id: int in [5, 6, 7, 8, 9]:
			assert_lt(_off_road(view, _body(view, id)), view.look.road_half - (18.0 if id == 6 else 7.0), "%d keeps its feet in the street" % id)
			if part._t == INF:
				continue
			if part._pack.has(id) and view.marks.turned_round(RaidBoardRams.unit_of(view.marks.frame(), id)) and not order.has(id):
				order.append(id)
			if part._t < part.turned():
				assert_eq(part.ran(id, part._t - part.turned()), 0.0, "nobody runs before the light has hit all of them")
		roofs = roofs or part._roofs == 1.0
		if view.marks.named() and view.marks._word_wait <= 0.0 and named_at == INF:
			named_at = part._t
			assert_true(part.running(), "the name comes while they run")
			assert_gt(named_at, part.falls_at(), "and one of them is down")
	assert_true(roofs, "the roofs beside them are lit")
	for id: int in part._pack:
		assert_gt(part.ran(id, 9.0), 80.0, "all of them run, back where they came from")
	simulate(view, 40, 0.05)
	assert_eq(part._roofs, 0.0, "and dark on the map")
	assert_lt(seen, 330)
	assert_eq(order.size(), 5)
	assert_eq(order[0], 5, "from the block backwards")
	assert_lt(named_at, INF)


## The picture before the name: what they run from and all of them, close together, and every one of them has its eyes on it.
func test_before_its_name_a_stampede_has_the_lamps_in_the_faces_of_all_of_them() -> void:
	for length: RaidBoardEvent.Length in [RaidBoardEvent.Length.FIRST, RaidBoardEvent.Length.LATER]:
		var view := _stampede(length)
		var part := _voice(view)
		var pressed := [false]
		assert_true(_until(view, func() -> bool:
			if part._t == INF and view.stage.near() >= 0.5 and view.stage.figures._states.has(5):
				pressed[0] = pressed[0] or _body(view, 5).distance_to(view.marks.spots()[5]) > 1.0
			return part._t < INF and part._t > part.turned() - 0.15))
		assert_true(pressed[0], "they shove at it before they hear the order")
		assert_gt(view.marks._word_wait, 0.0, "no name yet")
		assert_eq(part._glare.flares, 1.0, "the lamps are full in their faces")
		assert_gt(view.stage.figures.glow_at.w, 0.0, "and light them")
		var block := part._block_way(RaidBoardRams.unit_of(view.marks.frame(), 5))
		var room := Rect2(Vector2.ZERO, view.size)
		var lamps := view.model.corners[20] + block * view.look.number(&"GLARE_FIRST")
		assert_true(room.has_point(view.stage.pixel(lamps)), "what holds them is in the picture")
		var nearest := INF
		for id: int in [5, 6, 7, 8, 9]:
			assert_true(room.has_point(view.stage.pixel(_body(view, id))), "%d too" % id)
			nearest = minf(nearest, _body(view, id).distance_to(lamps))
			var yaw: float = view.stage.figures._states[id]["yaw"]
			assert_gt(Vector2(sin(yaw), cos(yaw)).dot(block), 0.5, "%d faces the light" % id)
		assert_lt(nearest, view.look.body_high * view.look.low_bulk * 1.2, "they stand right before it")


func test_the_name_and_the_loop_of_a_stampede_are_on_the_one_that_fell() -> void:
	for length: RaidBoardEvent.Length in [RaidBoardEvent.Length.FIRST, RaidBoardEvent.Length.LATER]:
		var view := _stampede(length)
		var part := _voice(view)
		assert_true(_until(view, func() -> bool: return view.marks.named() and view.marks._named.visible and view._pan >= 1.0))
		var room := Rect2(Vector2.ZERO, view.size)
		var loop: Rect2 = view.marks._loops_of(view.marks._circled())[0]
		var first := RaidBoardRams.unit_of(view.marks.frame(), part._pack[0])
		var lamps := view.model.corners[20] + part._block_way(first) * view.look.number(&"LOOP_TO")
		assert_true(loop.has_point(view.stage.pixel(lamps)), "the lamps")
		assert_true(loop.has_point(view.stage.pixel(_body(view, part._pack[0]))), "the one that lies in their light")
		assert_true(room.encloses(loop), "whole in the picture")
		assert_almost_eq(view.marks._named.get_rect().get_center().x, view.stage.pixel(part._lies()).x, view.marks._named.size.x * 0.5, "its name over it")
		var next: int = part._pack[part._next()]
		assert_lt(_body(view, next).distance_to(_body(view, part._pack[0])), view.look.body_high * view.look.low_bulk, "the next one is over it")
		assert_true(loop.has_point(view.stage.pixel(_body(view, next))), "and in the loop")
		assert_gt(part._glare.position.length(), 0.0, "the cars have lurched at them")
		var fell := _body(view, part._pack[0])
		simulate(view, 10, 0.02)
		assert_almost_eq(_body(view, part._pack[0]).distance_to(fell), 0.0, 0.5, "it lies while the name is read")
		assert_gt(part.ran(part._pack[4], part._t - part.turned()), 8.0, "the others are off")


## The cars that turn their noses to the crowd stand where cars of the jam stood: those come back.
func test_after_a_stampede_the_jam_has_all_its_cars_again() -> void:
	for pressed: bool in [false, true]:
		var view := _stampede(RaidBoardEvent.Length.FIRST)
		var part := _voice(view)
		assert_true(_until(view, func() -> bool: return part._glare != null and view.stage.near() >= 1.0))
		var hidden: Array = part._glare._hidden.duplicate()
		assert_gt(hidden.size(), 0)
		for q: Array in hidden:
			assert_eq((q[0] as MultiMesh).get_instance_custom_data(q[1]).a, 1.0, "gone while others stand there")
		if pressed:
			view.finish()
			view._leave(0.2)
		assert_true(_until(view, func() -> bool: return part._glare == null))
		for q: Array in hidden:
			assert_eq((q[0] as MultiMesh).get_instance_custom_data(q[1]), q[2], "back as it was")
		assert_eq(view.stage.props.jam.glare.size(), 0)


## A look may be seen from another side; the next event is seen from where the camera always stands.
func test_the_camera_turns_for_a_stampede_and_only_for_that() -> void:
	var view := _view("stampede", 7)
	view.event.force = RaidBoardEvent.Length.FIRST
	view.show_frame(8)
	simulate(view, 60, 0.02)
	assert_ne(view.stage.stand, Vector2.ZERO)
	assert_almost_eq(view.stage.camera.yaw_deg, view.look.yaw_deg + view.look.low_turn + view.stage.stand.x, 0.01)
	view.finish()
	assert_ne(view.stage.stand, Vector2.ZERO, "a press leaves it there")
	assert_almost_eq(view.stage.camera.pitch_deg, view.look.low_pitch - view.stage.stand.y, 0.01)
	view._leave(0.2)
	simulate(view, 60, 0.02)
	assert_almost_eq(view.stage.camera.yaw_deg, view.look.yaw_deg, 0.01, "back over the map")
	view._go_close(view.stage.area_round(PackedVector2Array([view.model.corners[19]]), 200.0, Vector2(0.5, 0.5)), false)
	assert_eq(view.stage.stand, Vector2.ZERO)


func test_who_runs_takes_longer_strides_bent_forward() -> void:
	var walks := {"gait": 1.0, "go": 1.0, "t": 0.0, "act": 0.0, "hit": 0.0, "by": "", "ram": 0.0, "spun": 0.0}
	var runs := walks.merged({"run": 1.0})
	for kind: String in ["TROOPER", "COMMANDER", "SCOUT"]:
		assert_gt(RaidBoardPoses.long(kind, runs), RaidBoardPoses.long(kind, walks) * 1.5, kind)
	assert_gt((RaidBoardPoses.root("TROOPER", runs).basis * Vector3.UP).z, (RaidBoardPoses.root("TROOPER", walks).basis * Vector3.UP).z + 0.2)


func test_the_step_after_takes_the_crowd_up_where_it_ran_to() -> void:
	for raid: Array in [["stampede", 8, [5, 6, 7, 8, 9]], ["mutiny", -1, []]]:
		var at: int = raid[1]
		var view := _view(raid[0], maxi(0, at - 1))
		if at < 0:
			at = view.model.frames.find_custom(func(f: Dictionary) -> bool: return not RaidBoardMutiny.of(f).is_empty())
			view.show_frame(at - 1)
		if at + 1 >= view.model.frames.size() or view.model.frames[at + 1]["did"] != "step":
			continue
		view.event.force = RaidBoardEvent.Length.FIRST
		watch_signals(view)
		view.show_frame(at)
		assert_lt(_plays(view), 9.0, "it plays to its end")
		var was := {}
		for u: Dictionary in view.marks.frame()["units"]:
			if int(u["back"]) > 0 and view.stage.figures._states.has(int(u["id"])):
				was[int(u["id"])] = view.stage.figures._states[int(u["id"])]["at"]
		view.show_frame(at + 1)
		simulate(view, 1, 0.03)
		assert_gt(was.size(), 0, raid[0])
		for id: int in was:
			if view.stage.figures._states.has(id):
				assert_lt((view.stage.figures._states[id]["at"] as Vector2).distance_to(was[id]), 30.0, "%s: %d is not thrown back" % [raid[0], id])


func test_only_the_last_to_leave_falls_and_nobody_runs_backwards() -> void:
	var view := _view("stampede", 7)
	view.event.force = RaidBoardEvent.Length.FIRST
	view.show_frame(8)
	simulate(view, 60, 0.02)
	var part := _voice(view)
	for i in part._pack.size():
		var was := 0.0
		for k in 100:
			var now := part.ran(part._pack[i], k * 0.03)
			assert_true(now >= was - 0.01, "always on")
			was = now
	assert_lt(part.ran(part._pack[0], 1.4), part.ran(part._pack[1], 1.4) - 6.0, "it falls behind")


func test_whom_they_meet_turns_at_the_touch() -> void:
	var view := _view("stampede", 8)
	view.show_frame(9)
	var red := {}
	for i in 60:
		simulate(view, 1, 0.02)
		for id: int in [2, 10, 11]:
			if not view.marks.turned_round(RaidBoardRams.unit_of(view.marks.frame(), id)):
				red[id] = i
	assert_eq(red.keys().size(), 3, "all three set out red")
	for id: int in red:
		assert_between(red[id], 3, 40, "%d turns on the way, neither at once nor never" % id)
	assert_true(view.marks.turned_round(RaidBoardRams.unit_of(view.marks.frame(), 5)))


func _boomerang(view: RaidBoardView) -> RaidBoardBoomerang:
	return view._parts.filter(func(p: RaidBoardPart) -> bool: return p is RaidBoardBoomerang)[0]


func test_a_boomerang_strikes_at_the_first_foot_and_its_sticker_comes_back() -> void:
	for raid: Array in [["boomerang", 8, 156, 146], ["stay", 3, 50, 49]]:
		var view := _view(raid[0], int(raid[1]) - 1)
		view.event.force = RaidBoardEvent.Length.FIRST
		watch_signals(view)
		view.show_frame(raid[1])
		var part := _boomerang(view)
		var away := false
		var low := false
		var thin := INF
		var faint := 1.0
		var road := 0.0
		var t := 0.0
		while get_signal_emit_count(view, "played_out") == 0 and t < 9.0:
			simulate(view, 1, 0.02)
			t += 0.02
			if part._t == INF:
				continue
			for id: int in part._us:
				if view.stage.figures._states.has(id):
					road = maxf(road, _off_road(view, view.stage.figures._states[id]["at"]))
			if part._t < part._contact - 0.03:
				assert_true(part.flown() == 0.0 and not part._flung, "nothing goes off before somebody steps on it")
				for q: Dictionary in view.stage.effects._foams.values():
					assert_lt(float(q["age"]), 0.05, "no foam yet")
			away = away or view.stage.stickers.own.has(raid[2])
			for p in part.curve():
				assert_true(Rect2(Vector2.ZERO, view.size).has_point(p), "the line stays in the picture")
				if not Rect2(Vector2.ZERO, view.size).has_point(p):
					return
			if view.marks.named() and view.marks._word_wait <= 0.0:
				assert_eq(part.flown(), 1.0, "first the loop, then the name")
				var line := view.marks._call.mark(RaidBoardBoomerang.KEY)
				if line != null:
					low = view.stage.near() > 0.5
					thin = line.width_share
					faint = minf(faint, line.modulate.a)
		assert_lt(t, 5.0, raid[0])
		assert_true(away, "it flew")
		assert_almost_eq(thin, view.look.loop_thin if low else 1.0, 0.001, "its loop is as thin as the others")
		assert_almost_eq(faint, view.look.loop_rest if low else 1.0, 0.001, "and steps back like them")
		assert_lt(road, view.look.road_half, "nobody is pushed out of the street on the way in")
		var trap: Vector2 = view.model.corners[raid[2]]
		var from: Vector2 = view.model.corners[raid[3]]
		for id: int in part._us:
			if int(RaidBoardRams.unit_of(view.marks.frame(), id)["corner"]) == int(raid[2]):
				assert_gt(((view.marks.spots()[id] as Vector2) - trap).dot(from - trap), 0.0, "caught on the side they came from")
				assert_lt(_off_road(view, view.marks.spots()[id]), view.look.road_half, "and in the street, between the houses")
		assert_not_null(view.stage.props.arrows._bent, "our bent arrow says that they were sent back")
		assert_true(part.takes(RaidBoardPart.BEADS), "and so are the beads")
		simulate(view, 120, 0.02)
		assert_eq(view.stage.figures.glow_at, Vector4.ZERO, "its light is out")
		assert_false(view.stage.stickers.own.has(raid[2]), "its sticker lies there again")
		assert_null(view.stage.props.arrows._bent)
		assert_true((view.marks.frame()["traps"] as Array).any(func(q: Dictionary) -> bool: return int(q["corner"]) == int(raid[2])))


func test_a_press_brings_the_boomerang_back_at_once() -> void:
	var view := _view("boomerang", 7)
	view.event.force = RaidBoardEvent.Length.FIRST
	view.show_frame(8)
	simulate(view, 80, 0.02)
	view.finish()
	assert_eq(_boomerang(view).flown(), 1.0)
	assert_false(view.stage.stickers.own.has(156))


func test_whoever_is_held_does_not_run_on() -> void:
	var view := _view("boomerang", 7)
	view.event.force = RaidBoardEvent.Length.FIRST
	view.show_frame(8)
	simulate(view, 110, 0.02)
	var was: Vector2 = view.stage.figures._states[8]["at"]
	simulate(view, 60, 0.02)
	assert_lt((view.stage.figures._states[8]["at"] as Vector2).distance_to(was), 1.0)


func test_in_the_dark_an_order_makes_them_panic_and_run_before_the_name() -> void:
	var view := _view("panic", 4)
	view.event.force = RaidBoardEvent.Length.FIRST
	watch_signals(view)
	view.show_frame(5)
	var voice: RaidBoardVoice = view._parts.filter(func(p: RaidBoardPart) -> bool: return p is RaidBoardVoice)[0]
	var yaws: Array[float] = []  # the truck's, while we are close
	var most := {}
	var ran := false
	var t := 0.0
	while get_signal_emit_count(view, "played_out") == 0 and t < 9.0:
		simulate(view, 1, 0.02)
		t += 0.02
		assert_null(view.stage.props.arrows._arrows, "no arrow shines in the dark")
		if view.stage.near() >= 0.999 and view.stage.figures._states.has(2) and not voice._backing.is_empty():
			yaws.append(float(view.stage.figures._states[2]["yaw"]))
		if voice._t == INF:
			continue
		assert_true(voice._panics)
		for id: int in [9, 10, 11]:
			most[id] = maxf(most.get(id, 0.0), absf(voice.swing(id, voice._t - float(voice._hears[id]))))
		ran = ran or (not view.marks._crept.is_empty() and view.marks._word_wait > 0.0)
	assert_lt(t, 5.2)
	assert_true(ran, "they are off before it has a name")
	for id: int in [9, 10, 11]:
		assert_gt(float(most[id]), deg_to_rad(80.0), "its torch flies about")
		assert_eq(voice.swing(id, 10.0), 0.0, "and then it is steady")
	assert_gt(yaws.size(), 50)
	assert_lt((yaws.max() as float) - (yaws.min() as float), 0.1, "a truck never turns in the street")


func test_a_blackout_that_catches_nobody_is_short_and_seen_from_above() -> void:
	var view := _view("site_harbor", 3)
	view.event.force = RaidBoardEvent.Length.FIRST
	watch_signals(view)
	view.show_frame(4)
	assert_eq(view.what().get("list", &""), &"DARK_ALONE")
	var nearest := 0.0
	var t := 0.0
	while get_signal_emit_count(view, "played_out") == 0 and t < 9.0:
		simulate(view, 1, 0.02)
		t += 0.02
		nearest = maxf(nearest, view.stage.near())
	assert_lt(t, 1.8)
	assert_lt(nearest, 1.0, "never down in the empty street")


## How bright torches make the street at world point `p`, as rb_torch (raid_board.gdshaderinc) has it, in its steps.
func _torchlight(torches: PackedVector4Array, reach_of_one: float, p: Vector2) -> int:
	var most := 0.0
	for q in torches:
		var d := Vector2(q.z, q.w)
		if d.length_squared() < 0.25:
			continue
		var reach := reach_of_one * d.length_squared()
		var o := (p - Vector2(q.x, q.y)) / reach
		var along := o.dot(d.normalized())
		if along < 0.03 or along > 1.0:
			continue
		var edge := minf(1.1, absf(o.dot(d.normalized().orthogonal())) / (0.05 + along * 0.42))
		most = maxf(most, (1.0 if d.length_squared() < 0.9 else 1.05) * (1.0 - along) * (1.0 - edge * edge * 0.85))
	return 4 if most > 0.84 else 3 if most > 0.68 else 2 if most > 0.4 else 1 if most > 0.14 else 0


## It is safe to look at: the torches make no spot of the street brighter and darker again more than three times in any second. One step of their
## light is hardly to be seen; two are a tenth of full brightness and more.
func test_no_spot_flashes_more_than_three_times_a_second() -> void:
	for raid: Array in [["panic", 5], ["panic", 3], ["mutiny", 8]]:
		var view := _view(raid[0], int(raid[1]) - 1)
		view.event.force = RaidBoardEvent.Length.FIRST
		watch_signals(view)
		view.show_frame(raid[1])
		var ends := {}  # spot -> how bright it was where it last began to grow brighter or darker
		var goes := {}  # spot -> 1 brighter, -1 darker
		var turns := {}  # spot -> when it began to do the other thing
		var worst := 0
		var t := 0.0
		while get_signal_emit_count(view, "played_out") == 0 and t < 9.0:
			simulate(view, 1, 1.0 / 30.0)
			t += 1.0 / 30.0
			if view.stage.near() < 0.999:
				continue
			var torches: PackedVector4Array = (view.stage._mats["street"] as ShaderMaterial).get_shader_parameter(&"torches")
			var room := view.stage.room()
			for x in 24:
				for y in 14:
					var spot := Vector2i(x, y)
					var at := view.stage.city_point(room.position + room.size * Vector2(x + 0.5, y + 0.5) / Vector2(24.0, 14.0)) * view.look.metre
					var now := _torchlight(torches, view.look.torch_far * view.look.metre, at)
					var was: int = ends.get_or_add(spot, now)
					var way: int = goes.get(spot, 0)
					if absi(now - was) >= 2 and signi(now - was) != way:
						goes[spot] = signi(now - was)
						ends[spot] = now
						var when: Array = (turns.get(spot, []) as Array).filter(func(s: float) -> bool: return t - s < 1.0)
						when.append(t)
						turns[spot] = when
						worst = maxi(worst, when.size() / 2)
					elif way != 0 and signi(now - was) == way:
						ends[spot] = now
		assert_gt(turns.size(), 0, "%s has torches" % raid[0])
		assert_lte(worst, 3, "%s %d: so many flashes in its worst second" % raid)


func _mutiny(view: RaidBoardView) -> RaidBoardMutiny:
	return view._parts.filter(func(p: RaidBoardPart) -> bool: return p is RaidBoardMutiny)[0]


func test_in_a_mutiny_the_star_turns_last_and_is_alone_in_the_loop() -> void:
	var view := _view("mutiny", 7)
	view.model.frames.resize(9)  # the one after it would keep the camera down
	view.event.force = RaidBoardEvent.Length.FIRST
	watch_signals(view)
	view.show_frame(8)
	var part := _mutiny(view)
	var raised := 0.0
	var shot := false
	var back := false
	var shone := -1.0
	var blinks := 0
	var near_to := INF
	var turned: Array[int] = []  # in turn
	var t := 0.0
	while get_signal_emit_count(view, "played_out") == 0 and t < 9.0:
		simulate(view, 1, 0.02)
		t += 0.02
		if part._star >= 0 and part._t == INF:
			raised += 0.02
		if part._t == INF:
			continue
		for u: Dictionary in view.marks.frame()["units"]:
			var id := int(u["id"])
			if int(u["back"]) > 0 and not turned.has(id) and view.marks.turned_round(u):
				turned.append(id)
		if view.marks._word_wait > 0.0:
			assert_true(turned.all(func(id: int) -> bool: return id == 6 or part._near.has(id)), "before the name only those round the star have turned")
		for id: int in [5, 6]:
			if view.stage.near() >= 0.999:
				assert_lt(_off_road(view, view.stage.figures._states[id]["at"]), 9.0, "%d stays in the street" % id)
		var star: float = view.stage.figures._states[6]["mat"].get_shader_parameter(&"hollow")
		if star != shone:
			shone = star
			blinks += 1
		if view.marks.named() and view.marks._word_wait <= 0.0 and view.stage.near() >= 0.999:
			near_to = minf(near_to, (view.stage.figures._states[5]["at"] as Vector2).distance_to(view.stage.figures._states[6]["at"]))
			assert_gt((view.stage.figures._states[5]["at"] as Vector2).distance_to(view.marks.spots()[5]), 20.0, "it has run at the commander")
			assert_true(part._broke and not part._shield.up(), "its shield has burst before the name is there")
			assert_true(view.stage.figures.blows.struck(6), "and the shot strikes home")
			if part._t > part._fires() + part._home() + part._n(&"REAR_TAKES"):
				assert_gt(part._rearing(), 0.99, "it has shied back")
				back = true
			assert_eq(star, 1.0, "its star is hollow")
			shot = shot or view.stage.gunfire.on()
			var c := RaidBoardMutiny.of(view.marks.frame())
			assert_eq(view.marks._met_by(c).size(), 1, "the loop is round the star and nobody else")
	assert_lt(t, 6.1)
	assert_true(shot, "the name comes while the shots light them")
	assert_true(back, "it goes back under its name")
	assert_eq(blinks, 4, "full, hollow, full, hollow")
	assert_between(near_to, part._n(&"AIM_FROM") - 5.0, part._n(&"AIM_FROM") + 25.0, "it stops before it")
	assert_gt(raised, 0.2, "it points on before they have their orders")
	assert_eq(turned.slice(0, part._near.size() + 1), [5, 6] as Array[int], "the one next to it, then the star itself")
	simulate(view, 100, 0.02)
	for u: Dictionary in view.marks.frame()["units"]:
		if int(u["back"]) > 0:
			assert_true(view.marks.turned_round(u), "in the end all of them")


func test_the_shield_of_a_mutiny_stands_between_them_until_it_bursts() -> void:
	var view := _view("mutiny", 7)
	view.model.frames.resize(9)
	view.event.force = RaidBoardEvent.Length.FIRST
	view.show_frame(8)
	var part := _mutiny(view)
	var held := 0
	var t := 0.0
	while t < 6.0:
		simulate(view, 1, 0.02)
		t += 0.02
		if part._t < INF and part._shield.up() and view.stage.gunfire.on():
			held += 1
			var star := view.stage.figures.chest(6)
			var gun := view.stage.figures.muzzle(5)
			var at := part._shield.struck_at()
			assert_between((at - gun).dot((star - gun).normalized()) / gun.distance_to(star), 0.1, 0.9, "it stands between them")
			assert_false(part._broke)
		if part._t < INF and (part._shield.up() or part._broke and not part._holed):
			assert_eq(view.stage.figures.blows.hole(6), Vector3.INF, "its hull is whole until the shield has burst")
	assert_gt(held, 10)
	assert_eq(view.stage.near(), 0.0)
	assert_false(part._shield.up() or part._shield.burst(), "nothing of it is left on the map")
	assert_eq(view.stage.figures.blows.given(6), Vector2.ZERO)


func test_a_press_ends_a_mutiny_and_all_have_turned() -> void:
	var view := _view("mutiny", 7)
	view.event.force = RaidBoardEvent.Length.FIRST
	view.show_frame(8)
	simulate(view, 80, 0.02)
	view.finish()
	assert_eq(_mutiny(view)._t, INF)
	simulate(view, 40, 0.02)
	assert_false(view.stage.gunfire.on(), "nobody shoots any more")
	assert_eq(_mutiny(view)._spared, 0.0, "and no window stays lit in the dark")
	for u: Dictionary in view.marks.frame()["units"]:
		if int(u["back"]) > 0:
			assert_true(view.marks.turned_round(u))


func test_a_shard_of_the_shield_that_has_landed_lies_still() -> void:
	var shield := RaidBoardShield.new(RaidBoardView.LOOK)
	add_child_autofree(shield)
	shield.hold(Vector3.ZERO, Vector3.RIGHT, 37.7)
	shield.strike(RaidBoardView.LOOK.number(&"SHIELD_HOLDS"))
	assert_true(shield.burst())
	for i in 100:
		shield.advance(0.05)
	var lies := shield._shards.map(func(q: Dictionary) -> Transform3D: return (q["node"] as Node3D).transform)
	for i in 3:
		shield.advance(1.0 / 24.0)
		for k in lies.size():
			assert_eq((shield._shards[k]["node"] as Node3D).transform, lies[k])


func test_in_a_blind_panic_one_shoots_the_other_in_the_back_under_the_name() -> void:
	for how: String in ["first", "later", "press"]:
		var view := _view("panic", 4)
		view.event.force = RaidBoardEvent.Length.LATER if how == "later" else RaidBoardEvent.Length.FIRST
		watch_signals(view)
		view.show_frame(5)
		var part: RaidBoardPanic = view._parts.filter(func(p: RaidBoardPart) -> bool: return p is RaidBoardPanic)[0]
		var struck := INF
		var over := 0.0
		var burned := false
		var named := INF
		var torches := 99
		var shoved := 0.0
		var t := 0.0
		while get_signal_emit_count(view, "played_out") == 0 and t < 9.0:
			simulate(view, 1, 0.02)
			t += 0.02
			if part._t == INF:
				continue
			var q := part.duel(view.marks.frame())
			assert_false(q.is_empty(), "two of them stand together")
			var figures := view.stage.figures
			var victim: Dictionary = figures._states[q["second"]]
			if view.stage.gunfire.on():
				struck = minf(struck, t)
				assert_eq(view.stage.gunfire._shooters.size(), 1, "one of them shoots")
				over = t
				var room := Rect2(Vector2.ZERO, view.size)
				for id: int in [q["first"], q["second"]]:
					assert_true(room.has_point(view.stage.pixel(figures._states[id]["at"])), "%s: both are in the picture" % how)
			if struck < INF:
				shoved = maxf(shoved, ((victim["at"] as Vector2) - (q["at"] as Vector2)).dot(q["way"]))
				if view.stage.near() > 0.9:
					torches = mini(torches, figures.torches.size())
			if view.marks.named() and view.marks._word_wait <= 0.0:
				named = minf(named, t)
				burned = burned or (figures.blows._dents.get(q["second"], []) as Array).any(func(d: Dictionary) -> bool: return d["burns"])
			assert_false(view.stage.stickers.visible, "no sticker lies before them")
			if how == "press" and struck < INF:
				view.finish()
		assert_lt(struck, INF)
		if how != "press":
			assert_between(named - struck, 0.2, 0.4, "%s: the name follows the shot" % how)
			assert_lt(over - struck, 0.35, "%s: one short shot, no stream of fire" % how)
			assert_lt(over, named, "%s: under the name what it did is seen, not it" % how)
			assert_true(burned, "%s: a hole is in its back" % how)
			assert_gt(shoved, view.look.number(&"STRUCK_SHOVES") * 0.8, "%s: it is thrown on, away from who shot" % how)
			assert_eq(torches, 2, "%s: no light but those two" % how)
		simulate(view, 40, 0.05)
		assert_false(view.stage.gunfire.on(), "nobody shoots on the map")
		assert_null(part._lamp, "the dead lamp is away")
		assert_eq(view.stage.lamps.size(), 0, "no light of it stays")
		assert_eq(view.stage.props.unseen, -1, "our sign stands there again")
		assert_false(view.stage.stickers.away, "and the stickers may lie there again")


func test_the_street_lights_up_where_the_crowd_breaks_loose() -> void:
	var view := _view("stampede", 7)
	view.event.force = RaidBoardEvent.Length.FIRST
	watch_signals(view)
	view.show_frame(8)
	var part := _voice(view)
	var burst := INF
	var named := INF
	var t := 0.0
	while get_signal_emit_count(view, "played_out") == 0 and t < 9.0:
		simulate(view, 1, 0.02)
		t += 0.02
		if part._burst:
			burst = minf(burst, t)
			assert_true(view.stage.lamps.has(&"loose"))
		if view.marks.named() and view.marks._word_wait <= 0.0:
			named = minf(named, t)
	assert_between(named - burst, 0.2, 1.0, "they are off, one is down, then the name")
	simulate(view, 80, 0.05)
	assert_eq(view.stage.lamps.size(), 0, "and dark on the map")
	assert_eq(view.stage.figures.glow_at, Vector4.ZERO)


func test_a_squad_listens_and_turns_about_as_one() -> void:
	var view := _view("found", 1)
	view.event.force = RaidBoardEvent.Length.FIRST
	view.show_frame(2)
	var listened := {}
	for i in 130:
		simulate(view, 1, 0.02)
		var voice := _voice(view)
		if voice._t == INF:
			continue
		var times: Array = voice._hears.values()
		assert_lt(float(times.max()) - float(times.min()), 0.15, "together")
		for id: int in voice._hears:
			var st: Dictionary = view.stage.figures._states[id]
			if "LISTENS" in String(st["does"]) or st["kind"] != "TROOPER":
				listened[id] = true
	assert_eq(listened.size(), 3, "all of them have listened first")


## Of those next to the sign it looks at the pair whose backs it sees best, and the sign does not stand where they march off to.
func test_the_squad_shown_is_the_one_seen_from_behind() -> void:
	for at: Array in [["found", 2], ["orders", 8], ["boomerang", 4], ["boomerang", 6]]:
		var view := _view(at[0], 1)
		view.event.force = RaidBoardEvent.Length.FIRST
		view.show_frame(at[1])
		var voice := _voice(view)
		var us := voice._squad()
		assert_gt(us.size(), 0, str(at))
		var turn := voice.behind()
		assert_between(turn, -60.0, 60.0, str(at))
		var plain := voice._shows_back(voice._way_of(us[0]), 0.0)
		assert_gte(voice._shows_back(voice._way_of(us[0]), turn), minf(plain, cos(deg_to_rad(voice._n(&"BEHIND_ASIDE")))) - 0.001, "%s: the turn shows no less of them" % [at])
		var way := voice._way_of(us[0])
		var yaw := deg_to_rad(view.look.yaw_deg + view.look.low_turn + turn)
		assert_gte(way.dot(Vector2(sin(yaw), cos(yaw))) * voice._sign_at(), 0.0, "%s: the sign is not in their way" % [at])
		gut.p("%s: turn %d, backs %.2f (without the turn %.2f), %d shown" % [at, turn, voice._shows_back(way, turn), plain, us.size()])


## The camera of FALSE ORDERS turns as far as it may (BEHIND_MOST) to the side from which more of their backs is seen, on the two next to the sign, and they look at the sign as they listen.
func test_the_camera_turns_to_the_backs_of_a_squad() -> void:
	var view := _view("found", 1)
	view.event.force = RaidBoardEvent.Length.FIRST
	view.show_frame(2)
	var voice := _voice(view)
	assert_eq(voice._squad().size(), 2)
	assert_between(voice.behind(), -voice._n(&"BEHIND_MOST"), voice._n(&"BEHIND_MOST"))
	var u: Dictionary = voice._squad()[0]
	var way := (view.model.corners[int((u["way_back"] as Array)[0])] - view.model.corners[int(u["corner"])]).normalized()
	var plain := deg_to_rad(view.look.yaw_deg + view.look.low_turn)
	var before := way.dot(-Vector2(cos(plain), -sin(plain)))  # how much they would come at the camera without a turn
	var listened := false
	for i in 130:
		simulate(view, 1, 0.02)
		if voice._t < INF and view.stage.near() >= 0.999:
			var eye := view.stage.figures.facing.z  # from the city to the camera
			assert_lt(way.dot(Vector2(eye.x, eye.z).normalized()), minf(before - 0.4, 0.3), "they do not come at us")
			listened = listened or "LISTENS" in String(view.stage.figures._states[int(u["id"])]["does"])
	assert_true(listened)
	simulate(view, 80, 0.05)
	assert_eq(view.stage.stand if view.stage.near() > 0.0 else Vector2.ZERO, Vector2.ZERO)


## A BLACKOUT from close is about one of them from the way down to the end: the box blows before it, the others search before its own torch comes on, and the
## camera has it whole when it does. No lamp of it stays on the map.
func test_a_blackout_is_about_one_whose_torch_shines_at_us() -> void:
	for how: String in ["first", "later", "press"]:
		var view := _view("panic", 2)
		view.event.force = RaidBoardEvent.Length.LATER if how == "later" else RaidBoardEvent.Length.FIRST
		view.show_frame(3)
		var dark: RaidBoardDark = view._parts.filter(func(p: RaidBoardPart) -> bool: return p is RaidBoardDark)[0]
		var who := dark.subject(view.marks.coming(), int(view.what()["corner"]))
		assert_eq(RaidBoardRams.unit_of(view.marks.coming(), who)["kind"], "TROOPER", "one with a face")
		var seen := false
		var t := 0.0
		while view.at_event() and t < 9.0:
			simulate(view, 1, 0.02)
			t += 0.02
			if dark._t == INF:
				continue
			assert_eq(dark._feels, who, "always the same one")
			for id: int in dark._torches:
				assert_lte(float(dark._torches[id]), float(dark._torches[who]), "the others search while it is dazzled")
			if dark._t > float(dark._torches[who]) + 0.5 and view.stage.near() > 0.99:
				seen = true
				var at: Vector2 = view.marks.spots()[who]
				var room := Rect2(Vector2.ZERO, view.size)
				for p in dark.points("gropes"):
					assert_true(room.has_point(view.stage.pixel(p)), "all of it is in the picture")
				assert_gt(view.stage.px(view.look.body_high * view.stage.bulk), view.size.y * 0.3, "and large")
				assert_true(at.is_finite())
				if how == "press":
					view.finish()
		assert_true(seen, how)
		simulate(view, 60, 0.05)
		assert_null(dark._lamps)
		assert_eq(view.stage.figures.glow_at, Vector4.ZERO)
		assert_false(view.stage.lamps.has(&"box"))


## On the map the dark grows from the box to its whole reach; then the signs in it have torches, two of them run into each other and are back in
## their places before it is over. With reduced motion nobody moves.
func test_a_blackout_on_the_map_has_them_grope_and_collide() -> void:
	for still: bool in [false, true]:
		Settings.reduce_motion = still
		var view := _view("panic", 2)
		view.event.off = true
		view.show_frame(3)
		var dark := _dark(view)
		var met := false
		var moved := 0.0
		for i in 60:
			simulate(view, 1, 0.05)
			for u: Dictionary in view.marks.frame()["units"]:
				var told := dark.symbol(u)
				assert_true(told.is_empty() or u["dark"], "nobody outside has a torch")
				moved = maxf(moved, (told.get("by", Vector2.ZERO) as Vector2).length())
			met = met or not dark._pair.is_empty()
		assert_eq(met, not still)
		assert_eq(moved > 8.0, not still, "one walks, unless motion is reduced")
		simulate(view, 40, 0.05)
		var lit := 0
		for u: Dictionary in view.marks.frame()["units"]:
			var told := dark.symbol(u)
			lit += int(told.has("torch"))
			assert_eq(told.get("by", Vector2.ZERO), Vector2.ZERO, "each is back in its place")
		assert_gt(lit, 1, "they keep their torches while it is dark")
	Settings.reduce_motion = false


func test_the_machines_are_lit_by_what_burns() -> void:
	var view := _view("boomerang", 7)
	view.event.force = RaidBoardEvent.Length.FIRST
	view.show_frame(8)
	simulate(view, 80, 0.02)
	view.stage.lamps[&"test"] = Vector4(1.0, 2.0, 30.0, 1.0)
	view.stage.set_light(view.marks.frame())
	simulate(view, 1, 0.02)
	var fires: PackedVector4Array = (view.stage._mats["road"] as ShaderMaterial).get_shader_parameter(&"fire_spots")
	assert_gt(fires[0].w, 0.0, "it burns")
	assert_false(view.stage.figures._states.is_empty())
	for id: int in view.stage.figures._states:
		var on: Variant = (view.stage.figures._states[id]["mat"] as ShaderMaterial).get_shader_parameter(&"fire_spots")
		assert_eq(on, fires, "on the machines as on the street")
