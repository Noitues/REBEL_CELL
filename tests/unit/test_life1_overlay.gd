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
	assert_eq(cam.global_position, Vector3(3, 50, 7), "the camera follows")
	assert_eq(cam.size, 123.0, "the framing follows")
	_city.set_life_overlay(false)


func test_the_life_bit_is_free_of_the_world_and_ground_bits() -> void:
	var bit: int = CityView3D.CONFIG.life_layer_bit
	assert_true(bit >= 1 and bit <= 20, "a render layer")
	assert_ne(bit, CityView3D.WORLD_LAYER)
	assert_ne(bit, CityView3D.GROUND_LAYER)
