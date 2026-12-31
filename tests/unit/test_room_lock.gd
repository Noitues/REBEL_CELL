extends GutTest
## The lock on a fight room's door (group "fight"): its moments as numbers.

var _take: Dictionary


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


func _corners(lock: RoomLock) -> int:
	var n := 0
	for m: MeshInstance3D in lock.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			if not lock.is_bar(m):
				n += (m.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	return n
