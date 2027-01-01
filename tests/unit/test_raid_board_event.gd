extends RaidBoardCase
## The raid board's screen, tier fast: how a frame plays out, with the camera down in the street or from above, and what a press does to it.


func test_a_loop_leans_with_those_in_it_and_crosses_none() -> void:
	var view := _open("turn")
	var body := view.stage.px(view.look.body_high * view.stage.bulk)
	var pts := PackedVector2Array([Vector2.ZERO, Vector2(3.0, 1.2) * body, Vector2(6.0, 2.4) * body])
	var box := view.marks._clear_of(pts)
	assert_almost_eq(float(view.marks._leans["angle"]), Vector2(6.0, 2.4).angle(), 0.01)
	var line := view.marks._loop_line(box, 3)
	for p in pts:
		for q: Vector2 in RaidBoardMarks.LOOP_CLEARS:
			assert_true(Geometry2D.is_point_in_polygon((p + q * body) * 0.98 + box.get_center() * 0.02, line), "%s of the one at %s" % [q, p])
	var half: Vector2 = view.marks._leans["half"]
	assert_lt(half.x * half.y, box.size.x * box.size.y * 0.25 * 0.8, "it lies closer than an upright one")


func test_a_hit_plays_when_something_strikes_and_leaves_the_same_end() -> void:
	for q: Array in [["turn", "FOAM"], ["turn", "FIRE"], ["orders", "JAM"], ["orders", "ORDERS"], ["dark", "DARK"], ["drop", "BOX"], ["wall", "WALL"]]:
		var view := _open(q[0])
		var m := view.model
		var struck := func(n: int) -> bool:
			return n > 0 and RaidBoardHits.between(m.frames[n - 1], m.frames[n]).any(func(h: Dictionary) -> bool: return h["kind"] == q[1])
		var i := -1
		for n in m.frames.size():
			if i < 0 and struck.call(n):
				i = n
		assert_gt(i, 0, "%s strikes in that raid" % q[1])
		view.show_frame(i - 1, true)
		view.show_frame(i)
		view.settle()
		assert_true(view.marks.hits.striking(), "%s has its moment" % q[1])
		for n in 90:
			view.marks.hits.advance(0.05)
		assert_false(view.marks.hits.striking(), "and it passes")
		assert_eq(view.marks.hits.kick, Vector2.ZERO, "the camera is back where it was")
		view.show_frame(i, true)
		assert_false(view.marks.hits.striking(), "a jump shows only the end")


func test_reduced_motion_has_no_hits() -> void:
	var was := Settings.reduce_motion
	Settings.reduce_motion = true
	var view := _open("turn")
	view.show_frame(_frame_with(view.model, func(f: Dictionary) -> bool: return not (f["foams"] as Array).is_empty()))
	assert_false(view.marks.hits.striking())
	Settings.reduce_motion = was


func test_a_model_walks_by_the_way_it_covers_and_every_part_has_a_pose() -> void:
	var rest := RaidBoardPoses.rest()
	var walking := rest.merged({"gait": 1.0, "go": 1.0}, true)
	var caught := rest.merged({"hit": 1.0, "ram": 1.0, "t": 0.3}, true)
	for kind: String in RaidBoardFigures.MODELS:
		var model: Node3D = (RaidBoardFigures.MODELS[kind] as PackedScene).instantiate()
		var moved := 0
		var built := {}
		for part: Node3D in model.get_children():
			built[part.name] = part.position
		var stands := RaidBoardRig.solve(kind, built, rest, {})
		var walks := RaidBoardRig.solve(kind, built, walking, {})
		for part: Node3D in model.get_children():
			for at: Dictionary in [stands, walks, RaidBoardRig.solve(kind, built, caught, {})]:
				assert_true((at[part.name] as Transform3D).is_finite(), "%s %s" % [kind, part.name])
			moved += int(not (walks[part.name] as Transform3D).is_equal_approx(stands[part.name]))
		assert_gt(moved, 1, "%s moves its parts as it walks" % kind)
		assert_false(RaidBoardPoses.root(kind, caught).is_equal_approx(RaidBoardPoses.root(kind, rest)), "%s takes the blow" % kind)
		model.free()


func test_a_unit_that_is_out_breaks_into_digits() -> void:
	var view := _open("wall")
	var out_in := func(f: Dictionary) -> int: return (f["units"] as Array).filter(func(u: Dictionary) -> bool: return u["out"]).size()
	var had: int = out_in.call(view.model.frames[0])
	var i := _frame_with(view.model, func(f: Dictionary) -> bool: return out_in.call(f) > had)
	view.event.off = true  # from the map: who stands streets away from the container breaks only there
	view.show_frame(i - 1, true)
	view.show_frame(i, true)
	assert_eq(view.stage.bits.flying(), 0, "shown at once, nothing flies")
	view.show_frame(i - 1, true)
	view.show_frame(i)
	view.settle()
	assert_eq(view.stage.bits.flying(), 0, "they stand until the container is down")
	view.marks._process(view.stage.props.boxes.takes * 0.98)
	assert_eq(view.stage.bits.flying(), 0, "and are seen under it to the last")
	view.marks._process(view.stage.props.boxes.takes * 0.03)
	for q in had + 20:  # who stands streets away breaks after them, one by one
		view.marks._process(view.look.number(&"DROP_NEXT"))
	assert_eq(view.stage.bits.flying(), int(out_in.call(view.model.frames[i])) - had, "a burst for each")
	view.stage.bits._process(10.0)
	assert_eq(view.stage.bits.flying(), 0, "and it ends")
	var truck: Node = autofree((RaidBoardFigures.MODELS["TRUCK"] as PackedScene).instantiate())
	assert_eq(RaidBoardBits.surface_of(truck.get_children(), 40).size(), 40)


func test_a_raid_ends_with_their_report() -> void:
	for raid: String in ["found", "burned"]:
		var view := _open(raid)
		var last := _frame_with(view.model, func(f: Dictionary) -> bool: return f["phase"] == "done")
		view.show_frame(last)
		assert_null(view.report.paper, "first they get there")
		view.marks._process(view.look.rush_seconds)
		for n in 60:
			view._process(0.05)
		assert_not_null(view.report.paper)
		view.report.complete_motion()
		assert_eq(view.report.sticker != null, raid == "burned", "our sticker is on it only when all was burned")
		assert_eq(view.marks._lost.size(), 1 if raid == "found" else 0, "the site is crossed out when they found something")
		view.show_frame(last - 1, true)
		assert_null(view.report.paper, "a step back takes it away")


func test_the_raid_is_entered_from_the_map() -> void:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = SCREEN
	view.open(RaidBoardModel.read(DIR + "raid_first.json", _city), 0, true)
	assert_eq(view.stage.camera.yaw_deg, view.look.arrive_from.x)
	assert_true(RaidBoardMarks.ROUTES in view.marks.missing and RaidBoardMarks.PIECES in view.marks.missing, "first the city, with only the raided site marked")
	view._process(view.look.arrive_seconds)
	assert_almost_eq(view.stage.camera.yaw_deg, view.look.yaw_deg, 0.01)
	assert_eq(view.stage.nearer(), 1.0)
	assert_eq(view.marks.modulate.a, 1.0)


func test_what_a_blow_throws_up_settles_and_goes_and_the_street_stays_cracked_until_it_heals() -> void:
	var debris := RaidBoardDebris.new(RaidBoardView.LOOK)
	add_child_autofree(debris)
	debris.dust(Vector3.ZERO)
	debris.throw(Vector3.ZERO, 6, "WALL")
	debris.throw(Vector3.ZERO, 3, "FOAM")
	debris.crack(4, Vector3.ZERO, false)
	assert_eq(debris.get_child_count(), 11, "a cloud, nine pieces and a crack")
	for i in ceili((RaidBoardDebris.LIE + RaidBoardDebris.GO + RaidBoardDebris.STAY + 0.5) / 0.05):
		debris.advance(0.05)
	await get_tree().process_frame
	assert_eq(debris.get_child_count(), 1, "only the crack is left")
	debris.heal(4)
	await get_tree().process_frame
	assert_eq(debris.get_child_count(), 0)


func test_a_close_look_goes_down_into_the_street_and_the_map_stays_from_above() -> void:
	var view := _open("turn")
	var look: RaidBoardLookData = view.look
	view.settle()
	assert_eq([view.stage.low, view.stage.bulk, view.stage.camera.pitch_deg], [0.0, 1.0, look.pitch_deg], "the map is seen from above")
	var on := view.stage.pixel(view.model.corners[0])
	for i in look.look_steps.size():
		view.look_closer(on, true)
		view._process(look.zoom_seconds)
	assert_eq([view.stage.low, view.stage.camera.pitch_deg], [1.0, look.low_pitch], "the last step is down in the street")
	assert_almost_eq(view.stage.figures.bulk, look.low_bulk, 0.001, "things fit the street there")
	for i in look.look_steps.size():
		view.look_closer(on, false)
		view._process(look.zoom_seconds)
	assert_eq([view.stage.low, view.stage.camera.yaw_deg], [0.0, look.yaw_deg], "and back")


func test_a_close_look_shows_the_trap_with_whom_it_meets_and_the_combo_clear_of_the_panels() -> void:
	var looks := 0
	for raid: String in ["turn", "dark", "orders", "drop"]:
		var view := _open(raid)
		for i in range(1, view.model.frames.size()):
			var f: Dictionary = view.model.frames[i]
			var n := RaidBoardView.sprung_corner(view.model.frames[i - 1], f)
			if n < 0:
				continue
			view.show_frame(i - 1, true)
			view.show_frame(i)
			var area := view.event.area(view._frame, view.model.corners[n], n)
			var who := (f["units"] as Array).filter(func(u: Dictionary) -> bool: return not u["out"] and int(u["corner"]) >= 0)
			var near := who.any(func(u: Dictionary) -> bool: return view.model.corners[int(u["corner"])].distance_to(view.model.corners[n]) < NEAR_TRAP)
			if who.is_empty():
				continue
			looks += 1
			if near:
				assert_true(area.has_point(view.model.corners[n]), "%s %d: the trap is in it" % [raid, i])
			if (f["jams"] as Array).any(func(z: Dictionary) -> bool: return int(z["at"]) == n):  # a JAM meets the traffic: its junction is the middle
				assert_lt(area.get_center().distance_to(view.model.corners[n]), minf(area.size.x, area.size.y) * 0.25, "%s %d: the junction is the middle" % [raid, i])
			else:
				assert_true(who.any(func(u: Dictionary) -> bool: return area.has_point(view.marks.out_from_under(view.model.corners[int(u["corner"])], int(u["corner"])))), "%s %d: and a unit" % [raid, i])
			view.settle()
			var c := view.marks._circled()
			if not c.is_empty():
				assert_true(view.stage.room().grow(1.0).encloses(view.marks._loop_of(c)), "%s %d: its loop is clear of the panels" % [raid, i])
	assert_gt(looks, 3)


func test_up_close_every_machine_stands_on_a_street_of_its_corner() -> void:
	var view := _open("turn")
	var marks := view.marks
	for u: Dictionary in view._frame["units"]:
		if u["out"] or int(u["corner"]) < 0:
			continue
		var home := view.model.corners[int(u["corner"])]
		var on := marks._on_street(home + Vector2(37, 53), int(u["corner"]))
		var least := INF
		for i in (view.model.data["streets"] as Array).size():
			var line := view.model.course(i)
			for k in line.size() - 1:
				least = minf(least, Geometry2D.get_closest_point_to_segment(on, line[k], line[k + 1]).distance_to(on))
		assert_lt(least, view.look.road_half, "unit %d" % int(u["id"]))


## A roadblock that is broken gets its own close look, stands until the last blow lands, and its pieces lie where it was.
func test_a_ram_is_seen_close() -> void:
	var view := _open("wall")
	view.show_frame(5, true)
	view.show_frame(6)
	assert_eq(view._goal, 1.0, "the camera goes there")
	view.settle()
	var debris := view.stage.props.debris
	assert_true(view.stage.props.walls.standing.has(37), "it stands while the truck runs up")
	for i in 60:
		view.stage.props.advance(0.05, 1.0)
	assert_false(view.stage.props.walls.standing.has(37), "it is broken")
	var from := view.stage.props.at_street(37)
	assert_gt(debris._stones.size(), 0)
	for q: Dictionary in debris._stones:
		assert_gte((q["node"] as Node3D).position.y, from.y - 0.01, "nothing falls through the street")


func test_fire_and_foam_reach_a_place_when_they_say() -> void:
	var view := _open("turn")
	var m := view.model
	var fx := view.stage.effects
	var f := _frame_with(m, func(q: Dictionary) -> bool: return not (q["fires"] as Array).is_empty())
	assert_eq(fx.fire_at(m.corners[81]), -INF, "no fire yet")
	view.show_frame(f - 1, true)
	assert_gt(fx.foam_at(m.corners[81]), 60.0, "a jump shows the foam as it is in the end")
	view.show_frame(f)
	view.settle()
	var hits := view.marks.hits
	assert_almost_eq(fx.fire_at(m.corners[81]), -1.2, 0.01, "the scout: 0.4 s for the car, 0.8 s for the street")
	assert_almost_eq(fx.fire_at(m.corners[90]) - fx.fire_at(m.corners[81]), -1.96, 0.1, "the troopers two seconds later: the camera is with them by then")
	assert_eq(fx.fire_at(m.corners[114]), -INF, "it does not come there")
	for u: Dictionary in m.frames[f]["units"]:
		if int(u["hold"]) > 0:
			assert_almost_eq(hits._reached[int(u["id"])], view.marks.since(u), 0.001, "the blow is when the fire is where unit %d stands" % int(u["id"]))
	for i in 14:
		fx._sweep(0.1)
		hits.advance(0.1)
	assert_almost_eq(fx.fire_at(m.corners[81]), 0.2, 0.01)
	assert_true(hits.jolt(0) > 0.0, "and it has the scout")
	assert_lt(hits.jolt(1), 0.01, "not yet a trooper")
	var last := -1.0
	for metres in range(0, 400, 10):
		assert_gte(fx.takes("FIRE", metres), last, "a front never runs back")
		last = fx.takes("FIRE", metres)
	view.show_frame(f, true)
	assert_gt(fx.fire_at(m.corners[90]), 60.0, "and at once, when it is not waited for")


func test_cues_hang_on_facts_and_a_frame_plays_out_once() -> void:
	var cues := RaidBoardCues.new()
	cues.begin([{"on": "called", "do": "look"}, {"on": "contact", "after": -0.5, "do": "hush"}, {"on": "contact", "do": "spring"}, {"on": "last", "do": "out"}])
	assert_eq(cues.take()["do"], "look")
	assert_true(cues.take().is_empty(), "nobody knows yet when it reaches anybody")
	cues.know("contact", 1.0)
	cues.advance(0.45)
	assert_true(cues.take().is_empty())
	cues.advance(0.1)
	assert_eq(cues.take()["do"], "hush", "half a second before it")
	cues.know("contact", 0.1)
	cues.advance(0.11)
	assert_eq(cues.take()["do"], "spring", "what is still to come may come sooner")
	cues.know("contact", 5.0)
	assert_true(cues.is_so("contact"), "what is past stays so")
	assert_true(cues.running())
	cues.know("last")
	assert_eq(cues.take()["do"], "out")
	assert_false(cues.running())
	assert_eq(RaidBoardView.LOOK.validate(), [] as Array[String], "the lists of the look are whole")
	assert_eq(RaidBoardCues.faults({&"A": [{"on": "noon", "do": "out"}], &"B": [{"on": "called", "do": "look", "look": "moon"}]}).size(), 3, "a fact and a look there are not, and one that never plays out")


func test_a_combo_is_played_in_the_order_of_what_happens() -> void:
	var view := _open("turn")
	var i := _frame_with(view.model, func(f: Dictionary) -> bool: return not (f["combos"] as Array).is_empty())
	view.show_frame(i - 1, true)
	watch_signals(view)
	view.show_frame(i)
	assert_true(view._waits, "first the camera")
	assert_true(view.marks.frame()["did"] != "trap_sprung")
	_run_on(view, 3.0, func() -> bool: return not view._waits)
	assert_almost_eq(view.size.x / view.stage.px(1.0), 340.0, 2.0, "it goes off when both can be seen")
	assert_eq(_held_by(view, 0), "FOAM", "nothing has reached it yet")
	_run_on(view, 3.0, func() -> bool: return _held_by(view, 0) == "FIRE")
	assert_ne(_held_by(view, 1), "FIRE", "the others stand in the foam yet")
	_run_on(view, 4.0, func() -> bool: return [1, 3, 4].any(func(id: int) -> bool: return _held_by(view, id) == "FIRE"))
	assert_false((view.marks.get_node("ComboName") as RaidSticker).visible, "first the blows, then the name of it all")
	assert_lt(_run_on(view, 1.0, func() -> bool: return [1, 3, 4].all(func(id: int) -> bool: return _held_by(view, id) == "FIRE")), view.look.number(&"PEAK_STANDS"), "all of them at once")
	assert_almost_eq(_run_on(view, 1.0, func() -> bool: return (view.marks.get_node("ComboName") as RaidSticker).visible), 0.0, 0.05, "on the very blow that takes the last of them")
	assert_eq(view.marks._edges.size(), 0, "then the loop")
	assert_almost_eq(_run_on(view, 1.0, func() -> bool: return view.marks._edges.size() > 0), view.look.loop_after, 0.05)
	assert_signal_not_emitted(view, "played_out")
	_run_on(view, 6.0, func() -> bool: return not view.cues.running())
	assert_signal_emit_count(view, "played_out", 1)
	assert_eq(view._goal, 0.0, "and the camera goes back")
	for id: int in [0, 1, 3, 4]:
		assert_eq(_held_by(view, id), "FIRE", "unit %d" % id)


func test_under_a_name_the_flash_is_gone_what_the_blow_did_stands_and_the_loop_steps_back() -> void:
	var view := _open("turn")
	var i := _frame_with(view.model, func(f: Dictionary) -> bool: return not (f["combos"] as Array).is_empty())
	view.show_frame(i - 1, true)
	view.show_frame(i)
	var debris := view.stage.props.debris
	_run_on(view, 8.0, func() -> bool: return view.marks._named != null and view.marks._named.visible)
	assert_true(debris.still, "a name stands")
	debris.flash(Vector3.ZERO, 1.0)
	debris.sparks(Vector3.ZERO, 3, Vector3.RIGHT)
	debris.rim(Vector3.ZERO, Vector3.RIGHT, Vector3.BACK)
	var light: Dictionary = debris._flashes.back()
	var dust: Dictionary = debris._clouds.back()
	var spark: Dictionary = debris._showers.back()
	_run_on(view, 1.0, func() -> bool: return view.marks._edges.size() > 0)
	var mark := view.marks._call.mark(view.marks._edges.keys()[0])
	assert_eq(mark.modulate.a, 1.0, "the loop is there to be seen")
	assert_eq(mark.width_share, view.look.loop_thin)
	_run_on(view, view.look.loop_stands + view.look.loop_fades + 0.05, func() -> bool: return false)
	assert_almost_eq(mark.modulate.a, view.look.loop_rest, 0.001, "and steps back")
	assert_true(debris.still)
	assert_false(debris._flashes.has(light), "its flash was short")
	assert_true(debris._clouds.has(dust))
	assert_lt(float(dust["t"]) / view.look.dust_seconds, 0.3, "the dust stands")
	assert_true(debris._showers.has(spark))
	assert_lt(float(spark["t"]), RaidBoardDebris.SPARKING, "its sparks are in the air")
	_run_on(view, 6.0, func() -> bool: return not view.marks.named())
	assert_false(debris.still, "with the name it goes on")
	_run_on(view, view.look.dust_seconds + 0.1, func() -> bool: return false)
	assert_false(debris._clouds.has(dust))


func test_a_press_finishes_what_plays() -> void:
	var view := _open("turn")
	var i := _frame_with(view.model, func(f: Dictionary) -> bool: return not (f["combos"] as Array).is_empty())
	view.show_frame(i - 1, true)
	watch_signals(view)
	view.show_frame(i)
	_run_on(view, 0.3)
	view.go.pressed.emit()
	assert_signal_not_emitted(view, "go_pressed", "the press shows the end of this one")
	assert_signal_emit_count(view, "played_out", 1)
	assert_false(view.cues.running() or view._waits)
	assert_true((view.marks.get_node("ComboName") as RaidSticker).visible)
	for u: Dictionary in view.model.frames[i]["units"]:
		if int(u["corner"]) >= 0 and int(u["hold"]) > 0:
			assert_true(view.stage.room().grow(1.0).has_point(view.stage.pixel(view.marks._spots[int(u["id"])])), "all it caught are in the picture")
	assert_eq(view.marks._edges.size(), 2, "a loop round each group")
	view.go.pressed.emit()
	assert_signal_emitted(view, "go_pressed")


## STEP is gone while the camera is down; once the name stands a press anywhere goes on; with the map it is there again.
func test_step_is_gone_at_an_event_and_a_press_anywhere_goes_on() -> void:
	var view := _open("turn")
	var i := _frame_with(view.model, func(f: Dictionary) -> bool: return not (f["combos"] as Array).is_empty())
	view.show_frame(i - 1, true)
	watch_signals(view)
	view.show_frame(i)
	_run_on(view, 6.0, view.told)
	assert_true((view.marks.get_node("ComboName") as RaidSticker).visible, "its name is down")
	assert_true(view.cues.running(), "and the rest still plays")
	_run_on(view, view.look.go_back + 0.1)
	assert_true(view.cues.running())
	assert_eq(view.go.modulate.a, 0.0, "no ghost of STEP in the picture")
	assert_eq(view.go.mouse_filter, Control.MOUSE_FILTER_IGNORE, "nor anything to hit there")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = view.go.get_global_rect().get_center()
	view._gui_input(press)
	assert_signal_emit_count(view, "go_pressed", 1, "one press goes on")
	view.go.pressed.emit()
	assert_signal_emit_count(view, "go_pressed", 2, "and so does the key")
	_run_on(view, 12.0, func() -> bool: return not view.is_down() and view.go.modulate.a >= 1.0)
	assert_eq(view.go.modulate.a, 1.0, "it is back with the map")
	assert_eq(view.go.mouse_filter, Control.MOUSE_FILTER_STOP)


func test_the_camera_goes_down_on_the_press_that_springs_the_trap() -> void:
	var view := _open("turn")
	var i := _frame_with(view.model, func(f: Dictionary) -> bool: return f["did"] == "trap_sprung")
	view.show_frame(i - 2, true)
	view.show_frame(i - 1)
	_run_on(view, 3.0, func() -> bool: return not view.cues.running())
	assert_false(view.at_event(), "nobody has pressed: it stays the map")
	assert_eq(view.stage.near(), 0.0)
	var n := RaidBoardView.sprung_corner(view.model.frames[i - 1], view.model.frames[i])
	view.show_frame(i)
	assert_true(view.at_event() and view._waits, "first the camera")
	_run_on(view, 3.0, func() -> bool: return view.stage.near() >= 1.0 or not view._waits)
	assert_true(view.stage.stickers.visible and view.stage.stickers._lie.has(n), "the sticker lies there until it goes off")
	_run_on(view, 2.0, func() -> bool: return not view._waits)
	_run_on(view, 0.04)
	assert_false(view.stage.stickers._lie.has(n), "and it is off the road")
	_run_on(view, 1.0, func() -> bool: return view.stage.near() >= 1.0)
	assert_false((view.stage._meshes["plan"] as Node3D).visible, "no blueprint in the picture")


func test_a_click_that_ends_what_plays_takes_the_trap_it_is_on() -> void:
	var view := _open("two")
	view.show_frame(1, true)
	view.show_frame(2)
	view._process(0.05)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var trap := RaidBoardHands.target("corner", int(view.model.frames[2]["reaches"][0]["trap"]))
	click.position = view.marks.spot_of(trap)
	watch_signals(view)
	view._gui_input(click)
	assert_signal_emitted_with_parameters(view, "played", [{"do": "spring", "trap": int(trap["id"])}])


func test_a_click_on_the_street_only_ends_what_plays() -> void:
	var view := _open("two")
	view.show_frame(1, true)
	view.show_frame(2)
	view._process(0.05)
	assert_eq(view.wanted(Vector2(4, 4)), RaidBoardHands.NOTHING)
	watch_signals(view)
	view.take(RaidBoardHands.NOTHING)
	assert_signal_not_emitted(view, "played")


func test_the_last_event_of_a_raid_is_seen_from_close_and_then_its_end() -> void:
	var view := _open("two")
	view.show_frame(2, true)
	view.show_frame(3)
	view.show_frame(5, true)
	view.show_frame(6)
	assert_eq(view.what()["name"], &"WIPEOUT")
	assert_true(view.at_event(), "the second one of this raid, and the one that decides it")
	_run_on(view, 6.0, view.told)
	assert_false(view._door, "first this")
	_run_on(view, 6.0, func() -> bool: return view._door)
	assert_true(view._door, "then the door")
	assert_eq(view._in, 1.0, "straight from there, not over the map")
	_run_on(view, 12.0, func() -> bool: return view.phase == RaidBoardPart.REPORT)
	assert_eq(view.phase, RaidBoardPart.REPORT)


func test_the_board_shows_the_same_whatever_comes_next() -> void:
	var one := _open("two")
	var other := _open("two")
	for i: int in [2, 5]:  # the recording springs a trap after both of these steps
		assert_eq(one.model.frames[i + 1]["did"], "trap_sprung")
		other.model.frames = one.model.frames.slice(0, i + 1)  # the player has not done anything yet
		for view: RaidBoardView in [one, other]:
			view.show_frame(i - 1, true)
			view.show_frame(i)
		for seconds: float in [0.5, 1.5]:
			for view: RaidBoardView in [one, other]:
				_run_on(view, seconds)
			assert_eq(one.stage.camera.target, other.stage.camera.target, "the camera")
			assert_eq(one.at_event(), other.at_event())
			assert_eq(one.phase, other.phase)
			assert_eq(one.what(), other.what())
			assert_eq(one.marks.caught, other.marks.caught)


func test_with_reduced_motion_a_frame_is_there_at_once_and_plays_out_too() -> void:
	var was := Settings.reduce_motion
	Settings.reduce_motion = true
	var view := _open("turn")
	watch_signals(view)
	view.show_frame(_frame_with(view.model, func(f: Dictionary) -> bool: return not (f["combos"] as Array).is_empty()))
	assert_eq(_held_by(view, 0), "FIRE")
	assert_true((view.marks.get_node("ComboName") as RaidSticker).visible)
	assert_eq(view.stage.nearer(), 1.0)
	_run_on(view, view.look.tick_seconds + 0.1)
	assert_signal_emit_count(view, "played_out", 1)
	Settings.reduce_motion = was
