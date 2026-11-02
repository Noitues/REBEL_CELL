extends GutTest
## PERF1 (BOT2 finding): the street's dressing and r2 frontage (about 3 s of geometry) are built once per street data. A route page that
## comes back after a loot take, fight or rest re-mounts the same roots instead of building them again, and a view that leaves the tree
## hands its roots back to the data (a freed view would free them).

class Built:
	extends RefCounted
	var root: Node3D = Node3D.new()


var _builds: int = 0


func _build() -> Object:
	_builds += 1
	return Built.new()


## A rig with a data and a stand-in view (the real one needs the 3D city).
func _rig(data: StreetRouteData) -> RouteRig:
	var rig := RouteRig.new()
	rig.data = data
	rig.view = CityView3D.new()
	rig.add_child(rig.view)
	return rig


func test_a_second_rig_re_mounts_the_cached_root_without_building() -> void:
	_builds = 0
	var data := StreetRouteData.new()
	var rig1 := _rig(data)
	add_child_autofree(rig1)
	var b1: Object = rig1._cached_build(&"x", _build)
	rig1.view.add_child(b1.root)
	assert_eq(_builds, 1)
	remove_child(rig1)  # the view leaves the tree: its roots go back to the data
	assert_null(b1.root.get_parent(), "the root left the view with it")
	rig1.free()
	assert_true(is_instance_valid(b1.root), "the root outlived the view that showed it")
	var rig2 := _rig(data)
	add_child_autofree(rig2)
	var b2: Object = rig2._cached_build(&"x", _build)
	assert_eq(_builds, 1, "no second build")
	assert_same(b2, b1)
	rig2.view.add_child(b2.root)
	assert_eq(b2.root.get_parent(), rig2.view)


func test_the_data_frees_its_cached_roots() -> void:
	var data := StreetRouteData.new()
	var b := Built.new()
	data.rig_cache[&"x"] = b
	var root := b.root
	data = null  # the data is gone: its parentless cached root goes too
	assert_false(is_instance_valid(root))


func test_a_root_freed_with_a_view_is_built_again() -> void:
	_builds = 0
	var data := StreetRouteData.new()
	var rig := _rig(data)
	add_child_autofree(rig)
	var b: Object = rig._cached_build(&"x", _build)
	rig.view.add_child(b.root)
	b.root.free()  # freed by a view that never left the tree properly
	var again: Object = rig._cached_build(&"x", _build)
	assert_eq(_builds, 2)
	assert_true(is_instance_valid(again.root))
	again.root.free()
