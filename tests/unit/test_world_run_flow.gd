extends GutTest
## A run on the World in the real netrun scene (storyboard group "rooms"): street, into a fight, out of a rest, next choice; the World is opened once, the hall
## stands behind the page of its room, and nothing of the old city is built.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"

var _scene: Control = null


func before_each() -> void:
	RunWorld.forced = true
	AudioDirector.muted = true
	RunManager.save_slot = "gut_world_run"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	var holder: Control = add_child_autofree(Control.new())
	holder.size = Vector2(1280, 720)
	_scene = load(NETRUN).instantiate()
	holder.add_child(_scene)
	_scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	RunManager.new_campaign(1)
	_scene.start_run(1)
	await _stands()


func after_each() -> void:
	RunWorld.forced = false
	AudioDirector.muted = false
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	World.of_session().drop_street()


func _stands() -> void:
	var left := 1200
	while left > 0 and (_scene.street_view == null or not _scene.street_view.rig.is_prepared()):
		left -= 1
		await get_tree().process_frame


func _enter(type: int) -> String:
	var id: StringName = RunManager.netrun.available_nodes()[0]
	RunManager.netrun.run.map.get_node(id)["type"] = type
	_scene.street_view.data.rooms()[String(id)]["kind"] = {RC.InfilNodeType.REST: "rest", RC.InfilNodeType.ROUTER: "router"}[type]
	_scene.enter_node(id)
	return String(id)


func test_the_street_stands_and_a_fight_is_in_its_hall() -> void:
	assert_true(_scene.street_view is WorldRouteView)
	assert_true(_scene.street_view.rig.is_prepared())
	assert_null(_scene.street_view.rig.view, "no old city")
	var kept: StreetRouteView = _scene.street_view
	_enter(RC.InfilNodeType.ROUTER)
	await get_tree().process_frame
	assert_not_null(_scene.combat_scene)
	assert_true(_scene.room_behind(), "the hall is the fight's place")
	assert_eq(_scene.street_alive(), kept)
	assert_not_null((kept as WorldRouteView).room_now())


func test_out_of_a_room_the_next_choice_stands_on_the_same_street() -> void:
	var kept: StreetRouteView = _scene.street_view
	var id := _enter(RC.InfilNodeType.REST)
	assert_not_null((kept as WorldRouteView).room_now())
	_scene._node_step(RunManager.netrun.leave_rest())
	await get_tree().process_frame
	assert_eq(_scene.street_view, kept, "nothing is built again")
	assert_null((kept as WorldRouteView).room_now(), "the hall is gone, the bay is back")
	assert_eq(kept.run_state()["current"], id)
	assert_true(World.of_session().shown().same_as((kept.data as WorldRouteData).decision_state(id, kept.run_state()["options"])["stand"]))
	var opt := String(kept.run_state()["options"][0])
	kept.select(opt)
	assert_eq(String(_scene._route_selected), opt)
