extends GutTest
## One mount of PAUSE, HQ and CREW for every place in the World (docs/storyboards/transitions/PW_one_mount.md): the last place that said its line
## counts, the tabs never move, a flight goes on from where it was held, and where nobody says anything there is nothing.

const SCREEN := Vector2(1280, 720)
const SITE := 1
const STILL_S := 0.6

var _campaign := CityLabCampaign.new()
var _world: World


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = "gut_test_world_panels"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	RunManager.new_campaign(1)


func after_all() -> void:
	World.of_session().free()  # it would stand on the meshes that went


func after_each() -> void:
	WorldPanels.layer().close_now()
	assert_false(get_tree().paused, "nothing leaves the tree standing")
	Motion.force_live = false
	if is_instance_valid(_world):
		_world.free()
	CityMeshes.of_session().close()
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	AudioDirector.muted = false


func _key(code: int) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		get_viewport().push_input(e, true)


func _place(mode: StringName, hold: Callable = Callable()) -> Control:
	var c: Control = add_child_autofree(Control.new())
	WorldPanels.here(c, mode, hold)
	return c


func test_the_last_place_counts_and_the_one_before_comes_back() -> void:
	assert_null(WorldPanels.place(), "nobody said anything")
	_key(KEY_H)
	assert_eq(WorldPanels.layer().current, &"", "no keys")
	assert_false(WorldPanels.layer().tabs.is_visible_in_tree(), "no tabs")
	var run := _place(&"run")
	WorldPanels.place().pause_at = func() -> Vector2: return Vector2(7, 7)
	WorldPanels.facts(run, func(_mode: StringName) -> PanelFacts:
		var f := PanelFacts.new()
		f.last_run = "the run's"
		return f)
	var layer := WorldPanels.layer()
	var tabs := layer.tabs.get_global_rect()
	var fight := _place(&"fight")
	assert_eq(WorldPanels.place().mode, &"fight")
	assert_eq(WorldPanels.first_of(&"pause_at").call(), Vector2(7, 7), "a run's fight pauses where the run does")
	assert_eq(WorldPanels.read(&"fight").last_run, "the run's")
	WorldPanels.here(fight, &"moving")
	assert_eq(WorldPanels.place().mode, &"moving", "said again it changes")
	assert_true(layer.tabs.is_visible_in_tree())
	fight.queue_free()
	assert_eq(WorldPanels.place().mode, &"run", "at once, not when it is freed")
	await get_tree().process_frame
	assert_same(WorldPanels.layer(), layer)
	assert_eq(layer.tabs.get_global_rect(), tabs, "the tabs never move")
	WorldPanels.left(run)
	assert_null(WorldPanels.place())
	assert_false(layer.tabs.is_visible_in_tree())


func test_a_place_that_goes_takes_the_open_panel_with_it() -> void:
	var told: Array[bool] = []
	var raid := _place(&"raid", func(on: bool) -> void: told.append(on))
	_key(KEY_ESCAPE)
	assert_eq(WorldPanels.layer().current, &"pause", "Esc nobody else wants")
	assert_eq(told, [true] as Array[bool], "its own hold")
	remove_child(raid)
	assert_false(WorldPanels.layer().standing())
	assert_eq(told, [true, false] as Array[bool])
	add_child(raid)
	assert_eq(WorldPanels.place().mode, &"raid", "it is there again")
	var flight := _place(&"moving")
	_key(KEY_C)
	assert_eq(WorldPanels.layer().current, &"crew")
	WorldPanels.layer().close_now()
	assert_eq(told.size(), 2, "a flight over the raid's board leaves the board's own switch alone")
	WorldPanels.left(flight)


func test_a_place_in_a_viewport_of_its_own_has_them_there() -> void:
	_place(&"city")
	var view: SubViewport = add_child_autofree(SubViewport.new())
	view.size = Vector2i(SCREEN)
	var c := Control.new()
	view.add_child(c)
	WorldPanels.here(c, &"run")
	await get_tree().process_frame
	assert_same(WorldPanels.layer().get_viewport(), view)
	view.free()
	await get_tree().process_frame
	assert_same(WorldPanels.layer().get_viewport(), get_viewport(), "back with the place that is left")
	assert_eq(WorldPanels.layer().tabs.get_global_rect().size, WorldPanels.layer().tabs.size)


func test_the_title_has_none() -> void:
	var title: Node = add_child_autofree(load(RunManager.TITLE_SCENE).instantiate())
	await get_tree().process_frame
	assert_null(WorldPanels.place())
	title.queue_free()


func test_a_dive_is_held_in_the_middle_and_goes_on_from_there() -> void:
	_world = World.new()
	add_child(_world)
	_world.size = SCREEN
	_world.open(CityLabCampaign.CITY, CityLabCampaign.MAP, _campaign.from, _campaign.to, SCREEN)
	var view := CityView.new(_world)
	view.size = SCREEN
	add_child_autofree(view)
	view.open(CityLabCampaign.CITY, CityLabCampaign.MAP, _campaign.from, _campaign.to, _campaign.model())
	assert_eq(WorldPanels.place().mode, &"city")
	var way := CityRunWay.new(view, _world, func(_site: int) -> int: return 7)
	add_child_autofree(way)
	watch_signals(way)
	Motion.force_live = true
	var top := _world.shown().wide
	way.down(SITE)
	assert_eq(WorldPanels.place().mode, &"moving")
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return _world.shown().wide < top * 0.8, 10.0), "it dives")
	for key: int in [KEY_H, KEY_ESCAPE]:
		_key(key)
		var layer := WorldPanels.layer()
		assert_ne(layer.current, &"", "it opens in the middle of the dive")
		var held := _world.shown()
		assert_signal_not_emitted(way, "arrived", "no key of ours ends the flight")
		assert_false(await BoundedWait.until(get_tree(), func() -> bool: return not _world.shown().same_as(held), STILL_S), "the World stands")
		layer.close_now()
		assert_true(_world.shown().same_as(held), "from the same moment")
		assert_true(await BoundedWait.until(get_tree(), func() -> bool: return _world.shown().wide < held.wide, 5.0), "and on, further down")
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return get_signal_emit_count(way, "arrived") > 0, 60.0), "to its end")
	assert_eq(WorldPanels.place().mode, &"run")
	Motion.force_live = false
	way.up()
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return get_signal_emit_count(way, "returned") > 0, 5.0))
	assert_eq(WorldPanels.place().mode, &"city", "the city's again")
