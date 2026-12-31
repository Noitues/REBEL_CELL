extends RaidBoardCase
## The raid board's screen (look B2), tier fast: a recorded raid of the browser build plays through on it; what stands on its map and in its city.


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


func test_buildings_keep_clear_of_the_raids_streets() -> void:
	var view := _open("turn")
	var mesher := RaidBoardMesher.new(view.look)
	mesher._find_streets(view.model)
	var mid := view.model.middle(0)
	var d := mid[1] * 10.0
	var n := mid[1].orthogonal() * 10.0
	assert_true(mesher._clear_of_streets(PackedVector2Array([mid[0] - d - n, mid[0] + d - n, mid[0] + d + n, mid[0] - d + n])).is_empty(), "nothing stands on the roadway")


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


func test_nobody_stands_in_a_container() -> void:
	var view := _open("first")
	view.show_frame(11, true)
	view.show_frame(12)
	_run_on(view, 3.0, func() -> bool: return not view._waits)
	assert_gte(view.stage.near(), 0.5)
	var box := RaidBoardDrops.spot(view.model, 21, view.look.number(&"DROP_IN"))
	assert_lt((view.marks._spots[2] as Vector2).distance_to(view.model.corners[15]), 260.0, "it still stands at its corner")
	assert_gt((view.marks._spots[2] as Vector2).distance_to(box), view.look.box_size.x * 0.5 * view.stage.bulk, "beside the container, not in it")


## A point on the edge of a sign says where it goes; one that is held has none, and nobody has one while a round is planned.
func test_a_sign_points_where_it_goes() -> void:
	var view := _open("late")
	var seen := 0
	for i in range(56, 67):
		view.show_frame(i, true)
		var f: Dictionary = view.model.frames[i]
		for u: Dictionary in f["units"]:
			if u["out"] or int(u["corner"]) < 0:
				continue
			var at := view.marks._at(int(u["corner"]))
			var r := view.look.unit_px * view.marks.k()
			var point := view.marks.beads.point(u, at, r, PackedVector2Array(), PackedVector2Array())
			if int(u["hold"]) > 0 or int(u["next"]) < 0 or f["phase"] != "run":
				assert_true(point.is_empty(), "frame %d: %d stays" % [i, int(u["id"])])
				continue
			seen += 1
			var to := view.stage.pixel(view.model.path([int(u["corner"]), int(u["next"])])[1]) - at
			assert_gt(((point[0] + point[1]) * 0.5 - at).normalized().dot(to.normalized()) * (-1.0 if int(u["back"]) > 0 else 1.0), 0.6, "frame %d: %d" % [i, int(u["id"])])
			assert_true(view.marks.beads.point(u, at, r, PackedVector2Array([(point[0] + point[1]) * 0.5]), PackedVector2Array()).is_empty(), "who stands before it says it")
	assert_gt(seen, 20)


## The first of them is the only one that is large; a site they come for is larger than the others, its keeper off its sign, until it is lost.
func test_what_counts_is_large() -> void:
	var view := _open("late")
	view.show_frame(65, true)
	var marks := view.marks
	for u: Dictionary in marks.frame()["units"]:
		if not u["out"] and int(u["id"]) != marks.first and u["kind"] != "COMMANDER":
			assert_lt(marks._size_of(u) * 1.4, view.look.front_size)
	for i in (view.model.data["sites"] as Array).size():
		assert_eq(marks.site_r(i) > view.look.site_px * marks.k() * 1.5, marks.aimed_at(i) >= 0)


## The city under the map is quiet along the streets in play, light by us, and red round the site only in their last turn.
func test_the_floor_follows_the_raid() -> void:
	var view := _open("late")
	var turns := {}
	for i in view.model.frames.size():
		var f: Dictionary = view.model.frames[i]
		var last := view.model.last_stand(f)
		assert_eq(not last.is_empty(), int(f["round"]) >= (view.model.data["joins"] as Array).size() and f["phase"] in ["plan", "run"], "frame %d" % i)
		if turns.has(last.is_empty()):
			continue
		turns[last.is_empty()] = true
		view.show_frame(i, true)
		var floor_light := view.stage._floor
		var site := view.model.target_at((view.model.data["targets"] as Array).size() - 1)
		var cell := Vector2i((site - floor_light.box.position) / floor_light.box.size * RaidBoardFloor.CELLS)
		var here := floor_light.image.get_pixelv(cell)
		assert_eq(here.b > 0.5, not last.is_empty(), "red, frame %d" % i)
		assert_gt(here.g, 0.5, "ours")
		assert_gt(here.r, 0.5, "in play")
	assert_eq(turns.size(), 2)


## The name of the site they come for is not set down under the cards to burn, whatever they cover.
func test_a_name_keeps_out_of_the_panels() -> void:
	var view := _open("late")
	view.show_frame(65, true)
	var marks := view.marks
	var target: Dictionary = (view.model.data["targets"] as Array).back()
	var at := marks._at(int(target["corner"]))
	marks.heaps.advance(0.0)
	marks.keep_clear.append(marks.heaps.name_box(at, target["name"]))
	marks.heaps.advance(0.0)
	for q in marks.keep_clear:
		assert_false(marks.heaps.name_box(at, target["name"]).intersects(q), "it stands clear")
	assert_eq(marks.keep_clear.size(), 5, "three panels, the cards to burn and this one")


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
