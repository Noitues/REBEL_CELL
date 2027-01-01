extends GutTest
## The sequences round their HQ (storyboards H1, H3, H6): each comes to its last picture, by itself or by a press, and says so once.

var _world: World
var _start: CityViewModel


func before_all() -> void:
	var campaign := CityLabCampaign.new()
	_world = World.of_session()
	_world.size = Vector2(1280, 720)
	_world.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, _world.size)
	_world.set_places(campaign.model())
	_start = campaign.model()


func before_each() -> void:
	_world.stand(_world.rest(_start))


func after_all() -> void:
	_world.get_parent().queue_free()
	await wait_process_frames(2)


func _facts() -> HqFacts:
	var f := HqFacts.new()
	f.corp_name = "Solace"
	f.ours.assign([1, 2])
	for i in 5:
		f.powers.append({"out": i == 2, "by": "Flint" if i == 2 else "", "class_id": &"rigger", "id": &"b", "place": "Glassworks", "seen": true})
	for n: String in ["Hex", "Flint", "Rook"]:
		f.crew.append({"name": n, "class_id": &"breaker", "id": StringName(n), "lost": n == "Hex"})
	f.who = f.crew[1]
	return f


## Lays `e` over the World and plays it: headless, so it must be at its end at once.
func _play(e: HqEdge, f: HqFacts) -> void:
	add_child_autofree(e)
	e.size = _world.size
	e.setup(_world, f)
	watch_signals(e)
	e.play()
	await wait_process_frames(3)
	assert_signal_emit_count(e, "rested", 1)
	assert_false(e.motion_running(), "it is over")


func test_numbers() -> void:
	assert_eq(HqEdge.LOOK.validate(), [] as Array[String])


func test_row_has_the_winner_last() -> void:
	var names := _facts().row().map(func(c: Dictionary) -> String: return c["name"])
	assert_eq(names, ["Hex", "Rook", "Flint"])


func test_to_their_hq() -> void:
	var first := HqApproach.new()
	await _play(first, _facts())
	assert_false(first.again)
	assert_eq(WorldPanels.place().mode, &"city", "PAUSE, HQ and CREW are within reach here too")
	var f := _facts()
	f.fallen.append(f.crew[0])
	var second := HqApproach.new()
	await _play(second, f)
	assert_true(second.again)
	var caught := _facts()
	caught.tries = 1
	var third := HqApproach.new()
	await _play(third, caught)
	assert_true(third.again, "up there before, though nobody fell")
	assert_lt(second.length(), first.length() * 0.5, "the second time is short")


func test_from_the_gate_it_goes_on_to_where_a_run_begins() -> void:
	var e := HqApproach.new()
	await _play(e, _facts())
	assert_true(_world.shown().same_as(HqPose.gate().world_pose()), "it rests at the gate")
	e.go_in()
	await wait_process_frames(3)
	assert_signal_emit_count(e, "rested", 2)
	assert_true(_world.shown().same_as(_world.first_pose()), "before the first rooms: a run starts here without a jump")
	var share := 0.0
	while share < 0.8:  # the last bit stands in the row across, which bows out of the World's line of sight
		e.seek(e.length() - HqEdge.LOOK.in_seconds * (1.0 - share))
		var at := _world.camera.eye() / _world.look.metre
		assert_false(_inside(Vector2(at.x, at.z), at.y), "share %.2f: %s" % [share, at])
		share += 0.04


func test_a_won_city_is_lit_to_the_shore_and_the_next_campaign_begins_dark() -> void:
	var won := HqWon.new()
	await _play(won, _facts())
	for id in HqFacts.everywhere():
		assert_eq(_world._fronts[id].w > 0.0, not id in _facts().ours, "a front runs through all that was not ours: %d" % id)
	assert_eq(_world.map_share, 1.0, "from afar its quarters have the map's colours, at once when nothing moves")
	won.seek(HqEdge.LOOK.front.x)
	assert_almost_eq(_world._fronts[HqFacts.everywhere().filter(func(id: int) -> bool: return not id in _facts().ours)[0]].z, HqEdge.LOOK.foot_far * _world.look.metre, 0.01, "our light runs out from the foot of the Core")
	won.seek(won.length())
	assert_false(_world.neon.visible, "no word of the map stands at the horizon")
	var home := _world.pixel(_world.at(CityViewModel.HOME)) * won.size / _world.camera.viewport
	assert_true(Rect2(640, 360, 480, 260).has_point(home), "our HQ's quarter is in the lower middle right: %s" % home)
	for over: Control in [won._word_up, won.button]:
		assert_false(over.get_global_rect().grow(20.0).has_point(home), "nothing lies on it")
	_world.show_from(TitleCity.new().title)
	assert_eq(_world.map_share, 0.0, "the title keeps its own light")
	await _play(HqApproach.new(), _facts())
	assert_eq(_world.core.ours(), Vector2.ZERO)
	assert_true(HqFacts.everywhere().all(func(id: int) -> bool: return _world._fronts[id] == Vector4.ZERO), "no light of the last one is left")


func test_the_last_room_goes_with_its_sequence() -> void:
	var e := HqWon.new()
	add_child(e)
	e.setup(_world, _facts())
	var room := e._room
	assert_true(room.visible, "the fight was in a room")
	assert_true(room.hall.hall.material_override.get_shader_parameter(&"night_behind"), "one looks out, there is no store")
	e.seek(HqEdge.LOOK.leaves.y)
	assert_eq(room.lock.state["open"], 1.0)
	assert_eq(room.lock.state["lime"], 1.0, "the room is ours")
	e.seek(HqEdge.LOOK.way_down.x)
	assert_false(room.visible, "we are out of it")
	var ground := e.world._mats[0]
	assert_not_null(ground.get_shader_parameter(&"front_first"), "its light runs with a warm edge")
	e.free()
	assert_null(ground.get_shader_parameter(&"front_first"), "every other front has its own again")
	await wait_process_frames(2)
	assert_false(is_instance_valid(room))


func test_won_ends_on_one_verb() -> void:
	var e := HqWon.new()
	await _play(e, _facts())
	watch_signals(e)
	assert_false(e.button.disabled)
	e.button.pressed.emit()
	assert_signal_emitted(e, "file_asked")


func test_a_press_goes_to_the_end_and_does_nothing_else() -> void:
	var e := HqWon.new()
	add_child_autofree(e)
	e.setup(_world, _facts())
	e.seek(5.0)
	e._playing = true
	assert_true(e.button.disabled, "no verb on the way")
	watch_signals(e)
	e.complete_motion()
	e.complete_motion()
	assert_signal_emit_count(e, "rested", 1)
	assert_signal_not_emitted(e, "file_asked")
	assert_false(e.button.disabled)


func test_what_a_campaign_does_not_keep_is_not_in_the_file() -> void:
	var d := DossierFacts.new()
	d.corporation_id = &"solace"
	var file: AuditDossier = autofree(AuditDossier.new(d))
	var words := "\n".join(file.report_lines()) + "\n".join(file.note_words())
	for gone: String in ["ICE", "schematics", "down"]:
		assert_false(words.contains(gone), gone)
	assert_false(file.has_annex())
	d.schematics = 0
	d.next_ice = 0
	d.down = 0
	words = "\n".join(file.report_lines()) + "\n".join(file.note_words())
	for there: String in ["ICE", "schematics", "down"]:
		assert_true(words.contains(there), there)


func test_the_file_tells_how_it_ended() -> void:
	var d := DossierFacts.new()
	d.corporation_id = &"solace"
	d.closed_by = "no operative left"
	d.raid_log = [{"heat": 25, "words": "HELD"}, {"heat": 50, "words": "OVERRUN, HQ LOST"}]
	d.crew = [{"name": "Ozzy", "class_id": &"wrecker", "class_name": "Sapper", "rank": 1, "alive": false, "runs": 2, "post": ""},
		{"name": "Dice", "class_id": &"ghost", "class_name": "Hacker", "rank": 1, "alive": true, "runs": 1, "post": "", "caught": true}]
	assert_eq(d.at_large(), 0)
	for won: bool in [false, true]:
		d.won = won
		var file := AuditDossier.new(d)
		add_child_autofree(file)
		assert_true(file.has_annex())
		assert_not_null(file.annex.find_child("Raid2", true, false))
		assert_eq("\n".join(file.report_lines()).contains("no operative left"), not won)
		assert_eq((file.personnel.find_child("Operative_Dice", true, false).find_child("Fate", true, false) as Label).text, "CAPTURED")
		assert_eq(file.personnel.find_children("*", "ForTheLost", true, false).size(), 1 if won else 0, "only after a win, only for the dead")


func test_case_file() -> void:
	for end: HqCaseFile.End in [HqCaseFile.End.WON, HqCaseFile.End.LOST, HqCaseFile.End.STOPPED]:
		var d := DossierFacts.new()
		d.won = end == HqCaseFile.End.WON
		d.abandoned = end == HqCaseFile.End.STOPPED
		d.corporation_id = &"solace"
		d.corporation_name = "Solace Biosystems"
		d.home_max = 50
		d.heat_max = 100
		var e := HqCaseFile.new()
		var none: Array[Dictionary] = []
		e.with_file(end, d, none)
		await _play(e, _facts())
		watch_signals(e)
		for b: VinylButton in [e.file.main_menu_button, e.file.new_campaign_button]:
			assert_true(b.is_visible_in_tree() and not b.disabled, "%s can be pressed" % b.name)
			assert_true(Rect2(0, 0, 1280, 720).encloses(b.get_global_rect()), "%s is on the screen: %s" % [b.name, b.get_global_rect()])
			b.pressed.emit()
		assert_signal_emitted(e, "main_menu_pressed")
		assert_signal_emitted(e, "new_campaign_pressed")


func test_the_stamp_covers_no_word_and_only_pause_is_left() -> void:
	for how: HqCaseFile.End in [HqCaseFile.End.WON, HqCaseFile.End.LOST]:
		var d := DossierFacts.new()
		d.won = how == HqCaseFile.End.WON
		var e := HqCaseFile.new()
		e.with_file(how, d, [])
		add_child_autofree(e)
		e.size = _world.size
		e.setup(_world, _facts())
		await wait_process_frames(4)
		e.seek(e.length())
		await wait_process_frames(6)
		var f := e.file.fields
		var to := f.get_global_transform().affine_inverse() * e.file.case_stamp.get_global_transform()
		var stamp := to * Rect2(Vector2.ZERO, e.file.case_stamp.size)
		var frame := to * PackedVector2Array([Vector2.ZERO, Vector2(e.file.case_stamp.size.x, 0), e.file.case_stamp.size, Vector2(0, e.file.case_stamp.size.y)])
		var font := f.get_theme_font(&"font")
		var px := f.get_theme_font_size(&"font_size")
		var high := font.get_height(px) + f.get_theme_constant(&"line_spacing")
		var lines := e.file.report_lines()
		for i in lines.size():
			var words := Rect2(0, high * i, font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x, high)
			var corners := PackedVector2Array([words.position, Vector2(words.end.x, words.position.y), words.end, Vector2(0, words.end.y)])
			assert_eq(Geometry2D.intersect_polygons(frame, corners).size(), 0, "%s: %s" % [how, lines[i]])
		assert_true(f.get_rect().size.x + 30.0 >= stamp.end.x, "it is on the sheet")
		var words: Array[Node] = e.find_children("*", "VinylSticker", false, false)
		assert_eq(words.size(), 1 if d.won else 0, "won: one word of ours, lost: none")
		for w: VinylSticker in words:
			for sheet: Control in e.find_children("*", "LooseSheet", false, false):
				assert_eq(Geometry2D.intersect_polygons(_outline(sheet, Rect2(Vector2.ZERO, sheet.size)), _outline(w, w.body_rect)).size(), 0, "it lies on the city, on no paper of theirs")
		assert_eq(WorldPanels.layer().tabs.shown, [&"pause"] as Array[StringName])
		WorldPanels.layer().open(&"crew")
		assert_false(WorldPanels.layer().standing(), "nobody is left to look at but in the file")


## The four corners of `r`, what is drawn of `c`, as it lies.
func _outline(c: Control, r: Rect2) -> PackedVector2Array:
	return c.get_transform() * PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


func test_no_stand_on_a_way_is_under_the_ground_or_in_a_house() -> void:
	var first := HqApproach.new()
	await _play(first, _facts())
	var won := HqWon.new()
	await _play(won, _facts())
	for e: HqEdge in [first, won]:
		var least := INF
		var t := 0.0
		while t <= e.length():
			e.seek(t)
			least = minf(least, _world.camera.eye().y / _world.look.metre)
			var at := Vector2(_world.camera.eye().x, _world.camera.eye().z) / _world.look.metre
			assert_false(_world.shown().lens > 0.0 and _inside(at, _world.camera.eye().y / _world.look.metre), "%s at %.2f: %s" % [e.get_script().get_global_name(), t, at])
			t += 0.1
		assert_gt(least, 2.0, "over the ground")


func test_the_way_back_is_the_way_there() -> void:
	var there := HqPose.face().mix(HqPose.far(), 0.3)
	var back := HqPose.far().mix(HqPose.face(), 0.7)
	assert_true(there.world_pose().same_as(back.world_pose()))


func test_our_light_climbs_what_is_out_and_its_beam_comes_last() -> void:
	var e := HqWon.new()
	await _play(e, _facts())
	assert_eq(_world.core.strength(), 0.0, "nothing of theirs burns")
	assert_eq(_world.core.ours(), Vector2.ONE)
	e.seek((HqEdge.LOOK.gate_out + HqEdge.LOOK.ours_gate.x) * 0.5)
	assert_eq(_world.core.strength(), 0.0, "a moment of nothing")
	assert_eq(_world.core.ours(), Vector2.ZERO)
	e.seek(HqEdge.LOOK.bridges.x)
	assert_eq(_world.core.ours().y, 0.0, "the bridges are last")


func _inside(at: Vector2, up: float) -> bool:
	var city := CityMeshes.of_session().borrow_far().city
	for i in city.footprints.size():
		if city.footprints[i].size() > 2 and city.heights[i] > up and Geometry2D.is_point_in_polygon(at, city.footprints[i]):
			return true
	return false
