extends GutTest
## The run at their HQ on THE GENOME CORE (storyboard H1b) in the real netrun scene: every room of the map has its window, a choice shows all its rooms, the
## boss's powers light and name their lengths, one goes in at a window, and before the crown the last room shuts.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"

var _scene: Control = null
var _s: NetrunSession = null


func before_each() -> void:
	RunWorld.forced = true
	AudioDirector.muted = true
	RunManager.save_slot = "gut_the_climb"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	var holder: Control = add_child_autofree(Control.new())
	holder.size = Vector2(1280, 720)
	_scene = load(NETRUN).instantiate()
	holder.add_child(_scene)
	_scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	RunManager.new_campaign(3, &"solace")
	var c := RunManager.campaign
	_s = NetrunSession.start_hq_ladder(RunManager.resolver, c, c.roster[0].id, &"t1_a", 4, 5, RunManager.corporation)
	_s.run.corp_theme.solace.front_milli = -90000  # the Bloom is far behind: no room is caught
	RunManager.netrun = _s


func after_each() -> void:
	RunWorld.forced = false
	AudioDirector.muted = false
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	World.of_session().drop_street()


## The run stands on `layer`, its way there up the first strand.
func _stand_on(layer: int) -> HelixRouteView:
	_s.run.visited = []
	for l in range(1, layer):
		_s.run.visited.append(_s.run.map.nodes_in_layer(l)[0]["id"])
	_s.run.current_node_id = _s.run.map.nodes_in_layer(layer)[0]["id"]
	_s.run.phase = RunState.Phase.MAP
	_scene._show_current()
	await BoundedWait.until(get_tree(), func() -> bool: return _scene.street_view != null and _scene.street_view.rig.is_prepared(), 60.0)
	return _scene.street_view as HelixRouteView


func _boss(out: Array) -> HqFacts:
	var f := HqFacts.new()
	for i in HelixPowers.LENGTHS:
		f.powers.append({"name": "P%d" % i, "out": i in out})
	return f


func test_places_come_from_the_maps_own_count_and_every_choice_is_in_the_picture() -> void:
	var view := await _stand_on(1)
	assert_not_null(view, "the run at their HQ climbs the Core")
	var climb := view.climb()
	assert_eq(climb.error, "")
	assert_eq(climb.rooms().size(), _s.run.map.layers.reduce(func(n: int, l: Array) -> int: return n + l.size(), 0))
	var rig := view.rig as HelixRouteRig
	assert_eq(rig.halls.size(), climb.rooms().size() - 1, "a hall for every room but the crown")
	var rests := _s.run.map.all_nodes().filter(func(n: Dictionary) -> bool: return n.get("rest", false))
	assert_gt(rests.size(), 0)
	for n: Dictionary in rests:
		assert_eq(rig.halls[String(n["id"])].kind, "rest", "a Ward rest looks like one")
	for id: String in climb.rooms():
		var options: Array = climb.run_graph["edges"].filter(func(e: Dictionary) -> bool: return e["a"] == id).map(func(e: Dictionary) -> String: return e["b"])
		if options.is_empty():
			continue
		var stand := EyePose.seeing(climb.decision_state(id, options)["stand"])
		rig.stand_at(stand)
		for o: String in options:
			var w: Transform3D = climb.rooms()[o]["window"]
			assert_gt((stand.eye - w.origin * rig.world.look.metre).dot(w.basis.z), 0.0, "%s from %s: its window looks at us" % [o, id])
			assert_gt(EyePose.seeing(climb.overview_state()["stand"]).way.dot(stand.way), 0.8, "the overview is on the same side")
			assert_true(view.overlay.usable.has_point(rig.room_box_px(o).get_center()), "%s from %s is in the free part of the picture" % [o, id])


func test_fewer_rungs_have_their_places_too_and_too_many_say_so() -> void:
	var view := await _stand_on(1)
	var graph := {"nodes": [], "edges": [], "layers": 7}
	for l in range(1, 8):
		for i in 1 if l in [1, 7] else 2:
			graph["nodes"].append({"id": "L%dN%d" % [l, i], "layer": l, "index": i, "type": "router", "elite": false})
	var few := HelixRouteData.of_ladder((view.rig as HelixRouteRig).world, graph, "solace")
	assert_eq(few.error, "")
	assert_eq(few.floor_of(2), 3, "the lowest bridge")
	assert_eq(few.floor_of(5), 24, "the highest bridge")
	graph["layers"] = 20
	assert_ne(HelixRouteData.of_ladder((view.rig as HelixRouteRig).world, graph, "solace").error, "")


func test_a_power_that_burns_is_red_where_we_climb_and_one_that_is_out_is_dark() -> void:
	var view := await _stand_on(5)
	view.tell(_boss([0, 1, 4]))
	var core := World.of_session().core
	var here := view.powers.length_at(float(view.climb().rooms()[String(_s.available_nodes()[0])]["floor"]))
	assert_true(view.powers.burns(here))
	var mat := core.materials()[0]
	assert_eq(Array(mat.get_shader_parameter(&"levels")), [0.0, 0.0, 1.0, 1.0, 0.0])
	assert_eq(Array(mat.get_shader_parameter(&"alarm")).map(func(a: float) -> bool: return a > 0.0), range(5).map(func(i: int) -> bool: return i == here))
	view.set_base_view(StreetRouteRules.View.OVERVIEW)
	assert_eq(Array(mat.get_shader_parameter(&"alarm")), [0.0, 0.0, 1.0, 1.0, 0.0], "from afar all that burn")


func test_in_at_a_window_the_hall_is_the_fights_place() -> void:
	var view := await _stand_on(2)
	var id := _s.available_nodes()[0]
	_s.run.map.get_node(id)["type"] = RC.InfilNodeType.ROUTER
	_scene.enter_node(id)
	await get_tree().process_frame
	assert_not_null(_scene.combat_scene)
	assert_eq(view.room_now(), (view.rig as HelixRouteRig).halls[String(id)])


func test_before_the_crown_the_last_room_shuts() -> void:
	var view := await _stand_on(_s.run.map.layer_count() - 1)
	var crown := String(_s.available_nodes()[0])
	assert_true(view.climb().is_crown(crown))
	assert_null(view.last_room)
	view.passage_begin(crown, true, {"ring": true})
	view.passage_camera(1.0)
	assert_not_null(view.last_room)
	assert_true(view.last_room.visible)
	var stand := HqPose.last(HqEdge.LOOK.room_before)
	assert_almost_eq(EyePose.seeing(World.of_session().shown()).eye, stand.eye * World.of_session().look.metre, Vector3.ONE * 0.05, "group \"end\" goes on from here")
	view.passage_end()
	assert_not_null(view.last_room, "the fight is in it")
	view.passage_end_street()
	assert_null(view.last_room, "outside again it is gone")


func test_the_bloom_climbs_the_strands_as_far_as_the_rules_say() -> void:
	var b := _s.run.corp_theme.solace
	b.layer_milli = 5000
	b.front_milli = 3500
	var view := await _stand_on(5)
	var climb := view.climb()
	var up: Vector3 = World.of_session().core.materials()[0].get_shader_parameter(&"bloom_up")
	assert_almost_eq(up.x, (climb.height_of(3.0) + climb.height_of(4.0)) * 0.5, 0.01)
	assert_gt(up.z, 0.0)


func test_the_bosss_memo_lies_beside_the_crown_while_it_is_picked() -> void:
	var view := await _stand_on(_s.run.map.layer_count() - 1)
	var crown := String(_s.available_nodes()[0])
	view.select(crown)
	assert_null(view.memo, "nothing is known of the boss: no memo")
	view._escape()
	view.tell(_boss([0, 3]))
	assert_null(view.memo)
	view.select(crown)
	assert_not_null(view.memo)
	assert_eq(view.memo.body.get_child(0).name, &"Power4", "the highest length on top")
	assert_eq(range(HelixPowers.LENGTHS).filter(view.memo.burns), [1, 2, 4])
	assert_true(Rect2(Vector2.ZERO, view.size).encloses(Rect2(view.memo.position, view.memo.size)))
	assert_true(view.memo.is_in_group(MotionSkip.GROUP), "a press lays it down at once")
	view.memo.back.pressed.emit()
	assert_null(view.memo)
	assert_eq(view.selected_id, "")
	view.select(crown)
	watch_signals(view)
	view.memo.breach.pressed.emit()
	assert_signal_emitted_with_parameters(view, "node_confirmed", [crown])


func test_the_run_begins_where_the_way_to_their_hq_comes_to_rest() -> void:
	var view := await _stand_on(1)
	var climb := view.climb()
	var gate := String(_s.run.map.first_layer_ids()[0])
	assert_true(climb.is_gate(gate))
	var stand := EyePose.seeing(climb.decision_state("", [gate])["stand"])
	assert_almost_eq(stand.eye, HqPose.gate().eye * World.of_session().look.metre, Vector3.ONE * 0.01)
	assert_almost_eq(stand.way, HqPose.gate().way, Vector3.ONE * 0.001)
	var rig := view.rig as HelixRouteRig
	assert_true(rig.on_street, "at the first choice its houses are in the picture")
	view.set_run_state("", [], [gate], false)
	assert_true(rig.on_street, "down there the street at the gate has to stand first")
	assert_ne(EyePose.seeing(climb.decision_state(gate, _s.available_nodes().map(func(id: StringName) -> String: return String(id)))["stand"]).eye, stand.eye, "then up to the first choice")


func test_the_core_is_glass_only_while_a_run_climbs_it_and_its_low_rooms_wait_for_the_street() -> void:
	var view := await _stand_on(1)
	var core := World.of_session().core
	assert_eq(core.materials()[0].get_shader_parameter(&"glass"), 1.0)
	var rig := view.rig as HelixRouteRig
	var signs := rig._signs.duplicate()
	assert_gt(signs.size(), 0, "Solace's name stands on its towers")
	var climb := view.climb()
	assert_true(climb.is_low(""))
	assert_true(climb.is_low(String(_s.run.map.nodes_in_layer(1)[0]["id"])))
	assert_false(climb.is_low(String(_s.run.map.nodes_in_layer(climb.rungs)[0]["id"])), "from high up the street is not near")
	view.rig.free()
	assert_eq(core.materials()[0].get_shader_parameter(&"glass"), 0.0, "the city has its own look again")
	await get_tree().process_frame
	assert_false(signs.any(is_instance_valid), "and no sign of the climb is left in it")


func test_a_line_stops_where_a_bridge_hides_it() -> void:
	var view := await _stand_on(1)
	var rig := view.rig as HelixRouteRig
	var core := rig.climb().core
	var metre := World.of_session().look.metre
	var floor := rig.climb().floor_of(2)
	var mid := (core.strand(floor, 0) + core.strand(floor, 1)) * 0.5 * metre + Vector3.UP * metre
	var eye := World.of_session().camera.transform().origin
	assert_true(rig.behind_bridge(eye.lerp(mid, 1.3)), "behind it")
	assert_false(rig.behind_bridge(eye.lerp(mid, 0.8)), "before it")


func test_four_rooms_of_a_step_are_two_windows_on_each_strand_with_a_bridge_to_the_next_step() -> void:
	assert_eq([0, 1, 2, 3].map(func(i: int) -> Vector2i: return HelixRouteData.place_in_step(i, 4)), [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(0, 1)])
	assert_eq([0, 1].map(func(i: int) -> Vector2i: return HelixRouteData.place_in_step(i, 2)), [Vector2i(1, 0), Vector2i(0, 0)])
	var counts := [3, 4, 4, 3, 4, 2, 4, 3, 4, 1]
	var nodes: Array = []
	var edges: Array = []
	for l in counts.size():
		for i: int in counts[l]:
			nodes.append({"id": "%d_%d" % [l + 1, i], "layer": l + 1, "index": i, "type": "router", "elite": false})
			for j: int in counts[l + 1] if l + 1 < counts.size() else 0:
				edges.append({"a": "%d_%d" % [l + 1, i], "b": "%d_%d" % [l + 2, j]})
	var climb := HelixRouteData.of_ladder(World.of_session(), {"nodes": nodes, "edges": edges, "layers": 10}, "solace")
	assert_eq(climb.error, "")
	assert_true(climb.paired)
	assert_false(climb.is_gate("1_0"), "its first rooms are windows")
	assert_true(climb.is_crown("10_0"))
	var spots := {}
	for id: String in climb.rooms():
		spots[(climb.rooms()[id]["window"] as Transform3D).origin.snappedf(0.1)] = true
		if not climb.is_crown(id):
			assert_false(int(climb.rooms()[id]["floor"]) in climb.bridges(), "%s is on no bridge's floor" % id)
	assert_eq(spots.size(), nodes.size(), "no two rooms share a window")
	assert_eq(range(1, 10).map(climb.floor_of), [1, 4, 7, 10, 13, 16, 19, 22, 25])
