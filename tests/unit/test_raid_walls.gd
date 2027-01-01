extends GutTest
## Raid board, package 3 Walls (roadblock, works, plan_extras 4-6, GARAGE).
## Its cue lists and numbers are in content/config/raid_shots/walls.tres.

const SHOTS := preload("res://content/config/raid_shots/walls.tres")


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


## The board with this package's parts, at frame `at` of recorded raid `raid`.
func _view(raid: String, at: int, last_first: bool = false) -> RaidBoardView:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = Vector2(1280, 720)
	var parts: Array[RaidBoardPart] = [RaidBoardRams.new(), RaidBoardGates.new(), RaidBoardRough.new(), RaidBoardBridge.new()]
	if last_first:
		parts.reverse()
	for part in parts:
		view.join(part)
	view.open(RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city, RaidBoardBook.read(DIR + "book.json")), at)
	return view


func _part(view: RaidBoardView, of: Script) -> RaidBoardPart:
	return view._parts.filter(func(p: RaidBoardPart) -> bool: return is_same(p.get_script(), of))[0]


## Everything of this package that stands or lies on the board just now.
func _state(view: RaidBoardView) -> Dictionary:
	var walls := view.stage.props.walls.standing.keys()
	walls.sort()
	var gates := {}
	for g: Dictionary in view.marks.frame()["gates"]:
		for e: float in g["streets"]:
			gates[int(e)] = view.stage.works.gate(int(e)).duplicate()
	var bridges := {}
	for e: int in (_part(view, RaidBoardBridge) as RaidBoardBridge)._spans:
		if float((_part(view, RaidBoardBridge) as RaidBoardBridge)._spans[e]["up"]) > 0.0:
			bridges[e] = (_part(view, RaidBoardBridge) as RaidBoardBridge)._spans[e]["up"]
	var symbols := {}
	for u: Dictionary in view.marks.frame()["units"]:
		if not u["out"]:
			var told := view.marks._told(u)
			symbols[int(u["id"])] = [(told["at"] as Vector2).round() if told.has("at") else Vector2.INF, (told.get("by", Vector2.ZERO) as Vector2).round(), told.has("tick")]
	return {"walls": walls, "gates": gates, "bridges": bridges, "symbols": symbols, "event": view.at_event(), "plays": view.cues.running()}


## Frame `at` of `raid` played to its end, pressed away in the middle and with reduced motion ends the same; gives back what it ends in.
func _ends_the_same(raid: String, at: int) -> Dictionary:
	var out: Array[Dictionary] = []
	for way: String in ["played", "pressed", "reduced"]:
		Settings.reduce_motion = way == "reduced"
		var view := _view(raid, at - 1)
		view.show_frame(at)
		simulate(view, 12, 0.04)
		if way == "pressed":
			view.finish()
			view._leave(0.1)
		simulate(view, 90 if way == "played" else 30, 0.05)
		out.append(_state(view))
		assert_false(view.at_event(), "%s %d %s: the camera is back" % [raid, at, way])
		assert_false(view.cues.running(), "%s %d %s: its cues end" % [raid, at, way])
		view.free()
	Settings.reduce_motion = false
	assert_eq(out[1], out[0], "%s %d: a press ends it as it would have ended" % [raid, at])
	assert_eq(out[2], out[0], "%s %d: reduced motion shows that end" % [raid, at])
	return out[0]


# --- roadblock ------------------------------------------------------------------------------

func test_a_truck_breaks_a_roadblock_and_the_end_is_the_same_however_it_is_seen() -> void:
	assert_does_not_have(_ends_the_same("wall", 6)["walls"], 37, "it is gone")


func test_a_roadblock_that_is_moved_or_slapped_down_is_there_in_the_end() -> void:
	var walls: Array = _ends_the_same("hand", 13)["walls"]
	assert_has(walls, 0)
	assert_does_not_have(walls, 13, "and not where it was")
	assert_has(_ends_the_same("hand", 15)["walls"], 35)


func test_the_wall_breaks_as_the_truck_meets_it_and_the_truck_drives_on() -> void:
	var view := _view("wall", 5)
	view.event.force = RaidBoardEvent.Length.FIRST
	var rams := _part(view, RaidBoardRams) as RaidBoardRams
	view.show_frame(6)
	var broke := INF
	for i in 80:
		simulate(view, 1, 0.02)
		if broke == INF and not view.stage.props.walls.standing.has(37):
			broke = rams._ram
	assert_almost_eq(broke, rams.crash(), 0.021, "in the tick in which its plough is there")
	var h := view.look.body_high * view.stage.bulk
	var at: Vector2 = view.marks.spots()[6]
	assert_gt((at - view.model.middle(37)[0]).dot(rams._break["way"][1] - rams._break["way"][0]), 0.0, "beyond the wreck")
	assert_gt(at.distance_to(view.model.middle(37)[0]), h * 0.3)


func test_nobody_shares_a_trucks_ground_and_it_never_stands_still_behind_the_wall() -> void:
	for raid: Array in [["wall", 5], ["gatebreak", 3], ["wipeout", 5]]:
		var view := _view(raid[0], raid[1])
		view.event.force = RaidBoardEvent.Length.FIRST
		var rams := _part(view, RaidBoardRams) as RaidBoardRams
		view.show_frame(int(raid[1]) + 1)
		var least := INF
		var last := {}
		var fastest := 0.0
		var stood := 0
		for i in 130:
			simulate(view, 1, 0.02)
			if rams._ram == INF or view.stage.near() < 0.99:
				last.clear()
				continue
			var h := view.look.body_high * view.stage.bulk
			var us: Array = rams._break["us"]
			var spots := view.marks.spots()
			for id: int in spots:
				if us.has(id):
					continue
				for truck: int in us:
					least = minf(least, (spots[id] as Vector2).distance_to(spots[truck]) / h)
				if last.has(id) and rams._aside.has(id):  # the others walk their step far from here
					fastest = maxf(fastest, (spots[id] as Vector2).distance_to(last[id]) / h)
			if rams._ram > rams.crash() + 0.1 and last.has(us[0]) and (spots[us[0]] as Vector2).distance_to(last[us[0]]) < 0.1:
				stood += 1
			last = spots.duplicate()
		assert_gt(least, 0.9, "%s: nobody in a truck" % raid[0])
		assert_lt(fastest, 0.6, "%s: nobody leaps, a step's own pace at most" % raid[0])
		assert_eq(stood, 0, "%s: it rolls on" % raid[0])
		for i in 100:
			if view.stage.near() > 0.0:
				simulate(view, 1, 0.02)
		assert_eq(view.stage.near(), 0.0)
		assert_eq(view.stage.props.walls.headlights.size(), 0, "%s: its lamps go with the picture" % raid[0])


func test_a_ram_backs_up_aims_and_charges() -> void:
	var times := Vector3(0.6, 0.2, 0.35)
	var at := func(t: float) -> float: return RaidBoardRams.along_at(t, times, -20.0, -10.0, 60.0, 15.0, 0.67, 0.08)
	assert_almost_eq(at.call(0.0), -20.0, 0.01, "from where it stood")
	assert_almost_eq(at.call(0.7), -70.0, 0.01, "it waits")
	assert_almost_eq(at.call(1.15), -10.0, 0.01, "at the wall")
	assert_almost_eq(at.call(1.2), -10.0, 0.01, "in which it sticks")
	assert_almost_eq(at.call(3.0), 15.0, 0.01, "and then beyond it")


func test_a_roadblock_wears_a_stripe_for_every_step_a_truck_needs() -> void:
	var view := _view("found", 1)
	var rams := _part(view, RaidBoardRams) as RaidBoardRams
	assert_eq(rams.stripes(), 4, "two more with a GARAGE")
	var left: Array[int] = []
	for i in [0, 1, 3, 4]:
		left.append(RaidBoardRams.left_of(view.model.frames[i], 15, rams.stripes()))
	assert_eq(left, [4, 3, 2, 1] as Array[int])
	assert_eq(RaidBoardRams.broken(view.model.frames[4], view.model.frames[5]), [15] as Array[int])
	assert_lt(RaidBoardWallMarks.length_of(1, 4), RaidBoardWallMarks.length_of(3, 4), "it gets shorter")
	assert_eq((_part(_view("wall", 5), RaidBoardRams) as RaidBoardRams).stripes(), 2)


func test_a_roadblock_that_is_moved_goes_along_the_streets() -> void:
	var view := _view("hand", 12)
	var way := RaidBoardRams.way_between(view.model, 13, 0)
	assert_eq(way[0], view.model.middle(13)[0])
	assert_eq(way[-1], view.model.middle(0)[0])
	assert_gt(way.size(), 2, "not straight over the roofs")


func test_a_second_roadblock_in_a_turn_breaks_on_the_map_and_holds_nobody_up() -> void:
	var view := _view("wall", 5)
	view.event.force = RaidBoardEvent.Length.AGAIN
	watch_signals(view)
	view.show_frame(6)
	var took := 0.0
	while get_signal_emit_count(view, "played_out") == 0 and took < 3.0:
		simulate(view, 1, 0.02)
		assert_false(view.at_event())
		took += 0.02
	assert_almost_eq(took, 0.7, 0.05)  # whoever is set free does not keep the trucks waiting


func test_the_panel_key_stops_the_blow_and_loses_nothing() -> void:
	var view := _view("wall", 5)
	var rams := _part(view, RaidBoardRams) as RaidBoardRams
	view.show_frame(6)
	simulate(view, 10, 0.05)
	var was := rams._ram
	assert_ne(was, INF, "the truck is at it")
	view.hold(true)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(rams._ram, was)
	view.hold(false)
	simulate(view, 90, 0.05)
	assert_false(view.at_event())
	assert_does_not_have(_state(view)["walls"], 37)


# --- works ----------------------------------------------------------------------------------

func test_a_gate_ends_open_or_shut_however_it_is_seen() -> void:
	for q: Array in [["works", 1, [], 1.0], ["works", 11, [], 0.0], ["gateplan", 1, [146, 147], 1.0], ["gatecrowd", 4, [54, 55], 0.0]]:
		var gates: Dictionary = _ends_the_same(q[0], q[1])["gates"]
		assert_gt(gates.size(), 0)
		for e: int in gates:
			if q[0] == "gateplan" and not e in q[2]:
				continue
			assert_eq(gates[e]["open"], q[3], "%s %d street %d" % [q[0], q[1], e])
			assert_false(gates[e]["torn"])


## A press on a gate in the planning: it is told to the raid, the gate opens and the red line goes through it. The recording's line stays where it
## is, so the line of its second frame is put through the gate here (a mock, no rule says so).
func test_a_gate_pressed_in_the_planning_opens_and_the_line_answers() -> void:
	const THROUGH: Array[int] = [112, 91, 92, 93, 79, 81, 82, 83, 76, 57, 59, 58]
	for reduced: bool in [false, true]:
		Settings.reduce_motion = reduced
		var view := _view("works", 0)
		var e := 110
		var next: Dictionary = view.model.frames[1].duplicate()
		next["routes"] = [THROUGH.map(func(n: int) -> float: return n)]
		view.model.frames[1] = next
		watch_signals(view)
		assert_true(view.press(view.stage.pixel(view.model.middle(e)[0])))
		assert_signal_emitted_with_parameters(view, "played", [{"do": "gate", "street": e}])
		view.show_frame(1)
		simulate(view, 60, 0.02)
		assert_signal_emitted(view, "played_out")
		assert_eq(view.stage.works.gate(e)["open"], 1.0, "it is open")
		assert_eq(view.marks.frame()["routes"][0], next["routes"][0], "and the line is the new one")
		assert_false(view.at_event())
	Settings.reduce_motion = false


func test_a_gate_is_lower_than_the_houses_from_close() -> void:
	var view := _view("gatebreak", 3)
	var frame: Node3D = view.stage.works._gates[147]["frame"]
	assert_almost_eq(frame.basis.y.length() / frame.basis.x.length(), 1.0, 0.01, "whole on the map")
	view.event.force = RaidBoardEvent.Length.FIRST
	view.show_frame(4)
	simulate(view, 60, 0.02)
	assert_almost_eq(frame.basis.y.length() / frame.basis.x.length(), RaidBoardWorks.LOW, 0.03)


func test_the_second_gate_of_a_pair_follows_the_first_and_they_knock() -> void:
	var view := _view("gatecrowd", 3)
	watch_signals(view.stage.works)
	view.show_frame(4)
	var least := 1.0
	for i in 40:
		simulate(view, 1, 0.02)
		var a: float = view.stage.works.gate(54)["open"]
		var b: float = view.stage.works.gate(55)["open"]
		assert_true(a <= b, "the first is never behind")
		least = minf(least, a - b)
	assert_lt(least, -0.2, "and is ahead for a while")
	assert_signal_emit_count(view.stage.works, "met", 2)


func test_a_truck_tears_a_leaf_off_a_gate_and_its_twin_stays_shut() -> void:
	var gates: Dictionary = _ends_the_same("gatebreak", 4)["gates"]
	assert_true(gates[147]["torn"])
	assert_false(gates[146]["torn"])
	assert_eq(gates[146]["open"], 0.0)
	var view := _view("gatebreak", 2)
	var one: float = view.stage.works.gate(147)["bent"]
	view.show_frame(3, true)
	assert_gt(view.stage.works.gate(147)["bent"], one, "every blow bends it further")
	view.show_frame(4, true)
	assert_true(view.stage.works.gate(147)["torn"])
	view.show_frame(3, true)
	assert_false(view.stage.works.gate(147)["torn"], "going back mends it")


func test_the_leaf_goes_as_the_plough_is_there_whichever_part_is_joined_first() -> void:
	for last_first: bool in [false, true]:
		var view := _view("gatebreak", 3, last_first)
		view.event.force = RaidBoardEvent.Length.FIRST
		var rams := _part(view, RaidBoardRams) as RaidBoardRams
		view.show_frame(4)
		var torn := INF
		for i in 70:
			simulate(view, 1, 0.02)
			if torn == INF and view.stage.works.gate(147)["torn"]:
				torn = rams._ram
		assert_almost_eq(torn, rams.crash(), 0.045, "joined last first: %s" % last_first)


func test_who_climbs_over_rubble_stands_part_way_and_never_goes_back() -> void:
	_ends_the_same("middle", 71)
	var view := _view("middle", 69)
	var long := PencilShapes.length_of(view.model.course(1))
	var from := view.model.corners[0]
	var was := 0.0
	for i in [70, 71, 72, 73]:
		view.show_frame(i)
		for n in 20:
			simulate(view, 1, 0.05)
			var u := RaidBoardRams.unit_of(view.marks.frame(), 15)
			var told := view.marks._told(u)
			var gone := from.distance_to(told["at"]) if told.has("at") else (from.distance_to(view.model.corners[int(u["corner"])]))
			assert_gt(gone, was - 0.5, "frame %d" % i)
			was = maxf(was, gone)
		if i == 70:
			assert_between(was, long * 0.2, long * 0.45, "a third of the way")
	assert_almost_eq(was, from.distance_to(view.model.corners[4]), 1.0, "it is over")


func test_a_car_blinks_once_at_who_gets_stuck_in_a_gridlock() -> void:
	_ends_the_same("grid", 4)
	var view := _view("grid", 3)
	var rough := _part(view, RaidBoardRough) as RaidBoardRough
	view.show_frame(4)
	simulate(view, 12, 0.05)
	assert_eq(rough._stuck, [54] as Array[int])
	assert_eq(rough._blink, 0.0, "not while the camera is down at a roadblock")
	simulate(view, 90, 0.05)
	assert_gt(rough._blink, RaidBoardRough.BLINKS, "but as soon as the map is back")
	view.show_frame(5)
	assert_eq(rough._stuck, [] as Array[int])


# --- a bridge -------------------------------------------------------------------------------

func test_a_bridge_stands_up_for_two_steps_and_lies_down_again() -> void:
	assert_eq(_ends_the_same("middle", 29)["bridges"], {75: 1.0})
	assert_eq(_ends_the_same("middle", 31)["bridges"], {})
	var view := _view("middle", 28)
	var bridge := _part(view, RaidBoardBridge) as RaidBoardBridge
	assert_eq(bridge.left(75), 0)
	view.show_frame(29)
	assert_eq(bridge.left(75), 2, "a bead for each step")
	view.show_frame(30)
	assert_eq(bridge.left(75), 1)


## For a moment a leaf of a rising bridge is seen from its edge and has no area: the engine could not draw it, so it is left out.
func test_a_leaf_seen_from_its_edge_is_left_out() -> void:
	var on := Control.new()
	add_child_autofree(on)
	var drawn := [0]
	on.draw.connect(func() -> void:
		for q: Vector2 in [Vector2(33, 0.86), Vector2(38, 0.809), Vector2(61, 0.665), Vector2(76, 0.624)]:  # which way the street goes (degrees), how far up
			for long: float in [26.0, 40.0]:
				RaidBoardWallMarks.bridge(on, Vector2(823.4, 411.7), Vector2.RIGHT.rotated(TAU * q.x / 360.0), long, q.y, Palette.PAPER, Palette.INK, Palette.GAIN, 1.0)
		drawn[0] += 1)
	on.queue_redraw()
	await wait_process_frames(2)
	assert_gt(drawn[0], 0)
	assert_engine_error_count(0)


## A full map: no sign of a bridge, a container or a site, and no trap at the end of a short street, hides a roadblock.
func test_nothing_hides_a_roadblock_on_the_map() -> void:
	var under := 0
	for q: Array in [["middle", 43], ["last", 37], ["first", 26], ["gatebreak", 1]]:
		var view := _view(q[0], q[1])
		var marks := view.marks
		var half := view.look.barrier_px * 0.5 * marks.k()
		var rams := _part(view, RaidBoardRams) as RaidBoardRams
		for e: float in marks.frame()["roadblocks"]:
			var at := marks.bar_at(int(e))[0]
			if marks.off_sites(at) < (view.look.site_px + view.look.barrier_px * 0.2) * marks.k():
				assert_true(rams.covered(int(e)), "%s: bar %d lies over the site" % [q[0], e])
				under += 1
			for i in (view.model.data["features"] as Array).size():
				if int(view.model.data["features"][i]["street"]) == int(e):
					assert_gt(marks.feature_at(i).distance_to(at), half + 11.0 * marks.k(), "%s: the sign is beside bar %d" % [q[0], e])
			for t: Dictionary in marks.frame()["traps"]:
				if marks._at(int(t["corner"])).distance_to(at) < view.look.trap_px * marks.k():
					assert_true(rams.covered(int(e)), "%s: bar %d lies over the tile" % [q[0], e])
			assert_eq(marks.hands._street(at), int(e), "it is taken where it is seen")
	assert_eq(under, 0, "no street is under the sign from end to end")


## Heaps used to lie on the power box and on the cars of a JAM: they make way along a street of their corner, stay nearer to it than to the next, and what they made way for stays.
func test_a_heap_makes_way_for_what_is_yours() -> void:
	for q: Array in [["panic", 2, 6, 0.35], ["marketday", 4, 5, 0.6]]:  # at a MARKET DAY two corners side by side are jammed
		var view := _view(q[0], q[1])
		view.event.off = true
		view.framing.whole = true  # where the streets are closest
		view.show_frame(q[1], true)
		for i in range(q[1] + 1, q[2] + 1):
			view.show_frame(i)
			for t in 24:
				view.marks._process(0.1)
		var marks := view.marks
		var units: Array = (marks.frame()["units"] as Array).filter(func(u: Dictionary) -> bool: return not u["out"] and int(u["corner"]) >= 0)
		var laid := RaidBoardHeaps.laid(marks, units)
		var before := 0.0
		var after := 0.0
		var mine := marks.heaps.ours()
		for c: int in laid:
			var boxes := marks.heaps._boxes(laid[c])
			before += RaidBoardHeaps._cover(boxes, marks._at(c), mine)
			after += RaidBoardHeaps._cover(boxes, marks.heaps.at(c), mine)
			var gone := marks.heaps.aside(c)
			for o in view.model.corners.size():
				if o != c and view.model.street_between(c, o) >= 0:
					assert_lte(gone.length(), (view.model.corners[c] + gone).distance_to(view.model.corners[o]) + 0.01, "%s: heap %d is still at its own corner" % [q[0], c])
		assert_gt(before, 20.0, "%s: something was covered" % q[0])
		assert_lt(after, before * float(q[3]), "%s: and is not" % q[0])
		assert_eq(marks.heaps.ours(), mine, "it never moves")
		var were := marks.heaps.goes.duplicate()
		view.show_frame(q[2], true)
		marks._process(0.01)
		assert_eq(marks.heaps.goes.keys(), were.keys(), "%s: the same when it is shown at once" % q[0])


## All five kinds lie, and the sign of the BLIND PANIC stands beside the power box, not before it.
func test_the_full_map_has_everything_on_it() -> void:
	var view := _view("full", 0)
	for i in range(1, 15):
		view.show_frame(i)
	var f := view.marks.frame()
	assert_eq(f["phase"], "plan")
	var kinds := {}
	for t: Dictionary in f["traps"]:
		kinds[t["kind"]] = true
	assert_eq(kinds.size(), 5)
	var called := view.stage.props.sign_names().map(func(key: String) -> String: return key.get_slice(" ", 0))
	assert_true(called.has("ORDERS") and called.has("DARK"), str(called))
	var at := {}
	for q: Dictionary in view.stage.props._signs.values():
		at[String((q["node"] as Node).name).left(4)] = view.stage.camera.project((q["node"] as Node3D).position)
	assert_gt(absf((at["ORDE"] as Vector2).x - (at["DARK"] as Vector2).x), 30.0, "beside each other, not one tower")
	for t in 24:
		view.marks._process(0.1)
	var laid := RaidBoardHeaps.laid(view.marks, (f["units"] as Array).filter(func(u: Dictionary) -> bool: return not u["out"] and int(u["corner"]) >= 0))
	for c: int in laid:
		assert_lt(RaidBoardHeaps._cover(view.marks.heaps._boxes(laid[c]), view.marks.heaps.at(c), view.marks.heaps.ours()), 3.0, "heap %d hides nothing" % c)


## On the map a gate is its symbol; its steel comes as the camera goes down.
func test_the_steel_of_a_gate_is_not_on_the_map() -> void:
	var view := _view("gateplan", 1)
	view.stage._process(0.05)
	assert_eq(view.stage.works.seen, 0.0)
	assert_eq((view.stage.works._gates[146]["frame"] as MeshInstance3D).layers, 0)
	view.stage.works.seen = 1.0
	assert_eq((view.stage.works._gates[146]["frame"] as MeshInstance3D).layers, 1)


## The late, hard raid: whatever stands on neighbouring corners, two thirds of every symbol are free and its middle is, and no number lies on the
## middle of another symbol. The commander is before the others of its corner and a third larger.
func test_a_crowd_can_be_read() -> void:
	var view := _view("late", 56)
	view.event.off = true
	var marks := view.marks
	for i in range(57, 67):
		view.show_frame(i, true)
		marks._process(0.05)
		var units: Array = (marks.frame()["units"] as Array).filter(func(u: Dictionary) -> bool: return not u["out"] and int(u["corner"]) >= 0)
		var r := view.look.unit_px * marks.k()
		var drawn: Array = []  # [its shape, middle, size, kind, corner, how many], the last on top
		var laid := RaidBoardHeaps.laid(marks, units)
		for c: int in laid:
			for q: Array in laid[c]:
				var at: Vector2 = marks.heaps.at(c) + q[2]
				drawn.append([RaidBoardGlyphs.unit_shape(q[0]["kind"], at, r * q[3]), at, r * q[3], q[0]["kind"], c, q[1]])
			var stars: Array = (laid[c] as Array).filter(func(q: Array) -> bool: return q[0]["kind"] == "COMMANDER")
			if not stars.is_empty():
				assert_eq((laid[c] as Array)[-1][0]["kind"], "COMMANDER", "on top")
				assert_almost_eq(float(stars[0][3]), RaidBoardHeaps.STAR_BIG, 0.01)
				var star: Vector2 = marks.heaps.at(c) + stars[0][2]
				assert_eq(marks.unit_at(star).get("kind", ""), "COMMANDER", "and pointing at it finds it")
		for a in drawn.size():
			var over := drawn.slice(a + 1).map(func(q: Array) -> PackedVector2Array: return q[0])
			var free := 0
			var all := 0
			var middle := true
			for x in range(-12, 13):
				for y in range(-12, 13):
					var p: Vector2 = drawn[a][1] + Vector2(x, y) * float(drawn[a][2]) * 0.11
					if not Geometry2D.is_point_in_polygon(p, drawn[a][0]):
						continue
					all += 1
					var hidden := over.any(func(shape: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, shape))
					free += int(not hidden)
					if hidden and p.distance_to(drawn[a][1]) < float(drawn[a][2]) * 0.2:
						middle = false
			assert_gte(free / float(all), 0.66, "frame %d: %s on corner %d is %d %% free" % [i, drawn[a][3], drawn[a][4], 100 * free / all])
			assert_true(middle, "frame %d: the middle of %s on corner %d is free" % [i, drawn[a][3], drawn[a][4]])
			if int(drawn[a][5]) > 1 and not RaidBoardHeaps.is_mark(drawn[a][2] / r):
				var number: Vector2 = drawn[a][1] + RaidBoardHeaps.COUNT_AT * float(drawn[a][2])
				for b in drawn.size():
					if b != a:
						assert_gt(number.distance_to(drawn[b][1]), float(drawn[b][2]) * 0.9, "frame %d: the number of %s on corner %d is its own" % [i, drawn[a][3], drawn[a][4]])


## Where there is no room the weightiest kind of a corner keeps its size and the others are marks under it; where there is, all stand side by side
## as large as ever. Pointing at one tells how many of each kind are there, and of who was turned round that it walks the wrong way.
func test_a_heap_without_room_is_one_symbol_and_pointing_tells_the_rest() -> void:
	var view := _view("late", 64)
	view.event.off = true
	view.show_frame(65, true)
	view.marks._process(0.05)
	var units: Array = (view.marks.frame()["units"] as Array).filter(func(u: Dictionary) -> bool: return not u["out"] and int(u["corner"]) >= 0)
	var laid := RaidBoardHeaps.laid(view.marks, units)
	var tight := 0
	for c: int in laid:
		var heap: Array = laid[c]
		var small := heap.filter(func(q: Array) -> bool: return RaidBoardHeaps.is_mark(q[3]))
		assert_true(small.is_empty() or small.size() == heap.size() - 1, "all but one, or none")
		if small.is_empty():
			continue
		tight += 1
		var first: Dictionary = heap[-1][0]
		for q: Array in small:
			assert_true(first["kind"] == "COMMANDER" or view.look.girth[StringName(first["kind"])] >= view.look.girth[StringName(q[0]["kind"])], "the weightiest is the large one")
		var words := view.unit_words(first)
		for kind: String in view.marks.heaps.who(c):
			var n := units.filter(func(u: Dictionary) -> bool: return int(u["corner"]) == c and u["kind"] == kind).size()
			assert_string_contains(words, "%dx %s" % [n, view.model.book.of("units", kind)["name"]])
	assert_gt(tight, 0)
	assert_true(units.any(func(u: Dictionary) -> bool: return view.marks.turned_round(u)))
	for u: Dictionary in units:
		assert_eq(view.unit_words(u).contains("Walks the wrong way."), int(u["back"]) > 0)


## Our sign throws the arrows of the way back, in its colour. Whom a BLACKOUT turns round without a sign gets none, only the hollow symbol.
func test_only_our_sign_throws_arrows() -> void:
	var view := _view("late", 33)
	view.event.off = true
	view.show_frame(34)
	var turned := (view.marks.frame()["units"] as Array).filter(func(u: Dictionary) -> bool: return int(u["back"]) > 0 and not u["out"] and not u["dark"])
	assert_gt(turned.size(), 0, "somebody walks the wrong way in the light")
	assert_null(view.stage.props.arrows._arrows)
	view = _view("found", 1)
	view.show_frame(2)
	assert_not_null(view.stage.props.arrows._arrows)
	assert_eq((view.stage.props.arrows._arrows.material_override as ShaderMaterial).get_shader_parameter(&"tone"), view.look.orders)


## A street nobody gets through loses its light, and only that one; it has it again when the way is free.
func test_shut_streets_are_dark_on_the_map() -> void:
	var view := _view("middle", 56)
	var f: Dictionary = view.marks.frame()
	var shut := RaidBoardShutWays.of(f)
	for e: float in f["containers"]:
		assert_true(shut.has(int(e)))
	for q: Array in f["closed_streets"]:
		assert_true(shut.has(int(q[0])))
	assert_not_null(view.stage._barred.mesh)
	var dark := RaidBoardShutWays.dark(f)
	assert_gt((f["roadblocks"] as Array).size(), 0)
	for e: float in f["roadblocks"]:
		assert_true(dark.has(int(e)), "a street with a roadblock is dark too")
	assert_eq(view.stage._barred._of, dark)
	var way := view.model.course(shut[0]).duplicate()
	view.stage.shut_ways([])
	assert_null(view.stage._barred.mesh)
	assert_eq(view.model.course(shut[0]), way)


## Who is at the site first breathes: the one whose way is drawn, which is the rules' word. With no way drawn it is the one nobody has a shorter way than. Who
## walks the wrong way never counts.
func test_the_nearest_to_the_site_is_marked() -> void:
	var view := _view("late", 47)
	for i in [47, 58, 64, 66]:
		view.show_frame(i, true)
		var f: Dictionary = view.marks.frame()
		var front := RaidBoardFront.even(view.model, int(view.model.data["targets"][0]["corner"]), 1.0, RaidBoardShutWays.of(f))
		var far := {}
		var stands := {}
		for u: Dictionary in f["units"]:
			stands[int(u["id"])] = int(u["corner"])
			if not u["out"] and int(u["corner"]) >= 0 and int(u["back"]) <= 0:
				far[int(u["id"])] = front.far_to(int(u["corner"]))
		assert_true(far.has(view.marks.first), "frame %d" % i)
		assert_eq(int(stands[view.marks.first]), int(f["routes"][0][0]), "frame %d: at the head of the way" % i)
		var bare := f.duplicate()
		bare["routes"] = []
		assert_eq(far[view.marks._nearest(bare)], far.values().min(), "frame %d" % i)


## Fire on the map is one band along its streets; laying it leaves the city's streets as they are.
func test_a_fire_is_one_band_on_the_map() -> void:
	var view := _view("turn", 13)
	var fires: Array = view.marks.frame()["fires"]
	assert_gt(fires.size(), 0)
	for z: Dictionary in fires:
		var lines := RaidBoardFireBand.lines_of(view.model, z["area"], 50.0)
		assert_gt(lines.size(), 0)
		assert_not_null((view.stage.effects._fires[int(z["at"])]["band"] as RaidBoardFireBand).mesh)
	for i in (view.model.data["streets"] as Array).size():
		var s: Dictionary = view.model.data["streets"][i]
		var line := view.model.course(i)
		assert_lt(line[0].distance_to(view.model.corners[int(s["a"])]), line[0].distance_to(view.model.corners[int(s["b"])]) + 0.01)


## A small mark is never on a light of the crew when the other side of its heap is free. Three kinds without room are set on corners whose lower side a light takes.
func test_no_small_mark_lies_on_a_beacon() -> void:
	for at: Array in [["close2", 13, [187, 195, 196]], ["fell", 5, [44, 117, 120]]]:
		var view := _view(at[0], at[1])
		view.event.off = true
		view.show_frame(at[1], true)
		var marks := view.marks
		marks.heaps.advance(0.0)
		var one: Dictionary = (marks.frame()["units"] as Array).filter(func(u: Dictionary) -> bool: return not u["out"] and int(u["corner"]) >= 0)[0]
		var lamps := RaidBoardHeaps.beacons(marks)
		for c: int in at[2]:
			var units: Array = []
			for kind: String in ["TRUCK", "TROOPER", "SCOUT"]:
				var u := one.duplicate()
				u.merge({"kind": kind, "corner": c, "next": -1, "hold": 0, "back": 0}, true)
				units.append(u)
			marks.heaps.tight[c] = 1
			var small := 0
			var under := false
			for q: Array in RaidBoardHeaps.laid(marks, units)[c]:
				if not RaidBoardHeaps.is_mark(q[3]):
					continue
				small += 1
				var by: Vector2 = q[2]
				assert_lt(by.y, 0.0, "%s corner %d: over the heap" % [at[0], c])
				assert_false(lamps.any(func(l: Rect2) -> bool: return l.has_point(marks._at(c) + by)), "%s corner %d: on no light" % [at[0], c])
				under = under or lamps.any(func(l: Rect2) -> bool: return l.intersects(Rect2(marks._at(c) + Vector2(by.x, -by.y), Vector2.ZERO).grow(view.look.unit_px * marks.k())))
			assert_eq(small, 2)
			assert_true(under, "%s corner %d: a light has the lower side" % [at[0], c])


## A raid on the HQ: the crowd at its door covers neither the HQ, its name nor the light of who holds it, and no arrow lies on a small mark.
func test_the_crowd_at_the_hq_covers_nothing_of_it() -> void:
	var view := _view("fell", 5)
	view.event.off = true
	view.show_frame(5, true)
	for part in view._parts:
		part.advance(0.1)
	view.marks.heaps.advance(0.0)
	for i in (view.model.data["sites"] as Array).size():
		if view.marks.aimed_at(i) >= 0 and RaidBoardModel.who_at(view.marks.frame(), i) != "":
			var at := view.marks.site_pixel(i)
			assert_gt(view.marks.foot_of(i, at).distance_to(at), view.marks.site_r(i) * RaidBoardMarks.CROSS_R, "the light stands off the sign")
	var heaps := RaidBoardHeaps.laid(view.marks, (view.marks.frame()["units"] as Array).filter(func(u: Dictionary) -> bool: return not u["out"] and int(u["corner"]) >= 0))
	var hq: Dictionary = (view.model.data["targets"] as Array).filter(func(t: Dictionary) -> bool: return t["kind"] == "HQ")[0]
	var home := view.marks._at(int(hq["corner"]))
	var keep := RaidBoardHeaps.beacons(view.marks)
	keep.append(view.marks.heaps.name_box(home, hq["name"]))
	keep.append(Rect2(home, Vector2.ZERO).grow(view.look.site_px * view.look.site_big * view.marks.k()))
	var small := 0
	for c: int in heaps:
		for q: Array in heaps[c]:
			var at: Vector2 = view.marks.heaps.at(c) + q[2]
			assert_false(keep.any(func(r: Rect2) -> bool: return r.has_point(at)), "corner %d" % c)
			if RaidBoardHeaps.is_mark(q[3]) and RaidBoardHeaps._heads_down(view.marks, heaps[c][-1][0]):
				small += 1
				assert_lt(q[2].y, 1.0, "over the symbol or beside it: its arrow points down")
	assert_gt(small, 0, "it does happen")


## Who is nearest to the site is the large one of its corner, only a COMMANDER stays before it: so it has its white arrow.
func test_the_nearest_is_never_a_small_mark() -> void:
	var beats := 0
	for raid: String in ["late", "gatebreak", "crush", "fell"]:
		var view := _view(raid, 0)
		view.event.off = true
		for i in range(maxi(view.model.data["frames"].size() - 14, 1), view.model.data["frames"].size()):
			view.show_frame(i, true)
			var heaps := RaidBoardHeaps.laid(view.marks, (view.marks.frame()["units"] as Array).filter(func(u: Dictionary) -> bool: return not u["out"] and int(u["corner"]) >= 0))
			for c: int in heaps:
				var heap: Array = heaps[c]
				for q: Array in heap:
					if not (q[4] as Array).any(func(u: Dictionary) -> bool: return int(u["id"]) == view.marks.first):
						continue
					assert_true(q == heap[-1] or heap[-1][0]["kind"] == "COMMANDER", "%s %d" % [raid, i])
					assert_eq(int(q[0]["id"]), view.marks.first, "it stands for its like: the white arrow is its own")
					beats += int(heap.size() > 1 and q == heap[-1])
	assert_gt(beats, 0, "it does happen")


## The name of a site they are after goes to a free side of it when a crowd stands under it.
func test_the_plate_of_the_site_stays_and_a_crowd_makes_way() -> void:
	var view := _view("fell", 5)
	view.event.off = true
	view.show_frame(5, true)
	view.marks.heaps.advance(0.0)
	var heaps := view.marks.heaps
	var hq := view.marks.target_pixel((view.model.data["targets"] as Array).size() - 1)
	heaps._set_names([heaps.name_box(hq, "HQ")] as Array[Rect2])
	assert_eq(heaps.name_box(hq, "HQ"), heaps.name_box(hq, "HQ"), "it does not wander")
	view.show_frame(5, true)
	heaps.advance(0.0)
	var units := (view.marks.frame()["units"] as Array).filter(func(u: Dictionary) -> bool: return not u["out"] and int(u["corner"]) >= 0)
	var laid := RaidBoardHeaps.laid(view.marks, units)
	for t in (view.model.data["targets"] as Array).size():
		var called: String = view.model.data["targets"][t]["name"]
		var box := heaps.name_box(view.marks.target_pixel(t), called)
		for c: int in laid:
			for b: Rect2 in heaps._boxes(laid[c]):
				assert_false(Rect2(b.position + heaps.at(c), b.size).grow(-RaidBoardHeaps.FREE * view.marks.k()).intersects(box), "%s, corner %d" % [called, c])


## The site they come for has one fixed layout: its plate beside its sign and whoever holds it at its upper side are in the picture and clear of every roadblock
## and panel, and the arrow comes to the ring past the plate.
func test_the_site_has_its_own_ground() -> void:
	var seen := 0
	for q: Array in [["middle", 43], ["last", 37], ["first", 26], ["late", 56], ["late", 65], ["orders", 8]]:
		var view := _view(q[0], q[1])
		var marks := view.marks
		var what := "%s %d" % q
		var t := (view.model.data["targets"] as Array).size() - 1
		var at := marks.target_pixel(t)
		var plate := marks.heaps.name_box(at, view.model.data["targets"][t]["name"])
		assert_gt(at.distance_to(at.clamp(plate.position, plate.end)), marks.ring_r(0), what)
		assert_true(Rect2(Vector2.ZERO, view.size).encloses(plate), "%s: all of the plate is in the picture" % what)
		for p in marks.keep_clear:
			assert_false(p.intersects(plate.grow(-6.0 * marks.k())), "%s: no panel lies on it: %s" % [what, p.intersection(plate)])
		for e: float in marks.frame()["roadblocks"]:
			var bar := marks.bar_at(int(e))[0]
			assert_false(plate.has_point(bar), "%s: nor a roadblock" % what)
			var home := marks._at(int(view.model.data["targets"][t]["corner"]))
			if home.distance_to(at) > 1.0:
				assert_gt(Geometry2D.get_closest_point_to_segment(bar, home, at).distance_to(bar), marks.look.barrier_px * marks.k() * 0.5, "%s: the way to the sign goes through none" % what)
		for way: Array in marks.frame()["routes"]:
			if way.size() < 2 or int(way[-1]) != int(view.model.data["targets"][t]["corner"]):
				continue
			var px := marks.route.at_sign(marks.route._pixels(way), int(way[-1]))
			seen += 1
			for i in range(1, 60):
				assert_false(plate.has_point(RaidBoardMarks.along(px, PencilShapes.length_of(px) * i / 60.0)), "%s: their arrow does not run under it" % what)
		for i in (view.model.data["sites"] as Array).size():
			if marks.aimed_at(i) != t or RaidBoardModel.who_at(marks.frame(), i) == "":
				continue
			var foot := marks.foot_of(i, at)
			assert_lt(foot.y, at.y, "%s: whoever holds it stands at its upper side" % what)
			assert_gt(absf(foot.x - at.x), marks.site_r(i), "%s: beside it, not over it" % what)
			assert_true(Rect2(Vector2.ZERO, view.size).encloses(marks._post_box(i, at, signf(foot.x - at.x))), "%s: and is in the picture" % what)
	assert_gt(seen, 3)


## Their way makes a bow round a sign of ours it only passes.
func test_the_way_goes_round_our_other_signs() -> void:
	var view := _view("late", 56)
	var marks := view.marks
	for i in (view.model.data["sites"] as Array).size():
		if marks.aimed_at(i) >= 0:
			continue
		var mid := marks.site_pixel(i)
		var far := Vector2(300, 0) * marks.k()
		var px := marks.route._bowed(PackedVector2Array([mid - far, mid, mid + far]), -1)
		assert_eq([px[0], px[-1]], [mid - far, mid + far], "from and to the same places")
		for j in range(1, px.size()):
			assert_gt(Geometry2D.get_closest_point_to_segment(mid, px[j - 1], px[j]).distance_to(mid), marks.site_r(i) * 1.3, "round it")
		var by := PackedVector2Array([mid + Vector2(0, 200), mid + far + Vector2(0, 200)])
		assert_eq(marks.route._bowed(by, -1), by, "one that does not touch it stays")
		return
	fail_test("no other site of ours")


## A dot where their next step ends and where each of their turns does, on the line, in the order they are walked: none at a corner they only pass, nor at the site.
func test_a_dot_marks_each_stop() -> void:
	var seen := 0
	var bare := 0
	for q: Array in [["late", 56], ["late", 58], ["late", 60], ["middle", 3], ["middle", 43], ["first", 0], ["first", 5]]:
		var view := _view(q[0], q[1])
		var marks := view.marks
		var f := marks.frame()
		for way: Array in f["routes"]:
			if way.size() < 3:
				continue
			var px := marks.route.at_sign(marks.route._pixels(way), int(way[-1]))
			var got := marks.route.stops(way, px)
			var last := 0
			var turn := maxi(0, int(f["round"]) - (1 if f["phase"] == "run" else 0))
			var left := view.stage.in_use.turn_long(turn) - (float(f["step"]) if f["phase"] == "run" else 0.0)
			var ends: Array[int] = []
			var gone := 0.0
			for n in range(1, way.size() - 1):
				gone += view.stage.in_use.cost(int(way[n - 1]), int(way[n]))
				if gone >= left:
					ends.append(n)
				while gone >= left:
					turn += 1
					left += view.stage.in_use.turn_long(turn)
			for s in got:
				seen += 1
				assert_gt(int(s.z), last, "in order")
				last = int(s.z)
				assert_true(last == 1 or ends.has(last), "%s: they stop there" % [q])
				var off := INF
				for j in range(1, px.size()):
					off = minf(off, Vector2(s.x, s.y).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(s.x, s.y), px[j - 1], px[j])))
				assert_lt(off, 0.5, "on the middle of the line")
			bare += way.size() - 2 - got.size()
			assert_lte(last, way.size() - 2, "none at the site")
	assert_gt(seen, 4)
	assert_gt(bare, 10, "most corners have none")


## LAST TURN is said once, in their last turn alone, at the top beneath the pages: under no panel, far from the site; the city has less light then.
func test_the_last_turn_is_said_at_the_top() -> void:
	var view := _view("late", 6)
	assert_true(view.model.last_stand(view.marks.frame()).is_empty())
	assert_eq(view.stage.dusk, 0.0)
	for q: Array in [["late", 56], ["middle", 43]]:
		view = _view(q[0], q[1])
		assert_false(view.model.last_stand(view.marks.frame()).is_empty())
		assert_eq(view.stage.dusk, view.look.floor_last)
		var half := PencilSet.word_size(RaidBoardMarks.LAST_WORD, RaidBoardMarks.LAST_STEP) * view.marks.k() * 0.5
		var word := Rect2(view.marks.last_at(), Vector2.ZERO).grow_individual(half.x, half.y, half.x, half.y)
		assert_true(Rect2(Vector2.ZERO, view.size).encloses(word))
		for p in view.marks.keep_clear:
			assert_false(p.intersects(word), "not under a panel")
		assert_false(Rect2(view._paper.position, view._paper.size).intersects(word), "nor under their paper")


## A heart in the bar is whole until the site has fallen.
func test_the_hearts_break_only_when_the_site_falls() -> void:
	var view := _view("late", 56)
	assert_false(view.fuse.lost)
	var fell := -1
	for i in view.model.frames.size():
		if view.model.lost(view.model.frames[i]).has((view.model.data["targets"] as Array).size() - 1):
			fell = i
			break
	if fell >= 0:
		view.show_frame(fell, true)
		assert_true(view.fuse.lost)
	view.show_frame(56, true)
	assert_false(view.fuse.lost, "and back")


## The large sign of the site they come for stands on its corner, and every roadblock on the map is free of it and its crosshair: in a street it covers from end
## to end the roadblock lies at the edge of it.
func test_no_roadblock_lies_under_the_large_sign() -> void:
	var short := 0
	for q: Array in [["middle", 43], ["last", 37], ["first", 26], ["gatebreak", 1], ["late", 65], ["crush", 5], ["close2", 7], ["close3", 7]]:
		var view := _view(q[0], q[1])
		var marks := view.marks
		for i in (view.model.data["sites"] as Array).size():
			if marks.aimed_at(i) < 0:
				continue
			var mid := marks.site_pixel(i)
			assert_eq(marks.hands._site(marks.frame(), mid)["what"], "site", "it is taken where it is seen")
			for e: float in marks.frame()["roadblocks"]:
				assert_gt(marks.bar_at(int(e))[0].distance_to(mid), marks.ring_r(i) * 1.3, "%s: bar %d is free of the sign and its crosshair" % [q[0], e])
				short += int(Array(view.model.course(int(e))).all(func(p: Vector2) -> bool: return view.stage.pixel(p).distance_to(mid) < marks.ring_r(i) * 1.3))
	assert_gt(short, 0, "there is such a street")


## The red way runs straight down its street to the site: it never leaves the street for the sign, and ends where it meets the ring or the plate, or, with the sign
## beside its corner, in the corner itself.
func test_the_red_way_runs_down_its_street_to_the_site() -> void:
	var seen := 0
	var on_ring := 0
	for q: Array in [["late", 56, 67], ["middle", 20, 45], ["fell", 1, 6], ["crush", 1, 6]]:
		var view := _view(q[0], q[1])
		view.event.off = true
		var marks := view.marks
		for f in range(q[1], q[2]):
			view.show_frame(f, true)
			for way: Array in marks.frame()["routes"]:
				if way.size() < 2:
					continue
				for t in (view.model.data["targets"] as Array).size():
					if int(view.model.data["targets"][t]["corner"]) != int(way[-1]):
						continue
					var street := marks.route._bowed(marks.route._pixels(way), int(way[-1]))
					var px := marks.route.at_sign(marks.route._pixels(way), int(way[-1]))
					if px[0] == px[-1]:
						continue  # they stand at it
					seen += 1
					var what := "%s %d" % [q[0], f]
					var mid := marks.target_pixel(t)
					var ring := view.look.site_px * view.look.site_big * RaidBoardMarks.CROSS_R * RaidBoardRoute.OFF_RING * marks.k()
					assert_eq(px.slice(0, -1), street.slice(0, px.size() - 1), "%s: it is the street's own line" % what)
					var a := street[px.size() - 2]
					assert_lt(Geometry2D.get_closest_point_to_segment(px[-1], a, street[px.size() - 1]).distance_to(px[-1]), 0.5, "%s: to its end" % what)
					assert_gt(px[-1].distance_to(mid), ring - 0.5, "%s: outside of the ring" % what)
					on_ring += int(absf(px[-1].distance_to(mid) - ring) < 0.5)
	assert_gt(seen, 20)
	assert_gt(on_ring, 5)


## A symbol that stands for more than one is larger.
func test_a_stack_is_one_larger_piece() -> void:
	var marks := _view("late", 56).marks
	marks.heaps.plain = {7: true}
	var two := [{"kind": "CAR"}, {"kind": "CAR"}]
	assert_gt(RaidBoardHeaps._big(marks, 3, two), RaidBoardHeaps._big(marks, 3, [two[0]]))
	assert_eq(RaidBoardHeaps._big(marks, 7, two), RaidBoardHeaps._big(marks, 7, [two[0]]), "where it has no room it is as large as the others")


## A sign is the one of their order, whole; which way it goes is a chevron of its own beside it, with a gap between their white edges.
func test_the_way_of_a_sign_is_a_chevron_beside_it() -> void:
	var view := _view("late", 56)
	var kinds := {}
	for i in range(56, 67):
		view.show_frame(i, true)
		for u: Dictionary in view.marks.frame()["units"]:
			if u["out"] or int(u["corner"]) < 0:
				continue
			var at := view.marks._at(int(u["corner"]))
			var r := view.look.unit_px * view.marks.k()
			var point := view.marks.beads.point(u, at, r, PackedVector2Array(), PackedVector2Array())
			if point.is_empty():
				continue
			kinds[u["kind"]] = true
			var ring := RaidBoardGlyphs.unit_shape(u["kind"], at, r)
			var gap := INF
			for p in RaidBoardGlyphs.chevron(point):
				assert_false(Geometry2D.is_point_in_polygon(p, ring), "%s: off it" % u["kind"])
				for j in ring.size():
					gap = minf(gap, p.distance_to(Geometry2D.get_closest_point_to_segment(p, ring[j], ring[(j + 1) % ring.size()])))
			assert_gt(gap, r * RaidBoardGlyphs.RIM, "%s: their white edges do not touch" % u["kind"])
			assert_lt(gap, r * 0.8, "%s: and yet by it" % u["kind"])
	assert_gt(kinds.size(), 2)


## The sign of the site stands on its corner for the whole raid, whatever comes; its plate keeps its place by it.
func test_the_sign_of_the_site_keeps_its_place() -> void:
	for q: Array in [["late", 1, 67], ["middle", 1, 46], ["last", 1, 38], ["first", 1, 27], ["close2", 1, 17], ["close3", 1, 17]]:
		var view := _view(q[0], q[1])
		view.event.off = true
		var marks := view.marks
		var at := {}
		for f in range(q[1], q[2]):
			view.show_frame(f, true)
			if marks.frame()["phase"] in ["crew", "done"] or marks._over_now:
				continue
			for i in (view.model.data["sites"] as Array).size():
				var site: Dictionary = view.model.data["sites"][i]
				if marks.aimed_at(i) >= 0:
					assert_eq(marks.site_pixel(i), view.stage.pixel(Vector2(site["x"], site["y"])), "%s %d: %s on its corner" % [q[0], f, site["name"]])
			marks.heaps.name_box(Vector2.ZERO, view.model.data["targets"].back()["name"])
			if marks._plate_last != RaidBoardMarks.Plate.PLAN:
				continue  # seen from far off
			var turn: Vector2 = marks._placed[RaidBoardMarks.Plate.PLAN]
			at["turn"] = at.get("turn", turn)
			assert_eq(turn, at["turn"], "%s %d: the plate does not wander" % [q[0], f])
		assert_gt(at.size(), 0)


## Places that lie close together, two and three of them: no sign, no roadblock, no sticker and no way of theirs on the hearts and the name, nothing of it on a
## sign, and no sticker on one either.
func test_the_hearts_give_way_where_places_lie_close_together() -> void:
	var beside := 0
	for raid: String in ["close2", "close3"]:
		var view := _view(raid, 0)
		view.event.off = true
		var marks := view.marks
		for f in range(1, view.model.frames.size()):
			view.show_frame(f, true)
			var what := "%s %d" % [raid, f]
			var t := (view.model.data["targets"] as Array).size() - 1
			var at := marks.target_pixel(t)
			var plate := marks.heaps.name_box(at, view.model.data["targets"][t]["name"])
			beside += int(plate.get_center().y < at.y + marks.ring_r(0))
			assert_true(Rect2(Vector2.ZERO, view.size).encloses(plate), what)
			for i in t + 1:
				var mid := marks.target_pixel(i)
				var ring := view.look.site_px * view.look.site_big * RaidBoardMarks.CROSS_R * marks.k()
				assert_gt(mid.distance_to(mid.clamp(plate.position, plate.end)), ring, "%s: off the sign of %s" % [what, view.model.data["targets"][i]["name"]])
				if marks.frame()["phase"] != "crew":
					for n: int in (marks.frame()["traps"] as Array).map(func(q: Dictionary) -> int: return int(q["corner"])):
						assert_gt(marks.fan.at(n).distance_to(mid), ring, "%s: no sticker on a sign" % what)
			for e: float in marks.frame()["roadblocks"]:
				assert_false(plate.has_point(marks.bar_at(int(e))[0]), "%s: roadblock %d" % [what, int(e)])
			for q: Dictionary in marks.frame()["traps"]:
				assert_false(plate.has_point(marks.fan.at(int(q["corner"]))), "%s: no sticker on it" % what)
			for way in marks.route.ahead():
				for n in range(1, way.size()):
					assert_eq(RaidBoardPostPlace._runs_in(plate, way[n - 1], way[n]), 0.0, "%s: not their way" % what)
	assert_gt(beside, 0, "it has to")


## The red line ends before a roadblock at the site, not on it; the plate of the site keeps off the cards in the hand.
func test_the_red_line_stops_before_a_roadblock() -> void:
	var ends := 0
	for raid: String in ["late", "middle", "last"]:
		var view := _view(raid, 1)
		view.event.off = true
		var marks := view.marks
		for f in range(1, view.model.frames.size(), 3):
			view.show_frame(f, true)
			if marks.frame()["phase"] in ["crew", "done"]:
				continue
			for way: Array in marks.frame()["routes"]:
				var px := marks.route.at_sign(marks.route._pixels(way), int(way[-1])) if way.size() > 1 else PackedVector2Array()
				if PencilShapes.length_of(px) < RaidBoardRoute.HEAD * 4.0 * marks.k():
					continue
				ends += 1
				for e: float in marks.frame()["roadblocks"]:
					assert_gt(px[-1].distance_to(marks.bar_at(int(e))[0]), RaidBoardRoute.HEAD * 0.4 * marks.k(), "%s %d: roadblock %d" % [raid, f, int(e)])
			for i in (view.model.data["sites"] as Array).size():
				var called: String = view.model.data["sites"][i]["name"]
				if marks.aimed_at(i) >= 0 and marks.heaps.life_px(called) > 0.0 and marks.later.has_area() and not marks._over_now:
					assert_false(marks.heaps.name_box(marks.site_pixel(i), called).intersects(marks.later.grow(4.0)), "%s %d: the plate is off the cards" % [raid, f])
	assert_gt(ends, 5)


## The place of the plate is looked for over several pictures: it is the one it would find at once, and then the plate goes there round its sign.
func test_the_plate_looks_for_its_place_over_several_pictures() -> void:
	var view := _view("close3", 7)
	var marks := view.marks
	var hq: String = view.model.data["targets"].back()["name"]
	var under := Vector2(0.0, RaidBoardHeaps.PLATE_AT * marks.look.site_px * marks.look.site_big * marks.k())
	var at_once := marks.heaps.name_box(Vector2.ZERO, hq)
	assert_gt(at_once.get_center().distance_to(under), at_once.size.y, "it has to go")
	marks._placed.clear()
	marks._glides = true  # as when the camera comes down
	assert_almost_eq(marks.heaps.name_box(Vector2.ZERO, hq).position.y, under.y, 0.5, "not found yet: under its sign")
	var turns := 0
	while marks._placed.is_empty() and turns < 100:
		marks._process(0.02)
		marks.heaps.name_box(Vector2.ZERO, hq)
		turns += 1
	assert_between(turns, 1, 20)
	for n in 60:
		marks._process(0.02)
		assert_gt(Vector2.ZERO.distance_to(Vector2.ZERO.clamp(marks.heaps.name_box(Vector2.ZERO, hq).position, marks.heaps.name_box(Vector2.ZERO, hq).end)), under.y * 0.9, "never over the sign")
	assert_almost_eq(marks.heaps.name_box(Vector2.ZERO, hq).position, at_once.position, Vector2.ONE * 0.1)


## Stickers of ours that lie in a stack on the red line go beside it, off each other; each is taken where it is seen and on its corner. One that hides nothing stays.
func test_a_stack_of_stickers_makes_way_for_the_red_line() -> void:
	var view := _view("late", 1)
	view.event.off = true
	view.framing.whole = true  # where the crossings are closest
	view.show_frame(1, true)
	view.marks._process(0.1)
	var marks := view.marks
	var r := marks.look.trap_px * marks.k()
	var way: Array = marks.frame()["routes"][0]
	var stack: Array[int] = []
	for n: float in way.slice(1, -1):
		for o in view.model.corners.size():
			if stack.is_empty() and o != int(n) and marks._at(o).distance_to(marks._at(int(n))) < r * RaidBoardFan.CLOSE and marks.route.off(marks._at(int(n))) < r:
				stack = [int(n), o]
	assert_eq(stack.size(), 2, "two crossings lie that close")
	var f := marks.frame().duplicate()
	f["traps"] = stack.map(func(n: int) -> Dictionary: return {"corner": float(n), "kind": "JAM", "cool": 0.0, "wired": false, "twin": false})
	marks.show_frame(view.model, f, true)
	assert_ne(marks.fan.off(stack[0]), Vector2.ZERO, "the one on the line goes aside")
	assert_gt(marks.fan.at(stack[0]).distance_to(marks.fan.at(stack[1])), r * 2.0, "they lie off each other")
	for n in stack:
		assert_gt(marks.route.off(marks.fan.at(n)), r, "off the red line")
		assert_lte(marks.fan.off(n).length(), r * 3.0)
		assert_eq(marks.corner_at(marks.fan.at(n)), n, "it is taken where it is seen")
		assert_eq(marks.spot_of(RaidBoardHands.target("corner", n)), marks.fan.at(n))
	f = f.duplicate()
	f["traps"] = [(f["traps"] as Array)[0]]
	marks.show_frame(view.model, f, true)
	assert_eq(marks.fan.off(stack[0]), Vector2.ZERO, "alone it lies on its corner")


## Whoever holds the site stands clear: their light, picture and name cover neither the ring of its sign nor a roadblock, a sticker or the red line.
func test_whoever_holds_the_site_covers_nothing() -> void:
	var seen := 0
	for q: Array in [["middle", 43], ["last", 37], ["first", 26], ["late", 65], ["gateplan", 1]]:
		var view := _view(q[0], q[1])
		view.show_frame(q[1], true)
		var marks := view.marks
		for i in (marks.model.data["sites"] as Array).size():
			if marks.aimed_at(i) < 0 or RaidBoardModel.who_at(marks.frame(), i) == "":
				continue
			seen += 1
			var at := marks.site_pixel(i)
			var foot := marks.foot_of(i, at)
			for box in marks._posts.boxes(i, foot, signf(foot.x - at.x)):
				assert_gte(at.distance_to(at.clamp(box.position, box.end)), marks.ring_r(i) * 1.3, "%s: off the ring" % q[0])
				for e: float in marks.frame()["roadblocks"]:
					assert_false(box.grow(-2.0).intersects(marks.bar_box(int(e))), "%s: off roadblock %d" % [q[0], int(e)])
				for t: Dictionary in marks.frame()["traps"]:
					assert_false(box.grow(-2.0).has_point(marks.fan.at(int(t["corner"]))), "%s: behind no sticker" % q[0])
				assert_gt(marks.route.off(box.get_center()), minf(box.size.x, box.size.y) * 0.4, "%s: off the red line" % q[0])
			view.show_frame(q[1], true)
			assert_almost_eq(marks.foot_of(i, at), foot, Vector2.ONE * 0.1, "%s: and stays there" % q[0])
	assert_gt(seen, 2)


## No sign lies on another, neither in a crowd nor from one crossing to the next: they stand beside each other, or a number says how many.
func test_no_sign_lies_on_another() -> void:
	for raid: String in ["late", "middle", "last", "panic", "marketday", "fell"]:
		var view := _view(raid, 0)
		view.event.off = true
		var marks := view.marks
		for f in range(1, view.model.frames.size(), 4):
			view.show_frame(f, true)
			if marks.frame()["phase"] in ["crew", "done"]:
				continue
			marks.heaps.advance(1.0)
			var laid := RaidBoardHeaps.laid(marks, (marks.frame()["units"] as Array).filter(func(u: Dictionary) -> bool: return not u["out"] and int(u["corner"]) >= 0))
			var shapes: Array[PackedVector2Array] = []
			for c: int in laid:
				for q: Array in laid[c]:
					shapes.append(RaidBoardGlyphs.unit_shape(q[0]["kind"], marks.heaps.at(c) + q[2], marks.look.unit_px * marks.k() * q[3] * marks._size_of(q[0])))
			for a in shapes.size():
				for b in range(a + 1, shapes.size()):
					for over in Geometry2D.intersect_polygons(shapes[a], shapes[b]):
						assert_lt(PencilShapes.bounds(over).get_area(), 4.0, "%s %d" % [raid, f])


## Two kinds that have no room along the street stand side by side, both whole, where a place is free: off all other heaps and off what is yours.
func test_a_second_kind_stands_beside_the_first() -> void:
	var seen := 0
	for q: Array in [["middle", 43], ["late", 56], ["late", 65], ["panic", 6], ["marketday", 5], ["last", 37]]:
		var view := _view(q[0], q[1])
		var marks := view.marks
		var units: Array = (marks.frame()["units"] as Array).filter(func(u: Dictionary) -> bool: return not u["out"] and int(u["corner"]) >= 0)
		var laid := RaidBoardHeaps.laid(marks, units)
		for c: int in laid:
			if (laid[c] as Array).size() != 2:
				continue
			var l := [laid[c][1][4], laid[c][0][4]]
			var alone := RaidBoardHeaps._beside(marks, c, l, marks.look.unit_px * marks.k(), {})
			if alone.is_empty():
				continue
			seen += 1
			assert_false(RaidBoardHeaps.is_mark(alone[0][3]), "it is no small mark")
			var box: Rect2 = marks.heaps._boxes([alone[0]])[0]
			box.position += marks._at(c)
			assert_true(Rect2(Vector2.ZERO, view.size).encloses(box))
			for o in marks.heaps.ours():
				assert_false(o.intersects(box), "%s %d: not on what is yours" % q)
			var full := {}
			for way in 4:
				full[1000 + way] = [Rect2(marks._at(c) - Vector2.ONE * 300.0, Vector2.ONE * 600.0)]
			assert_true(RaidBoardHeaps._beside(marks, c, l, marks.look.unit_px * marks.k(), full).is_empty(), "no place, then it is a mark as before")
	assert_gt(seen, 0)


## Who holds a site at the upper edge stands beside its sign, all of them in the picture under the bar.
func test_a_light_at_the_upper_edge_stands_beside_its_sign() -> void:
	var view := _view("late", 56)
	var marks := view.marks
	var other := -1
	for i in (view.model.data["sites"] as Array).size():
		if marks.aimed_at(i) < 0:
			other = i
			break
	assert_gte(other, 0)
	var mid := view.size * 0.5
	assert_almost_eq(marks.foot_of(other, mid).x, mid.x, 0.01, "over it, where there is room")
	var high := Vector2(mid.x, marks._post_room().position.y + 20.0 * marks.k())
	var foot := marks.foot_of(other, high)
	assert_gt(absf(foot.x - high.x), marks.site_r(other))
	assert_gte(foot.y - marks.look.beacon_px * marks.k() * RaidBoardHeaps.LAMP.y, marks._post_room().position.y - 0.01, "none of it is under the bar")
