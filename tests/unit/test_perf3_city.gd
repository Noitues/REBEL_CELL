extends GutTest
## PERF3 (tier full): the third optimization pass's rules. The merge levels partition the chunks (every chunk of a block picks
## that block) and grow with the distance from the site network; the model products (made once per city, on a worker when
## prefetched) are what the views made; the zoom plan's worker arrays are its mesh; the Solace park's arrays are its mesh; the
## chunk queue finds a cached chunk by key.

const CITY_CONFIG := preload("res://content/config/city_config.tres")
const SEED := 7


func test_merge_levels_partition_the_chunks() -> void:
	var far := PackedInt32Array([0, 2, 6])
	var focus := Rect2i(14, 14, 8, 8)
	var seen := {}
	for y in 48:
		for x in 48:
			var b := CityView3D.block_of(Vector2i(x, y), 8, far, focus)
			var s := 8 << b.x
			var o := Vector2i(b.y, b.z) * s
			assert_true(Rect2i(o, Vector2i(s, s)).has_point(Vector2i(x, y)), "the block holds its chunk")
			seen[b] = true
	for b: Vector3i in seen:
		var s := 8 << b.x
		var o := Vector2i(b.y, b.z) * s
		for dy in s:
			for dx in s:
				assert_eq(CityView3D.block_of(o + Vector2i(dx, dy), 8, far, focus), b, "one block per chunk")
				if not is_passing():
					return


func test_merge_levels_grow_away_from_the_network() -> void:
	var far := PackedInt32Array([0, 2, 6])
	var focus := Rect2i(40, 40, 4, 4)
	assert_eq(CityView3D.block_of(Vector2i(41, 41), 8, far, focus).x, 0, "at the network: the small block")
	assert_eq(CityView3D.block_of(Vector2i(2, 2), 8, far, focus).x, 2, "far away: the biggest")
	assert_eq(CityView3D.block_of(Vector2i(2, 2), 8, far, Rect2i()), Vector3i(0, 0, 0), "no network: level 0")
	assert_eq(CityView3D._rect_gap(Rect2i(0, 0, 4, 4), Rect2i(6, 1, 2, 2)), 2)
	assert_eq(CityView3D._rect_gap(Rect2i(0, 0, 4, 4), Rect2i(2, 2, 4, 4)), 0, "overlap")


func test_products_are_what_the_views_made() -> void:
	var m := CityModel.build(CITY_CONFIG, SEED)
	var imgs: Array = CityView3D.terrain_images(CITY_CONFIG, m)
	var bf := CityBFieldImage.of(m) if m.fields != null else null
	var park := CitySolaceParkKit.arrays(CITY_CONFIG, CitySolaceParkKit.data(m.city_seed), m.terrain)
	CityView3D._products.clear()
	CityView3D._product_models.clear()
	CityView3D.prefetch_products(CITY_CONFIG, m)
	var got: Array = CityView3D.product(CITY_CONFIG, m, &"terrain")
	assert_eq((got[0] as Image).get_data(), (imgs[0] as Image).get_data(), "ground heights")
	assert_eq((got[1] as Image).get_data(), (imgs[1] as Image).get_data(), "roof heights")
	var gbf: Variant = CityView3D.product(CITY_CONFIG, m, &"bfield")
	if bf == null:
		assert_null(gbf)
	else:
		assert_eq((gbf as Image).get_data(), bf.get_data(), "building fields")
	assert_eq(CityView3D.product(CITY_CONFIG, m, &"solace_park"), park, "the park's arrays")
	assert_true(CityView3D._product_jobs.is_empty(), "every job joined")


func test_solace_park_arrays_are_its_mesh() -> void:
	var m := CityModel.build(CITY_CONFIG, SEED)
	var park := CitySolaceParkKit.data(m.city_seed)
	var mesh := CitySolaceParkKit.mesh(CITY_CONFIG, park, m.terrain)
	var arr := CitySolaceParkKit.arrays(CITY_CONFIG, park, m.terrain)
	if mesh == null:
		assert_eq(arr, [], "no park")
		return
	assert_eq(CityMeshKit.mesh_of_arrays(arr).surface_get_arrays(0)[Mesh.ARRAY_VERTEX], mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])


func test_zoom_plan_arrays_are_its_mesh() -> void:
	var quads: Array[Dictionary] = []
	for i in 3:
		quads.append(CityZoomPlan._rect_q(Vector3(i, 0, 0), Vector3.RIGHT, Vector3.UP, 0.0, 1.0, 0.0, 1.0, Color.RED, Color.BLUE, 0, i))
	var g := CityZoomPlan._rect_q(Vector3(9, 0, 0), Vector3.RIGHT, Vector3.UP, 0.0, 1.0, 0.0, 1.0, Color.WHITE, Color.WHITE, CityZoomPlan.Cls.PROPS, 9)
	g["mode"] = 2
	quads.append(g)
	var solid := CityZoomPlan.mesh(quads, false)
	assert_eq(CityMeshKit.mesh_of_arrays(CityZoomPlan.arrays(quads, false)).surface_get_arrays(0), solid.surface_get_arrays(0))
	assert_eq((CityZoomPlan.arrays(quads, true, CityZoomPlan.Cls.PROPS)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), 6, "one glow quad")
	assert_eq(CityZoomPlan.arrays(quads, true, CityZoomPlan.Cls.WET), [], "none of that class")
	assert_null(CityMeshKit.mesh_of_arrays([]))
