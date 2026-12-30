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


## The board with this package's part, at frame `at` of recorded raid `raid`.
func _view(raid: String, at: int) -> RaidBoardView:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = Vector2(1280, 720)
	view.join(RaidBoardVoice.new())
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
		simulate(view, 100, 0.02)
		assert_eq(_voice(view)._t, INF, "%s: it is over" % how)
		assert_eq(view.stage.props.arrows.written, INF, "%s: every arrow is there" % how)
		ends.append([10, 20, 26].map(func(id: int) -> Color: return view.marks._tint(RaidBoardRams.unit_of(view.marks.frame(), id))))
	for e: Array in ends:
		assert_eq(e, [RaidBoardView.LOOK.orders, RaidBoardView.LOOK.orders, RaidBoardView.LOOK.orders])


func test_whoever_has_not_heard_it_yet_is_red_and_stands() -> void:
	var view := _view("found", 1)
	view.event.force = RaidBoardEvent.Length.FIRST
	view.show_frame(2)
	var violet: Array[int] = []  # how many of the three, tick by tick
	for i in 130:
		simulate(view, 1, 0.02)
		if _voice(view)._t == INF:
			continue
		var n := 0
		for id: int in _voice(view)._hears:
			var u := RaidBoardRams.unit_of(view.marks.frame(), id)
			var heard: bool = _voice(view)._t >= float(_voice(view)._hears[id])
			if view.marks._tint(u) == view.look.orders:
				n += 1
			assert_false(view.stage.figures.knocks.has(id), "nobody spins")
			if not heard:
				assert_lt((view.stage.figures._states[id]["at"] as Vector2).distance_to(view.marks.spots()[id]), 1.0, "it stands until it hears")
		if violet.is_empty() or violet[-1] != n:
			violet.append(n)
	assert_eq(violet, [0, 1, 2, 3] as Array[int])


func test_on_the_map_they_turn_violet_one_by_one_too() -> void:
	var view := _view("found", 1)
	view.event.off = true
	view.show_frame(2)
	var seen := {}
	for i in 60:
		simulate(view, 1, 0.02)
		seen[[10, 20, 26].filter(func(id: int) -> bool: return view.marks._tint(RaidBoardRams.unit_of(view.marks.frame(), id)) == view.look.orders).size()] = true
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
