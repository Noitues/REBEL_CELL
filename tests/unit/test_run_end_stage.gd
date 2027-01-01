extends GutTest
## How a run ends (storyboards D3 DOWN, D4 TAKEN), the picture alone (its way through the campaign: `test_b_run_end.gd`): the rule that a played edge, a skipped one and one under reduce effects all land on the same picture.


func before_each() -> void:
	Motion.force_live = false
	AudioDirector.muted = true


func after_each() -> void:
	Motion.force_live = false
	AudioDirector.muted = false


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


func test_played_and_skipped_end_the_same() -> void:
	var look := RunEndLookData.shipped()
	for edge: StringName in [RunEndStage.TAKEN, RunEndStage.DOWN_STREET]:
		var pictures: Array = []
		for skip in [false, true]:
			var stage: RunEndStage = add_child_autofree(RunEndStage.new())
			stage.setup(edge, null, {"class_id": &"breaker", "id": &"op", "name": "HEX"}, {"from": 6, "to": 14, "max": 100})
			if not skip:
				for i in 25:
					stage.seek(look.length(edge) * float(i) / 25.0)
			stage.complete_motion()
			pictures.append([stage.photo.position, stage.photo.scale, stage.photo.rotation_degrees, stage.word.scale, stage.verb.modulate.a,
				stage.gauge.heat, stage.gauge.add, stage.photo.crossed, stage.position])
		assert_eq(pictures[0], pictures[1], "%s: one end state" % edge)
		assert_eq([int(pictures[1][5]), pictures[1][6]], [6, 8], "%s: the Heat line waits at the old Heat with this run's part hatched" % edge)


func test_a_press_ends_the_edge() -> void:
	Motion.force_live = true
	var stage: RunEndStage = add_child_autofree(RunEndStage.new())
	stage.setup(RunEndStage.TAKEN, null, {"class_id": &"breaker", "id": &"op", "name": "HEX"}, {"from": 6, "to": 14, "max": 100})
	watch_signals(stage)
	stage.play()
	assert_true(stage.motion_running())
	stage.complete_motion()
	assert_false(stage.motion_running())
	assert_signal_emitted(stage, "rested")
	assert_signal_not_emitted(stage, "verb_pressed", "the press that ends it does nothing else")


func test_the_pressed_verb_goes_once_and_ends_at_once_when_skipped() -> void:
	Motion.force_live = true
	var stage: RunEndStage = add_child_autofree(RunEndStage.new())
	stage.setup(RunEndStage.TAKEN, null, {"class_id": &"breaker", "id": &"op", "name": "HEX"}, {"from": 6, "to": 14, "max": 100})
	stage.complete_motion()
	watch_signals(stage)
	stage.verb.pressed.emit()
	assert_true(stage.verb.motion_running(), "it lifts and slams")
	stage.verb.pressed.emit()
	assert_signal_emit_count(stage, "verb_pressed", 1, "a second press asks for nothing again")
	stage.verb.complete_motion()
	assert_false(stage.verb.motion_running())
	assert_eq(stage.verb.sticker.scale, Vector2.ONE, "down on the wall")


func test_the_look_is_sound() -> void:
	var look := RunEndLookData.shipped()
	assert_eq(Array(look.validate()), [])
	assert_almost_eq(look.length(RunEndStage.TAKEN), 2.2, 0.001)
	assert_almost_eq(look.length(RunEndStage.DOWN), 3.6, 0.001)
	assert_almost_eq(look.length(RunEndStage.DOWN_STREET), 2.5, 0.001)


## From the last pick to the report, and from the report into the flight: what a player waits for after every run (3.5 s at most each, with the pick's flight).
func test_a_later_run_ends_sooner_with_the_same_beats() -> void:
	var look := RunEndLookData.shipped()
	var flight := (Motion.seconds(NotebookLook.shared().peel_motion) + Motion.delay_of(NotebookLook.shared().fly_motion) + Motion.seconds(NotebookLook.shared().fly_motion)) \
			/ NotebookLook.shared().pick_pace
	for edge: StringName in [&"taken", &"taken_room"]:
		var row := look.row_again(edge)
		assert_ne(row, edge)
		assert_eq((look.times[String(row)] as Dictionary).keys(), (look.times[String(edge)] as Dictionary).keys(), "nothing is left out")
		assert_lt(flight + look.length(row) + look.page_after_again + look.aside_again_s, 3.5)
	assert_eq(look.row_again(&"down"), &"down", "a lost run keeps its time")
	var stage := RunEndStage.new()
	add_child_autofree(stage)
	stage.again = true
	stage.setup(RunEndStage.TAKEN, null, {"class_id": &"hacker", "id": &"HEX", "name": "HEX"}, {"from": 0, "to": 10, "max": 100, "marks": [] as Array[int]})
	assert_eq(stage._end_at(), look.length(&"taken_again"))


func test_our_ground_goes_dark_from_the_outside_in_and_the_hq_last() -> void:
	var campaign := CityLabCampaign.new()
	var city: World = add_child_autofree(World.new())
	city.size = Vector2(1280, 720)
	city.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, city.size)
	city.set_places(campaign.model())
	city.stand(Vector3(500, 300, 400))
	var fell := city.shown()
	var theirs: int = campaign.model().sites.keys().filter(func(id: int) -> bool: return not id in campaign.ours)[0]
	for id: int in campaign.model().sites:
		city.set_front(id, city.at(id), 1.0)  # as the climb leaves it: all of the city burns
	var ground := LastGround.new(city, campaign.model(), RunEndLookData.shipped())
	ground.rise(0.0)
	assert_true(city.shown().same_as(fell), "the rise starts where the run ended, without a jump")
	assert_true(city.has_front(theirs), "and in the light it ended in")
	ground.rise(1.0)
	assert_false(city.has_front(theirs), "up there only our ground burns")
	assert_true(city.has_front(CityViewModel.HOME))
	ground.set_out(1.0)
	assert_false(city.has_front(CityViewModel.HOME), "until that is dark as well")
	var order := ground.order()
	assert_eq(order.size(), campaign.ours.size(), "every district of ours")
	assert_eq(order[-1], CityViewModel.HOME, "the HQ is the last one")
	for i in order.size():
		assert_eq(ground.power(i, 0.0), 1.0, "all burn at first")
		assert_eq(ground.power(i, 1.0), 0.0, "all are dark in the end")
		if i > 0:
			assert_gte(ground.power(i, 0.5), ground.power(i - 1, 0.5), "never dark before one that lies farther out")
	for edge: StringName in [LastLightsStage.LAST, LastLightsStage.STOP]:
		var ends: Array = []
		for skip in [false, true]:
			var lights: LastLightsStage = add_child_autofree(LastLightsStage.new())
			lights.setup(edge, ground, [{"class_id": &"breaker", "id": &"a", "name": "HEX"}, {"class_id": &"breaker", "id": &"b", "name": "JAX"}] as Array[Dictionary])
			watch_signals(lights)
			if not skip:
				for i in 20:
					lights.seek(RunEndLookData.shipped().length(edge) * i / 20.0)
			lights.complete_motion()
			assert_signal_emitted(lights, "rested")
			ends.append([(lights.row.get_child(0) as Control).position.snappedf(0.01), lights.clock(), ground.home().snappedf(0.01)])
		assert_eq(ends[0], ends[1], "%s: played and skipped end the same" % edge)


## We stop: everybody is there, whole, until only our last light is left; it goes out after the last face is turned down; then the table is empty.
func test_we_stop_turns_the_faces_down_before_the_last_light() -> void:
	var look := RunEndLookData.shipped()
	var row: Dictionary = look.times["stop"]
	assert_gte(float(row["turn"][0]), float(row["ground"][1]), "the faces are seen until the last light")
	assert_gte(float(row["window"][0]), float(row["turn"][1]), "and that burns until the last one is turned")
	var people: Array[Dictionary] = []
	for who in ["HEX", "JAX", "MOTH", "TALLY", "VEX", "JUNO", "OZZY", "FLINT"]:
		people.append({"class_id": &"breaker", "id": StringName(who), "name": who})
	var lights: LastLightsStage = add_child_autofree(LastLightsStage.new())
	lights.size = Vector2(1280, 720)
	lights.setup(LastLightsStage.STOP, null, people)
	var screen := Rect2(Vector2.ZERO, lights.size)
	lights.row.seats = {"HEX": Vector4(60, 640, 90, 3.0)}
	lights.seek(0.0)
	var hex := lights.row.get_child(0) as RunnerPhoto
	assert_almost_eq(hex.get_transform() * (hex.size * 0.5), Vector2(60, 640), Vector2.ONE * 0.1, "it begins where it lay in the city's hand")
	assert_almost_eq(hex.size.x * hex.scale.x, 90.0, 0.1, "as large as it was there")
	lights.seek(float(row["ground"][1]))
	for p: RunnerPhoto in lights.row.get_children():
		assert_eq([p.turned, p.crossed], [0.0, 0.0], "%s is whole" % p.caption)
		assert_true(screen.encloses(p.get_transform() * Rect2(Vector2.ZERO, p.size)), "%s is on the screen" % p.caption)
	lights.seek(float(row["window"][0]))
	for p: RunnerPhoto in lights.row.get_children():
		assert_eq(p.turned, 1.0, "%s lies face down" % p.caption)
	lights.complete_motion()
	for p: RunnerPhoto in lights.row.get_children():
		assert_false(screen.intersects(p.get_transform() * Rect2(Vector2.ZERO, p.size)), "%s is taken off" % p.caption)


## The safety net: the photo falls with the fight, is pulled back to where it was and never crossed out; the word is gone and says what it cost.
func test_the_safety_net_pulls_the_photo_back() -> void:
	var look := RunEndLookData.shipped()
	var pictures: Array = []
	for skip in [false, true]:
		var stage: RunEndStage = add_child_autofree(RunEndStage.new())
		stage.setup(RunEndStage.NET, null, {"class_id": &"breaker", "id": &"op", "name": "HEX"}, {"from": 6, "to": 14, "max": 100})
		var row: Dictionary = look.times["net"]
		stage.seek(float(row["slip"][0]))
		var stood := stage.photo.position
		if not skip:
			stage.seek(float(row["pull"][0]))
			assert_gt(stage.photo.position.y, stood.y + stage.size.y * 0.3, "it falls with the fight")
			for i in 25:
				stage.seek(look.length(RunEndStage.NET) * float(i) / 25.0)
		stage.complete_motion()
		assert_almost_eq(stage.photo.position.distance_to(stood), 0.0, 0.5, "and stands where it stood")
		assert_eq(stage.photo.crossed, 0.0, "nobody is lost")
		assert_false(stage.word.visible, "DOWN fell on")
		assert_true(stage.caught.visible)
		var picture := [stage.photo.position.snappedf(0.01), stage.photo.scale, snappedf(stage.photo.rotation_degrees, 0.01), stage.caught.position.snappedf(0.01),
			stage.caught.scale, stage.verb.modulate.a]  # a Control that is moved often drifts by a ten-thousandth of a pixel
		pictures.append(picture)
	assert_eq(pictures[0], pictures[1], "one end state")


## Enter presses the one button there is, though nothing takes the focus.
func test_enter_goes_on_and_then_leaves() -> void:
	var stage: RunEndStage = add_child_autofree(RunEndStage.new())
	stage.setup(RunEndStage.NET, null, {"class_id": &"breaker", "id": &"op", "name": "HEX"}, {"from": 6, "to": 14, "max": 100})
	watch_signals(stage)
	stage.play()
	assert_true(stage.waiting())
	assert_null(get_viewport().gui_get_focus_owner(), "nothing takes the focus")
	_enter()
	await _frames()
	assert_false(stage.waiting(), "CONTINUE")
	assert_signal_not_emitted(stage, "verb_pressed")
	_enter()
	await _frames()
	assert_signal_emitted(stage, "verb_pressed", "TO THE CITY")


func _enter() -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ENTER
		e.pressed = down
		get_viewport().push_input(e)
