extends GutTest
## Raid board, package 7 Bike, scout, blast (WIPEOUT, SPILL, BUSY HANDS, BACKFIRE).
## Its cue lists and numbers are in content/config/raid_shots/blast.tres.

const SHOTS := preload("res://content/config/raid_shots/blast.tres")


func test_its_lists_are_whole_and_on_the_board() -> void:
	assert_true(RaidBoardView.LOOK.shot_files.has(SHOTS), "the look knows the file")
	assert_eq(RaidBoardCues.faults(SHOTS.lists), [] as Array[String])
	for key: StringName in SHOTS.lists:
		assert_eq(RaidBoardView.LOOK.list(key), SHOTS.lists[key], "%s stands in no other file" % key)


func test_a_bike_ploughs_into_the_foam_is_stuck_and_falls_on_its_side() -> void:
	var tumble := RaidBoardTumble.new(RaidBoardView.LOOK)
	var axle := RaidBoardTumble.AXLE
	for side: float in [-1.0, 1.0]:
		assert_eq(tumble.place(0.0, side), Transform3D.IDENTITY)
		assert_eq(tumble.ploughed(0.0), 0.0)
		assert_almost_eq(tumble.ploughed(tumble.sticks()), tumble.deep, 0.001, "so far it comes")
		assert_eq(tumble.ploughed(9.0), tumble.ploughed(tumble.sticks()), "and no farther")
		var up := tumble.place(tumble.up(), side)
		assert_gt((up * RaidBoardTumble.MIDDLE).y, RaidBoardTumble.MIDDLE.y, "its tail is up")
		assert_lt((up * axle).distance_to(axle), 0.25, "about the wheel that is stuck")
		var was := tumble.place(0.0, side)
		var most := 0.0
		for i in range(1, 120):
			var now := tumble.place(i * 0.01, side)
			most = maxf(most, (now * RaidBoardTumble.MIDDLE).distance_to(was * RaidBoardTumble.MIDDLE))
			assert_gt((now * axle).y, 0.0, "its wheel is not under the road")
			was = now
		assert_lt(most, 0.12, "it never jumps")
		var end := tumble.place(tumble.rests(), side)
		assert_lt(absf(end.basis.y.y), 0.45, "it lies on its side")
		assert_eq(signf(-end.basis.y.x), side, "the one it was told")
		assert_true(end.is_equal_approx(tumble.place(9.0, side)), "and stays so")


# --- WIPEOUT on the board -------------------------------------------------------------------

const DIR := "res://tools/raid_board_lab/fixtures/"
const TICK := 1.0 / 30.0

static var _city: RaidBoardCity


func before_all() -> void:
	_city = RaidBoardCity.read(DIR + "city.json")


func after_each() -> void:
	Settings.reduce_motion = false


## The board of fixture `raid` at frame `at`, with the part, seen for the first time.
func _view(raid: String, at: int) -> RaidBoardView:
	var view := RaidBoardView.new()
	view.size = Vector2(1280, 720)
	add_child_autofree(view)
	view.join(RaidBoardBlast.new())
	view.join(RaidBoardBusy.new())
	view.join(RaidBoardBackfire.new())
	view.join(RaidBoardSpill.new())
	view.event.force = RaidBoardEvent.Length.FIRST
	view.open(RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city, RaidBoardBook.read(DIR + "book.json")), at)
	return view


func _blast(view: RaidBoardView) -> RaidBoardBlast:
	for p in view._parts:
		if p is RaidBoardBlast:
			return p
	return null


## Runs until `until` says so; the seconds it took, -1 when it never did.
func _run_until(view: RaidBoardView, until: Callable, most: float = 8.0) -> float:
	for i in ceili(most / TICK):
		if until.call():
			return i * TICK
		simulate(view, 1, TICK)
	return -1.0


## Its loop is drawn within the picture, and the name lies on it.
func _assert_named_by_its_loop(view: RaidBoardView) -> void:
	simulate(view, 14, TICK)
	assert_true(view.marks._edges.has("combo0"), "there is a loop")
	var loop: Rect2 = view.marks._loops_of(view.marks._circled())[0]
	assert_true(Rect2(Vector2.ZERO, view.size).encloses(loop))
	assert_true(loop.grow(view.marks._named.size.x * 0.6).intersects(Rect2(view.marks._named.position, view.marks._named.size)), "with its name")


func test_wipeout_has_its_own_lists_and_ends() -> void:
	for raid: Array in [["first", 32], ["wipeout", 7]]:
		for length: RaidBoardEvent.Length in [RaidBoardEvent.Length.FIRST, RaidBoardEvent.Length.LATER]:
			var view := _view(raid[0], raid[1])
			view.event.force = length
			watch_signals(view)
			view.show_frame(int(raid[1]) + 1)
			assert_eq(view.what()["list"], &"WIPEOUT" if length == RaidBoardEvent.Length.FIRST else &"WIPEOUT_LATER")
			var named := _run_until(view, func() -> bool: return view.marks._named != null and view.marks._named.visible)
			var blast := _blast(view)
			assert_gt(blast._t, blast._run["meets"][blast._run["us"][0]] + blast._tumble.sticks(), "named after the bike is stuck")
			assert_gt(named, 0.0)
			_assert_named_by_its_loop(view)
			assert_ne(_run_until(view, func() -> bool: return not view.cues.running()), -1.0, "it plays out")
			assert_signal_emit_count(view, "played_out", 1)
			if raid[0] == "first":
				assert_ne(_run_until(view, func() -> bool: return view._in <= 0.0), -1.0, "the camera goes back")
			else:  # another trap is ready in that foam: the camera stays for it, until something else happens
				view.show_frame(int(raid[1]) + 2)
			simulate(view, 2, TICK)
			assert_true(blast._run.is_empty(), "and leaves nothing behind")
			for z: Dictionary in view.stage.effects._foams.values():
				assert_true((z["node"] as RaidBoardFoam)._ways.is_empty(), "the foam has closed")


## Its loop is round what is left of the bike, not round the street it flew over or somebody who stands there.
func test_the_loop_of_a_wipeout_is_round_what_is_left() -> void:
	var view := _view("first", 32)
	view.event.force = RaidBoardEvent.Length.FIRST
	view.show_frame(33)
	var blast := _blast(view)
	_run_until(view, func() -> bool: return view.marks._named != null and view.marks._named.visible)
	var loop: Rect2 = view.marks._loops_of(view.marks._circled())[0]
	assert_false(loop.has_point(view.stage.pixel(blast._met_at(blast._run, 7))), "not where the foam had it")
	assert_lt(loop.size.x, view.size.x * 0.75)
	for id: int in view.stage.figures._states:
		if id != 7:
			assert_false(loop.has_point(view.stage.pixel(view.stage.figures._states[id]["at"])), "%d is not in it" % id)
	assert_true(view.stage.figures._bodies.has(7), "the name lands on the bike, not on digits")
	assert_true(loop.has_point(view.stage.camera.project((view.stage.figures._bodies[7].get_node("Model") as Node3D).global_transform * RaidBoardTumble.MIDDLE)), "and it lies in the loop")
	assert_eq(view.stage.bits.flying(), 0)
	_run_until(view, func() -> bool: return not view.stage.figures._bodies.has(7))
	assert_gt(view.stage.bits.flying(), 0, "it goes to pieces after that")
	assert_true(view.marks._named.visible, "under its name")


## However few pictures a second there are, it comes apart on the road and not in the air.
func test_the_bike_comes_apart_on_the_road_at_any_speed() -> void:
	for tick: float in [1.0 / 60.0, 1.0 / 30.0, 1.0 / 12.0]:
		var view := _view("first", 32)
		view.event.force = RaidBoardEvent.Length.FIRST
		view.show_frame(33)
		var blast := _blast(view)
		var low := INF
		for k in int(5.0 / tick):
			if view.stage.figures._bodies.has(7) and not blast._run.is_empty():
				var model: Node3D = view.stage.figures._bodies[7].get_node("Model")
				low = (model.global_transform * RaidBoardTumble.MIDDLE).y / (view.look.metre * blast._high())
			elif low < INF:
				break
			simulate(view, 1, tick)
		assert_almost_eq(low, view.look.number(&"WIPE_LIES_HIGH"), 0.1, "%.3f s a picture" % tick)


## There is time to read the name before the camera leaves: a first time and a later one.
func test_every_name_can_be_read() -> void:
	var view := _view("first", 32)
	for word: String in ["WIPEOUT", "SPILL", "BUSY HANDS", "BACKFIRE"]:
		for later: bool in [false, true]:
			var at := {}
			for q: Dictionary in view.look.list(StringName(word + ("_LATER" if later else ""))):
				at[q["do"]] = float(q.get("after", 0.0))
			assert_gte(at["leave"] - at["name"], 0.99 if later else 1.4, word)


func test_the_bike_is_whole_until_it_lies_and_goes_then() -> void:
	var view := _view("first", 32)
	view.show_frame(33)
	var blast := _blast(view)
	assert_ne(_run_until(view, func() -> bool: return not blast._run.is_empty() and blast._t >= blast._run["meets"][7]), -1.0)
	var bodies := view.stage.figures._bodies
	assert_true(bodies.has(7), "the foam has it, and it is there")
	_run_until(view, func() -> bool: return blast._t > blast._run["meets"][7] + blast._tumble.sticks())
	assert_true(bodies.has(7))
	for z: Dictionary in view.stage.effects._foams.values():
		var ways: Dictionary = (z["node"] as RaidBoardFoam)._ways
		assert_eq(ways.size(), 1, "one way through the foam, behind it")
		var way: Array = ways.values()[0]
		var axle := (bodies[7].get_node("Model") as Node3D).global_transform * RaidBoardTumble.AXLE / view.look.metre
		assert_gt((way[0] as Vector2).distance_to(Vector2(axle.x, axle.z)), (way[0] as Vector2).distance_to(way[1]), "it ends before the front wheel: that is in the foam")
	_run_until(view, func() -> bool: return blast._t > blast._run["meets"][7] + blast._rests() + TICK * 2.0)
	assert_true(bodies.has(7), "it lies there, broken but whole")
	assert_eq(view.stage.bits.flying(), 0)
	var at := (bodies[7].get_node("Model") as Node3D).global_position
	simulate(view, 6, TICK)
	assert_almost_eq((bodies[7].get_node("Model") as Node3D).global_position.distance_to(at), 0.0, 0.01, "and still")
	_run_until(view, func() -> bool: return blast._t > blast._run["meets"][7] + blast._rests() + view.look.number(&"WIPE_LIES") + TICK * 2.0)
	assert_false(bodies.has(7), "then it comes apart")
	assert_gt(view.stage.bits.flying(), 0)


func test_two_bikes_go_one_after_the_other() -> void:
	var view := _view("wipeout", 7)
	view.show_frame(8)
	var blast := _blast(view)
	_run_until(view, func() -> bool: return not blast._run.is_empty())
	var us: Array = blast._run["us"]
	assert_eq(us.size(), 2)
	assert_almost_eq(float(blast._run["meets"][us[1]]) - float(blast._run["meets"][us[0]]), view.look.number(&"WIPE_NEXT"), 0.001)
	var line := view.model.path([32, 33])
	for id: int in us:
		var end := blast._end_of(blast._run, id)
		assert_lt(end.distance_to(Geometry2D.get_closest_point_to_segment(end, line[0], line[1])), view.look.road_half, "it comes down on the road")


func test_a_press_and_less_motion_end_as_it_ends() -> void:
	var ends: Array[Dictionary] = []
	for way: String in ["played", "pressed", "still", "jumped"]:
		Settings.reduce_motion = way == "still"
		var view := _view("first", 32)
		view.show_frame(33, way == "jumped")
		if way == "pressed":
			simulate(view, 38, TICK)  # it is in the air
			view.finish()
			simulate(view, 1, TICK)
			assert_eq(view.stage.figures._breaking.size(), 0)
			assert_true(_blast(view)._over)
		_run_until(view, func() -> bool: return not view.cues.running() and view._in <= 0.0)
		simulate(view, 60, TICK)
		assert_false(view.stage.figures._bodies.has(7), way)
		assert_eq(view.marks._doomed.size(), 0, way)
		ends.append(view.marks.spots().duplicate())
		Settings.reduce_motion = false
	for i in range(1, ends.size()):
		assert_eq(ends[i], ends[0], "the same board in the end")


func test_an_open_panel_loses_nothing_of_it() -> void:
	var view := _view("first", 32)
	view.show_frame(33)
	var blast := _blast(view)
	_run_until(view, func() -> bool: return not blast._run.is_empty() and blast._t >= blast._run["meets"][7] + 0.2)
	var was := blast._t
	view.hold(true)
	for i in 20:
		if view.can_process():
			simulate(view, 1, TICK)
	assert_eq(blast._t, was)
	view.hold(false)
	assert_ne(_run_until(view, func() -> bool: return not view.cues.running()), -1.0)


# --- BUSY HANDS -----------------------------------------------------------------------------

func _busy(view: RaidBoardView) -> RaidBoardBusy:
	for p in view._parts:
		if p is RaidBoardBusy:
			return p
	return null


## A hit throws light on the street and on whoever stands there, for a moment; with less motion or fewer effects it does not.
## The one who did it is whole in the picture, his gun down on the trap, until the scout goes to pieces; then he goes where he is by the rules.
func test_who_set_off_the_trap_stays_at_it_while_the_name_is_read() -> void:
	var view := _view("busy", 4)
	view.event.force = RaidBoardEvent.Length.FIRST
	var part: RaidBoardBusy = _part(view, RaidBoardBusy)
	view.show_frame(5)
	assert_ne(_run_until(view, func() -> bool: return view.marks._named != null and view.marks._named.visible), -1.0)
	var by: int = part._run["by"]
	assert_ne(by, -1)
	var body: Node3D = view.stage.figures._bodies[by]
	var at := Vector2(body.position.x, body.position.z) / view.look.metre
	var trap: Vector2 = (part._run["way"][part._run["us"][0]] as PackedVector2Array)[0]
	assert_lt(at.distance_to(trap), part._high() * RaidBoardBusy.BY_IT, "within reach of the trap")
	var feet := view.stage.pixel(at)
	var body_px := view.stage.px(part._high())
	assert_true(Rect2(Vector2.ZERO, view.size).encloses(Rect2(feet - Vector2(body_px * 0.4, body_px), Vector2(body_px * 0.8, body_px))), "head to feet")
	_run_until(view, func() -> bool: return part._t > float(part._run["hits"][part._run["us"][0]]) + view.look.number(&"BUSY_STIFF") + RaidBoardBusy.GOES_ON + 0.1)
	assert_true(view.stage.figures._bodies.has(by), "nothing happened to him")


## Nobody stands before the bike as it lies.
func test_the_foam_makes_room_for_a_wipeout() -> void:
	var view := _view("wipeout", 7)
	view.event.force = RaidBoardEvent.Length.FIRST
	var part: RaidBoardBlast = _part(view, RaidBoardBlast)
	view.show_frame(8)
	assert_ne(_run_until(view, func() -> bool: return view.marks._named != null and view.marks._named.visible), -1.0)
	var end := part._end_of(part._run, part._run["us"][0])
	for id: int in view.stage.figures._bodies:
		if not (part._run["us"] as Array).has(id):
			var body: Node3D = view.stage.figures._bodies[id]
			assert_gt((Vector2(body.position.x, body.position.z) / view.look.metre).distance_to(end), view.look.number(&"WIPE_ROOM") * part._high() - 1.0)


func test_a_hit_is_a_light() -> void:
	var view := _view("first", 32)
	view.stage.strike(Vector2(10, 20), 50.0, Palette.NO_TINT, 0.4)
	assert_eq((view.stage._mats["road"] as ShaderMaterial).get_shader_parameter(&"strike"), view.stage.figures.strike)
	assert_eq(view.stage.figures.strike.w, 1.0)
	view.stage._process(0.2)
	assert_almost_eq(view.stage.figures.strike.w, 0.5, 0.01)
	view.stage._process(0.3)
	assert_eq(view.stage.figures.strike.w, 0.0)
	Settings.reduce_motion = true
	view.stage.strike(Vector2(10, 20), 50.0, Palette.NO_TINT, 0.4)
	assert_eq(view.stage.figures.strike.w, 0.0)


func test_busy_hands_goes_from_the_other_trap_to_this_one() -> void:
	for length: RaidBoardEvent.Length in [RaidBoardEvent.Length.FIRST, RaidBoardEvent.Length.LATER]:
		var view := _view("busy", 4)
		view.event.force = length
		watch_signals(view)
		var busy := _busy(view)
		view.show_frame(5)
		assert_eq(view.what()["list"], &"BUSY HANDS" if length == RaidBoardEvent.Length.FIRST else &"BUSY HANDS_LATER")
		assert_ne(_run_until(view, func() -> bool: return busy._t > 0.0), -1.0)
		var way: PackedVector2Array = busy._run["way"][0]
		assert_eq(way[0], view.model.corners[139], "from the one that went off")
		assert_eq(way[way.size() - 1], view.model.corners[138], "to the one it cuts")
		assert_true(view.stage.stickers.own.has(138), "still bitten")
		_run_until(view, func() -> bool: return busy.arcs._threads.has("spark 0"))
		assert_true(view.stage.figures._bodies.has(0), "it works on while the spark comes")
		assert_false(busy.arcs._threads.has("main 0"), "nothing is in it before the current is in the box")
		assert_true(busy.work.cutter.visible, "its cutter in the box")
		_run_until(view, func() -> bool: return busy.arcs._threads.has("main 0"))
		assert_true(view.stage.figures._bodies.has(0), "and is there as it is hit")
		_run_until(view, func() -> bool: return view.marks._named != null and view.marks._named.visible)
		assert_true(view.stage.figures._bodies.has(0), "the name lands on it as it stands in the arc")
		assert_true(busy.arcs._threads.has("main 0"))
		assert_true(busy.work.box.visible, "the box it works at stands there")
		assert_true(busy.cables.has("cable 0"), "and hangs on the other trap")
		assert_eq(view.stage.stickers.own[138]["key"], "hidden" + RaidBoardBusy.SMALL, "no sticker in the loop")
		_assert_named_by_its_loop(view)
		var loop: Rect2 = view.marks._loops_of(view.marks._circled())[0]
		assert_true(loop.has_point(view.stage.pixel(view.model.corners[138])), "the loop holds the one we keep")
		assert_false(loop.has_point(view.stage.pixel(view.model.corners[139])))
		_run_until(view, func() -> bool: return not view.stage.figures._bodies.has(0))
		assert_gt(view.stage.bits.flying(), 0, "then it goes to pieces")
		assert_true(view.marks._named.visible, "under its name")
		assert_ne(_run_until(view, func() -> bool: return not view.cues.running()), -1.0)
		assert_signal_emit_count(view, "played_out", 1)
		_run_until(view, func() -> bool: return busy._run.is_empty())
		assert_false(String((view.stage.stickers.own.get(138, {}) as Dictionary).get("key", "")).begins_with("hidden"), "and the trap is seen again")


## However short the look is: the camera stays until the victim has gone to pieces.
func test_the_camera_never_leaves_before_the_end_of_the_picture() -> void:
	var breaks := {"WIPEOUT": SHOTS.numbers[&"WIPE_LIES"], "BACKFIRE": SHOTS.numbers[&"FLIP_LIES"], "BUSY HANDS": SHOTS.numbers[&"BUSY_STIFF"] - SHOTS.numbers[&"BUSY_JOLTS"]}
	for word: String in breaks:
		for key: StringName in [StringName(word), StringName(word + "_LATER")]:
			for q: Dictionary in SHOTS.lists[key]:
				if q["do"] == "leave" and q["on"] == "settled":
					assert_gt(float(q["after"]), float(breaks[word]) + 0.15, key)


func test_nobody_steps_on_the_trap_we_keep() -> void:
	var view := _view("busy", 4)
	view.show_frame(5)
	var busy := _busy(view)
	_run_until(view, func() -> bool: return busy._t > 0.0)
	var at := view.model.corners[138]
	var least := INF
	while view.cues.running():
		simulate(view, 1, TICK)
		for id: int in view.stage.figures._bodies:
			if id != 0 and not busy._run.is_empty():
				least = minf(least, view.stage.figures._states[id]["at"].distance_to(at))
	assert_gt(least, view.look.body_high * view.look.low_bulk * view.look.number(&"BUSY_ROOM") * 0.49)


## What its name says is in its body: it is thrown back from the box, twice, and its cutter stays in it. From the second on, with its name,
## the current stays at its peak until it goes to pieces.
func test_busy_hands_jerks_against_the_arm_that_is_stuck() -> void:
	var view := _view("busy", 4)
	view.show_frame(5)
	var busy := _busy(view)
	var hit := func() -> float: return busy._t - float(busy._run["hits"][0]) if busy._t >= 0.0 else -INF
	assert_ne(_run_until(view, func() -> bool: return hit.call() > -0.08), -1.0)
	assert_false(busy.arcs._threads.has("main 0") or busy.arcs._threads.has("spark 0"), "a breath of dark before it")
	var chest := view.stage.figures.chest(0)
	var tool := busy.work.cutter.global_position
	for i in RaidBoardBusy.HELD + 1:
		_run_until(view, func() -> bool: return hit.call() > i * view.look.number(&"BUSY_JERK") + 0.1)
		assert_true(busy.arcs._threads.has("main 0"), "jerk %d" % i)
		assert_gt(view.stage.figures.chest(0).distance_to(chest), 0.12 * busy._high() * view.look.metre, "jerk %d throws it" % i)
		assert_almost_eq(busy.work.cutter.global_position.distance_to(tool), 0.0, 0.01, "the cutter stays")
	while hit.call() < view.look.number(&"BUSY_STIFF") - TICK * 2.0:
		assert_true(busy.arcs._threads.has("main 0") and busy.work.flash.visible, "the current stays as long as the name")
		assert_gt(view.stage.figures.chest(0).distance_to(chest), 0.12 * busy._high() * view.look.metre, "and has it where it threw it")
		simulate(view, 1, TICK)
	_run_until(view, func() -> bool: return hit.call() > view.look.number(&"BUSY_STIFF") + 0.05)
	assert_false(busy.arcs._threads.has("main 0"))
	assert_eq(view.stage.figures.glow_at, Vector4.ZERO, "its light is out")


func test_busy_hands_ends_the_same_pressed_or_still() -> void:
	for way: String in ["pressed", "still", "jumped"]:
		Settings.reduce_motion = way == "still"
		var view := _view("busy", 4)
		view.show_frame(5, way == "jumped")
		if way == "pressed":
			simulate(view, 30, TICK)
			view.finish()
			simulate(view, 1, TICK)
			assert_eq(_busy(view).trails._ribbons.size(), 0)
			assert_eq(_busy(view).arcs._threads._ribbons.size(), 0)
			assert_eq(view.stage.figures.glow_at, Vector4.ZERO)
		simulate(view, 30, TICK)
		assert_false(view.stage.figures._bodies.has(0), way)
		assert_false(view.stage.stickers.own.has(138), way)
		assert_true((view.marks.frame()["traps"] as Array).any(func(t: Dictionary) -> bool: return int(t["corner"]) == 138), way)
		Settings.reduce_motion = false


# --- BACKFIRE -------------------------------------------------------------------------------

func _part(view: RaidBoardView, of: Script) -> RaidBoardPart:
	for p in view._parts:
		if p.get_script() == of:
			return p
	return null


func test_a_truck_goes_over_its_tail_and_lands_on_its_roof_behind() -> void:
	var flip := RaidBoardBackflip.new(RaidBoardView.LOOK)
	assert_eq(flip.place(0.0), Transform3D.IDENTITY)
	assert_eq(flip.place(flip.still), Transform3D.IDENTITY, "it hangs in the blast first")
	var early := flip.place(flip.still + flip.takes * 0.25)
	assert_gt((early.basis * Vector3.BACK).y, 0.2, "its nose goes up")
	var down := flip.place(flip.lands())
	assert_almost_eq((down.basis * Vector3.UP).y, -cos(RaidBoardBackflip.LEANS), 0.01, "on its roof, leaning so that its sign is seen")
	assert_lt((down * RaidBoardBackflip.MIDDLE).z, -2.0, "well behind where it stood")
	var least := INF
	for k in 21:
		least = minf(least, (flip.place(flip.still + flip.takes * k / 20.0) * RaidBoardBackflip.MIDDLE).y)
	assert_gt(least, 0.3, "never under the road")


func test_backfire_throws_them_off_a_roadblock_that_stands() -> void:
	for length: RaidBoardEvent.Length in [RaidBoardEvent.Length.FIRST, RaidBoardEvent.Length.LATER]:
		var view := _view("backfire", 7)
		view.event.force = length
		watch_signals(view)
		var part: RaidBoardBackfire = _part(view, RaidBoardBackfire)
		view.show_frame(8)
		assert_eq(view.what()["list"], &"BACKFIRE" if length == RaidBoardEvent.Length.FIRST else &"BACKFIRE_LATER")
		assert_ne(_run_until(view, func() -> bool: return part._t > 0.0), -1.0)
		var wall: Vector2 = view.model.middle(90)[0]
		var stood: Vector2 = part._run["from"][2]
		assert_true(view.stage.figures._bodies.has(2) and view.stage.figures._bodies.has(3), "they are there until it lands")
		_run_until(view, func() -> bool: return part._t > part._blast() + part._flip.takes * 0.6)
		assert_true(view.stage.figures._bodies.has(2), "it flies")
		assert_true(part.flames.burns())
		assert_false(view.stage.bared.is_empty(), "no lamp post before it")
		_run_until(view, func() -> bool: return part._t > part._rests() + 0.1)
		assert_true(view.stage.figures._bodies.has(2) and view.stage.figures._bodies.has(3), "it lies there and burns")
		var roof: Vector3 = (view.stage.figures._bodies[2].get_node("Model") as Node3D).global_transform.basis.y
		assert_gt(Vector2(roof.x, roof.z).dot(part._eye()), 0.0, "its roof with the square looks to the camera")
		assert_gt((part._run["ends"] as Vector2).distance_to(wall), stood.distance_to(wall) + 20.0, "away from the roadblock")
		assert_true(view.stage.props.walls.standing.has(90), "which stands")
		_run_until(view, func() -> bool: return view.marks._named != null and view.marks._named.visible)
		_assert_named_by_its_loop(view)
		assert_true((view.marks._loops_of(view.marks._circled())[0] as Rect2).has_point(view.stage.pixel(part._run["ends"])), "the loop holds it")
		assert_true(view.stage.figures._bodies.has(2), "the name lands on it")
		_run_until(view, func() -> bool: return part._t > part._rests() + view.look.number(&"FLIP_LIES") + 0.1)
		assert_false(view.stage.figures._bodies.has(2) or view.stage.figures._bodies.has(3), "then both go to pieces")
		assert_true(view.marks._named.visible, "under the name")
		assert_ne(_run_until(view, func() -> bool: return not view.cues.running()), -1.0)
		assert_signal_emit_count(view, "played_out", 1)


## The picture before the name: roadblock, truck and car in one line across the picture, large, and the car's fire goes from one to the other.
func test_before_its_name_a_backfire_shoots_from_the_car_under_the_truck() -> void:
	for length: RaidBoardEvent.Length in [RaidBoardEvent.Length.FIRST, RaidBoardEvent.Length.LATER]:
		var view := _view("backfire", 7)
		view.event.force = length
		var part: RaidBoardBackfire = _part(view, RaidBoardBackfire)
		view.show_frame(8)
		assert_ne(_run_until(view, func() -> bool: return part._t > part._blast() - 0.1), -1.0)
		assert_gt(view.marks._word_wait, 0.0, "no name yet")
		assert_true(part.jet.has("0"), "it shoots")
		assert_gt(view.stage.figures.glow_at.w, 0.0, "and lights the truck")
		var room := Rect2(Vector2.ZERO, view.size)
		var wall := view.stage.pixel(part._run["wall"])
		var truck := view.stage.pixel(view.stage.figures._states[2]["at"])
		var car := view.stage.pixel(part._run["car"])
		for p: Vector2 in [wall, truck, car, view.stage.pixel(part._run["ends"])]:
			assert_true(room.has_point(p), "all of it is in the picture")
		assert_lt(absf(angle_difference((truck - wall).angle(), (car - truck).angle())), 0.2, "in one line")
		assert_lt(absf(sin((car - wall).angle())), 0.5, "across the picture")
		assert_gt(absf(car.x - wall.x), view.size.x * 0.3, "large")
		var tail := (view.stage.figures._bodies[2].get_node("Model") as Node3D).global_transform.basis.z
		assert_lt(tail.y, 0.0, "its tail goes up")
		_run_until(view, func() -> bool: return part._t > part._blast() + 0.03)
		assert_lt((view.stage.figures._bodies[2].get_node("Model") as Node3D).global_transform.basis.z.y, 0.0, "it flies from there, it does not drop first")
		_run_until(view, func() -> bool: return part._t > part._rests())
		assert_false(part.jet.has("0"), "it is over with the blast")
		_run_until(view, func() -> bool: return view.marks._named != null and view.marks._named.visible)
		var loop: Rect2 = view.marks._loops_of(view.marks._circled())[0]
		assert_true(loop.has_point(view.stage.pixel(part._run["car"])), "the loop holds the car too")
		assert_true(room.encloses(loop))
		assert_true(view.stage.figures._bodies.has(2), "digits come after the name")
		assert_false(loop.has_point(view.stage.pixel(view.stage.figures._states[3]["at"])), "the second one is not in the way")


# --- SPILL ----------------------------------------------------------------------------------

## Wheels to the camera and saddle away it would look as if it stood: it always falls the other way.
func test_a_fallen_bike_has_its_saddle_to_the_camera() -> void:
	var lay := RaidBoardLaydown.new(RaidBoardView.LOOK)
	for k in 8:
		var way := Vector2.RIGHT.rotated(k * PI * 0.25 + 0.1)
		var right := RaidBoardSpill._right(way)
		var eye := Vector2(-right.y, right.x)  # the camera stands beside the road, whichever way it goes
		assert_lt(right.dot(way), -0.9, "it goes to the left")
		var how := RaidBoardLaydown.fallen(way, eye)
		var saddle := lay.place(lay.stops(), 0.0, how).basis * Vector3.UP
		assert_gt((Vector2(way.y, -way.x) * saddle.x + way * saddle.z).dot(eye), 0.3, "%d" % k)


func test_a_bike_goes_down_on_its_side_and_never_leaves_the_road() -> void:
	var lay := RaidBoardLaydown.new(RaidBoardView.LOOK)
	assert_eq(lay.place(-1.0), Transform3D.IDENTITY)
	assert_gt((lay.place(lay.brakes * 0.9).basis * Vector3.UP).y, 0.9, "it brakes on its wheels")
	assert_lt((lay.place(lay.stops()).basis * Vector3.UP).y, 0.3, "then it lies")
	var was := INF
	for k in 41:
		var t := lay.stops() * k / 40.0
		assert_lt((lay.place(t) * RaidBoardLaydown.MIDDLE).y, RaidBoardLaydown.MIDDLE.y + 0.01)
		assert_lte(lay.left(t), was, "it only gets slower")
		was = lay.left(t)
	assert_almost_eq(lay.left(-0.01) - lay.left(0.01), lay.speed() * 0.02, 0.05, "without a jerk")
	assert_eq(lay.at(lay.stops(), Vector2(3, 4), Vector2.RIGHT), Vector2(3, 4))
	assert_almost_eq(lay.left(lay.strikes()), lay.goes, 0.01, "it has a little way to go when its wheel strikes")
	assert_gt((lay.place(lay.gives()).basis * Vector3.UP).y, 0.6, "it hangs there")
	assert_gt((lay.place(lay.stops(), 1.0).basis * Vector3.UP).y, 0.99, "it can get up again")


func test_spill_goes_from_the_roadblock_to_the_bike() -> void:
	for length: RaidBoardEvent.Length in [RaidBoardEvent.Length.FIRST, RaidBoardEvent.Length.LATER]:
		var view := _view("spill", 7)
		view.event.force = length
		watch_signals(view)
		var part: RaidBoardSpill = _part(view, RaidBoardSpill)
		view.show_frame(8)
		assert_eq(view.what()["list"], &"SPILL" if length == RaidBoardEvent.Length.FIRST else &"SPILL_LATER")
		assert_true(view.stage.props.walls.standing.has(36), "the roadblock is there at once")
		if length == RaidBoardEvent.Length.FIRST:
			_run_until(view, func() -> bool: return part._t > 0.74)
			assert_true(Rect2(Vector2.ZERO, view.size).has_point(view.stage.pixel(view.model.middle(36)[0])), "it is seen first")
		_run_until(view, func() -> bool: return part._t > part._aim)
		var bike: Dictionary = RaidBoardRams.unit_of(view.marks.frame(), 25)
		assert_true(Rect2(Vector2.ZERO, view.size).has_point(view.stage.pixel(view.stage.figures._states[25]["at"])), "the bike is in the picture as it brakes")
		assert_eq(int(view.marks.held(bike)["hold"]), 0, "no beads while it moves")
		_run_until(view, func() -> bool: return part._since() > 0.05)
		assert_eq(int(view.marks.held(bike)["hold"]), 3, "they come as it lies")
		assert_true(part.skids.has("25"))
		_run_until(view, func() -> bool: return view.marks._named != null and view.marks._named.visible)
		_assert_named_by_its_loop(view)
		if length == RaidBoardEvent.Length.FIRST:  # its stall breaks: the beads lie inside the loop, clear of its line
			var loop: Rect2 = view.marks._loops_of(view.marks._circled())[0]
			var beads: Vector2 = view.stage.pixel(view.marks.spots()[25]) + Vector2.DOWN * view.stage.px(view.stage.figures.below(25))
			assert_lt(beads.y, loop.end.y - RaidBoardBeads.BEAD.y * view.marks.k())
		assert_ne(_run_until(view, func() -> bool: return not view.cues.running()), -1.0)
		assert_signal_emit_count(view, "played_out", 1)
		assert_true(view.stage.figures._bodies.has(25), "it is still there")


## The stall it strikes stands in for the one that is there, bends, breaks and comes down, and all is as it was when the camera leaves.
func test_the_stall_breaks_and_its_cloth_comes_down() -> void:
	var view := _view("spill", 7)
	view.event.force = RaidBoardEvent.Length.FIRST
	var part: RaidBoardSpill = _part(view, RaidBoardSpill)
	view.show_frame(8)
	_run_until(view, func() -> bool: return part._broken != null)
	var whole: MeshInstance3D = view.stage.props.walls.standing[36]
	assert_null(whole.mesh, "one stall at a time")
	var cloth := part._broken._cloth.mesh
	_run_until(view, func() -> bool: return part._t - part._aim > part._lay.strikes() + 0.1)
	assert_eq(part._broken._cloth.mesh, cloth, "the post bends first")
	assert_gt(part._broken._low.rotation.x, 0.02)
	_run_until(view, func() -> bool: return part._since() > 0.3)
	assert_eq(part._broken._cloth.mesh, RaidBoardBrokenStall._cloths[-1])
	assert_false(part._broken._high.visible)
	assert_ne(_run_until(view, func() -> bool: return part._broken == null), -1.0, "it is away when the camera has left")
	assert_not_null(whole.mesh)


func test_the_cloth_lies_on_the_bike_and_hangs_on_the_other_side() -> void:
	var post := RaidBoardBrokenStall.post()
	assert_lt(RaidBoardBrokenStall.cloth_high(post.x, post.z, 1.0), RaidBoardBrokenStall.STANDS.y * 0.6)
	assert_lt(RaidBoardBrokenStall.cloth_high(post.x, -post.z, 1.0), 0.2, "the next post sticks through it")
	assert_gt(RaidBoardBrokenStall.cloth_high(-post.x, post.z, 1.0), RaidBoardBrokenStall.STANDS.y * 0.8)


func test_the_bike_lies_as_long_as_it_is_held() -> void:
	var view := _view("spill", 7)
	view.show_frame(8, true)
	var part: RaidBoardSpill = _part(view, RaidBoardSpill)
	assert_true(part._lies.has(25))
	var free: Dictionary = view.model.frames[8].duplicate(true)
	free["combos"] = []
	for u: Dictionary in free["units"]:
		u["hold"] = 0
	part.shown(view.model.frames[8], free, false)
	assert_almost_eq(float(part._lies[25]), 0.0, 0.001, "now it gets up")
	part.advance(view.look.number(&"SPILL_RISES") + 0.01)
	assert_false(part._lies.has(25))


func test_backfire_and_spill_end_the_same_pressed_or_still() -> void:
	for raid: Array in [["backfire", 7], ["spill", 7]]:
		for way: String in ["pressed", "still", "jumped"]:
			Settings.reduce_motion = way == "still"
			var view := _view(raid[0], raid[1])
			view.show_frame(int(raid[1]) + 1, way == "jumped")
			if way == "pressed":
				simulate(view, 40, TICK)
				view.finish()
			simulate(view, 30, TICK)
			var said := "%s %s" % [raid[0], way]
			if raid[0] == "backfire":
				assert_false(view.stage.figures._bodies.has(2), said)
			assert_true(view.stage.props.walls.standing.has(90 if raid[0] == "backfire" else 36), said)
			if raid[0] == "spill":
				assert_true((_part(view, RaidBoardSpill) as RaidBoardSpill)._lies.has(25), said)
				assert_eq(int(view.marks.held(RaidBoardRams.unit_of(view.marks.frame(), 25))["hold"]), 3, said)
			else:
				assert_false((_part(view, RaidBoardBackfire) as RaidBoardBackfire).flames.burns(), said)
			Settings.reduce_motion = false


func test_the_crates_of_a_broken_stall_hang_in_the_air_under_the_name_and_come_down_after_it() -> void:
	var stall := RaidBoardBrokenStall.new(RaidBoardView.LOOK)
	add_child_autofree(stall)
	assert_eq(stall._crates.size(), RaidBoardBrokenStall.CRATES)
	var stood := stall._crates.map(func(c: Node3D) -> Vector3: return c.position)
	for i in 10:
		stall.fly(0.04, true)
	for i in stood.size():
		assert_gt(stall._crates[i].position.y, (stood[i] as Vector3).y, "crate %d flies" % i)
	var hangs := stall._crates[0].position
	stall.fly(0.5, true)
	assert_between(stall._crates[0].position.distance_to(hangs), 0.01, 0.25, "it goes on slowly")
	assert_true(stall._streaks.any(func(q: MeshInstance3D) -> bool: return q.visible), "streaks say where they come from")
	assert_true(stall._shades[0].visible, "its shadow is on the road")
	stall.fly(4.0, false)
	for c in stall._crates:
		assert_almost_eq(c.position.y, RaidBoardBrokenStall.WARE * 0.3, 0.001, "they lie on the road")
	assert_false(stall._streaks.any(func(q: MeshInstance3D) -> bool: return q.visible))
	stall.show_at(1.0, 1.0)
	var post := RaidBoardBrokenStall.post()
	for k: int in RaidBoardBrokenStall.STRIPES:
		assert_gt(RaidBoardBrokenStall._torn(k, post.x, 1.0), post.z + 0.3, "no cloth lies on the machine")
		assert_eq(RaidBoardBrokenStall._torn(k, -post.x, 1.0), -INF, "on the other side it is whole")


func test_a_dent_goes_with_the_part_it_is_in() -> void:
	var model := Node3D.new()
	add_child_autofree(model)
	var chest := MeshInstance3D.new()
	chest.name = "chest"
	chest.mesh = BoxMesh.new()
	model.add_child(chest)
	var blows := RaidBoardBlows.new(RaidBoardView.LOOK)
	blows.strike(3, model, Vector3(0.6, 0.6, 0.6), Vector3.LEFT, 1.0, false, Vector3.ZERO, true)
	var mat := ShaderMaterial.new()
	mat.next_pass = ShaderMaterial.new()
	blows.paint(3, model, mat)
	var at := func() -> Vector3:
		var q: Vector4 = (mat.get_shader_parameter(&"dents") as PackedVector4Array)[0]
		return Vector3(q.x, q.y, q.z)
	assert_almost_eq(at.call(), Vector3.ONE * 0.5, Vector3.ONE * 0.001, "on its hull")
	chest.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.UP)
	blows.paint(3, model, mat)
	assert_almost_eq(at.call(), chest.transform * (Vector3.ONE * 0.5), Vector3.ONE * 0.001, "it bends with it")


## A shot tears a plate open: plates and cables hang out of the hole, go with it, and are gone when the camera leaves.
func test_what_a_shot_tears_open_hangs_from_the_hole() -> void:
	var model := Node3D.new()
	add_child_autofree(model)
	var chest := MeshInstance3D.new()
	chest.name = "chest"
	chest.mesh = BoxMesh.new()
	model.add_child(chest)
	var blows := RaidBoardBlows.new(RaidBoardView.LOOK)
	blows.debris = RaidBoardDebris.new(RaidBoardView.LOOK)
	add_child_autofree(blows.debris)
	blows.strike(3, model, Vector3(0.0, 0.0, 0.7), Vector3.FORWARD, 1.0, false)
	assert_eq(blows.hole(3), Vector3.INF, "a blow leaves a dent only")
	blows.strike(3, model, Vector3(0.6, 0.6, 0.6), Vector3.LEFT, 1.0, false, Vector3.ZERO, true)
	assert_almost_eq(blows.hole(3), Vector3.ONE * 0.5, Vector3.ONE * 0.001)
	var torn: RaidBoardTorn = blows._dents[3][-1]["torn"]
	var mat := ShaderMaterial.new()
	mat.next_pass = ShaderMaterial.new()
	chest.position = Vector3.UP
	blows.paint(3, model, mat)
	assert_lt(torn.global_position.distance_to(blows.hole(3)), blows._high() * 0.06, "it goes with the hull")
	assert_gt(torn.global_basis.z.normalized().dot(Vector3.ONE.normalized()), 0.5, "out of it")
	blows.clear()
	assert_true(torn.is_queued_for_deletion())


func test_what_is_left_of_a_shot_goes_by_itself() -> void:
	var left := RaidBoardAfterShot.new(RaidBoardView.LOOK)
	add_child_autofree(left)
	assert_false(left.on())
	left.begin(Vector3.ZERO, 2.0, Basis.IDENTITY, Vector3.RIGHT * 9.0)
	assert_true(left.on() and left.visible)
	assert_almost_eq(left._smoke.mesh.get_aabb().size.x, 9.0, 0.3, "the smoke hangs on its way")
	left.advance(RaidBoardView.LOOK.number(&"AFTER_LASTS") + 0.01)
	assert_false(left.on() or left.visible)
