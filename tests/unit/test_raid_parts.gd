extends GutTest
## How a piece is added to the raid board (RaidBoardPart): the phases it is told, what it may take over, one switch for every clock; the board opened
## right at the end of a raid; the beat of a site and the pieces that land on a card.

const DIR := "res://tools/raid_board_lab/fixtures/"

static var _city: RaidBoardCity


class Probe:
	extends RaidBoardPart
	var heard: Array[String] = []
	var mine: Array[StringName] = []
	var clock := 0.0
	var next := true
	var wait := {}
	var look_of := {}
	var no: Array[Dictionary] = []
	var frames: Array[String] = []

	func opening(m: RaidBoardModel) -> void:
		heard.append("opening %s" % (m == view.model))

	func built(stage: RaidBoardStage) -> void:
		heard.append("built")
		stage.add_to_city(Node3D.new())
		stage.add_material(&"probe", ShaderMaterial.new())

	func enter(to: StringName, _frame: Dictionary, _jump: bool) -> void:
		heard.append(String(to))

	func arrived(at: StringName) -> void:
		heard.append("at " + String(at))

	func advance(delta: float) -> void:
		clock += delta

	func takes(what: StringName) -> bool:
		return mine.has(what)

	func waits(_before: Dictionary, _frame: Dictionary) -> Dictionary:
		return wait

	func shows(_before: Dictionary, frame: Dictionary, _jump: bool) -> void:
		frames.append("comes " + String(frame["did"]))

	func shown(_before: Dictionary, frame: Dictionary, _jump: bool) -> void:
		frames.append("is " + String(frame["did"]))

	func sticker(_t: Dictionary) -> Dictionary:
		return look_of

	func refused(target: Dictionary) -> void:
		no.append(target)

	func lets_next(_to: StringName) -> bool:
		return next


func before_all() -> void:
	_city = RaidBoardCity.read(DIR + "city.json")


func after_all() -> void:
	_city = null


func _view(part: RaidBoardPart = null) -> RaidBoardView:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = Vector2(1280, 720)
	if part != null:
		view.join(part)
	return view


func _model(raid: String) -> RaidBoardModel:
	return RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city, RaidBoardBook.read(DIR + "book.json"))


func _frame_of(m: RaidBoardModel, to: String) -> int:
	for i in m.frames.size():
		if m.frames[i]["phase"] == to:
			return i
	return -1


func test_the_board_opens_right_where_a_raid_ends() -> void:
	for q: Array in [["last", "stay"], ["last", "done"], ["first", "done"]]:
		var m := _model(q[0])
		var i := _frame_of(m, q[1])
		assert_gt(i, -1, "%s has a frame %s" % q)
		var view := _view()
		view.open(m, i)
		assert_true(view._door, "the camera is at the site")
		assert_eq(view.report.paper != null, q[1] == "done", "and the report is there when it is over")
		assert_eq(view.go.visible, q[1] == "done", "NEXT with it")
		assert_eq(view.phase, RaidBoardPart.REPORT if q[1] == "done" else RaidBoardPart.CHOICE)


func test_a_part_hears_of_the_raid_in_order() -> void:
	var probe := Probe.new()
	var view := _view(probe)
	var m := _model("turn")
	view.open(m, 5)
	assert_eq(probe.heard.slice(0, 3), ["opening true", "built", "run"] as Array[String], "before the city is built, then with it")
	var i := 6
	while RaidBoardEvent.sprung_corner(m.frames[i - 1], m.frames[i]) < 0:
		i += 1
	view.show_frame(i - 1, true)
	view.show_frame(i)
	assert_eq(view.phase, RaidBoardPart.EVENT)
	view.finish()
	view._process(0.02)
	assert_eq(probe.heard[-1], "at event", "the camera is there")
	view._leave(0.1)
	for n in 20:
		view._process(0.05)
	assert_eq(probe.heard.slice(-2), ["run", "at run"] as Array[String], "back on the map")


func test_a_part_takes_the_report_over_and_says_when_it_goes_on() -> void:
	var probe := Probe.new()
	probe.mine = [RaidBoardPart.REPORT, RaidBoardPart.PYRE, RaidBoardPart.KEEP]
	probe.next = false
	var view := _view(probe)
	view._parts.assign([probe])  # in place of the endings
	var m := _model("first")
	view.open(m, _frame_of(m, "done"))
	assert_eq(probe.heard.slice(-3), ["door", "ending", "report"] as Array[String])
	assert_null(view.report.paper)
	assert_false(view.go.visible, "not before it has told all")
	view.show_next()
	assert_true(view.go.visible)
	assert_false(view.marks.own_pyre or view.marks.own_plays)


func test_a_panel_stops_every_clock_at_once() -> void:
	var probe := Probe.new()
	var view := _view(probe)
	view.open(_model("turn"), 5)
	view.show_frame(6)
	view.hold(true)
	for n: Node in [view, view.marks, view.stage, view.stage.figures, probe]:
		assert_false(n.can_process(), "%s stands still" % n.name)
	assert_eq((view.stage.get_node("City") as SubViewport).render_target_update_mode, SubViewport.UPDATE_DISABLED)
	var was := [probe.clock, view.marks._walked]
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq([probe.clock, view.marks._walked], was)
	view.hold(false)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_gt(probe.clock, float(was[0]), "and goes on")
	view.open_page()
	assert_true(view.held, "the page of combos is such a panel")
	assert_true(view.page.can_process())
	view.close_page()
	assert_false(view.held)


func test_the_endings_have_their_place() -> void:
	var view := _view()
	var ends := view._parts.filter(func(p: RaidBoardPart) -> bool: return p is RaidBoardEndings)
	assert_eq(ends.size(), 1)
	assert_false(view._taken(RaidBoardPart.PYRE), "no raid, no house")
	view.open(_model("first"), 0)
	for what: StringName in RaidBoardPart.PHASES + ([RaidBoardPart.PYRE] as Array[StringName]):
		assert_eq(view._taken(what), what in [RaidBoardPart.PYRE, RaidBoardPart.CHOICE, RaidBoardPart.REPORT, RaidBoardPart.GAIN, RaidBoardPart.KEEP], what)


func test_a_site_beats_once() -> void:
	var view := _view()
	view.open(_model("turn"), 1)
	view.marks.site_beat(0)
	view.marks._process(view.look.beat_seconds * 0.5)
	assert_almost_eq(view.marks.beat_of(0), view.look.beat_by, 0.001)
	assert_eq(view.marks.beat_of(1), 0.0)
	view.marks._process(view.look.beat_seconds * 0.6)
	assert_eq(view.marks.beat_of(0), 0.0)


func test_new_pieces_land_one_after_another_on_their_card() -> void:
	var card := RaidBoardCard.new("FIRE", "CAR FIRE", Color.RED)
	add_child_autofree(card)
	card.set_count(1)
	assert_eq(card.landed(0), 1.0, "what is there at the start is there")
	card.set_count(3, false)
	assert_eq(card.landed(0), 1.0)
	card._process(RaidBoardCard.PIP_APART * 0.5)
	assert_gt(card.landed(1), 0.0)
	assert_lt(card.landed(2), 0.0, "the next one is not here yet")
	card._process(1.0)
	assert_eq(card.landed(2), 1.0)
	card.set_count(2, false)
	assert_eq(card.landed(1), 1.0, "what goes does not land")


func test_a_part_can_hold_back_a_frame_and_a_press_lands_it() -> void:
	var probe := Probe.new()
	var view := _view(probe)
	view.open(_model("hand"), 6)
	probe.frames.clear()
	probe.wait = {"all": 0.5}
	view.show_frame(7)
	assert_eq(probe.frames, ["comes roadblock"] as Array[String])
	assert_eq(view.marks.frame()["did"], "taken_back", "the map still shows the one before")
	view._process(0.6)
	assert_eq(probe.frames[-1], "is roadblock")
	assert_eq(view.marks.frame()["did"], "roadblock")
	view.show_frame(8)
	view.show_frame(9)
	assert_eq(probe.frames.slice(-3), ["comes trap", "is trap", "comes trap"] as Array[String], "the next one lands what still waited")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	view._gui_input(click)
	assert_same(view.marks.frame(), view.model.frames[9], "a press: it is there")
	view.show_frame(10, true)
	assert_same(view.marks.frame(), view.model.frames[10], "a jump waits for nothing")


func test_the_red_line_can_wait_for_the_slap() -> void:
	var probe := Probe.new()
	var view := _view(probe)
	view.open(_model("hand"), 4)
	var was: Array = view.marks.route._lines[0]["way"]
	var slaps := view.look.number(&"SLAM_LINE") + 0.25  # longer than the roadblock itself asks for
	probe.wait = {"line": slaps}
	view.show_frame(5)
	assert_ne(view.model.frames[5]["routes"], view.model.frames[4]["routes"])
	assert_eq(view.marks.frame()["did"], "roadblock", "the piece is down")
	view.marks.route.advance(slaps - 0.05)
	assert_eq(view.marks.route._lines[0]["way"], was, "their way is still the old one")
	view.marks.route.advance(0.1)
	assert_ne(view.marks.route._lines[0]["way"], was)
	view.marks.route.finish()
	assert_false(view.marks.route.moving())


func test_a_part_draws_what_is_in_hand_and_hears_of_a_refusal() -> void:
	var probe := Probe.new()
	var view := _view(probe)
	view.open(_model("turn"), 2)
	for what: StringName in [RaidBoardPart.SLOTS, RaidBoardPart.HAND, RaidBoardPart.POSTS, RaidBoardPart.AGAIN]:
		assert_false(probe.takes(what), "%s is the marks' own until a part takes it" % what)
	var trap := {"corner": 3, "kind": "FOAM"}
	assert_eq(view.marks._told_trap(trap), {})
	probe.look_of = {"curl": 0.15}
	assert_eq(view.marks._told_trap(trap), {"curl": 0.15})
	view._hold("FOAM")
	assert_false(view.press(view.stage.pixel(view.model.corners[102])))
	assert_eq(probe.no.size(), 1)
	assert_eq(int(probe.no[0]["id"]), 102)
	assert_eq(view.marks.hands.held, "FOAM", "it stays in hand")


func test_the_streets_that_may_take_a_piece_shine_and_the_others_step_back() -> void:
	var view := _view()
	view.open(_model("turn"), 2)
	var stage := view.stage
	var plan: ShaderMaterial = stage._mats["plan"]
	stage.light_ways([], [], 0.0, 0.25, 40.0)
	assert_null(stage._ways, "nothing is made before it is needed")
	stage.light_ways([102], [3], 0.5, 0.25, 40.0)
	stage.set_light(view._frame)
	assert_true(stage._ways.visible)
	assert_not_null(stage._ways.mesh)
	assert_almost_eq(float(plan.get_shader_parameter(&"heed_least")), lerpf(stage.look.heed_least, 0.25, 0.5), 0.001)
	assert_almost_eq(float(plan.get_shader_parameter(&"use_share")), 0.5, 0.001, "and so do the streets they use")
	assert_gt(float(stage._ways.material.get_shader_parameter(&"heed_least")), 0.6)
	var was := stage._ways.mesh
	stage.light_ways([102], [3], 1.0, 0.25, 40.0)
	assert_same(stage._ways.mesh, was, "laid once")
	stage.light_ways([], [], 0.0, 0.25, 40.0)
	stage.set_light(view._frame)
	assert_false(stage._ways.visible)
	assert_almost_eq(float(plan.get_shader_parameter(&"heed_least")), stage.look.heed_least, 0.001)
	assert_almost_eq(float(plan.get_shader_parameter(&"use_share")), 1.0, 0.001)


func test_the_start_of_a_way() -> void:
	var way := PackedVector2Array([Vector2.ZERO, Vector2(10, 0), Vector2(10, 10)])
	assert_eq(RaidBoardLitWays.start_of(way, 4.0), PackedVector2Array([Vector2.ZERO, Vector2(4, 0)]))
	assert_eq(RaidBoardLitWays.start_of(way, 15.0), PackedVector2Array([Vector2.ZERO, Vector2(10, 0), Vector2(10, 5)]))
	assert_eq(RaidBoardLitWays.start_of(way, 99.0), way)


func test_the_world_can_compile_every_shader_of_the_board() -> void:
	for key: String in RaidBoardStage.SHADERS:
		var made := WorldShaders.of("raid_" + key)
		assert_gt(made.get_shader_uniform_list().size(), 0, "%s: a shader that does not compile knows none of its uniforms" % key)


func test_the_first_of_them_is_the_one_whose_way_is_drawn() -> void:
	var view := _view()
	view.open(_model("late"), 0)
	for f: Dictionary in view.model.frames:
		var way: Array = f["routes"][0] if not (f["routes"] as Array).is_empty() else []
		var at := view.marks._nearest(f)
		var there := (f["units"] as Array).filter(func(u: Dictionary) -> bool: return not way.is_empty() and not u["out"] and int(u["back"]) <= 0 and int(u["corner"]) == int(way[0]))
		if not there.is_empty():
			assert_true(there.any(func(u: Dictionary) -> bool: return int(u["id"]) == at), "step %d: the largest sign stands at the head of the red line" % int(f["step"]))
