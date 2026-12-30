extends GutTest
## THE GENOME CORE: its five lengths are the boss's five powers; its light goes with them.


func _core() -> GenomeCore:
	return add_child_autofree(GenomeCore.new()) as GenomeCore


func test_the_five_lengths_fill_it_without_a_hole_and_fit_the_model() -> void:
	var core := _core()
	assert_eq(core.length_of(0).x, core.look.plinth.y, "from its plinth")
	assert_almost_eq(core.length_of(GenomeCore.POWERS - 1).y, core.top(), 0.01)
	for i in GenomeCore.POWERS - 1:
		assert_almost_eq(core.length_of(i).y, core.length_of(i + 1).x, 0.01)
	var high := 0.0
	for part: MeshInstance3D in core.get_child(0).find_children("*", "MeshInstance3D", true, false):
		high = maxf(high, (part.global_transform * part.get_aabb()).end.y)
	assert_almost_eq(high * 10.0, core.top(), 1.0, "the highest length ends at the model's top")


func test_its_light_goes_with_the_powers_that_burn() -> void:
	var core := _core()
	var house := ShaderMaterial.new()
	core.light_up(house)
	assert_eq(core.strength(), 1.0)
	core.set_powers([true, false, true, false, false])
	assert_almost_eq(core.strength(), 0.4, 0.001)
	assert_almost_eq((house.get_shader_parameter(&"core_at") as Vector4).w, 0.4 * core.look.on_houses, 0.001, "on the houses too")
	core.set_levels([0.0, 0.0, 0.5, 0.0, 3.0])
	assert_almost_eq(core.strength(), 0.3, 0.001, "a flare is no more than one power")
	core.show_state([false, false, false, false, false], 1.0)
	assert_eq(core.strength(), 0.0, "all out: no light")


func test_its_light_stands_where_it_stands() -> void:
	var core := _core()
	var house := ShaderMaterial.new()
	core.light_up(house)
	core.position = Vector3(3, 0, 4)
	core.force_update_transform()
	var at := house.get_shader_parameter(&"core_at") as Vector4
	assert_eq(Vector2(at.x, at.y), Vector2(3, 4))
