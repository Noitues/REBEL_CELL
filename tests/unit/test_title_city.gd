extends GutTest
## The title in the World and the page of choices (doors_takes.md, TITLE and A2), tier fast: where the Core stands in each picture, whose light burns from
## where, and that the page starts the very campaign it shows.

const TITLE := "res://scenes/menu/title_scene.tscn"
const SLOT := "gut_title_city"
const SCREEN := Vector2(1280, 720)

var _campaign := CityLabCampaign.new()


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.scene_switching_enabled = false
	RunManager.delete_slot(SLOT)
	RunManager.save_slot = SLOT
	RunManager.reset()


func after_each() -> void:
	Motion.force_live = false
	AudioDirector.muted = false
	TitleCity.forced = false
	RunManager.delete_slot(SLOT)
	RunManager.reset()
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.scene_switching_enabled = true


func after_all() -> void:
	World.of_session().get_parent().free()  # it must not stay open without its meshes: the next script gets a new one
	CityMeshes.of_session().close()


func _title() -> Control:
	return add_child_autofree(load(TITLE).instantiate())


func test_numbers_are_sound() -> void:
	assert_eq((load(TitleCityLook.CONFIG_PATH) as TitleCityLook).validate(), [] as Array[String])


func test_the_core_stands_where_the_page_leaves_room() -> void:
	var c := TitleCity.new()
	var m := (load(CityViewLookData.CONFIG_PATH) as CityViewLookData).metre
	for pair: Array in [[c.title, c.look.title_on], [c.over, c.look.over_on], [c.core, c.look.core_on]]:
		var cam := CityIsoCamera.new()
		cam.viewport = SCREEN
		(pair[0] as WorldPose).put(cam)
		var at: Vector3 = cam.transform().affine_inverse() * (c.look.core * m)
		var k := tan(deg_to_rad(c.look.lens) * 0.5)
		var on := Vector2(0.5 + at.x / -at.z / k * 0.5, 0.5 - at.y / -at.z / k * 0.5 * SCREEN.x / SCREEN.y)
		assert_almost_eq(on.x, (pair[1] as Vector2).x, 0.01, "across")
		assert_almost_eq(on.y, (pair[1] as Vector2).y, 0.01, "down")


func test_from_above_only_our_ground_is_lit_and_the_title_has_every_light() -> void:
	var c := TitleCity.new()
	var screen: Control = add_child_autofree(Control.new())
	screen.size = SCREEN
	c.open(screen, _campaign.model())
	assert_eq(c.world.shown(), c.title, "it opens at the title")
	var lit := func(id: int) -> bool: return c.world._fronts[id].z >= c.world.reach(id, c.world.at(CityViewModel.HOME)) * c.world.look.metre
	for id: int in _campaign.sites:
		assert_true(lit.call(id), "%d burns, seen from our roof" % id)
	c.show_from(c.rest)
	for id: int in _campaign.sites:
		if id in _campaign.ours:
			assert_true(lit.call(id), "%d is ours" % id)
		else:
			assert_eq(c.world._fronts[id].z, 0.0, "%d is theirs: dark" % id)
	c.show_from(c.title)
	assert_true(_campaign.sites.keys().all(lit), "back home it burns again")
	c.show_from(c.core)
	assert_true(_campaign.sites.keys().all(lit), "and before the Core")


func test_a_choice_goes_round_and_says_so() -> void:
	var options: Array[Dictionary] = [{"name": "A"}, {"name": "B"}, {"name": "C"}]
	var r: ChoiceRow = add_child_autofree(ChoiceRow.new("head", options, 1))
	watch_signals(r)
	assert_eq(r.value.text, "B")
	r.step(1)
	r.step(1)
	assert_eq(r.value.text, "A", "round at the end")
	r.step(-1)
	assert_eq(r.index, 2)
	assert_signal_emit_count(r, "changed", 3)
	r.fill([{"name": "only"}] as Array[Dictionary], r.index)
	r.step(1)
	assert_eq(r.index, 0, "one option: nothing to step to")
	assert_signal_emit_count(r, "changed", 3)


func test_the_page_starts_the_campaign_it_shows() -> void:
	var t := _title()
	t.choose_campaign(SLOT)
	assert_eq(t.panel_name, "new")
	var page := t.find_child("CampaignPage", true, false) as CampaignPage
	page.city_seed.step(1)
	page.city_seed.step(1)
	page.runner.step(1)
	var plan := page.plan()
	assert_eq(plan["seed"], 3)
	assert_null(RunManager.campaign, "nothing has begun yet")
	page.start.pressed.emit()
	assert_not_null(RunManager.campaign)
	assert_eq(RunManager.save_slot, SLOT)
	assert_eq(RunManager.campaign.corporation_id, plan["corporation"])
	assert_eq(RunManager.campaign.ice_level, plan["ice"])
	assert_eq(RunManager.campaign.home_variant_id, plan["home"])
	var first := RunManager.campaign
	page.start.pressed.emit()
	assert_eq(RunManager.campaign, first, "a second press starts no second one")


func test_back_from_the_page_is_the_title() -> void:
	var t := _title()
	t.choose_campaign(SLOT)
	var back := InputEventAction.new()
	back.action = &"ui_cancel"
	back.pressed = true
	t._unhandled_input(back)
	assert_eq(t.panel_name, "main")
	assert_null(RunManager.campaign)
	assert_true(RunManager.slot_summary(SLOT).is_empty(), "nothing was saved")
	for v: VerbSticker in t.verbs:
		assert_eq(v.modulate.a, 1.0, "every sticker is there again")


func test_the_lights_go_out_from_the_core_to_our_feet() -> void:
	var c := TitleCity.new()
	var screen: Control = add_child_autofree(Control.new())
	screen.size = SCREEN
	c.open(screen, _campaign.model())
	c.go_dark(c.look.quit_core)
	assert_eq(c.world.core.strength(), 0.0, "the Core is out first")
	var ours := c.world.reach(CityViewModel.HOME, c.world.at(CityViewModel.HOME)) * c.world.look.metre
	assert_gt(c.world._fronts[CityViewModel.HOME].z, ours * 0.5, "ours still burns")
	c.go_dark(1.0)
	for id: int in _campaign.sites:
		assert_eq(c.world._fronts[id].z, 0.0, "%d is out" % id)


func test_the_game_ends_once_in_the_dark_and_at_once_on_a_press() -> void:
	Motion.force_live = true
	for press: bool in [false, true]:
		var screen: Control = add_child_autofree(Control.new())
		var ended := [0]
		var shown := [0.0]
		LightsOut.start(screen, 1.5, func(share: float) -> void: shown[0] = share, func() -> void: ended[0] += 1)
		await wait_process_frames(1)
		assert_eq(ended[0], 0, "it is dark first")
		if press:
			var key := InputEventKey.new()
			key.keycode = KEY_K
			key.pressed = true
			get_viewport().push_input(key)
			assert_eq(ended[0], 1, "a press closes at once")
		assert_true(await BoundedWait.until(get_tree(), func() -> bool: return ended[0] > 0, 4.0))
		await wait_process_frames(3)
		assert_eq(ended[0], 1)
		assert_eq(shown[0], 1.0)


func test_a_new_campaign_clears_the_last_light_of_the_one_before() -> void:
	TitleCity.forced = true
	var t := _title()
	await get_tree().process_frame
	var world: World = t.city.world
	world.set_wide_front(HqFacts.everywhere(), Vector2.ZERO, 0.0)  # an ended campaign's: nothing burns
	t.choose_campaign(SLOT)
	await BoundedWait.until(get_tree(), func() -> bool: return t.panel_name == "new", 10.0)
	var dead := Vector2(12345.0, 0.0)
	world.set_wide_front(HqFacts.everywhere(), dead, 0.0)
	var page: CampaignPage = t._panel.find_child("CampaignPage", true, false)
	t.start_campaign(page.plan())
	# the flight to the city view has laid the new campaign's own by now: what matters is that none is the old one's
	assert_false(Array(world._fronts).any(func(f: Vector4) -> bool: return is_equal_approx(f.x, dead.x * world.look.metre)), "no front of the ended campaign is left in any district")
	assert_eq(world._mats[0].get_shader_parameter(&"front_rest"), Vector4.ZERO, "nor over nobody's ground")
	await BoundedWait.until(get_tree(), func() -> bool: return RunBridge.under_way() == null, 10.0)
	assert_not_null(RunManager.campaign)
	# It ends here, while no scene is changed: the city view would come into the next script's tree.
	await BoundedWait.until(get_tree(), func() -> bool: return RunBridge.under_way() == null, 10.0)
	assert_null(RunBridge.under_way())


func test_no_flight_of_the_title_has_a_glowing_rim() -> void:
	var c := TitleCity.new()
	var screen: Control = add_child_autofree(Control.new())
	screen.size = SCREEN
	c.open(screen, _campaign.model())
	assert_eq(c.world._mats[0].get_shader_parameter(&"front_hot"), 0.0)
	c.world.glow_front(true)
	assert_eq(c.world._mats[0].get_shader_parameter(&"front_hot"), c.world.look.front_hot, "power that comes glows")


func test_saved_is_said_in_the_corner_and_then_gone() -> void:
	var w := SavedWord.on(add_child_autofree(Control.new()), SCREEN)
	assert_eq(w.position + w.size + SavedWord.EDGE, SCREEN)
	w.say()
	assert_true(w.motion_running())
	w.complete_motion()
	await get_tree().process_frame
	assert_false(is_instance_valid(w))
