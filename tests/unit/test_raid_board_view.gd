extends GutTest
## The slow-burn raid board (look B2), tier fast: one flow test for the screen on a recorded raid of the browser build.
## It opens, every frame can be shown, the pieces in hand follow the frame, a trap in hand is set down where the
## player points, and the view never changes the raid it draws.

const DIR := "res://tools/raid_board_lab/fixtures/"
const SCREEN := Vector2(1280, 720)

static var _city: RaidBoardCity


func before_all() -> void:
	_city = RaidBoardCity.read(DIR + "city.json")


func after_all() -> void:
	_city = null


func _open(raid: String) -> RaidBoardView:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = SCREEN
	view.open(RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city))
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
	assert_signal_not_emitted(view, "trap_placed", "nothing in hand yet")
	var card: RaidBoardCard = view.cards["FIRE"]
	card.button_pressed = true
	card.pressed.emit()
	view._gui_input(click)
	assert_signal_emitted_with_parameters(view, "trap_placed", ["FIRE", slot])
	view.go.pressed.emit()
	assert_signal_emitted(view, "go_pressed")


func test_the_evidence_bands_follow_the_marks() -> void:
	var m := RaidBoardModel.read(DIR + "raid_first.json", _city)
	var bands: Array = m.data["bands"]
	assert_eq(m.band(int(m.data["evidence"])), 0, "nothing burned")
	assert_eq(m.band(int(bands[0])), 1, "on the first mark")
	assert_eq(m.band(0), 5, "all burned")


func test_a_file_that_is_no_raid_is_refused() -> void:
	assert_null(RaidBoardModel.read(DIR + "city.json", _city))
	assert_null(RaidBoardCity.read(DIR + "raid_first.json"))
	assert_null(RaidBoardModel.read(DIR + "missing.json", _city))


func test_a_sprung_trap_becomes_a_thing_in_the_city() -> void:
	var view := _open("turn")
	var i := _frame_with(view.model, func(f: Dictionary) -> bool: return not (f["foams"] as Array).is_empty())
	view.show_frame(i - 1, true)
	assert_eq(view.stage.effects.get_child_count(), 0, "a trap that waits is only a sticker")
	view.show_frame(i)
	view.settle()
	assert_eq(view.stage.effects.get_child_count(), 1, "the foam")
	assert_eq(view.stage.near(), 1.0, "the first trap of a turn has its close look")
	assert_null(view.marks.get_node_or_null("ComboName"))
	i = _frame_with(view.model, func(f: Dictionary) -> bool: return not (f["combos"] as Array).is_empty())
	view.show_frame(i)
	view.settle()
	assert_eq((view.marks.get_node("ComboName") as RaidSticker).text, "FLASHOVER", "a combo's name is a sticker")


func test_the_camera_goes_in_for_the_first_trap_of_a_turn_and_for_combos_only() -> void:
	assert_true(RaidBoardView.wants_close_look({"round": 1, "combos": []}, 0), "the first of a new turn")
	assert_false(RaidBoardView.wants_close_look({"round": 1, "combos": []}, 1), "the next one of that turn")
	assert_true(RaidBoardView.wants_close_look({"round": 1, "combos": [{}]}, 1), "a combo always")


func test_the_other_traps_leave_their_objects_and_a_rammed_wall_goes() -> void:
	for q: Array in [["dark", "dark", 1], ["orders", "jams", 2]]:  # a sign; a sign and its traffic
		var view := _open(q[0])
		var i := _frame_with(view.model, func(f: Dictionary) -> bool: return not (f[q[1]] as Array).is_empty())
		view.show_frame(i - 1, true)
		var had := view.stage.props.get_child_count()
		view.show_frame(i)
		view.settle()
		assert_eq(view.stage.props.get_child_count() - had, q[2], q[1])
	var view := _open("wall")
	var gone := -1
	var i := _frame_with(view.model, func(f: Dictionary) -> bool: return (f["units"] as Array).any(func(u: Dictionary) -> bool: return int(u["smash"]) >= 0))
	for u: Dictionary in view.model.frames[i]["units"]:
		gone = maxi(gone, int(u["smash"]))
	view.show_frame(i, true)
	assert_not_null(view.stage.props.get_node_or_null("Wall%d" % gone))
	i = _frame_with(view.model, func(f: Dictionary) -> bool: return not (f["roadblocks"] as Array).has(float(gone)))
	view.show_frame(i)
	await get_tree().process_frame
	assert_null(view.stage.props.get_node_or_null("Wall%d" % gone), "rammed open")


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
	var caught := rest.merged({"held": 1.0, "hit": 1.0, "ram": 1.0, "t": 0.3}, true)
	for kind: String in RaidBoardFigures.MODELS:
		var model: Node3D = (RaidBoardFigures.MODELS[kind] as PackedScene).instantiate()
		var moved := 0
		for part: Node3D in model.get_children():
			for s: Dictionary in [rest, walking, caught]:
				assert_true(RaidBoardPoses.part(kind, part.name, s).is_finite(), "%s %s" % [kind, part.name])
			moved += int(not RaidBoardPoses.part(kind, part.name, walking).is_equal_approx(RaidBoardPoses.part(kind, part.name, rest)))
		assert_gt(moved, 1, "%s moves its parts as it walks" % kind)
		assert_false(RaidBoardPoses.root(kind, caught).is_equal_approx(RaidBoardPoses.root(kind, rest)), "%s takes the blow" % kind)
		model.free()


func test_a_unit_that_is_out_breaks_into_digits() -> void:
	var view := _open("wall")
	var out_in := func(f: Dictionary) -> int: return (f["units"] as Array).filter(func(u: Dictionary) -> bool: return u["out"]).size()
	var had: int = out_in.call(view.model.frames[0])
	var i := _frame_with(view.model, func(f: Dictionary) -> bool: return out_in.call(f) > had)
	view.show_frame(i - 1, true)
	view.show_frame(i, true)
	assert_eq(view.stage.bits.flying(), 0, "shown at once, nothing flies")
	view.show_frame(i - 1, true)
	view.show_frame(i)
	view.settle()
	assert_eq(view.stage.bits.flying(), 0, "they stand until the container is down")
	view.marks._process(view.look.drop_seconds)
	assert_eq(view.stage.bits.flying(), int(out_in.call(view.model.frames[i])) - had, "a burst for each")
	view.stage.bits._process(10.0)
	assert_eq(view.stage.bits.flying(), 0, "and it ends")
	var truck: Node = autofree((RaidBoardFigures.MODELS["TRUCK"] as PackedScene).instantiate())
	assert_eq(RaidBoardBits.surface_of(truck.get_children(), 40).size(), 40)


func test_a_container_stays_in_its_street_and_a_rammed_wall_does_not_cost_the_truck() -> void:
	var view := _open("wall")
	var fs := view.model.frames
	var rammed := _frame_with(view.model, func(f: Dictionary) -> bool: return (f["roadblocks"] as Array).size() < (fs[0]["roadblocks"] as Array).size())
	var trucks := (fs[rammed - 1]["units"] as Array).filter(func(u: Dictionary) -> bool: return int(u["smash"]) >= 0)
	assert_gt(trucks.size(), 0)
	for u: Dictionary in trucks:
		assert_false(fs[rammed]["units"][int(u["id"])]["out"], "it drives on")
	view.show_frame(fs.size() - 1, true)
	assert_eq(view.stage.props._boxes.size(), (fs.back()["containers"] as Array).size())


func test_a_raid_ends_with_their_report() -> void:
	for raid: String in ["found", "burned"]:
		var view := _open(raid)
		var last := view.model.frames.size() - 1
		view.show_frame(last)
		assert_null(view.report.paper, "first they get there")
		view.marks._process(view.look.rush_seconds)
		view._process(view.look.report_seconds)
		assert_not_null(view.report.paper)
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
	assert_eq(view.marks._round_models(across.call()).size(), 1, "from afar the line is whole")
	view.look_closer(view.stage.pixel(on), true)
	view._process(RaidBoardView.LOOK.zoom_seconds)
	assert_eq(view.stage.near(), 1.0)
	assert_gt(view.marks._round_models(across.call()).size(), 1, "it breaks where a model stands")


func test_a_held_trap_shows_where_it_may_not_go() -> void:
	var view := _open("turn")
	var f: Dictionary = view.model.frames[0]
	view.marks.held = "FOAM"
	view.carry(view.stage.pixel(view.model.corners[int(f["slots"][0])]))
	assert_eq([view.marks.hot, view.marks.bad], [int(f["slots"][0]), -1])
	var entry := int(view.model.data["entry"])
	view.carry(view.stage.pixel(view.model.corners[entry]))
	assert_eq([view.marks.hot, view.marks.bad], [-1, entry], "a unit stands there")
