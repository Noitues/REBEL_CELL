extends GutTest
## A run at their HQ is lost (`BRunEnd`, `EndCore`): the camera goes out of the Core's window, or out of the last room's door, and falls beside the Core; the
## Core stays as the run saw it until the city has the picture. Headless: the end states.

const GAME := preload("res://scenes/b/b_game.tscn")
const MOVES := 40

var _game: BGame
var _driver: BJumpDriver


func before_each() -> void:
	RunWorld.forced = true
	BCityPage.forced = true
	AudioDirector.muted = true
	BJumpDriver.enable()
	_game = GAME.instantiate()
	_game.autosave = false
	var screen: Control = add_child_autofree(Control.new())
	screen.size = Vector2(1280, 720)
	screen.add_child(_game)
	_driver = BJumpDriver.new()


func after_each() -> void:
	RunWorld.forced = false
	BCityPage.forced = false
	TitleCity.forced = false
	AudioDirector.muted = false
	World.of_session().drop_street()


func after_all() -> void:
	World.of_session().get_parent().free()  # it must not stay open without its meshes: the next script gets a new one
	CityMeshes.of_session().close()


## Before the choice after `steps` rooms (-1: the last room); somebody else is left at home, or nobody.
func _stand_after(steps: int, net: bool = false, alone: bool = false) -> void:
	var gs := ClimbStand.campaign()
	_driver.gs = gs
	ClimbStand.put(gs, steps if steps >= 0 else gs.c.street.depth - 1)
	if alone:
		gs.c.crew.assign([gs.c.op(gs.c.street.op)])
	elif gs.c.crew.size() < 2:
		gs.add_op(gs.c.crew[0].cls, gs.c.crew[0].copy())
		gs.c.crew.back().cs = "OTHER"
	gs.c.safety_net = net
	_game.gs = gs
	_game.refresh()
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return _game.stage.view != null and _game.stage.view.rig.is_prepared(), 60.0), "the Core stands")


## In the fight of that room.
func _fight_after(steps: int, net: bool = false, alone: bool = false) -> void:
	await _stand_after(steps, net, alone)
	for i in MOVES:
		if _game.gs.c.screen == BCampaignState.SCREEN_FIGHT:
			return
		_game.apply_intent(_driver.next_move(BJumpDriver.NETRUN_BOSS))
	fail_test("no fight")


func _lose() -> void:
	_game.apply_intent(BJumpDriver.DEV_LOSE)
	for i in MOVES:
		if _game.gs.c.screen != BCampaignState.SCREEN_FIGHT:
			break
		_game.apply_intent(BJumpDriver.MOVE_CONTINUE)
	assert_not_null(_game.ending.stage, "the end is in the picture")
	assert_null(_game.view, "and no page over it")


## The eye's height and its distance from the Core's axis (metres).
func _eye() -> Vector2:
	var world := World.of_session()
	var at := world.camera.transform().origin / world.look.metre
	return Vector2(at.y, Vector2(at.x, at.z).distance_to(GenomeCore.SITE))


func _clear_of_the_core() -> bool:
	return _eye().y > (GenomeCore.STRAND + GenomeCore.TUBE) * World.of_session().core.unit()


func _city() -> void:
	_game.ending.stage.verb.pressed.emit()
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return _game.view is BCityPage and _game.view.facts != null and not _game.view._telling, 20.0), "the city")
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return World.of_session().get_node_or_null("HelixWindows") == null, 20.0), "nothing of the run is left in the Core")


func test_lost_in_a_room_it_falls_beside_the_core_and_the_city_takes_over() -> void:
	await _fight_after(3)
	var before := _eye().x
	_lose()
	assert_eq(_game.ending.stage.edge, RunEndStage.DOWN)
	assert_lt(_eye().x, before, "it fell")
	assert_true(_clear_of_the_core(), "no strand is before the eye")
	await _city()


func test_a_refresh_in_the_last_rooms_fight_changes_nothing() -> void:
	await _fight_after(-1)
	var view := _game.stage.view as HelixRouteView
	var lock := _game.stage.lock
	var room := view.last_room
	assert_not_null(lock)
	_game.refresh()
	assert_same(_game.stage.lock, lock, "the ring still hangs there")
	assert_same(view.last_room, room, "in the same room")


func test_lost_in_the_last_room_its_door_opens_and_it_falls_out_there() -> void:
	await _fight_after(-1)
	var before := _eye().x
	var room := (_game.stage.view as HelixRouteView).last_room
	_lose()
	assert_eq(_game.ending.stage.edge, RunEndStage.DOWN)
	assert_null(_game.stage.lock)
	assert_true(is_instance_valid(room) and room.is_visible_in_tree(), "the room does not vanish, the camera left it")
	assert_gt(float(room.lock.state["open"]), 0.9, "through its door")
	assert_lt(_eye().x, before)
	assert_true(_clear_of_the_core())
	await _city()


func test_the_net_holds_who_would_fall() -> void:
	await _fight_after(3, true)
	var before := _eye().x
	_lose()
	assert_eq(_game.ending.stage.edge, RunEndStage.NET)
	assert_almost_eq(_eye().x, before, 5.0, "before the window, and no lower")
	await _city()


func test_left_standing_the_core_still_opens_only_the_windows_that_look_at_the_eye() -> void:
	await _fight_after(3)
	var world := World.of_session()
	var burns: PackedFloat32Array = (world.core.get(&"_levels") as PackedFloat32Array).duplicate()
	assert_true(0.0 in burns, "some of its powers are out")
	var take_down := _game.stage.view.ground().leave_standing()
	_game.stage.leave(true)
	await get_tree().process_frame
	assert_eq(world.core.get(&"_levels"), burns, "nobody lights them again when the page goes")
	var left := world.get_node("HelixWindows") as HelixWindows
	assert_false(left.halls.is_empty())
	for high: float in [80.0, 900.0]:
		var pose := EyePose.at(Vector3(GenomeCore.SITE.x + 300.0, high, GenomeCore.SITE.y - 200.0) * world.look.metre, Vector3(-3.0, 0.0, 2.0).normalized(), 60.0, 100.0)
		world.show_from(pose)
		left.look("")
		var eye := world.camera.transform().origin
		for id: String in left.halls:
			var h := left.halls[id]
			if h.visible:
				assert_gt((eye - h.global_position).dot(h.global_basis.z), 0.0, "%s is seen from its own side" % id)
	take_down.call()
	await get_tree().process_frame
	assert_null(world.get_node_or_null("HelixWindows"))


func test_who_dies_there_outside_a_fight_falls_from_where_the_camera_is() -> void:
	await _stand_after(3)
	var before := _eye().x
	var st := _game.gs.c.street
	_game.gs.ss.street_death(_game.gs.c.op(st.op), {}, st.node(st.cur))
	_game.refresh()
	assert_eq(_game.ending.stage.edge, RunEndStage.DOWN_STREET)
	assert_false((_game.stage.view as HelixRouteView).powers.visible, "no name of the boss's powers hangs over it")
	assert_null(_game.view)
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return _game.ending.stage.verb.visible, 5.0), "it is told")
	assert_lt(_eye().x, before, "it fell")
	assert_true(_clear_of_the_core())
	await _city()


func test_nobody_left_goes_on_to_the_campaigns_end_from_the_same_picture() -> void:
	TitleCity.forced = true
	await _fight_after(3, false, true)
	_lose()
	assert_eq(_game.gs.c.screen, BCampaignState.SCREEN_END)
	var stage := _game.ending.stage
	var at := World.of_session().camera.transform().origin
	stage.verb.pressed.emit()
	var end := _game.view as BEndPage
	assert_not_null(end, "the campaign's end takes over")
	assert_null(_game.ending.stage)
	assert_true(end.is_ancestor_of(stage), "with the picture of the run")
	assert_false(stage.photo.visible, "whose photo is gone")
	assert_true(World.of_session().camera.transform().origin.is_equal_approx(at), "the camera sets off from where it is")
	assert_not_null(World.of_session().get_node_or_null("HelixWindows"), "and the Core still stands as the run saw it")
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return end.view.file != null, 20.0), "the case file")
	assert_false(is_instance_valid(stage))
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return World.of_session().get_node_or_null("HelixWindows") == null, 20.0), "nothing of the run is left")
