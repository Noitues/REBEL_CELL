extends GutTest
## The slow-burn raid board (look B2), tier fast: one flow test for the screen on a recorded raid of the browser build.
## It opens, every frame can be shown, the pieces in hand follow the frame, a trap in hand is set down where the
## player points, and the view never changes the raid it draws.

const DIR := "res://tools/raid_board_lab/fixtures/"
const SCREEN := Vector2(1280, 720)
## With a unit this near (metres) a trap's close look has the trap in it as well; else it is with whom it caught.
const NEAR_TRAP := 235.0

static var _city: RaidBoardCity


func before_all() -> void:
	_city = RaidBoardCity.read(DIR + "city.json")


func after_all() -> void:
	_city = null


func _open(raid: String) -> RaidBoardView:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = SCREEN
	view.open(RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city, RaidBoardBook.read(DIR + "book.json")))
	return view


func _frame_with(m: RaidBoardModel, ok: Callable) -> int:
	for i in m.frames.size():
		if ok.call(m.frames[i]):
			return i
	return -1


func test_a_recorded_raid_plays_through_on_the_board() -> void:
	var view := _open("first")
	var before := hash(view.model.data)
	for i in view.model.frames.size():
		view.show_frame(i)
		await get_tree().process_frame
	assert_eq(view.model.frames.back()["phase"], "done", "the record ends with the raid")
	assert_false(view.go.visible, "nothing left to press")
	assert_eq(hash(view.model.data), before, "the board only draws")


func test_every_street_of_the_raid_is_on_the_free_part_of_the_screen() -> void:
	for raid: String in ["first", "middle", "last"]:
		var view := _open(raid)
		view.framing.whole = true  # as the wheel does; what the raid is about has a nearer picture (test below)
		view.show_frame(0, true)
		var k := SCREEN.y / 1080.0
		var s := view.look.safe * k
		var room := Rect2(s.x, s.y, SCREEN.x - s.x - s.z, SCREEN.y - s.y - s.w).grow(1.0)
		for c in view.model.corners:
			assert_true(room.has_point(view.stage.pixel(c)), "%s: corner %s in the safe room" % [raid, c])
		var p := view.model.corners[0]
		assert_almost_eq(view.stage.city_point(view.stage.pixel(p)), p, Vector2.ONE, "pointing finds the corner again")


func test_a_trap_in_hand_goes_to_the_slot_under_the_pointer() -> void:
	var view := _open("first")
	var i := _frame_with(view.model, func(f: Dictionary) -> bool:
		return f["phase"] == "plan" and not (f["slots"] as Array).is_empty() and int(f["stock"]["traps"]["FIRE"]) > 0)
	assert_gt(i, -1, "a planning frame with a CAR FIRE in hand")
	view.show_frame(i, true)
	watch_signals(view)
	var slot := int(view.model.frames[i]["slots"][0])
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = view.stage.pixel(view.model.corners[slot])
	view._gui_input(click)
	assert_signal_not_emitted(view, "played", "nothing in hand yet")
	var card: RaidBoardCard = view.cards["FIRE"]
	card.button_pressed = true
	card.pressed.emit()
	view._gui_input(click)
	assert_signal_emitted_with_parameters(view, "played", [{"do": "trap", "kind": "FIRE", "corner": slot}])
	view.go.pressed.emit()
	assert_signal_emitted(view, "go_pressed")


func test_the_evidence_bands_follow_the_marks() -> void:
	var m := RaidBoardModel.read(DIR + "raid_first.json", _city)
	var bands: Array = m.data["bands"]
	assert_eq(m.band(int(m.data["evidence"])), 0, "nothing burned")
	assert_eq(m.band(int(bands[0])), 1, "on the first mark")
	assert_eq(m.band(0), 5, "all burned")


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


func test_masses_of_fire_stand_apart_and_no_two_neighbours_are_as_high() -> void:
	var view := _open("turn")
	var fx := view.stage.effects
	var before := -1.0
	for n: int in range(1, 60):
		var kinds := range(view.look.hearth_flames).map(func(k: int) -> float: return fx._kind(n, k))
		var great := kinds.filter(func(q: float) -> bool: return q >= 3.0)
		assert_eq(great.size(), 1 if fx._massive(n) else 0)
		assert_eq(kinds.count(2.0), 2 if fx._massive(n) else 0)
		assert_gt(kinds.count(1.0), 0, "small ones everywhere")
		assert_gt(kinds.count(fx.MAP_ONLY), 0, "the others are there on the map only")
		if fx._massive(n):
			assert_false(fx._massive(n + 1) or fx._massive(n + 2), "the street is seen between them")
			assert_gt(absf(float(great[0]) - before), 0.2)
			before = great[0]


func test_a_file_that_is_no_raid_is_refused() -> void:
	assert_null(RaidBoardModel.read(DIR + "city.json", _city))
	assert_null(RaidBoardCity.read(DIR + "raid_first.json"))
	assert_null(RaidBoardModel.read(DIR + "missing.json", _city))


func test_a_sprung_trap_becomes_a_thing_in_the_city() -> void:
	var view := _open("turn")
	var i := _frame_with(view.model, func(f: Dictionary) -> bool: return not (f["foams"] as Array).is_empty())
	view.show_frame(i - 1, true)
	var waits := (view.model.frames[i - 1]["traps"] as Array).filter(func(t: Dictionary) -> bool: return t["kind"] == "FIRE").size()
	assert_eq(waits, 1)
	assert_eq(view.stage.effects.get_child_count(), waits, "of the traps that wait only a CAR FIRE is more than a sticker: its car")
	assert_false((view.stage.effects._parked.values()[0] as Node3D).visible, "and none of it on the map")
	view.show_frame(i)
	view.settle()
	assert_true((view.stage.effects._parked.values()[0] as Node3D).visible, "down in the street it stands there")
	assert_eq(view.stage.effects.get_child_count(), waits + 1, "the foam")
	assert_eq(view.stage.near(), 1.0, "the first trap of a turn has its close look")
	assert_null(view.marks.get_node_or_null("ComboName"))
	i = _frame_with(view.model, func(f: Dictionary) -> bool: return not (f["combos"] as Array).is_empty())
	view.show_frame(i)
	view.settle()
	assert_eq((view.marks.get_node("ComboName") as RaidSticker).text, "FLASHOVER", "a combo's name is a sticker")
	var fx := view.stage.effects
	assert_eq(fx._stains.size(), 1, "the skin of the foam it burnt stays on the street")
	var out := i
	while not (view.model.frames[out]["fires"] as Array).is_empty():
		out += 1
		view.show_frame(out)
	view.settle()
	assert_eq(fx._stains.size(), 2, "and so does its soot")
	view.show_frame(i - 1, true)
	assert_eq(fx._stains.size(), 0, "but not before it was there")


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


func test_the_other_traps_leave_their_objects_and_a_rammed_wall_goes() -> void:
	for q: Array in [["dark", "dark", 1], ["orders", "jams", 2]]:  # a sign; a sign and its traffic
		var view := _open(q[0])
		var i := _frame_with(view.model, func(f: Dictionary) -> bool: return not (f[q[1]] as Array).is_empty())
		view.show_frame(i - 1, true)
		var had := view.stage.props.get_child_count() + view.stage.props.jam.get_child_count()
		view.show_frame(i)
		view.settle()
		assert_eq(view.stage.props.get_child_count() + view.stage.props.jam.get_child_count() - had, q[2], q[1])
	var view := _open("wall")
	var gone := -1
	var i := _frame_with(view.model, func(f: Dictionary) -> bool: return (f["units"] as Array).any(func(u: Dictionary) -> bool: return int(u["smash"]) >= 0))
	for u: Dictionary in view.model.frames[i]["units"]:
		gone = maxi(gone, int(u["smash"]))
	view.show_frame(i, true)
	assert_not_null(view.stage.props.walls.get_node_or_null("Wall%d" % gone))
	i = _frame_with(view.model, func(f: Dictionary) -> bool: return not (f["roadblocks"] as Array).has(float(gone)))
	view.show_frame(i)
	view.settle()  # the camera is there
	view.stage.props.advance(view.look.ram_charge + 0.1, 0.0)
	await get_tree().process_frame
	assert_null(view.stage.props.walls.get_node_or_null("Wall%d" % gone), "rammed open")


func test_a_model_wears_the_symbol_of_the_map() -> void:
	for kind: String in RaidBoardFigures.MODELS:
		var on_map := RaidBoardGlyphs.unit_shape(kind, Vector2.ZERO, 10.0)
		assert_gt(Geometry2D.triangulate_polygon(on_map).size(), 0, "%s can be drawn" % kind)
		var model: Node3D = (RaidBoardFigures.MODELS[kind] as PackedScene).instantiate()
		var lit := 0
		for part: MeshInstance3D in model.get_children():
			for c: Color in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
				lit += int(absf(c.a - RaidBoardParts.SIGN_CORE) < 0.05)
		assert_gt(lit, 0, "%s wears its symbol as a light" % kind)
		model.free()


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


func test_foam_is_deep_only_round_what_is_tall() -> void:
	var view := _open("crush")
	view.show_frame(7, true)
	var tall := view.marks._tall()
	assert_gt(tall.size(), 0)
	for u: Dictionary in view.model.frames[7]["units"]:
		if view.marks._spots.has(int(u["id"])):
			assert_eq(tall.has(view.marks._spots[int(u["id"])]), ["TROOPER", "COMMANDER"].has(u["kind"]), "unit %d, %s" % [int(u["id"]), u["kind"]])


func test_a_container_stays_in_its_street_and_a_rammed_wall_does_not_cost_the_truck() -> void:
	var view := _open("wall")
	var fs := view.model.frames
	var rammed := _frame_with(view.model, func(f: Dictionary) -> bool: return (f["roadblocks"] as Array).size() < (fs[0]["roadblocks"] as Array).size())
	var trucks := (fs[rammed - 1]["units"] as Array).filter(func(u: Dictionary) -> bool: return int(u["smash"]) >= 0)
	assert_gt(trucks.size(), 0)
	for u: Dictionary in trucks:
		assert_false(fs[rammed]["units"][int(u["id"])]["out"], "it drives on")
	view.show_frame(fs.size() - 1, true)
	assert_eq(view.stage.props.boxes.down.size(), (fs.back()["containers"] as Array).size())


func test_what_the_player_needs_stays_on_the_map_while_nothing_plays() -> void:
	var view := _open("wall")
	for i in 40:
		view._process(0.1)
	assert_eq(view._away, 0.0, "order, cards and crew leave only for a close look or the report")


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


func test_the_pencil_goes_round_a_model() -> void:
	var view := _open("turn")
	var on: Vector2 = view.marks._spots.values()[0]
	var across := func() -> Array[PackedVector2Array]:
		var at := view.stage.pixel(on)
		return [PackedVector2Array([at - Vector2(900, 0), at + Vector2(900, 0)])]
	assert_eq(view.marks.route.round_models(across.call()).size(), 1, "from afar the line is whole")
	for i in RaidBoardView.LOOK.look_steps.size():  # the models stand in the street: at the last step
		assert_eq(view.stage.near(), 0.0, "until then the map keeps its symbols")
		view.look_closer(view.stage.pixel(on), true)
		view._process(RaidBoardView.LOOK.zoom_seconds)
	assert_eq(view.stage.near(), 1.0)
	assert_gt(view.marks.route.round_models(across.call()).size(), 1, "it breaks where a model stands")


func test_a_held_trap_shows_where_it_may_not_go() -> void:
	var view := _open("hand")
	view.show_frame(_frame_with(view.model, func(f: Dictionary) -> bool: return f["phase"] == "plan"), true)
	var f := view.marks.frame()
	view._hold("FOAM")
	view.carry(view.stage.pixel(view.model.corners[int(f["slots"][0])]))
	assert_eq([view.marks.pointed["id"], view.marks.pointed["ok"]], [int(f["slots"][0]), true])
	var entry := int(view.model.data["entry"])
	view.carry(view.stage.pixel(view.model.corners[entry]))
	assert_eq([view.marks.pointed["id"], view.marks.pointed["ok"], view.marks.pointed["why"]], [entry, false, "near"], "a unit stands there")


func _click(view: RaidBoardView, at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = view.stage.pixel(at)
		view._gui_input(e)


func test_every_move_of_a_turn_is_made_by_hand() -> void:
	var view := _open("hand")
	var m := view.model
	var done: Array[Dictionary] = []
	view.played.connect(func(q: Dictionary) -> void: done.append(q))
	var sign := String(m.frames[1]["posts"][0][0])
	assert_false(view.go.visible, "first everybody has a post")
	(view.crew.rows[sign] as Button).pressed.emit()
	_click(view, view.stage.city_point(view.marks.site_pixel(int(m.frames[1]["posts"][0][1]))))
	assert_eq(done.pop_back(), {"do": "post", "sign": sign, "site": int(m.frames[1]["posts"][0][1])})
	var i := _frame_with(m, func(f: Dictionary) -> bool: return f["did"] == "roadblock")
	view.show_frame(i - 1, true)
	assert_true(view.go.visible)
	var street := int(m.frames[i]["roadblocks"][0])
	(view.cards["WALL"] as RaidBoardCard).pressed.emit()
	view._hold(RaidBoardHands.WALL)
	_click(view, m.middle(street)[0])
	assert_eq(done.pop_back(), {"do": "wall", "street": street})
	view.show_frame(i, true)
	_click(view, m.middle(street)[0])
	assert_eq(done.pop_back(), {"do": "take_back", "street": street}, "a new one comes back into the hand")
	i = _frame_with(m, func(f: Dictionary) -> bool: return f["did"] == "moved")
	view.show_frame(i - 1, true)
	var from := int(m.frames[i - 1]["moves"][0][0])
	_click(view, m.middle(from)[0])
	assert_eq(view.marks.hands.held, RaidBoardHands.DRIVE, "it is picked up first")
	var to := int((m.frames[i]["roadblocks"] as Array).filter(func(e: float) -> bool: return not (m.frames[i - 1]["roadblocks"] as Array).has(e))[0])
	_click(view, m.middle(to)[0])
	assert_eq(done.pop_back(), {"do": "drive", "from": from, "to": to})
	i = _frame_with(m, func(f: Dictionary) -> bool: return f["did"] == "trap_sprung")
	view.show_frame(i - 1, true)
	var n := RaidBoardView.sprung_corner(m.frames[i - 1], m.frames[i])
	view.carry(view.stage.pixel(m.corners[n]))
	assert_false((view.marks.pointed["us"] as Array).is_empty(), "it shows whom it would catch")
	_click(view, m.corners[n])
	assert_eq(done.pop_back(), {"do": "spring", "trap": n})


func test_every_post_can_be_reached_while_the_crew_is_sent() -> void:
	var view := _open("hand")
	view._hold(RaidBoardHands.POST, -1, "ONYX")
	for q: Dictionary in view.model.data["places"]:
		var at := view.marks.site_pixel(int(q["site"]))
		assert_true(Rect2(Vector2.ZERO, SCREEN).has_point(at), "on the screen")
		assert_eq(view.marks.hands.aim(at)["id"], int(q["site"]), "and its own")


func test_every_refusal_of_a_raid_has_its_sign() -> void:
	var seen := {}
	for raid: String in ["hand", "works"]:
		for f: Dictionary in RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city).frames:
			for code: String in (f["no_streets"] as Dictionary).values() + (f["no_corners"] as Dictionary).values():
				seen[code] = true
	for code: String in seen:
		assert_true(code in ["near", "taken", "closed", "corp", "full", "site", "seal", "far", "used"], code)
	assert_true(seen.has("near") and seen.has("corp") and seen.has("seal"), str(seen.keys()))


func test_who_holds_the_site_is_asked_at_the_door() -> void:
	var view := _open("stay")
	var i := _frame_with(view.model, func(f: Dictionary) -> bool: return f["phase"] == "stay")
	view.show_frame(i, true)
	assert_not_null(view.choice.stay)
	assert_false(view.go.visible)
	assert_eq(view.stage.near(), 1.0, "the camera is at the site")
	watch_signals(view)
	view.choice.stay.mouse_entered.emit()
	assert_eq(view.marks.struck, "DRIFT", "staying costs the one who stays")
	view.choice.stay.mouse_exited.emit()
	assert_eq(view.marks.struck, "")
	view.choice.stay.pressed.emit()
	assert_signal_emitted_with_parameters(view, "played", [{"do": "stay", "yes": true}])
	view.show_frame(i + 1, true)
	assert_null(view.choice.stay)
	assert_not_null(view.report.paper)
	var door := view.stage.pixel(view.model.target_at(0))
	assert_gt(door.x, view.report.paper.get_global_rect().end.x, "the report is beside the site")
	view.show_frame(0, true)
	assert_eq(view.stage.nearer(), 1.0, "and back at the whole raid")


func test_a_play_of_the_raid_is_kept_on_the_map() -> void:
	var view := _open("stay")
	var i := _frame_with(view.model, func(f: Dictionary) -> bool: return f["phase"] == "keep")
	view.show_frame(i, true)
	assert_null(view.report.paper, "the report has been read")
	assert_eq(view.go.text, "KEEP NOTHING")
	for c: Control in [view._paper, view._hand, view.crew]:
		assert_false(c.visible, "%s has nothing to do here" % c.name)
	watch_signals(view)
	for n in (view.model.frames[i]["keep"] as Array).size():
		(view.find_child("Spoils", true, false) as RaidBoardSpoils).chosen.emit(n)
		assert_signal_emitted_with_parameters(view, "played", [{"do": "keep", "play": n}])
	var before := view.stage.works.get_child_count()
	view.show_frame(i + 1, true)
	assert_gt(view.stage.works.get_child_count(), before, "and stands in the city")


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


func test_lasting_works_stand_in_the_city() -> void:
	var view := _open("works")
	var w: Dictionary = view.model.data["works"]
	for kind: String in ["steel", "dead", "rubble", "oneway", "grid"]:
		assert_false((w[kind] as Array).is_empty(), kind)
	var e := int(w["steel"][0][0])
	assert_true(view.stage.works.is_gate(e))
	assert_null(view.stage.props.walls.get_node_or_null("Wall%d" % e), "a gate is no roadblock")
	watch_signals(view)
	_click(view, view.model.middle(e)[0])
	assert_signal_emitted_with_parameters(view, "played", [{"do": "gate", "street": e}])


func test_the_map_is_zoomed_in_steps_and_pulled_along() -> void:
	var view := _open("last")
	var on := view.stage.pixel(view.model.corners[5])
	var before := 1.0
	for i in view.look.look_steps.size():
		view.look_closer(on, true)
		view._process(view.look.zoom_seconds)
		assert_gt(view.stage.nearer(), before)
		before = view.stage.nearer()
	var at := view.stage.city_point(Vector2(640, 360))
	view.drag(Vector2(-50, 0))
	assert_almost_eq(view.stage.city_point(Vector2(590, 360)), at, Vector2.ONE, "the ground stays under the pointer")
	for i in view.look.look_steps.size():
		view.look_closer(on, false)
		view._process(view.look.zoom_seconds)
	assert_eq(view.stage.nearer(), 1.0)


func test_an_upgrade_is_picked_and_an_old_one_goes_when_there_is_no_room() -> void:
	var view := _open("spoils")
	watch_signals(view)
	view.show_frame(_frame_with(view.model, func(f: Dictionary) -> bool: return f["phase"] == "gain"), true)
	assert_eq(view.pick.offers.size(), 3)
	assert_false(view.crew.visible, "nothing of the raid beside the pick")
	for id: String in view.pick.offers:
		assert_true(RaidBoardGlyphs.SIGNS.has(id), "%s has a sign" % id)
	(view.pick.offers["NIGHT"] as Button).pressed.emit()
	assert_signal_emitted_with_parameters(view, "played", [{"do": "pick", "id": "NIGHT", "drop": ""}], 0)
	(view.pick.offers["LIGHTS"] as Button).pressed.emit()
	assert_signal_emit_count(view, "played", 1, "no room: it asks what goes")
	(view.pick.carried["LOOSE"] as Button).pressed.emit()
	assert_signal_emitted_with_parameters(view, "played", [{"do": "pick", "id": "LIGHTS", "drop": "LOOSE"}], 1)
	view.show_frame(_frame_with(view.model, func(f: Dictionary) -> bool: return f["phase"] == "gained"))
	assert_true(view.pick.carried.has("LIGHTS") and not view.pick.carried.has("LOOSE"))
	view.show_frame(_frame_with(view.model, func(f: Dictionary) -> bool: return f["phase"] == "keep"))
	assert_false(view.pick.visible, "then the map again")


func test_the_page_of_combos_starts_blank_and_fills_with_those_landed() -> void:
	var view := _open("wall")
	view.open_page()
	assert_eq(view.page.stickers.size(), 0, "no hint of what there is")
	var i := _frame_with(view.model, func(f: Dictionary) -> bool: return not (f["combos"] as Array).filter(func(c: Dictionary) -> bool: return c["word"] != "").is_empty())
	view.show_frame(i, true)
	assert_false(view.page.visible, "the raid goes on without it")
	view.open_page()
	assert_gt(view.page.stickers.size(), 0)
	assert_true(Rect2(Vector2.ZERO, view.size).encloses(view.page.back.get_global_rect()), "the way out is in the picture")
	assert_false(view.page.back.get_global_rect().intersects(view.page._liner.get_global_rect()), "and beside the page")
	view.page.back.pressed.emit()
	assert_false(view.page.visible, "BACK closes it")
	view.open_page()
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	view._unhandled_input(esc)
	assert_false(view.page.visible)
	view.show_frame(0, true)
	view.open_page()
	assert_eq(view.page.stickers.size(), 0, "a turn taken back takes its sticker back")


func test_what_is_pointed_at_is_explained() -> void:
	var view := _open("wall")
	var book := view.model.book
	for card: RaidBoardCard in view.cards.values():
		card.mouse_entered.emit()
		assert_true(view.tip.visible, "%s says what it does" % card.kind)
		assert_false(Rect2(view.tip.position, view.tip.size).intersects(Rect2(view.fuse.position, view.fuse.size)), "the evidence stays in sight")
		card.mouse_exited.emit()
	assert_false(view.tip.visible)
	for sign: String in view.crew.rows:
		var row: Control = view.crew.rows[sign]
		row.mouse_entered.emit()
		assert_false(Rect2(view.tip.global_position, view.tip.size).intersects(view.crew.get_global_rect()), "nor does it lie on the others")
		row.mouse_exited.emit()
	for group: String in ["upgrades", "units", "classes", "sites", "works"]:
		for q: Dictionary in book.all(group):
			assert_ne(String(q["name"]), "", "%s %s has a name" % [group, q["id"]])


func test_the_extra_pieces_go_where_the_rules_let_them() -> void:
	var view := _open("extras")
	watch_signals(view)
	var at := func(did: String) -> void: view.show_frame(_frame_with(view.model, func(f: Dictionary) -> bool: return f["did"] == did) - 1, true)
	var corner := func(n: float) -> Vector2: return view.stage.pixel(view.model.corners[int(n)])
	var said := func() -> Dictionary: return get_signal_parameters(view, "played")[0]
	at.call("doubled")
	var f := view.marks.frame()
	assert_true(view.extra_cards["DOUBLE"].visible and view.extra_cards["WIRE"].visible and not view.extra_cards["YARD"].visible)
	view._hold("DOUBLE")
	assert_true(view.press(corner.call(f["extras"]["double"]["corners"][0])))
	assert_eq(said.call(), {"do": "double", "corner": int(f["extras"]["double"]["corners"][0])})
	view._hold("WIRE")
	assert_true(view.press(corner.call(f["extras"]["wire"]["corners"][0])))
	assert_eq(said.call()["do"], "wire")
	at.call("again")
	f = view.marks.frame()
	assert_true(view.press(corner.call(f["extras"]["again"].back()[0])), "a sprung trap is set again with an empty hand")
	assert_eq(said.call(), {"do": "again", "corner": int(f["extras"]["again"].back()[0])})
	at.call("container")
	f = view.marks.frame()
	view._hold("YARD")
	assert_true(view.press(view.stage.pixel(view.model.middle(int(f["extras"]["yard"]["streets"][0]))[0])))
	assert_eq(said.call(), {"do": "container", "street": int(f["extras"]["yard"]["streets"][0]), "off": -1})
	at.call("rerouted")
	var q: Array = view.marks.frame()["extras"]["reroute"]["from"][0]
	view._hold("REROUTE")
	var before: int = get_signal_emit_count(view, "played")
	assert_true(view.press(corner.call(q[0])))
	assert_signal_emit_count(view, "played", before, "first the trap, then where it goes")
	assert_true(view.press(corner.call(q[1][0])))
	assert_eq(said.call(), {"do": "reroute", "from": int(q[0]), "to": int(q[1][0])})


func test_a_container_that_would_leave_no_way_asks_which_roadblock_goes() -> void:
	var view := _open("extras")
	view.show_frame(_frame_with(view.model, func(f: Dictionary) -> bool: return f["did"] == "container") - 1, true)
	var f := view.marks.frame().duplicate(true)
	var street: float = f["extras"]["yard"]["streets"][0]
	var wall := float((int(street) + 40) % (view.model.data["streets"] as Array).size())
	f["extras"]["yard"]["instead"] = [[street, [wall]]]
	view._hold("YARD")
	assert_eq(view.marks.hands.streets(f).size(), (f["extras"]["yard"]["streets"] as Array).size())
	view._hold("YARD", int(street))
	assert_eq(view.marks.hands.streets(f), [int(wall)] as Array[int])
	assert_eq(view.marks.hands.move(RaidBoardHands.target("street", int(wall))), {"do": "container", "street": int(street), "off": int(wall)})


func test_a_netrun_card_burns_on_the_second_press_only() -> void:
	var view := _open("extras")
	watch_signals(view)
	view.show_frame(_frame_with(view.model, func(f: Dictionary) -> bool: return f["did"] == "burned") - 1, true)
	assert_eq(view.burn.cards.size(), 3)
	for c: RaidBurnCard in view.burn.cards.values():
		assert_gt(c.position.y, view.size.y * 0.5, "they come up from the lower edge")
	var card: RaidBurnCard = view.burn.cards["REWIRE"]
	card._pressed()
	card.pressed.emit()
	assert_true(card.ready_to_burn)
	assert_signal_not_emitted(view, "played")
	view._hold("")
	assert_false(card.ready_to_burn, "a right click puts it back")
	card.pressed.emit()
	card._pressed()
	assert_signal_emitted_with_parameters(view, "played", [{"do": "burn", "card": "REWIRE"}])
	view.show_frame(_frame_with(view.model, func(f: Dictionary) -> bool: return f["did"] == "burned"))
	assert_eq(view.burn.cards.size(), 0, "one a raid")
	assert_eq(view.marks.hands.held, "", "its ash is on the way")
	view.land()
	assert_eq(view.marks.hands.held, "REROUTE", "what it gives is in hand where it lands")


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


func test_buildings_keep_clear_of_the_raids_streets() -> void:
	var view := _open("turn")
	var mesher := RaidBoardMesher.new(view.look)
	mesher._find_streets(view.model)
	var mid := view.model.middle(0)
	var d := mid[1] * 10.0
	var n := mid[1].orthogonal() * 10.0
	assert_true(mesher._clear_of_streets(PackedVector2Array([mid[0] - d - n, mid[0] + d - n, mid[0] + d + n, mid[0] - d + n])).is_empty(), "nothing stands on the roadway")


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


func test_the_order_strikes_a_unit_out_when_the_container_is_down_on_it() -> void:
	var column := RaidBoardColumn.new(RaidBoardView.LOOK)
	add_child_autofree(column)
	var units := [{"id": 1, "group": 0, "kind": "TRUCK", "out": false}, {"id": 2, "group": 0, "kind": "SCOUT", "out": true}]
	column.show_units(units, 0)
	assert_eq(column.stroke(2), 1.0, "who was out is struck out at once")
	units[0]["out"] = true
	column.show_units(units, 0, 1.0)
	column._process(0.9)
	assert_eq(column.stroke(1), 0.0, "not before it is hit")
	assert_eq(column.stroke(2), 1.0)
	column._process(0.3)
	assert_eq(column.stroke(1), 1.0)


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


# --- the cue list ---------------------------------------------------------------------------

## Lets everything on the board run on for `seconds`, or until `ok`; the seconds that took.
func _run_on(view: RaidBoardView, seconds: float, ok: Callable = Callable()) -> float:
	var t := 0.0
	while t < seconds and not (ok.is_valid() and ok.call()):
		view._process(0.02)
		view.stage._process(0.02)
		view.stage.effects._process(0.02)
		view.marks._process(0.02)
		t += 0.02
	return t


func _held_by(view: RaidBoardView, id: int) -> String:
	for u: Dictionary in view.marks.frame()["units"]:
		if int(u["id"]) == id:
			return String(view.marks.held(u)["by"])
	return ""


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


## The camera is down at the door then, but no event plays: NEXT is there to be pressed.
func test_next_can_be_pressed_on_the_report() -> void:
	var view := _open("burned")
	var last := _frame_with(view.model, func(f: Dictionary) -> bool: return f["phase"] == "done")
	view.show_frame(last - 1, true)
	view.show_frame(last)
	_run_on(view, 20.0, func() -> bool: return view.report.paper != null)
	view.report.complete_motion()
	_run_on(view, view.look.go_back + 0.5)
	assert_true(view.go.visible, "NEXT is there")
	assert_eq(view.go.modulate.a, 1.0, "and seen")
	assert_eq(view.go.mouse_filter, Control.MOUSE_FILTER_STOP, "and can be hit")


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


func test_the_sticker_that_is_sprung_keeps_off_step() -> void:
	for wide: float in [1280.0, 1920.0]:
		var view := _open("first")
		view.size = Vector2(wide, wide * 9.0 / 16.0)
		view.show_frame(32, true)
		view.show_frame(33)
		_run_on(view, 3.0, func() -> bool: return view._in >= 1.0)
		var step := Rect2(view.go.position, view.go.size)
		for p in view.marks.sticker_round(view._trap):
			assert_false(step.has_point(view.stage.pixel(p)), "at %d" % wide)


func test_a_trap_that_only_lies_there_keeps_off_step_too() -> void:
	for wide: float in [1280.0, 1920.0]:
		var view := _open("late")
		view.size = Vector2(wide, wide * 9.0 / 16.0)
		view.show_frame(61, true)
		view.show_frame(62)
		assert_eq(view.model.frames[62]["did"], "feature")
		_run_on(view, 3.0, func() -> bool: return view._in >= 1.0)
		assert_gte(view.stage.near(), 0.5)
		var step := Rect2(view.go.position, view.go.size)
		for t: Dictionary in view.marks.frame()["traps"]:
			for p in view.marks.sticker_round(int(t["corner"])):
				assert_false(step.has_point(view.stage.pixel(p)), "at %d" % wide)


func test_the_ring_of_the_next_group_keeps_off_a_roadblock() -> void:
	var view := _open("late")
	view.show_frame(11, true)
	assert_true(view.marks.rings.has(1))
	var bar := view.stage.pixel(view.model.middle(140)[0])
	assert_almost_eq(view.marks.ring_at(1).distance_to(bar), view.look.number(&"RING_CLEAR") * view.marks.k(), 0.5)
	view.show_frame(4, true)
	assert_eq(view.marks.ring_at(1), view.marks._at(int(view.model.data["joins"][0])), "nothing beside it: on its corner")


func test_the_light_of_the_crew_leans_off_the_way_they_take() -> void:
	var view := _open("late")
	var posting := RaidBoardPosting.new()
	view.join(posting)
	view.open(view.model, 10, true)
	view._part_pressed()
	view._process(0.05)
	assert_lt(view.stage.near(), 0.5)
	assert_ne(posting.light_of("HEX"), Vector2.INF)
	var clear := view.look.number(&"POST_LEAN_CLEAR") * view.marks.k()
	assert_gte(view.marks.route.off(posting.light_of("HEX")), clear - 0.5, "it leans")
	assert_gt(absf(posting._leans.values().reduce(func(a: float, b: float) -> float: return maxf(absf(a), absf(b)), 0.0)), 0.1)
	assert_true(posting._leans.values().has(0.0), "the others stand straight")


func test_step_puts_reroute_back_on_its_card() -> void:
	var view := _open("extras")
	var i := _frame_with(view.model, func(f: Dictionary) -> bool: return f["did"] == "rerouted")
	view.show_frame(i, true)
	view._hold(RaidBoardHands.REROUTE)
	view.show_frame(i + 1)
	assert_eq(view.model.frames[i + 1]["did"], "step")
	assert_eq(view.marks.hands.held, "")


func test_nobody_stands_in_a_container() -> void:
	var view := _open("first")
	view.show_frame(11, true)
	view.show_frame(12)
	_run_on(view, 3.0, func() -> bool: return not view._waits)
	assert_gte(view.stage.near(), 0.5)
	var box := RaidBoardDrops.spot(view.model, 21, view.look.number(&"DROP_IN"))
	assert_lt((view.marks._spots[2] as Vector2).distance_to(view.model.corners[15]), 260.0, "it still stands at its corner")
	assert_gt((view.marks._spots[2] as Vector2).distance_to(box), view.look.box_size.x * 0.5 * view.stage.bulk, "beside the container, not in it")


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


func test_the_picture_from_above_keeps_the_raid_in_it_and_only_draws_nearer_when_it_is_worth_it() -> void:
	var view := _open("first")
	var room: Rect2 = view.stage.room().grow(1.0)
	var wide := INF
	for i in range(1, view.model.frames.size()):
		var f: Dictionary = view.model.frames[i]
		if not f["phase"] in ["plan", "run"]:
			continue
		view.show_frame(i, true)
		for p in RaidBoardFraming.points(view.model, f, view.marks.to_come(f)):
			if not room.has_point(view.stage.pixel(p)):
				fail_test("frame %d: %s is not in the picture" % [i, p])
				return
		wide = minf(wide, view.stage.home_wide())
	assert_lt(wide, view.look.frame_least * 1.6, "they come near, and so does the camera")
	assert_gte(wide, view.look.frame_least - 1.0, "never so near that it says nothing")
	view.look_closer(view.size * 0.5, false)
	view._process(view.look.frame_seconds)
	assert_almost_eq(view.stage.zoom(), 1.0, 0.001, "a turn of the wheel shows the whole raid")


func test_next_can_be_pressed_after_every_end_of_a_raid() -> void:
	for raid: String in ["first", "last", "late"]:
		var view := _open(raid)
		var done := _frame_with(view.model, func(f: Dictionary) -> bool: return f["phase"] == "done")
		view.show_frame(done - 1, true)
		view.show_frame(done)
		var there := await BoundedWait.until(get_tree(), func() -> bool: return view.phase == RaidBoardPart.REPORT and view.go.visible and view.go.modulate.a > 0.9, 60.0)
		assert_true(there, "%s: NEXT is there and can be seen" % raid)
		assert_eq(view.go.mouse_filter, Control.MOUSE_FILTER_STOP, "%s: and takes the press" % raid)


func test_houses_give_way_to_the_units_as_they_are_drawn() -> void:
	var view := _open("middle")
	var shows := func() -> Array: return Array((view.stage._mats["building"] as ShaderMaterial).get_shader_parameter(&"shows")).filter(func(v: Vector4) -> bool: return v.z > 0.0)
	view._process(0.1)
	assert_eq(shows.call(), [], "from above every house stands")
	view.show_frame(48, true)
	view.show_frame(49)  # a STAMPEDE: they run far from where the board has them
	var down := await BoundedWait.until(get_tree(), func() -> bool: return view.stage.near() > 0.9 and not (shows.call() as Array).is_empty(), 30.0)
	assert_true(down, "down in the street the shader knows where they are")
	var first: Vector4 = shows.call()[0]
	assert_true(view.stage.figures.is_visible_in_tree())
	assert_true(view.stage.room().grow(view.stage.px(view.look.body_high * view.stage.bulk)).has_point(view.stage.pixel(Vector2(first.x, first.y) / view.look.metre)), "and it is about those in the picture")


func test_step_is_there_while_a_combo_is_set_up() -> void:
	var view := _open("wipeout")
	view.show_frame(7, true)
	view.show_frame(8)  # foam, and another trap that is ready lies in it
	var open_ := await BoundedWait.until(get_tree(), func() -> bool: return view._combo_open, 20.0)
	assert_true(open_, "the camera stays down for the second one")
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return view.go.is_visible_in_tree() and view.go.modulate.a > 0.6, 5.0), "and STEP can be seen")
	assert_eq(view.go.mouse_filter, Control.MOUSE_FILTER_STOP, "and pressed")


func test_with_none_of_a_kind_left_the_mast_still_gives_its_free_traps() -> void:
	var view := _open("first")
	var f: Dictionary = view.model.frames[0].duplicate(true)
	f["phase"] = "plan"
	f["stock"]["traps"]["FOAM"] = 0
	f["extras"] = {"radio": {"left": 2}}
	f["trap_corners"] = {"FOAM": [3.0], "JAM": []}
	view.model.frames[0] = f
	view.show_frame(0, true)
	assert_false(view.cards["FOAM"].disabled, "one of it can still be laid")
	assert_eq(view.cards["FOAM"]._count, 2, "as many as the mast gives")
	view.marks.hands.hold("FOAM")
	assert_eq(view.marks.hands.corners(f), [3] as Array[int], "only where the mast allows it")
	assert_true(view.cards["JAM"].disabled, "nobody brings it")


func test_a_roadblock_card_that_is_lit_never_says_0() -> void:
	var view := _open("first")
	var thrown := 0
	for i in view.model.frames.size():
		view.show_frame(i, true)
		var f: Dictionary = view.model.frames[i]
		var card: RaidBoardCard = view.cards["WALL"]
		if f["phase"] != "run":
			continue
		assert_eq(card.disabled, f["used_up"]["roadblock"], "frame %d" % i)
		if not card.disabled:
			assert_gt(card._count, 0, "frame %d" % i)
			thrown += int(int(f["stock"]["roadblocks"]) == 0)
		else:
			assert_eq(card._count, int(f["stock"]["roadblocks"]), "frame %d" % i)
	assert_gt(thrown, 0, "the MARKET's own is among them")
