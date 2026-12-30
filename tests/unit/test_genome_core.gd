extends GutTest
## THE GENOME CORE: its five lengths are the boss's five powers; its light goes with them.


func _core() -> GenomeCore:
	return add_child_autofree(GenomeCore.new()) as GenomeCore


func test_the_five_lengths_fill_it_without_a_hole_and_fit_the_model() -> void:
	assert_eq(GenomeCore.length_of(0).x, GenomeCore.FROM)
	assert_almost_eq(GenomeCore.length_of(GenomeCore.POWERS - 1).y, GenomeCore.TOP, 0.01)
	for i in GenomeCore.POWERS - 1:
		assert_almost_eq(GenomeCore.length_of(i).y, GenomeCore.length_of(i + 1).x, 0.01)
	var low := INF
	var top := -INF
	for part: MeshInstance3D in _core().get_child(0).find_children("*", "MeshInstance3D", true, false):
		var box := part.global_transform * part.get_aabb()
		low = minf(low, box.position.y)
		top = maxf(top, box.end.y)
	assert_almost_eq(top / GenomeCore.MODEL_METRE, GenomeCore.TOP, 5.0, "the highest length ends at the model's top")
	assert_almost_eq(low / GenomeCore.MODEL_METRE, GenomeCore.FROM, 5.0, "the lowest begins at its foot")


func test_its_light_goes_with_the_powers_that_burn() -> void:
	var core := _core()
	var house := ShaderMaterial.new()
	core.light_up(house)
	assert_eq(core.strength(), 1.0)
	core.set_powers([true, false, true, false, false])
	assert_almost_eq(core.strength(), 0.4, 0.001)
	assert_almost_eq((house.get_shader_parameter(&"core_at") as Vector4).w, 0.4, 0.001, "on the houses too")
	core.set_levels([0.0, 0.0, 0.5, 0.0, 3.0])
	assert_almost_eq(core.strength(), 0.3, 0.001, "a flare is no more than one power")
	core.show_state([false, false, false, false, false], 1.0)
	assert_eq(core.strength(), 0.0, "all out: no light")
