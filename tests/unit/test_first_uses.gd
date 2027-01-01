extends GutTest
## What is made ready while the camera stands (`FirstUses`): the list names shaders there are, its layouts are the ones asked for, and it comes to an end.

## Far more steps than there are pieces, for a file that is still being read.
const MOST := 400000


func test_every_shader_of_the_list_exists() -> void:
	for key in FirstUses.DRAWN:
		if key.begins_with("res://"):
			assert_true(ResourceLoader.exists(key), key)
		else:
			assert_not_null(WorldShaders.of(key), key)


func test_a_mesh_has_the_layout_it_is_asked_for() -> void:
	for key in FirstUses.DRAWN:
		for layout: int in FirstUses.DRAWN[key]:
			var mesh := FirstUses.mesh_of(layout)
			if layout == FirstUses.PLAIN:
				assert_true(mesh is PlaneMesh, key)
			else:
				assert_eq((mesh as ArrayMesh).surface_get_format(0), layout, key)


func test_it_ends_and_leaves_nothing_behind() -> void:
	var view := Node3D.new()
	add_child_autofree(view)
	var first := FirstUses.new(view)
	var most := 0
	var steps := 0
	while not first.step() and steps < MOST:
		steps += 1
		most = maxi(most, view.get_child_count())
		for n: Node3D in view.get_children():
			assert_false(n.visible, "%s would be waited for" % n.name)
		await get_tree().process_frame
	assert_lt(steps, MOST, "it came to an end")
	assert_gt(most, 0, "it hung them up")
	await wait_process_frames(2)
	assert_eq(view.get_child_count(), 0, "nothing stays in the picture")


func test_stopped_on_the_way_it_takes_what_it_asked_for() -> void:
	var view := Node3D.new()
	add_child_autofree(view)
	var first := FirstUses.new(view)
	first.step()
	first.stop()
	assert_true(first._files.is_empty())


func test_stopped_while_a_shader_is_compiled_it_waits_for_it() -> void:
	var first := FirstUses.new(add_child_autofree(Node3D.new()) as Node)
	var shader := Shader.new()
	shader.code = "shader_type spatial;"
	first._compile(shader)
	first.stop()
	assert_eq(first._task, -1, "no task is left open")
	assert_true(shader.get_rid().is_valid())
