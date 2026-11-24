extends GutTest
## LIFE1 (tier fast): the city behind a board holds its picture and its moving lights draw live in an overlay viewport.
## Which nodes carry the life layer bit, that the overlay's camera sees only that bit, that the picture is drawn without those
## nodes while the overlay is on, and that switching it off gives the nodes their layers back.

var _city: CityView3D = null


func before_each() -> void:
	_city = CityView3D.new()
	_city.size = Vector2i(64, 64)
	add_child_autofree(_city)


## A mesh in each moving group and one in a group that stays (buildings), on the world and ground bits.
func _seed_nodes() -> Dictionary:
	var out := {}
	var both: int = (1 << (CityView3D.WORLD_LAYER - 1)) | (1 << (CityView3D.GROUND_LAYER - 1))
	for g: StringName in [&"traffic", &"sky", &"props", &"heat", &"buildings"]:
		var mi := MeshInstance3D.new()
		mi.layers = both
		var holder := Node3D.new()
		holder.name = String(g).capitalize()  # the motion layers' group node inside the scene layer
		holder.set_meta(CityMotionLayers.LIFE_META, true)
		holder.add_child(mi)
		_city.layer(g).add_child(holder)
		out[g] = mi
	# the city's own static dressing in a motion layer (a hero landmark in props) stays in the held picture
	var hero := MeshInstance3D.new()
	hero.layers = 1 << (CityView3D.WORLD_LAYER - 1)
	_city.layer(&"props").add_child(hero)
	out[&"hero"] = hero
	return out


func test_overlay_takes_only_the_motion_groups_and_gives_them_back() -> void:
	var nodes := _seed_nodes()
	var bit: int = CityView3D.CONFIG.life_layer_bit
	var life_mask: int = 1 << (bit - 1)
	var before: int = (nodes[&"traffic"] as MeshInstance3D).layers
	_city.set_life_overlay(true)
	assert_true(_city.life_overlay_on(), "the overlay is on")
	for g: StringName in [&"traffic", &"sky", &"props", &"heat"]:
		assert_eq((nodes[g] as MeshInstance3D).layers, life_mask, "%s carries the life bit only: the held picture draws without it" % g)
	assert_eq((nodes[&"hero"] as MeshInstance3D).layers, 1 << (CityView3D.WORLD_LAYER - 1), "a landmark in the props layer is not motion")
	assert_ne((nodes[&"buildings"] as MeshInstance3D).layers & (1 << (CityView3D.WORLD_LAYER - 1)), 0, "the buildings stay in the held picture")
	_city.set_life_overlay(false)
	assert_false(_city.life_overlay_on(), "the overlay is off")
	for g: StringName in [&"traffic", &"sky", &"props", &"heat"]:
		assert_eq((nodes[g] as MeshInstance3D).layers, before, "%s is back on its layers" % g)
	assert_null(_city.life_texture(), "no overlay picture while off")


func test_overlay_camera_culls_only_the_life_bit_and_follows_the_city_camera() -> void:
	_city.set_life_overlay(true)
	var vp: SubViewport = _city.get_node("LifeOverlay")
	var cam: Camera3D = vp.get_child(0)
	assert_eq(cam.cull_mask, 1 << (CityView3D.CONFIG.life_layer_bit - 1), "the overlay camera sees the life bit only")
	assert_false(vp.own_world_3d, "no world of its own: it draws the city's world, the same motion nodes")
	var want := Vector2i((Vector2(_city.size) * CityView3D.CONFIG.life_scale).max(Vector2(2, 2)))
	assert_eq(vp.size, want, "a cheaper frame: a share of the city's size")
	_city.camera.global_position = Vector3(3, 50, 7)
	_city.camera.size = 123.0
	_city._life_sync()
	assert_eq(cam.global_position, _city.life_pose(_city.camera.global_transform).origin, "the camera follows (LIFE2: from its lift)")
	assert_eq(cam.size, 123.0, "the framing follows")
	_city.set_life_overlay(false)


func test_the_life_bit_is_free_of_the_world_and_ground_bits() -> void:
	var bit: int = CityView3D.CONFIG.life_layer_bit
	assert_true(bit >= 1 and bit <= 20, "a render layer")
	assert_ne(bit, CityView3D.WORLD_LAYER)
	assert_ne(bit, CityView3D.GROUND_LAYER)


## LIFE2: the overlay camera stands higher than the city camera, looking at the point ahead of it.
func test_overlay_camera_lifts_over_the_city_camera() -> void:
	var cfg: CityConfig = CityView3D.CONFIG
	var t := Transform3D(Basis.looking_at(Vector3(0, -0.3, -1).normalized(), Vector3.UP), Vector3(10, 60, 10))
	var keep := cfg.life_cam_lift_bu
	assert_eq(keep, 0.0, "LIFE3: no lift by default (the facade life sits over the held picture)")
	cfg.life_cam_lift_bu = 150.0
	var p := _city.life_pose(t)
	assert_almost_eq(p.origin.y, 60.0 + cfg.life_cam_lift_bu, 0.001, "the overlay camera is lifted")
	var focus: Vector3 = t.origin - t.basis.z * cfg.life_cam_focus_bu
	var to_focus: Vector3 = (focus - p.origin).normalized()
	assert_true((-p.basis.z).dot(to_focus) > 0.999, "it looks at the same focus")
	cfg.life_cam_lift_bu = 0.0
	assert_eq(_city.life_pose(t), t, "lift 0: the city camera's own pose")
	cfg.life_cam_lift_bu = keep


## LIFE2: the city's own camera leaves the life bit out while the overlay is on (the held picture never carries the cars or the
## matte), and gets it back after.
func test_city_camera_leaves_the_life_bit_while_the_overlay_is_on() -> void:
	var bit: int = 1 << (CityView3D.CONFIG.life_layer_bit - 1)
	assert_ne(_city.camera.cull_mask & bit, 0, "the life bit is drawn on the street")
	_city.set_life_overlay(true)
	assert_eq(_city.camera.cull_mask & bit, 0, "left out under a board")
	_city.set_life_overlay(false)
	assert_ne(_city.camera.cull_mask & bit, 0, "back on the street")


## LIFE2: the matte shader is the building shader made black: unshaded, no light function, black at the fragment's end.
func test_matte_code_is_black_and_unlit() -> void:
	var src := "shader_type spatial;\n#include \"res://shaders/lib/rc_common.gdshaderinc\"\nrender_mode cull_disabled, specular_disabled;\nvarying vec3 v_world;\nuniform float a;\nvoid fragment() {\n\tALBEDO = vec3(a);\n\tif (a > 1.0) { discard; }\n}\nvoid light() {\n\tDIFFUSE_LIGHT = vec3(1.0);\n}\n"
	var out := CityLifeMatte.matte_code(src)
	assert_true(out.contains("unshaded"), "unshaded")
	assert_false(out.contains("light()"), "no light function")
	assert_false(out.contains("DIFFUSE_LIGHT"), "its body is gone")
	assert_true(out.contains("discard"), "the discards stay (a building the street clears is cleared in the matte too)")
	assert_true(out.find("ALBEDO = life_facade(EMISSION") > out.find("ALBEDO = vec3(a)"), "the facade life is written last (black where the wall is dark)")
	assert_true(out.contains("vec3 life_facade("), "the facade function is in the shader")
	assert_true(out.find("vec3 life_facade(") < out.find("void fragment()"), "defined before the fragment that calls it")
	var sh := Shader.new()
	sh.code = out
	var names: Array[String] = []
	for u: Dictionary in sh.get_shader_uniform_list():
		names.append(String(u["name"]))
	assert_true(names.has("a"), "the building's uniforms stay")
	assert_true(names.has("life_gain") and names.has("life_lit_min"), "the facade life's knobs are uniforms")


## LIFE2: only solids inside the camera frustum get a matte instance; the planes face out whichever way the engine gives them.
func test_matte_frustum_cull() -> void:
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.near = 1.0
	cam.far = 500.0
	add_child_autofree(cam)
	cam.global_position = Vector3(0, 10, 0)
	var planes := CityLifeMatte.outward_planes(cam)
	assert_true(CityLifeMatte.in_frustum(AABB(Vector3(-2, 8, -52), Vector3(4, 4, 4)), planes), "a box ahead is in")
	assert_false(CityLifeMatte.in_frustum(AABB(Vector3(-2, 8, 48), Vector3(4, 4, 4)), planes), "a box behind is out")
	assert_false(CityLifeMatte.in_frustum(AABB(Vector3(900, 8, -50), Vector3(4, 4, 4)), planes), "a box far to the side is out")
	assert_true(CityLifeMatte.in_frustum(AABB(Vector3(-400, -5, -60), Vector3(800, 10, 10)), planes), "a long box crossing the frustum is in")


## LIFE2: the sky-lane cars draw under a board in the netrun view (the overlay carries them); the layers' flag is set and cleared.
func test_sky_cars_flag_under_a_board() -> void:
	assert_false(CityMotionClock.sky_cars_shown(false, true, false), "the netrun view hides them (the street itself)")
	var ml := CityMotionLayers.new()
	autofree(ml)
	assert_false(ml.under_board)
	ml.set_under_board(true)
	assert_true(ml.under_board)
	ml.set_under_board(false)
	assert_false(ml.under_board)


## LIFE3: the facade life's knobs come from the config into the matte material; the building's own parameters are copied.
func test_facade_life_knobs_reach_the_matte_material() -> void:
	var src := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type spatial;\n#include \"res://shaders/lib/rc_common.gdshaderinc\"\nuniform float a = 2.0;\nvarying vec3 v_world;\nvoid fragment() {\n\tALBEDO = vec3(a);\n}\n"
	src.shader = sh
	src.set_shader_parameter(&"a", 2.0)
	var cfg: CityConfig = CityView3D.CONFIG
	var keep := cfg.life_facade_gain
	cfg.life_facade_gain = 0.37
	var m := CityLifeMatte.matte_material(src)
	assert_almost_eq(float(m.get_shader_parameter(&"life_gain")), 0.37, 0.0001, "the gain comes from the config")
	assert_eq(float(m.get_shader_parameter(&"a")), 2.0, "and the building's parameters are copied")
	cfg.life_facade_gain = keep


## LIFE3: a node the layers build while a board is up joins the life layer; leaving gives it its own layers back.
func test_nodes_built_under_a_board_join_and_are_restored() -> void:
	_seed_nodes()
	_city.set_life_overlay(true)
	var late := MeshInstance3D.new()
	late.layers = 1 << (CityView3D.WORLD_LAYER - 1)
	var holder := Node3D.new()
	holder.set_meta(CityMotionLayers.LIFE_META, true)
	holder.add_child(late)
	_city.layer(&"traffic").add_child(holder)
	_city._life_sync()
	assert_eq(late.layers, 1 << (CityView3D.CONFIG.life_layer_bit - 1), "a node built under the board is on the life layer")
	_city.set_life_overlay(false)
	assert_eq(late.layers, 1 << (CityView3D.WORLD_LAYER - 1), "and back on its own layers after")
