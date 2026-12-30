extends GutTest
## The sequences round their HQ (storyboards H1, H3, H6): each comes to its last picture, by itself or by a press, and says so once.



func _stage() -> CityViewStage:
	var stage := CityViewStage.new(load("res://content/config/city_view_look.tres"))
	add_child_autofree(stage)
	stage.size = Vector2(1280, 720)
	var campaign := CityLabCampaign.new()
	stage.open(TheirHq.clear_ground(CityLabCampaign.city), CityLabCampaign.MAP, campaign.from, campaign.to, stage.size)
	return stage


func _facts() -> HqFacts:
	var f := HqFacts.new()
	f.corp_name = "Solace"
	f.corp_color = Palette.PAPER
	for i in 5:
		f.powers.append({"out": i == 2, "by": "Flint" if i == 2 else "", "class_id": &"rigger", "id": &"b", "place": "Glassworks", "seen": true})
	for n: String in ["Hex", "Flint", "Rook"]:
		f.crew.append({"name": n, "class_id": &"breaker", "id": StringName(n), "lost": n == "Hex"})
	f.who = f.crew[1]
	return f


## Lays `e` over a stage and plays it: headless, so it must be at its end at once.
func _play(e: HqEdge, f: HqFacts) -> void:
	var stage := _stage()
	add_child_autofree(e)
	e.size = stage.size
	e.setup(stage, stage.put_hq(), f)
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
	var f := _facts()
	f.fallen.append(f.crew[0])
	var second := HqApproach.new()
	await _play(second, f)
	assert_true(second.again)
	assert_lt(second.length(), first.length() * 0.5, "the second time is short")


func test_won_ends_on_one_verb() -> void:
	var e := HqWon.new()
	await _play(e, _facts())
	watch_signals(e)
	assert_false(e.button.disabled)
	e.button.pressed.emit()
	assert_signal_emitted(e, "file_asked")


func test_a_press_goes_to_the_end_and_does_nothing_else() -> void:
	var e := HqWon.new()
	var stage := _stage()
	add_child_autofree(e)
	e.setup(stage, stage.put_hq(), _facts())
	e.seek(5.0)
	e._playing = true
	assert_true(e.button.disabled, "no verb on the way")
	watch_signals(e)
	e.complete_motion()
	e.complete_motion()
	assert_signal_emit_count(e, "rested", 1)
	assert_signal_not_emitted(e, "file_asked")
	assert_false(e.button.disabled)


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
