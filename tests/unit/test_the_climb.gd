extends GutTest
## The run at their HQ on THE GENOME CORE (storyboard H1b) in the real game (`BGame`, `BStage`): every room of the street the rules give has its window, a
## choice shows all its rooms, the boss's powers light and name their lengths, one goes in at a window, and before the crown the last room shuts.

const GAME := preload("res://scenes/b/b_game.tscn")

var _game: BGame = null


func before_each() -> void:
	RunWorld.forced = true
	AudioDirector.muted = true
	BJumpDriver.enable()
	_game = GAME.instantiate()
	_game.autosave = false
	var screen: Control = add_child_autofree(Control.new())
	screen.size = Vector2(1280, 720)
	screen.add_child(_game)
	_game.gs = ClimbStand.campaign()


func after_each() -> void:
	RunWorld.forced = false
	AudioDirector.muted = false
	World.of_session().drop_street()


func after_all() -> void:
	World.of_session().get_parent().free()  # it must not stay open without its meshes: the next script gets a new one
	CityMeshes.of_session().close()


## The run stands before the choice after `steps` rooms.
func _stand_after(steps: int) -> HelixRouteView:
	ClimbStand.put(_game.gs, steps)
	_game.stage.leave()
	_game.refresh()
	await BoundedWait.until(get_tree(), func() -> bool: return _game.stage.view != null and _game.stage.view.rig.is_prepared(), 60.0)
	return _game.stage.view as HelixRouteView


func _options() -> Array:
	return _game.stage.run.options


## How many rooms lie before the crown.
func _last() -> int:
	return _game.gs.c.street.depth - 1


func _boss(out: Array) -> HqFacts:
	var f := HqFacts.new()
	for i in HelixPowers.LENGTHS:
		f.powers.append({"name": "P%d" % i, "out": i in out})
	return f


func test_every_room_of_the_run_has_its_window_and_every_choice_is_in_the_picture() -> void:
	var view := await _stand_after(0)
	assert_not_null(view, "the run at their HQ climbs the Core")
	assert_null(_game.view, "no page lies over it")
	var climb := view.climb()
	assert_eq(climb.error, "")
	assert_eq(climb.rooms().size(), _game.gs.c.street.nodes().size())
	var rig := view.rig as HelixRouteRig
	assert_eq(rig.halls.size(), climb.rooms().size() - 1, "a hall for every room but the crown")
	for id: String in [""] + climb.rooms().keys():
		var options: Array = climb.run_graph["edges"].filter(func(e: Dictionary) -> bool: return e["a"] == id).map(func(e: Dictionary) -> String: return e["b"]) if id != "" else _options()
		if options.is_empty():
			continue
		var stand := EyePose.seeing(climb.decision_state(id, options)["stand"])
		rig.stand_at(stand)
		for o: String in options:
			var w: Transform3D = climb.rooms()[o]["window"]
			assert_gt((stand.eye - w.origin * rig.world.look.metre).dot(w.basis.z), 0.0, "%s from %s: its window looks at us" % [o, id])
			assert_gt(EyePose.seeing(climb.overview_state()["stand"]).way.dot(stand.way), 0.8, "the overview is on the same side")
			assert_true(view.overlay.usable.has_point(rig.room_box_px(o).get_center()), "%s from %s is in the free part of the picture" % [o, id])


func test_what_waits_is_seen_through_every_window_of_a_choice_and_never_twice_from_inside() -> void:
	var view := await _stand_after(0)
	var climb := view.climb()
	var rig := view.rig as HelixRouteRig
	var steep := 0
	for id: String in rig.halls:
		var r: Dictionary = climb.rooms()[id]
		if int(r["tube"]) < 0:
			continue
		var hall := rig.halls[id]
		var stands := hall.find_child("StandIn", false, false) as Node3D
		hall.see_from(r["eye"])
		if hall.what != null:
			var side := signf(hall.to_local(r["eye"]).x)
			assert_eq(hall.what.layout, int(side > 0.0), "%s: its thing stands at the wall one sees" % id)
			assert_eq(stands != null and stands.visible, hall.is_steep(r["eye"]), "%s: or right behind the window" % id)
			assert_ne((hall.find_child("Thing", true, false) as Node3D).visible, stands != null and stands.visible, "%s: once, never twice" % id)
		if stands == null:
			continue
		steep += 1
		hall.see_from(hall.to_global(hall.window + Vector3(0.0, 0.0, 12.0)))
		assert_false(stands.visible, "from the front the room has its own")
		hall.see_from(hall.to_global(hall.window + Vector3(0.5, 0.0, -0.5)))
		assert_false(stands.visible, "and inside")
	assert_gt(steep, 0)


func test_fewer_rungs_have_their_places_too_and_too_many_say_so() -> void:
	var view := await _stand_after(1)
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
	var view := await _stand_after(5)
	assert_eq(view.powers.facts.powers.size(), HelixPowers.LENGTHS, "the campaign itself says what the boss has")
	var places := {}
	for i in range(CityViewModel.HOME, CityViewModel.THEIRS + 1):
		places[i] = {"name": "P%d" % i, "at": Vector2(i, 0)}
	assert_eq(view.powers.facts.powers.map(func(p: Dictionary) -> bool: return not p["out"]), CityCampaign.of(_game.gs, places).model.powers, "as the city shows them")
	view.tell(_boss([0, 1, 4]))
	var core := World.of_session().core
	var here := view.powers.length_at(float(view.climb().rooms()[_options()[0]]["floor"]))
	assert_true(view.powers.burns(here))
	var mat := core.materials()[0]
	assert_eq(Array(mat.get_shader_parameter(&"levels")), [0.0, 0.0, 1.0, 1.0, 0.0])
	assert_eq(Array(mat.get_shader_parameter(&"alarm")).map(func(a: float) -> bool: return a > 0.0), range(5).map(func(i: int) -> bool: return i == here))
	view.set_base_view(StreetRouteRules.View.OVERVIEW)
	assert_eq(Array(mat.get_shader_parameter(&"alarm")), [0.0, 0.0, 1.0, 1.0, 0.0], "from afar all that burn")


func test_from_afar_only_what_was_walked_what_is_on_offer_and_the_last_room_have_stickers() -> void:
	var view := await _stand_after(4)
	var run := _game.stage.run
	assert_false(view.climb().rooms().keys().any(view.overlay.is_dot), "none at a choice")
	view.set_base_view(StreetRouteRules.View.OVERVIEW)
	for id: String in view.climb().rooms():
		assert_eq(view.overlay.is_dot(id), not (id in run.visited or id in run.options or view.climb().is_crown(id)), id)
	view._set_hover(run.options[0])
	assert_false(view.climb().rooms().keys().any(view.overlay.is_dot), "all of them while something is pointed at")


func test_in_at_a_window_the_hall_is_the_fights_place() -> void:
	var view := await _stand_after(0)
	var id := String(_options().filter(func(o: String) -> bool: return view.climb().rooms()[o]["kind"] == RoomMaterial.FIGHT_KIND)[0])
	view.select(id)
	view.press_escape()
	view.select(id)
	assert_eq(_game.gs.c.screen, BCampaignState.SCREEN_NETRUN, "let go of, it takes two presses again")
	view.select(id)
	assert_true(_game.view is FwFightScreen)
	assert_eq(view.room_now(), (view.rig as HelixRouteRig).halls[id])


func test_a_room_with_a_lock_stays_bare_of_its_own_things_and_the_lock_tells_a_story() -> void:
	var hall := WorldRoom.alone(RoomMaterial.FIGHT_KIND, false, "solace")
	add_child_autofree(hall)
	var own := hall.get_node(^"Story") as MeshInstance3D
	assert_true(own.visible)
	var lock := RoomLock.hang_in(hall, 16.0 / 9.0, false)
	assert_false(own.visible)
	hall.set_bare(false)  # the camera's hall is opened anew while the lock hangs in it
	assert_false(own.visible)
	assert_eq((lock.get("_beside") as MeshInstance3D).mesh.get_aabb().merge(own.mesh.get_aabb()), (lock.get("_beside") as MeshInstance3D).mesh.get_aabb(), "the lock's are the same things")
	lock.take_down()
	assert_true(own.visible, "its things are back when the lock has gone")


func test_every_enemy_has_its_own_picture_and_has_it_everywhere() -> void:
	var foes: Dictionary = StreetRouteConfigData.shipped().rooms["lock"]["story"]["foes"]
	var ids: Array = FwContent.shared().enemies.keys()
	IdSort.sort_ids(ids)
	var seen := {}
	for id: String in ids:
		assert_true(foes.has(id), "%s has a room" % id)
		var what := RoomWhat.of("router", false, 1, 0, id)
		var twin := RoomWhat.of("router", false, 7, 2, id)
		assert_eq([what.what, what.form, what.layout, what.key, what.body], [twin.what, twin.form, twin.layout, twin.key, twin.body], "%s is the same in every place" % id)
		var picture := "%s %s" % ["" if what.form != &"" else String(what.what), what.form]
		assert_false(seen.has(picture), "%s looks like %s" % [id, seen.get(picture, "")])
		seen[picture] = id
		assert_true(what.form == &"" or what.form in RoomFoe.FORMS)
		assert_gt(int(_lit_box(func(kit: LockKit) -> void: RoomStory.lay(kit, what, Vector2(3.66, 3.56), 2.6, Color.WHITE))[1]), 0)
	for kind: String in ["mainframe", "terminal", "cache"]:
		assert_has(RoomFoe.FORMS, RoomWhat.form_of(kind))
		assert_false(seen.has(" %s" % RoomWhat.form_of(kind)), "nobody takes it for a fight")
	assert_null(RoomWhat.of("mainframe", false, 1, 0), "nobody fights in the shop")


func test_what_stands_beside_the_wheel_has_its_light_only_without_one() -> void:
	var hall := WorldRoom.alone(RoomMaterial.FIGHT_KIND, false, "solace")
	add_child_autofree(hall)
	var lock := RoomLock.hang_in(hall, 16.0 / 9.0, false)
	var given := func() -> float: return float(lock.get("_beside").get_instance_shader_parameter(&"given"))
	lock.shut(0.0)
	assert_eq(given.call(), 1.0, "on the way in")
	lock.shut(1.0)
	assert_lt(given.call(), 1.0, "the wheel hangs there")
	var fought: float = given.call()
	lock.put(LockTake.rest(StreetRouteConfigData.shipped().rooms["lock"]["take"]))
	assert_almost_eq(float(given.call()), fought, 0.001)
	lock.take_down()


func test_from_afar_the_powers_stand_in_one_column_and_none_over_another() -> void:
	var view := await _stand_after(2)
	view.powers.look_at(0.0, true)
	view.powers._since = INF
	view.powers.lay()
	var last := Rect2()
	for i in range(HelixPowers.LENGTHS - 1, -1, -1):
		var w := view.powers._pencil.word_of("power%d" % i)
		assert_not_null(w)
		var now := Rect2(w.position, PencilSet.word_size(w.text, w.text_step) * w.scale)
		assert_false(now.intersects(last), w.text)
		if last.has_area():
			assert_almost_eq(now.position.x, last.position.x, 1.0)
		last = now


func test_the_shops_page_lies_over_the_rooms_own_things() -> void:
	var view := await _stand_after(2)
	var id := String(_options().filter(func(o: String) -> bool: return view.climb().rooms()[o]["kind"] == "mainframe")[0])
	view.select(id)
	view.select(id)
	assert_eq(_game.gs.c.screen, BCampaignState.SCREEN_SAFE)
	assert_not_null((view.rig as HelixRouteRig).halls[id].sign)
	assert_null(_game.view.find_child("SeamSign", true, false), "it brings none of its own")
	assert_eq(_game.view.modulate.a, 1.0)


func test_before_the_crown_the_last_room_shuts_and_its_lock_is_the_fights() -> void:
	var view := await _stand_after(_last())
	var crown := String(_options()[0])
	assert_true(view.climb().is_crown(crown))
	assert_eq(view._words.says(crown), HelixRouteView.BOSS)
	for id: String in view.climb().rooms():
		assert_ne(view._words.says(id), "TARGET", "a rack on the way is not what we came for")
	assert_null(view.last_room)
	view.select(crown)
	view.memo.go_in.pressed.emit()
	assert_true(_game.view is FwFightScreen)
	assert_not_null(view.last_room)
	assert_true(view.last_room.visible)
	var stand := HqPose.last(HqEdge.LOOK.room_before)
	assert_almost_eq(EyePose.seeing(World.of_session().shown()).eye, stand.eye * World.of_session().look.metre, Vector3.ONE * 0.05, "group \"end\" goes on from here")
	assert_same(_game.stage.lock, view.last_room.lock)
	assert_eq(_game.stage._way_in(true, true), "in_fight", "its light stays on: no heartbeat in the dark")
	_game.apply_intent(BJumpDriver.DEV_LOSE)
	for i in 400:
		if _game.gs.c.screen != BCampaignState.SCREEN_FIGHT:
			break
		_game.apply_intent(BJumpDriver.MOVE_CONTINUE)
	assert_ne(_game.gs.c.screen, BCampaignState.SCREEN_FIGHT, "a lost last fight goes on to its page")
	assert_true(_game.ending.stage.place is EndCore, "seen where they fell, at the head of the Core: no page over it")


func test_out_of_the_last_room_again_it_is_gone() -> void:
	var view := await _stand_after(_last())
	view.passage_begin(_options()[0], true, {"ring": true})
	view.passage_camera(1.0)
	view.passage_end()
	assert_not_null(view.last_room, "the fight is in it")
	view.passage_end_street()
	assert_null(view.last_room)


func test_the_bloom_climbs_the_strands_as_far_as_it_is_told() -> void:
	var view := await _stand_after(5)
	var climb := view.climb()
	view.ground().show_bloom(3.5, 1, 1.0)
	var up: Vector3 = World.of_session().core.materials()[0].get_shader_parameter(&"bloom_up")
	assert_almost_eq(up.x, (climb.height_of(3.0) + climb.height_of(4.0)) * 0.5, 0.01)
	assert_gt(up.z, 0.0)


func test_the_bosss_memo_lies_beside_the_crown_while_it_is_picked() -> void:
	var view := await _stand_after(_last())
	var crown := String(_options()[0])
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
	view.memo.go_in.pressed.emit()
	assert_signal_emitted_with_parameters(view, "node_confirmed", [crown])


func test_the_first_choice_is_seen_from_the_street_and_the_next_from_higher_up() -> void:
	var view := await _stand_after(0)
	var climb := view.climb()
	var first := EyePose.seeing(climb.decision_state("", _options())["stand"])
	assert_true(view.rig.world.has_street(CityViewModel.THEIRS), "its houses are in the picture")
	view = await _stand_after(1)
	assert_gt(EyePose.seeing(climb.decision_state(_game.stage.run.current, _options())["stand"]).eye.y, first.eye.y)


func test_the_core_is_glass_only_while_a_run_climbs_it_and_waits_for_the_street() -> void:
	var view := await _stand_after(1)
	var core := World.of_session().core
	assert_eq(core.materials()[0].get_shader_parameter(&"glass"), 1.0)
	var rig := view.rig as HelixRouteRig
	var signs := rig._signs.duplicate()
	assert_gt(signs.size(), 0, "Solace's name stands on its towers")
	assert_true(view.rig.world.has_street(CityViewModel.THEIRS), "and never without its street: it is in every picture of the climb")
	view.rig.free()
	assert_eq(core.materials()[0].get_shader_parameter(&"glass"), 0.0, "the city has its own look again")
	await get_tree().process_frame
	assert_false(signs.any(is_instance_valid), "and no sign of the climb is left in it")


func test_a_line_stops_where_a_bridge_hides_it() -> void:
	var view := await _stand_after(1)
	var rig := view.rig as HelixRouteRig
	var core := rig.climb().core
	var metre := World.of_session().look.metre
	var floor := float(rig.climb().bridges()[0])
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


func test_the_stalls_stand_free_on_the_square_and_their_light_goes_with_them() -> void:
	var view := await _stand_after(0)
	var rig := view.rig as HelixRouteRig
	var core: GenomeCore = rig.world.core
	var helix := HelixRouteData.helix()
	var at: Array = helix["stalls"]["at"]
	var size: Array = helix["stalls"]["size"]
	var deck := (core.get_node("Deck") as MeshInstance3D).material_override as ShaderMaterial
	assert_eq(deck.get_shader_parameter(&"stalls"), at.size())
	assert_lte(at.size(), 8, "the ground has room for so many lights")
	for one: Array in at:
		var far := maxf(absf(one[0]), absf(one[1]))
		var side := minf(absf(one[0]), absf(one[1]))
		assert_gt(side - float(size[0]) * 0.5, float(helix["square"]["way"]), "%s leaves the way in free" % one[3])
		assert_gt(far - float(size[2]) * 0.5, float(helix["square"]["out"]) + float(helix["square"]["trough"][2]) * 0.5, "%s stands behind no planter" % one[3])
		assert_lt(far + float(size[2]) * 0.5, core.look.bay.y - 4.2, "%s stands on no parked car" % one[3])
	rig.free()
	assert_eq(deck.get_shader_parameter(&"stalls"), 0, "no light without a stall")


func test_the_city_stands_behind_the_square() -> void:
	var view := await _stand_after(0)
	var world: World = view.rig.world
	world.finish_street()
	view.rig.stand_at(view.climb().decision_state("", _options())["stand"])
	world._levels()
	assert_eq((world._shared[0].get_shader_parameter(&"sight") as Vector4).z, 0.0, "the eye looks along the street: no house goes down for it")


func test_the_houses_round_the_core_are_real_ones_from_high_up_too_and_the_city_forgets_it_after() -> void:
	var view := await _stand_after(0)
	var world: World = view.rig.world
	world.finish_street()
	await _stand_after(4)
	view = _game.stage.view as HelixRouteView
	await get_tree().process_frame  # the first view is gone by now, and took nothing of this one's along
	assert_eq(world.air.of, view.rig as Node)
	for pose: CityPose in [view.climb().decision_state(_game.stage.run.current, _options())["stand"], view.climb().overview_state()["stand"]]:
		view.rig.stand_at(pose)
		var specks := world._eye.position.y / world.look.metre >= world.numbers.houses_to.y
		assert_eq(world.street.houses.visible, not specks, "they stand, but from so high up the far city's own houses do")
		assert_gt((world._shared[0].get_shader_parameter(&"street_eye") as Vector2).y, World.SEES.y, "and the air is clear as far as the run looks")
	assert_gt((world._shared[0].get_shader_parameter(&"lead") as Vector3).x, 0.0, "streets with traffic lead to the foot")
	assert_false((world.street.fronts.root.get_node(^"Cars") as Node3D).visible, "from up here the light of the traffic stands for the cars")
	assert_false((world.street.fronts.root.get_node(^"Wet_Cars") as Node3D).visible, "and a dry street mirrors nothing")
	view.rig.stand_at(view.climb().decision_state("", _options())["stand"])
	assert_true((world.street.fronts.root.get_node(^"Cars") as Node3D).visible)
	assert_true((world.street.fronts.root.get_node(^"Wet_Cars") as Node3D).visible)
	view.rig.free()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_false(world.air.is_there(), "the street's own air again")
	assert_eq((world._shared[0].get_shader_parameter(&"lead") as Vector3).x, 0.0)


func test_the_air_of_the_climb_comes_and_goes_little_by_little() -> void:
	var air := ClimbAir.new()
	var street := Vector2(0, 24)
	var one: Node = autofree(Node.new())
	var next: Node = autofree(Node.new())
	air.haze = Vector2(100, 1000)
	air.rise(one)
	assert_eq(air.haze_now(street), street, "the first picture is the last one of the way there")
	assert_true(air.go(0.5))
	assert_between(air.haze_now(street).y, street.y + 1.0, 999.0)
	air.go(1.0)
	assert_almost_eq(air.haze_now(street).y, 1000.0, 0.01)
	air.rise(next)
	air.fall(one)
	assert_false(air.go(1.0), "who leaves late takes nothing from the next")
	air.fall(next)
	air.go(1.0)
	assert_eq(air.haze_now(street), street)


func test_no_house_stands_on_the_square() -> void:
	var view := await _stand_after(0)
	var world: World = view.rig.world
	world.finish_street()
	var ground := Geometry2D.offset_polygon(GenomeCore.ground(), -4.0)[0]  # an awning may reach over its edge
	var on := 0
	var round_it := 0
	for tile in world.street.near.tiles:
		for s in tile.get_surface_count():
			for v: Vector3 in tile.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var p := Vector2(v.x, v.z) / world.look.metre
				on += int(Geometry2D.is_point_in_polygon(p, ground))
				round_it += int(p.distance_to(GenomeCore.SITE) < 250.0)
	assert_eq(on, 0)
	assert_gt(round_it, 100, "but round it they do")


func test_from_a_steep_eye_the_near_side_goes_down_along_the_street_too() -> void:
	var view := await _stand_after(0)
	var world: World = view.rig.world
	world.finish_street()
	view.rig.stand_at(view.climb().decision_state("", _options())["stand"])
	assert_eq(world._across(), 0.0)
	world._pose.pitch = world.numbers.bow_steep.y
	assert_eq(world._across(), 1.0, "over the roofs it would hide the street")


func test_once_the_won_door_moves_its_wheel_is_on_it_and_not_on_the_glass() -> void:
	var hall := WorldRoom.alone(RoomMaterial.FIGHT_KIND, false, "solace")
	add_child_autofree(hall)
	var move := LockOpening.new()
	autofree(move)
	move.lock = RoomLock.hang_in(hall, 16.0 / 9.0, false)
	move._take = StreetRouteConfigData.shipped().rooms["lock"]["take"]
	move.lock.on_glass = true
	move._state(0.0)
	assert_true(move.lock.on_glass, "it still fades with the page")
	move._state(move._seconds())
	assert_false(move.lock.on_glass, "a tank before the wall stands before the wheel")


func test_the_one_lit_thing_of_a_room_is_the_same_in_its_window_and_in_its_hall() -> void:
	for foe: String in StreetRouteConfigData.shipped().rooms["lock"]["story"]["foes"]:
		var what := RoomWhat.of("router", false, 1, 0, foe)
		var wall := Vector2(3.66, 3.56)
		var hall := _lit_box(func(kit: LockKit) -> void: RoomStory.lay(kit, what, wall, 2.6, Color.WHITE))
		var window := _lit_box(func(kit: LockKit) -> void: RoomStory.show_in_window(kit, what, wall, 2.6, Color.WHITE))
		assert_eq(hall[1], window[1], "%s: the same faces" % foe)
		assert_gt(int(hall[1]), 0)
		var there: Rect2 = hall[0]
		var side := -1.0 if what.layout == 1 else 1.0
		assert_gt(there.get_center().x * side, wall.x * 0.25, "beside the ring")
		assert_gt((window[0] as Rect2).get_center().x * side, 0.0, "on the same side of the window")
		if what.what == RoomWhat.CAGE:
			assert_gt(there.size.y, wall.y * 0.9, "an elite's cage is as high as its room")
		else:
			assert_between(there.size.y, wall.y * 0.2, wall.y * 0.37, "under the icons and over SEND IT")


func test_something_moves_in_every_ordinary_enemy_and_stays_in_its_place() -> void:
	var story: Dictionary = StreetRouteConfigData.shipped().rooms["lock"]["story"]
	var wall := Vector2(3.66, 3.56)
	for foe: String in story["unnamed"]["fight"]:
		var what := RoomWhat.of("router", false, 1, 0, foe)
		var moved := 0
		for left: int in [0, 1]:
			what.layout = left
			var kit := LockKit.new()
			RoomStory.lay(kit, what, wall, 2.6, Color.WHITE)
			var a := kit.commit().surface_get_arrays(0)
			var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var own: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
			var box: Rect2 = _lit_box(func(k: LockKit) -> void: RoomStory.lay(k, what, wall, 2.6, Color.WHITE))[0]
			var sum := 0.0
			for i in at.size():
				if own[i * 4 + 3] > RoomStory.HERO:
					var way := Vector2(own[i * 4 + 1], own[i * 4 + 2])
					moved += int(way.length() > 0.01)
					sum += way.x * (at[i].x - box.get_center().x)
					assert_true(box.grow(wall.x * 0.05).has_point(Vector2(at[i].x, at[i].y) + way), "%s: it stays in its place" % foe)
			if left == 1:
				assert_almost_eq(sum, float(what.get_meta("sum")), 0.05, "%s: the other side is its mirror" % foe)
			what.set_meta("sum", sum)
		assert_gt(moved, 0, "%s is no prop" % foe)


func test_over_the_whole_run_what_lies_behind_us_is_the_line_alone() -> void:
	var view := await _stand_after(3)
	var run := view.run_state()
	for far: float in [0.0, 1.0]:
		view.overlay.spread = far
		for id: String in view.climb().rooms():
			var behind := StreetRouteRules.node_state(view.data.run_graph, id, run["current"], run["visited"], run["options"]) in ["walked", "cut"] and id != String(run["current"])
			assert_eq(view.overlay.sticker_share(id), 1.0 - far if behind else 1.0, id)


## [the box, how many corners] of what shines of the lit thing.
func _lit_box(build: Callable) -> Array:
	var kit := LockKit.new()
	build.call(kit)
	var a := kit.commit().surface_get_arrays(0)
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var marks: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var out := Rect2()
	var n := 0
	for i in at.size():
		if marks[i * 4 + 3] >= RoomStory.HERO:
			out = Rect2(at[i].x, at[i].y, 0.0, 0.0) if n == 0 else out.expand(Vector2(at[i].x, at[i].y))
			n += 1
	return [out, n]


func test_behind_a_fight_the_hall_goes_dark_by_itself_and_not_the_whole_picture() -> void:
	var view := await _stand_after(2)
	var id := String((view.run_state()["options"] as Array)[0])
	view.ground().open_hall(id)
	view.stand_in_light(0.6)
	assert_eq(view.modulate, Color.WHITE)
	assert_almost_eq(float(view.room_now().hall.material_override.get_shader_parameter(&"still")), 0.6, 0.001)
	assert_almost_eq(view.light_now(), 0.6, 0.001)
	view.stand_in_light(1.0)


func test_from_afar_a_sticker_hides_as_little_of_the_other_strand_as_it_can() -> void:
	var view := await _stand_after(7)
	view.set_base_view(StreetRouteRules.View.OVERVIEW)
	await wait_process_frames(3)
	var words: RoomWords = view.find_child("RoomWords", true, false)
	for id: String in words.on_show():
		var hidden := {}
		for side: float in [1.0, -1.0]:
			hidden[side] = 0.0
			for other: String in view.data.rooms():
				if other != id:
					hidden[side] += view.rig.room_box_px(other).intersection(words._box(id, side, words.scale.x)).get_area()
		var side := float(words._sides[id])
		assert_lte(hidden[side], hidden[-side] + 1.0, id)


## The crown is ringed where it is in the picture, or the arrow points to it: never both, each with its word.
func test_the_target_is_said_once() -> void:
	var arrows := 0
	for steps in _last():
		var view := await _stand_after(steps)
		for i in 3:
			await get_tree().process_frame
		var over := view.overlay
		over._lay_target()
		var ringed := over._pencil.word_of("target_word") != null and over._pencil.word_of("target_word") in over._pencil.shown()
		assert_false(ringed and over.arrow_showing(), "after %d rooms" % steps)
		arrows += int(over.arrow_showing())
	assert_gt(arrows, 0, "from low down it is out of the picture")
