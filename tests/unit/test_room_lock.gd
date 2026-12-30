extends GutTest
## The lock on a fight room's door (group "fight"): its moments as numbers, and that it leaves the room as it found it.

var _take: Dictionary


func before_each() -> void:
	RunWorld.refused = true  # this suite is about the old street, which stays for a run the World cannot hold


func after_each() -> void:
	RunWorld.refused = false


func before_all() -> void:
	_take = StreetRouteConfigData.shipped().rooms["lock"]["take"]


func test_the_door_opens_only_when_the_fight_is_won() -> void:
	for t: float in [0.0, 0.2, 0.5, 1.0, 5.0]:
		assert_eq(LockTake.lost(_take, t)["open"], 0.0, "lost: the door stays shut at %.1f" % t)
		assert_eq(LockTake.phase(_take, t, 0.0, 0.5)["open"], 0.0, "a boss's next phase opens nothing at %.1f" % t)
	assert_eq(LockTake.won(_take, LockTake.won_seconds(_take))["open"], 1.0, "won: it stands open at the end")


func test_won_goes_one_way_and_in_order() -> void:
	var last := 0.0
	var steps := int(LockTake.won_seconds(_take) * 60.0)
	for i in steps + 1:
		var s := LockTake.won(_take, float(i) / 60.0)
		assert_true(float(s["open"]) >= last, "the leaves never come back")
		last = float(s["open"])
		if last > 0.0:
			assert_eq(s["glass"], 0.0, "papers and hand are gone before the ring breaks")
			assert_eq(s["lime"], 1.0, "the room is ours before the ring breaks")
			assert_eq(s["run"], 1.0, "and our lime has run all the way")
		if float(s["loot"]) > 0.0:
			assert_eq(last, 1.0, "loot rises in an open store")


func test_end_states_do_not_depend_on_how_long_one_waits() -> void:
	assert_eq(LockTake.won(_take, LockTake.won_seconds(_take)), LockTake.won(_take, 60.0))
	assert_eq(LockTake.lost(_take, LockTake.lost_seconds(_take)), LockTake.lost(_take, 60.0))
	assert_eq(LockTake.phase(_take, LockTake.phase_seconds(_take), 0.0, 0.5), LockTake.phase(_take, 60.0, 0.0, 0.5))


func test_the_leaves_carry_the_walls_own_picture() -> void:
	var kit := LockKit.new()
	var c := Color(0.2, 0.3, 0.4)
	kit.quad(PackedVector3Array([Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 2, 0), Vector3(0, 2, 0)]), [c, c, c, c], 0, LockKit.LEAF, Vector2(1.5, 0.0), Vector2(3.0, 2.5))
	var a := kit.commit().surface_get_arrays(0)
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var own: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	assert_eq(uv[0], Vector2(1.5, 0.0), "a leaf's corner lies where it lay on the wall")
	assert_eq(uv[2], Vector2(2.5, 2.0))
	assert_almost_eq(own[1], 3.0, 0.001, "and its surface is the whole wall's")
	assert_almost_eq(own[2], 2.5, 0.001)
	assert_almost_eq(own[3], LockKit.LEAF, 0.001)


func test_the_lock_hangs_where_the_ring_is_drawn_and_leaves_the_room_as_it_was() -> void:
	RunManager.save_slot = "gut_lock"
	RunManager.scene_switching_enabled = false
	AudioDirector.muted = true
	RunManager.delete_save()
	RunManager.reset()
	CityBakeCache.shutdown()
	var holder: Control = add_child_autofree(Control.new())
	holder.size = Vector2(1280, 720)
	var scene: Control = load("res://scenes/netrun_map/netrun_scene.tscn").instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	RunManager.new_campaign(1)
	scene.start_run(1)
	await get_tree().process_frame
	await get_tree().process_frame
	var v: StreetRouteView = scene.street_view
	assert_not_null(v, "seed 1 has a street")
	var cfg: Dictionary = StreetRouteConfigData.shipped().rooms["lock"]
	var plan: Dictionary = StreetRouteConfigData.shipped().passages["in_fight"]
	for id: String in v.data.rooms():
		if String(v.data.rooms()[id]["kind"]) not in ["router", "server_rack"]:
			continue
		var m := v.rig.room_mesh(id)
		var whole := m.mesh
		var door: Variant = (m.material_override as ShaderMaterial).get_shader_parameter(&"door")
		var lock := RoomLock.hang(v, id, plan)
		v.passage_begin(id, true, plan)
		v.passage_camera(1.0)
		var at := lock.ring_px()
		var k := v.size.y / float(cfg["ref_h"])
		assert_almost_eq(float(at["radius"]), float(cfg["ring_px"]) * k, 1.0, "one ring size in every room (%s)" % id)
		assert_almost_eq((at["center"] as Vector2).x, v.size.x * 0.5, 1.0, id)
		assert_almost_eq((at["center"] as Vector2).y, 312.0 * k, 1.0, id)
		for n: int in [1, 3, 5]:
			for box in lock.loot_px(n):
				assert_true(Rect2(Vector2.ZERO, v.size).encloses(box), "%d things to take are in the picture" % n)
		lock.put(LockTake.won(_take, LockTake.won_seconds(_take)))
		var won: Dictionary = StreetRouteConfigData.shipped().passages["common"]["won"]
		assert_almost_eq(v.modulate.r, float(won["level"]), 0.001, "a won room comes out of the fight's half dark")
		v.passage_end()
		v.passage_end_street()
		lock.take_down()
		assert_eq(m.mesh, whole, "the room has its things back")
		assert_eq((m.material_override as ShaderMaterial).get_shader_parameter(&"door"), door)
	var some := String(v.data.rooms().keys().filter(func(r: String) -> bool: return String(v.data.rooms()[r]["kind"]) == "router")[0])
	var steel: Array[int] = []
	for framed: bool in [true, false]:
		var lock := RoomLock.hang(v, some, plan, 3 if framed else 0, framed)
		assert_eq(lock.bars_up(), 3 if framed else 0, "as many bars as the boss will change")
		lock.set_bars(1)
		assert_eq(lock.bars_up(), 1 if framed else 0)
		steel.append(_corners(lock))
		lock.take_down()
	assert_true(steel[1] < steel[0], "a screen with its own frame gets none from the lock")
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	CityBakeCache.shutdown()
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	AudioDirector.muted = false


func _corners(lock: RoomLock) -> int:
	var n := 0
	for m: MeshInstance3D in lock.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			if not lock.is_bar(m):
				n += (m.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	return n
