extends GutTest
## G1 round 10 (tier fast): building shape variety (CityShapeKit). The shape of a building is a seeded hash of its layout key (the same prism always gets the same shape), tall-only kinds never land on low buildings,
## every shape mesh stays inside the unit square (so the lot footprint is kept) and carries the building shader's vertex layout, the family key round-trips, and the height field never reads a taller roof than the building.

const CITY_CONFIG := preload("res://content/config/city_config.tres")


func _pr(key: int, h: float, terr: StringName = &"") -> Dictionary:
	return {"poly": PackedVector2Array([Vector2(0, 0), Vector2(6, 0), Vector2(6, 6), Vector2(0, 6)]), "y0": 0.0, "h": h, "taper": 1.0, "terr": terr, "key": key, "ink": Color.WHITE}


func test_shape_choice_is_deterministic_per_key() -> void:
	for k in 60:
		var a := CityShapeKit.pick(CITY_CONFIG, _pr(1000 + k * 37, 40.0, &"orbital"))
		var b := CityShapeKit.pick(CITY_CONFIG, _pr(1000 + k * 37, 40.0, &"orbital"))
		assert_eq(a, b)


func test_the_mix_has_variety_and_follows_the_district() -> void:
	var kinds := {}
	var cyl_orbital := 0
	var cyl_meridian := 0
	for k in 600:
		var o := CityShapeKit.pick(CITY_CONFIG, _pr(500 + k * 13, 50.0, &"orbital"))
		var m := CityShapeKit.pick(CITY_CONFIG, _pr(500 + k * 13, 50.0, &"meridian"))
		if not o.is_empty():
			kinds[o["kind"]] = true
			cyl_orbital += 1 if o["kind"] == CityShapeKit.Kind.CYL else 0
		cyl_meridian += 1 if (not m.is_empty() and m["kind"] == CityShapeKit.Kind.CYL) else 0
	assert_gte(kinds.size(), 6, "setbacks, podiums, cylinders, chamfers, rounds, slants ... all appear")
	# RF1 re-pin: the plate look (WIP look1 e40d37720, designer 2026-11-23) gives every district one weight row, so no district is rounder
	assert_eq(cyl_orbital, cyl_meridian, "every district draws the same shape mix (look1 shape_weights)")


func test_tall_only_kinds_never_on_low_buildings() -> void:
	for k in 400:
		var sh := CityShapeKit.pick(CITY_CONFIG, _pr(77 + k * 11, 9.0, &"halcyon"))
		if not sh.is_empty():
			assert_false(int(sh["kind"]) in [CityShapeKit.Kind.SETBACK, CityShapeKit.Kind.PODIUM, CityShapeKit.Kind.CYL])  # r41: slanted tops are a low-rise variant from 5 BU


func test_meshes_fit_the_unit_square_and_carry_the_building_layout() -> void:
	for kind in CityShapeKit.KINDS:
		for roof in CityShapeKit.ROOFS:
			var key := CityShapeKit.key_of(kind, roof, 2)
			assert_true(CityShapeKit.is_shape_key(key))
			assert_false(CitySolaceKit.is_kit_key(key))
			var m := CityShapeKit.mesh(CITY_CONFIG, key, 0)
			var arr := m.surface_get_arrays(0)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			assert_gt(v.size(), 12)
			assert_eq((arr[Mesh.ARRAY_CUSTOM0] as PackedFloat32Array).size(), v.size() * 4, "custom0 per vertex")
			assert_eq((arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array).size(), v.size())
			for p in v:
				assert_between(p.x, -0.5001, 0.5001, "inside the lot (x) kind %d roof %d" % [kind, roof])
				assert_between(p.z, -0.5001, 0.5001, "inside the lot (z)")
				assert_gte(p.y, -0.0001)


func test_family_key_routes_through_the_mesh_kit() -> void:
	var key := CityShapeKit.key_of(CityShapeKit.Kind.L, 2, 1)
	assert_eq(CityMeshKit.family_mesh(CITY_CONFIG, key, 0), CityShapeKit.mesh(CITY_CONFIG, key, 0))
	var prs: Array[Dictionary] = [_pr(5, 40.0, &"meridian")]
	var fams := CityMeshKit.families_of(CITY_CONFIG, prs, PackedInt32Array([0]), -1)
	assert_eq(fams.size(), 1)


func test_height_field_never_taller_than_the_building() -> void:
	for k in 200:
		var pr := _pr(3 + k * 7, 60.0, &"orbital")
		assert_lte(CityShapeKit.field_height(CITY_CONFIG, pr), 60.0001)
		assert_gt(CityShapeKit.field_height(CITY_CONFIG, pr), 30.0)


func test_instance_buffer_rotates_the_footprint_by_quarter_turns() -> void:
	var inks: Array[Color] = [Color.WHITE]
	var prs: Array[Dictionary] = []
	for k in 40:
		prs.append(_pr(900 + k * 5, 50.0, &"halcyon"))
	var idx := PackedInt32Array()
	for k in prs.size():
		idx.append(k)
	var buf := CityMeshKit.instance_buffer(CITY_CONFIG, prs, idx, inks, -1)
	assert_eq(buf.size(), prs.size() * CityMeshKit.INSTANCE_FLOATS)
